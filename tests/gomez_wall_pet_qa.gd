extends SceneTree
## Production Pet entry path from actual forced local inputs; native physics
## and automatic skin callbacks, real imported assets and actual coat.
class Probe extends SkeletonModifier3D:
	var chain:=Vector3i(-1,-1,-1)
	var source:Array=[]
	func _process_modification_with_delta(_dt:float)->void:
		var sk:=get_skeleton()
		source=[sk.get_bone_global_pose(chain.x),sk.get_bone_global_pose(chain.y),sk.get_bone_global_pose(chain.z)]
var probe:Probe
var max_link_error:=0.0
var min_pole_dot:=1.0
var max_wrist_error:=0.0
var checks:=0
var failures:=0
var a
var b
var corrections:=0
var incorrect_left:=0
var base_error:=0.0
var fixed_error:=0.0
var position_error:=0.0
var velocity_error:=0.0
var cur_check:=false
func _initialize():call_deferred("run")
func check(ok:bool,message:String)->void:
	checks+=1
	if ok:print("PASS ",message)
	else:failures+=1;printerr("FAIL ",message)
func box(at:Vector3,size:Vector3)->StaticBody3D:
	var n:=StaticBody3D.new()
	var c:=CollisionShape3D.new();var shape:=BoxShape3D.new()
	shape.size=size;c.shape=shape;n.add_child(c);root.add_child(n);n.position=at;return n
func ticks(n:int)->void:
	for i in n:
		await physics_frame
		if is_instance_valid(a) and is_instance_valid(b):
			position_error=maxf(position_error,(a.global_position-b.global_position+Vector3(5,0,0)).length())
			velocity_error=maxf(velocity_error,a.velocity.distance_to(b.velocity))
func run()->void:
	box(Vector3(2.5,-.5,0),Vector3(20,1,20))
	box(Vector3(2.5,1,2.05),Vector3(14,2,.1))
	var pet_script=load("res://scripts/pet.gd");a=pet_script.new();b=pet_script.new()
	a.setup(Characters.named("Gomez"),"p1_")
	b.setup(Characters.named("Gomez"),"p2_")
	root.add_child(a);root.add_child(b)
	a.global_position=Vector3(0,.2,0)
	b.global_position=Vector3(5,.2,0)
	for p in [a,b]:
		p.controlled=true;p.forced={"move":Vector3.ZERO}
		p.next_fidget=10000.;p.next_idle_fart=10000.
	check(is_instance_valid(a._gomez_wall_contact) and is_instance_valid(b._gomez_wall_contact),"ordinary real Pet setup installs both actual independent Gomez rigs")
	if not a._gomez_wall_contact or not b._gomez_wall_contact:quit(1);return
	check(a._gomez_wall_contact.get_skeleton()!=b._gomez_wall_contact.get_skeleton(),"real seats have separate contact and model ownership")
	check(a.col.shape.size.x==.75 and is_equal_approx(a.body_h,1.25),"actual hero body dimensions retained")
	b._gomez_wall_contact.active=false
	probe=Probe.new()
	probe.chain=a._gomez_wall_contact._chains[1]
	var sk:Skeleton3D=a._gomez_wall_contact.get_skeleton()
	sk.add_child(probe)
	sk.move_child(probe,a._gomez_wall_contact.get_index())
	a._gomez_wall_contact.modification_processed.connect(sample)
	await ticks(30)
	check(a.is_on_floor() and b.is_on_floor(),"real Pet physics settles both bodies")
	for p in [a,b]:p.forced={"move":Vector3.BACK*.60}
	await ticks(35)
	cur_check=true
	await ticks(100)
	cur_check=false
	print("actual ",a.global_position," other ",b.global_position," anim ",a.cur_anim," corrections ",corrections," error ",base_error," → ",fixed_error," pos ",position_error," vel ",velocity_error)
	check(corrections>20,"normal production movement reaches right-paw contact")
	check(incorrect_left==0,"far left hand stays authored rather than stretching")
	check(base_error>0. and fixed_error<base_error*.65,"actual sampled skin clears wall on both ordinary and fitted production mesh")
	check(position_error<.01 and velocity_error<.01,"identical real body motion and velocity with visual correction on/off")
	print("actual anatomy link ",max_link_error," pole ",min_pole_dot," wrist ",max_wrist_error)
	check(max_link_error<.00001 and min_pole_dot>.99 and max_wrist_error<.001,"actual animation elbow direction, link lengths and wrist rotation preserved")
	# Restore only fixture-local ownership, then let production wearable
	# auto_update mount the real notebook and inhibit the occupied arm.
	var notebook:="spires_gomez_evidence_notebook"
	root.get_node("Game").wardrobe.restore({"1":{"owned":[notebook],"equipped":{"gomez":notebook}}})
	await ticks(3)
	check(a.cosmetic_wearable._requested.has(notebook) and not a.cosmetic_wearable._mounts.is_empty() and a._gomez_wall_contact._arms[1]._weight==0., "real equipped right-arm notebook suppresses brace")
	root.get_node("Game").wardrobe.reset()
	await ticks(30)
	check(a._gomez_wall_contact._arms[1]._weight>.2, "removing notebook restores ordinary contact")
	# Real action and reversal inputs must relinquish the visual brace.
	a.forced={"move":Vector3.BACK*.60,"action":true,"action_held":true}
	await ticks(3)
	check(a._gomez_wall_contact._arms.all(func(x):return x._weight==0.),"actual action interrupts wall support")
	a.forced={"move":Vector3.FORWARD*.80};b.forced={"move":Vector3.FORWARD*.80}
	await ticks(28)
	check(a._gomez_wall_contact._arms.all(func(x):return x._lease.read().is_empty()),"actual direction reversal releases wall")
	a.queue_free();b.queue_free()
	await process_frame
	print("RESULT ",checks-failures,"/",checks);quit(0 if failures==0 else 1)
func sample()->void:
	if not cur_check or not a._gomez_wall_contact.applied[1]:return
	corrections+=1
	if a._gomez_wall_contact.applied[0]:incorrect_left+=1
	var ada=a._gomez_wall_contact;var adb=b._gomez_wall_contact
	var sa=ada.get_skeleton();var sb=adb.get_skeleton()
	var p0:float=-INF;var p1:float=-INF
	for i in ada._samples[1].size():
		p0=maxf(p0,sb.to_global(adb._skin_point(sb,1,i)).z)
		p1=maxf(p1,sa.to_global(ada._skin_point(sa,1,i)).z)
	if probe.source.size()==3:
		var chain:Vector3i=probe.chain
		var h:Transform3D=sa.get_bone_global_pose(chain.x)
		var e:Transform3D=sa.get_bone_global_pose(chain.y)
		var w:Transform3D=sa.get_bone_global_pose(chain.z)
		var old_a:Vector3=probe.source[1].origin-probe.source[0].origin
		var old_b:Vector3=probe.source[2].origin-probe.source[1].origin
		var new_a:Vector3=e.origin-h.origin
		var new_b:Vector3=w.origin-e.origin
		var axis:Vector3=(new_a+new_b).normalized()
		var pole:Vector3=old_a.slide((old_a+old_b).normalized()).slide(axis)
		var corrected:Vector3=new_a.slide(axis)
		if pole.length_squared()>.00000001 and corrected.length_squared()>.00000001:
			min_pole_dot=minf(min_pole_dot,pole.normalized().dot(corrected.normalized()))
		max_link_error=maxf(max_link_error,maxf(absf(old_a.length()-new_a.length()),absf(old_b.length()-new_b.length())))
		max_wrist_error=maxf(max_wrist_error,probe.source[2].basis.get_rotation_quaternion().angle_to(w.basis.get_rotation_quaternion()))
	base_error+=maxf(0.,p0-2.)
	fixed_error+=maxf(0.,p1-2.)
