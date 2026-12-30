extends SceneTree
const ARM:=preload("res://scripts/visual/motion_arm_contact.gd")
class Probe extends SkeletonModifier3D:
	var chains:Array[Vector3i]=[]
	var source:Array[Array]=[]
	var pads:Array[Vector3]=[]
	func _process_modification_with_delta(_dt:float)->void:
		source.clear()
		var sk:=get_skeleton()
		for chain in chains:
			source.append([sk.get_bone_global_pose(chain.x),sk.get_bone_global_pose(chain.y),sk.get_bone_global_pose(chain.z)])
class Brace extends SkeletonModifier3D:
	var arms:Array=[]
	var solved:Array[bool]=[false,false]
	func _process_modification_with_delta(_dt:float)->void:
		for i in arms.size():solved[i]=arms[i].pose(get_skeleton())
var checks:=0
var failures:=0
var body:CharacterBody3D
var sk:Skeleton3D
var anim:AnimationPlayer
var probe:Probe
var brace:Brace
var walls:Array[StaticBody3D]=[]
var accepted:=[0,0]
var actual:=[0,0]
var errors:=[0.0,0.0]
var corrected:=[0.0,0.0]
var length_error:=0.0
var pole_dot:=1.0
var wrist_basis_delta:=0.0
var measuring:=false
func _initialize():call_deferred("go")
func check(ok:bool,label:String)->void:
	checks+=1
	if ok:print("PASS ",label)
	else:
		failures+=1
		printerr("FAIL ",label)
func box(at:Vector3,size:Vector3,moving:=false)->StaticBody3D:
	var n:StaticBody3D=AnimatableBody3D.new() if moving else StaticBody3D.new()
	var shape:=CollisionShape3D.new()
	var b:=BoxShape3D.new()
	b.size=size
	shape.shape=b
	n.add_child(shape)
	root.add_child(n)
	n.position=at
	return n
func go()->void:
	box(Vector3(0,-.075,0),Vector3(5,.15,5))
	body=CharacterBody3D.new()
	var shape:=CollisionShape3D.new()
	var capsule:=CapsuleShape3D.new()
	capsule.height=.42
	capsule.radius=.135
	shape.shape=capsule
	shape.position.y=.21
	body.add_child(shape)
	root.add_child(body)
	body.position.y=.1
	var model=load("res://assets/models/folk/gomez.glb").instantiate()
	body.add_child(model)
	sk=model.find_children("*","Skeleton3D",true,false)[0]
	anim=model.find_children("*","AnimationPlayer",true,false)[0]
	anim.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	anim.play("idle")
	anim.advance(0)
	probe=Probe.new()
	brace=Brace.new()
	for side in ["L","R"]:
		var chain:=Vector3i(sk.find_bone("upperarm."+side),sk.find_bone("forearm."+side),sk.find_bone("wrist."+side))
		var pad_id:=sk.find_bone("paw_digits."+side)
		var pad:=sk.get_bone_global_rest(chain.z).affine_inverse()*sk.get_bone_global_rest(pad_id).origin
		var arm=ARM.new()
		check(arm.bind(sk,chain,pad,deg_to_rad(118)),"actual Gomez "+side+" asymmetric arm chain and authored paw-digit anchor")
		brace.arms.append(arm)
		probe.chains.append(chain)
		probe.pads.append(pad)
	sk.add_child(probe)
	sk.add_child(brace)
	brace.modification_processed.connect(measure)
	for i in 40:
		await physics_frame
		body.velocity.y=-1.0
		body.move_and_slide()
	check(body.is_on_floor(),"real character body grounded")
	for i in 2:
		var palm:Vector3=sk.global_transform*(sk.get_bone_global_pose(probe.chains[i].z)*probe.pads[i])
		walls.append(box(Vector3(palm.x,palm.y,palm.z-.025+.025),Vector3(.058,.20,.05)))
	await physics_frame
	measuring=true
	for tick in 100:
		await physics_frame
		body.velocity.y=-1.0
		body.move_and_slide()
		anim.advance(1.0/60.0)
		for i in 2:
			if brace.arms[i].sample(body,sk,Vector3.BACK,1.0/60.0,true):accepted[i]+=1
	measuring=false
	print("accepted ",accepted," applied ",actual," uncorrected error ",errors," corrected error ",corrected," length error ",length_error," pole dot ",pole_dot," wrist basis angle ",wrist_basis_delta)
	check(accepted[0]>=80 and accepted[1]>=80,"both native wall rays admit reachable contacts")
	check(actual[0]>=50 and actual[1]>=50,"actual automatic modifier applies both arm targets")
	check(corrected[0]<errors[0]*.45 and corrected[1]<errors[1]*.45,"authored paw anchor reaches wall instead of penetrating")
	check(length_error<.00001 and pole_dot>.99 and wrist_basis_delta<.001,"limb length, bend plane and authored wrist orientation preserved")
	# Turn away without a special: the actual lease is immediately cleared,
	# but the bounded previous rig-local correction eases down.
	for i in 2:
		var before:float=brace.arms[i]._weight
		check(before>.95 and not brace.arms[i].sample(body,sk,Vector3.FORWARD,1.0/60.0,true) and brace.arms[i]._lease.read().is_empty(),"direction reversal releases world contact "+str(i))
		check(brace.arms[i]._weight<before and brace.arms[i]._weight>0.0,"ordinary release fades rather than snapping "+str(i))
	for tick in 12:
		await physics_frame
		body.velocity.y=-1.0
		body.move_and_slide()
		anim.advance(1.0/60.0)
		for i in 2:brace.arms[i].sample(body,sk,Vector3.FORWARD,1.0/60.0,true)
	check(brace.arms.all(func(arm):return arm._weight==0.0),"both arms return fully to the authored pose")
	for i in 2:
		check(not brace.arms[i].sample(body,sk,Vector3.BACK,1.0/60.0,false),"explicit special/held-prop gate releases arm "+str(i))
		check(not brace.arms[i].pose(sk),"released arm never overrides pose "+str(i))
	# Replace one collider with an otherwise identical moving obstacle. The
	# unintegrated rig must not treat arbitrary passing props as a wall.
	var pos:=walls[1].position
	walls[1].queue_free()
	await process_frame
	box(pos,Vector3(.058,.20,.05),true)
	await physics_frame
	check(not brace.arms[1].sample(body,sk,Vector3.BACK,1.0/60.0,true),"moving obstacle rejected in experimental hand support")
	body.position.y=3
	await physics_frame
	body.velocity.y=-1.0
	body.move_and_slide()
	check(not brace.arms[0].sample(body,sk,Vector3.BACK,1.0/60.0,true),"airborne brace disallowed")
	print("RESULT ",checks-failures,"/",checks)
	quit(0 if failures==0 else 1)
func measure()->void:
	if not measuring or probe.source.size()!=2:return
	for i in 2:
		if not brace.solved[i]:continue
		actual[i]+=1
		var before:Array=probe.source[i]
		var chain:Vector3i=probe.chains[i]
		var after:=[sk.get_bone_global_pose(chain.x),sk.get_bone_global_pose(chain.y),sk.get_bone_global_pose(chain.z)]
		var p0:Vector3=sk.global_transform*(before[2]*probe.pads[i])
		var p1:Vector3=sk.global_transform*(after[2]*probe.pads[i])
		var surface:=walls[i].global_position.z-.025-.006
		errors[i]+=absf(p0.z-surface)
		corrected[i]+=absf(p1.z-surface)
		var a:Vector3=before[1].origin-before[0].origin
		var b:Vector3=before[2].origin-before[1].origin
		var x:Vector3=after[1].origin-after[0].origin
		var y:Vector3=after[2].origin-after[1].origin
		var axis:Vector3=(x+y).normalized()
		var original:=a.slide((a+b).normalized()).slide(axis)
		var final:=x.slide(axis)
		if original.length_squared()>.00000001 and final.length_squared()>.00000001:pole_dot=minf(pole_dot,original.normalized().dot(final.normalized()))
		length_error=maxf(length_error,maxf(absf(a.length()-x.length()),absf(b.length()-y.length())))
		wrist_basis_delta=maxf(wrist_basis_delta,before[2].basis.get_rotation_quaternion().angle_to(after[2].basis.get_rotation_quaternion()))
