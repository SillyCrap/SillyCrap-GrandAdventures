extends SceneTree
const C:=preload("res://scripts/visual/walter_ground_contact.gd")
class HeroBody extends CharacterBody3D:
	var anim:AnimationPlayer
class Probe extends SkeletonModifier3D:
	var feet:C
	var before:Array=[]
	func _process_modification_with_delta(_dt:float)->void:
		before.clear()
		var sk:=get_skeleton()
		for side in 2:
			var leg:Vector3i=feet._legs[side]
			before.append([sk.get_bone_global_pose(leg.x),sk.get_bone_global_pose(leg.y),sk.get_bone_global_pose(leg.z),sk.get_bone_global_pose(feet._toes[side]),sk.get_bone_global_pose(sk.find_bone("forearm.R")),sk.get_bone_global_pose(sk.find_bone("hips"))])
var a:HeroBody
var b:HeroBody
var ada:C
var adb:C
var probe:Probe
var deck_a:StaticBody3D
var deck_b:StaticBody3D
var failures:=0
var checks:=0
var mode:="static"
var measuring:=false
var samples:=0
var solved:=0
var contact_frames:=0
var before_error:=0.0
var after_error:=0.0
var swing_before:=0.0
var swing_after:=0.0
var max_link:=0.0
var min_pole:=1.0
var antenna:=0.0
var ankle_axes:=0.0
var toe_axes:=0.0
var states:Dictionary={}
var max_hoof_link:=0.0
var hoof_basis:=0.0
var local_offset_error:=0.0
var max_bend:=0.0
var authored_max_bend:=0.0
var excess_bend:=0.0
var wing_shift:=0.0
var wing_axes:=0.0
var max_pelvis_drop:=0.0
var max_contact_tilt:=0.0
var moving_receipts:=0
var swing_loss:=0.0
var roots:=0.0
var vels:=0.0
func _initialize():call_deferred("run")
func check(ok:bool,label:String)->void:
	checks+=1
	if ok:print("PASS ",label)
	else:failures+=1;printerr("FAIL ",label)
func make_body(at:Vector3)->HeroBody:
	var p:=HeroBody.new()
	var box:=BoxShape3D.new();box.size=Vector3(.60,.85*.9,.93)
	var c:=CollisionShape3D.new();c.shape=box;c.position.y=.85*.45;p.add_child(c)
	root.add_child(p);p.global_position=at
	var model=load("res://assets/models/folk/walter_playable.glb").instantiate()
	p.add_child(model);model.scale=Vector3.ONE*.85
	var sk:Skeleton3D=model.find_children("*","Skeleton3D",true,false)[0]
	p.anim=model.find_children("*","AnimationPlayer",true,false)[0]
	var bounds:Array=[null]
	aabb(model,Transform3D.IDENTITY,bounds,true)
	var shape:AABB=bounds[0]
	model.position=-Vector3(shape.position.x+shape.size.x*.5,shape.position.y,shape.position.z+shape.size.z*.5)*.85
	box.size.y=shape.size.y*.85*.9;c.position.y=shape.size.y*.85*.45
	# Actual production gait also builds the fitted face mesh and keeps the
	# independent horn; sole calibration must survive that real path.
	var library:=p.anim.get_animation_library(&"").duplicate() as AnimationLibrary
	for name in ["walk","run"]:
		library.remove_animation(name);library.add_animation(name,load("res://animations/walk/walter_playable_"+name+".res"))
	p.anim.remove_animation_library(&"");p.anim.add_animation_library(&"",library)
	check(sk.find_children("*","MeshInstance3D",true,false)[0].mesh.surface_get_array_len(0)==17906,"Walter authentic production surface retained")
	for clip in ["idle","walk","run"]:
		p.anim.get_animation(clip).loop_mode=Animation.LOOP_LINEAR
	p.anim.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	p.anim.play("idle");p.anim.advance(0)
	var foot=C.new()
	check(foot.setup(sk,p.anim),"authentic weighted hoof points and two asymmetric leg chains")
	sk.add_child(foot)
	p.set_meta("contact",foot)
	return p
func make_deck(at:Vector3)->StaticBody3D:
	var deck:StaticBody3D=AnimatableBody3D.new() if mode=="moving" else StaticBody3D.new()
	var c:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(3,.16,3);c.shape=box
	c.position.y=-.08;deck.add_child(c);deck.position=at;deck.rotation.z=.12 if mode!="moving" else 0.0;root.add_child(deck)
	return deck
func run()->void:
	mode=OS.get_environment("CONTACT_MODE")
	deck_a=make_deck(Vector3.ZERO);deck_b=make_deck(Vector3(5,0,0))
	a=make_body(Vector3(0,.3,0));b=make_body(Vector3(5,.3,0))
	ada=a.get_meta("contact");adb=b.get_meta("contact")
	if ada._samples.size()!=2 or adb._samples.size()!=2:quit(1);return
	adb.active=false
	probe=Probe.new();probe.feet=ada
	var sk:=ada.get_skeleton();sk.add_child(probe);sk.move_child(probe,ada.get_index())
	ada.modification_processed.connect(measure)
	for tick in 380:
		if mode=="moving":
			var t:=maxf(0.,(tick-45.)/60.)
			var amount:=clampf(t/.6,0.,1.)
			var tilt:=.12*sin(t*.85)*amount
			var rise:=.025*sin(t*.9)*amount
			deck_a.transform=Transform3D(Basis(Vector3.BACK,tilt),Vector3(0,rise,0));deck_b.transform=Transform3D(Basis(Vector3.BACK,tilt),Vector3(5,rise,0))
		await physics_frame
		for p in [a,b]:
			var contact:C=p.get_meta("contact")
			contact.begin_tick()
			p.velocity.y=-1.0
			p.move_and_slide()
			if tick==100:p.anim.play("walk",.22)
			if tick==225:
				var phase:float=p.anim.current_animation_position/p.anim.current_animation_length
				p.anim.play("run",.22);p.anim.seek(phase*p.anim.get_animation("run").length,false)
			if tick==310:p.anim.play("idle",.22)
			p.anim.advance(1./60.)
			contact.physics_sample(p,1./60.,true)
		if ada._leases.all(func(c):return not c.read().is_empty()):contact_frames+=1
		roots=maxf(roots,(a.global_position-b.global_position+Vector3(5,0,0)).length())
		vels=maxf(vels,a.velocity.distance_to(b.velocity))
		measuring=tick>45
		if mode=="moving" and tick%90==0:print("bodies ",tick," ",a.global_position," ",b.global_position," floor ",a.is_on_floor()," ",b.is_on_floor())
	measuring=false
	print("pose ",mode," tilt ",max_contact_tilt," moving_receipts ",moving_receipts," hoof link ",max_hoof_link," hoof basis ",hoof_basis," toe axis error ",toe_axes," ankle axis error ",ankle_axes," states ",states," local toe local offset error ",local_offset_error," max bend ",max_bend," authored max bend ",authored_max_bend," excess over per-sample bound ",excess_bend," wing relative shift ",wing_shift," wing axes ",wing_axes," max pelvis drop ",max_pelvis_drop," swing_loss ",swing_loss," samples ",samples," solved ",solved," contact ",contact_frames," stance error ",before_error," -> ",after_error," swing contact ",swing_before," -> ",swing_after," link ",max_link," pole ",min_pole," ankle ",antenna," body ",roots," vel ",vels)
	check(contact_frames>200 and a.is_on_floor() and b.is_on_floor(),"authenticated real grounded deck samples")
	if mode=="moving":check(max_contact_tilt>.08 and moving_receipts>400,"real moving collider contact normal tilts while translating")
	check(states.get("walk",0)>50 and states.get("run",0)>50 and states.get("idle",0)>50,"actual authored idle walk and run blend callbacks sampled")
	check(solved>100,"automatic visual foot corrections across Walter gait blends")
	check(after_error<before_error*.8,"actual toe fan measured stance clearance improved")
	check(swing_after<=swing_before+.06 and swing_loss<.045,"authored opposing swings not pulled below source")
	check(max_hoof_link<.00001 and toe_axes<.00001 and local_offset_error<.00001,"authored sibling toe-fan offset and basis preserved")
	check(wing_shift<.00001 and wing_axes<.00001 and max_pelvis_drop<=.035001,"bounded pelvis and unchanged authored wing pose relative to hips")
	check(max_link<.00001 and min_pole>.99 and ankle_axes<.00001 and excess_bend<.02,"authored leg bend, link lengths and ankle rotation preserved")
	check(roots<.005 and vels<.0001,"actual body position and velocity unaffected")
	ada.begin_tick()
	await physics_frame;await process_frame
	check(ada._leases.all(func(c):return c.read().is_empty()),"missed physics step clears both leases")
	a.queue_free();b.queue_free();deck_a.queue_free();deck_b.queue_free()
	await process_frame
	print("RESULT ",checks-failures,"/",checks);quit(0 if failures==0 else 1)
func measure()->void:
	if not measuring or probe.before.size()!=2:return
	var sa:=ada.get_skeleton();var sb:=adb.get_skeleton()
	states[ada.animator.current_animation]=int(states.get(ada.animator.current_animation,0))+1
	for side in 2:
		var x:Dictionary=ada._leases[side].read()
		var y:Dictionary=adb._leases[side].read()
		if x.is_empty() or y.is_empty():continue
		max_contact_tilt=maxf(max_contact_tilt,acos(clampf(x.normal.y,-1.,1.)))
		if ada._leases[side].moving:moving_receipts+=1
		var aplane:Plane=x.plane;var bplane:Plane=y.plane
		var g0:=INF;var g1:=INF;var source_height:=INF
		for i in ada._samples[side].size():
			var point=sb.to_global(adb.skin_point(sb,side,i))
			source_height=minf(source_height,point.y-b.global_position.y)
			g0=minf(g0,bplane.distance_to(point)/bplane.normal.y)
			g1=minf(g1,aplane.distance_to(sa.to_global(ada.skin_point(sa,side,i)))/aplane.normal.y)
		if ada.in_stance(side) and source_height<.030*.85:
			var wanted=maxf(.002*.85,source_height)
			samples+=1;before_error+=absf(g0-wanted);after_error+=absf(g1-wanted)
		else:
			swing_before+=maxf(0.,-g0);swing_after+=maxf(0.,-g1);swing_loss=maxf(swing_loss,g0-g1)
		if not ada.applied[side]:continue
		solved+=1
		pass
		var chain:Vector3i=ada._legs[side]
		var old:Array=probe.before[side]
		var h:=sa.get_bone_global_pose(chain.x);var k:=sa.get_bone_global_pose(chain.y);var f:=sa.get_bone_global_pose(chain.z)
		var oa:Vector3=old[1].origin-old[0].origin;var ob:Vector3=old[2].origin-old[1].origin
		var na:=k.origin-h.origin;var nb:=f.origin-k.origin
		var axis:Vector3=(na+nb).normalized()
		var op:Vector3=oa.slide((oa+ob).normalized()).slide(axis);var np:Vector3=na.slide(axis)
		if op.length_squared()>.00000001 and np.length_squared()>.00000001:min_pole=minf(min_pole,op.normalized().dot(np.normalized()))
		max_link=maxf(max_link,maxf(absf(oa.length()-na.length()),absf(ob.length()-nb.length())))
		antenna=maxf(antenna,old[2].basis.get_rotation_quaternion().angle_to(f.basis.get_rotation_quaternion()))
		for i in 3:ankle_axes=maxf(ankle_axes,old[2].basis[i].distance_to(f.basis[i]))

		var hoof:=sa.get_bone_global_pose(ada._toes[side])
		max_hoof_link=maxf(max_hoof_link,absf((hoof.origin-f.origin).length()-(old[3].origin-old[2].origin).length()))
		hoof_basis=maxf(hoof_basis,old[3].basis.get_rotation_quaternion().angle_to(hoof.basis.get_rotation_quaternion()))
		for i in 3:toe_axes=maxf(toe_axes,old[3].basis[i].distance_to(hoof.basis[i]))
		var old_k:Transform3D=old[2]
		local_offset_error=maxf(local_offset_error,(old_k.basis.inverse()*(old[3].origin-old_k.origin)).distance_to(f.basis.inverse()*(hoof.origin-f.origin)))
		var old_bend:=rad_to_deg(oa.angle_to(ob))
		var new_bend:=rad_to_deg(na.angle_to(nb))
		authored_max_bend=maxf(authored_max_bend,old_bend)
		max_bend=maxf(max_bend,new_bend)
		excess_bend=maxf(excess_bend,new_bend-maxf(76.,old_bend))
		var cane:=sa.get_bone_global_pose(sa.find_bone("forearm.R"))
		var old_hip:Transform3D=old[5]
		var new_hip:=sa.get_bone_global_pose(sa.find_bone("hips"))
		wing_shift=maxf(wing_shift,(cane.origin-new_hip.origin).distance_to(old[4].origin-old_hip.origin))
		for i in 3:wing_axes=maxf(wing_axes,old[4].basis[i].distance_to(cane.basis[i]))
		max_pelvis_drop=maxf(max_pelvis_drop,-ada.pelvis_drop)

func aabb(n:Node,xf:Transform3D,acc:Array,top:=false)->void:
	var t:=xf
	if n is Node3D and not top:t=xf*(n as Node3D).transform
	if n is MeshInstance3D:
		var b:AABB=t*(n as MeshInstance3D).get_aabb()
		acc[0]=b if acc[0]==null else (acc[0] as AABB).merge(b)
	for child in n.get_children():aabb(child,t,acc)
