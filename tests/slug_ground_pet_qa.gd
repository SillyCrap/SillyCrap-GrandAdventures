extends SceneTree
## Real production Super Slug Pet, normal forced-input transitions and the
## original weighted hide/wardrobe over two matched native sloped decks.
var a
var b
var ada
var adb
var deck_a:StaticBody3D
var deck_b:StaticBody3D
var checking:=false
var solved:=0
var samples:=0
var before_error:=0.0
var after_error:=0.0
var before_swing:=0.0
var after_swing:=0.0
var roots:=0.0
var vels:=0.0
var checks:=0
var failures:=0
func _initialize():call_deferred("run")
func check(ok:bool,label:String)->void:
	checks+=1
	if ok:print("PASS ",label)
	else:failures+=1;printerr("FAIL ",label)
func deck(at:Vector3)->StaticBody3D:
	var d:=StaticBody3D.new()
	var c:=CollisionShape3D.new();var box:=BoxShape3D.new()
	box.size=Vector3(3,.2,18);c.shape=box;c.position.y=-.1;d.add_child(c)
	d.position=at;d.rotation.z=.12;root.add_child(d);return d
func ticks(n:int)->void:
	for i in n:
		await physics_frame
		roots=maxf(roots,(a.global_position-b.global_position+Vector3(5,0,0)).length())
		vels=maxf(vels,a.velocity.distance_to(b.velocity))
func input(move:Vector3,sprint:=false)->void:
	for p in [a,b]:p.forced={"move":move,"sprint":sprint}
func run()->void:
	deck_a=deck(Vector3.ZERO);deck_b=deck(Vector3(5,0,0))
	var script=load("res://scripts/pet.gd")
	a=script.new();b=script.new()
	a.setup(Characters.SLUG,"p1_");b.setup(Characters.SLUG,"p2_")
	root.add_child(a);root.add_child(b)
	a.global_position=Vector3(0,.2,-3);b.global_position=Vector3(5,.2,-3)
	for p in [a,b]:
		p.controlled=true;p.next_fidget=10000.;p.next_idle_fart=10000.
	input(Vector3.ZERO)
	ada=a._slug_ground_contact;adb=b._slug_ground_contact
	check(is_instance_valid(ada) and is_instance_valid(adb),"actual Pet enables Super Slug on both local seats")
	if not ada or not adb:quit(1);return
	check(ada.get_skeleton()!=adb.get_skeleton(),"independent authentic Super Slug rigs and modifiers")
	check(a.model.rig==ada.get_skeleton() and b.model.rig==adb.get_skeleton() and a.model.grown and a.model.actual==ada.visual_root,"actual grown HoneySlug procedural rig and visual root retained")
	adb.active=false;adb.visual_root=null
	ada.modification_processed.connect(measure)
	await ticks(40)
	check(a.is_on_floor() and b.is_on_floor(),"physical actors grounded on sloped surface")
	checking=true
	await ticks(40)
	input(Vector3.BACK*.40);await ticks(65)
	var walked:bool=a.model._stride>.10 and a.model._stride<.85
	input(Vector3.BACK*.9,true);await ticks(60)
	var ran:bool=a.model._stride>.65
	input(Vector3.FORWARD*.85,true);await ticks(55)
	var turned:bool=a.facing.z<-.5
	input(Vector3.ZERO);await ticks(45)
	checking=false
	print("ACTUAL phase states ",walked," ",ran," ",turned," corrections ",solved," stance samples ",samples," error ",before_error," -> ",after_error," swing ",before_swing," -> ",after_swing," body ",roots," vel ",vels)
	check(walked and ran and turned and a.model._stride<.05,"real alternating Super Slug gait walk/run/reverse/idle through ordinary input")
	check(solved>50 and samples>100 and after_error<before_error*.85,"measured skin support improved through actual live Pet motion")
	check(after_swing<=before_swing+.08,"authored airborne stride swing remains unforced")
	check(roots<.01 and vels<.01,"actual local bodies unaffected by visible grounding")
	a.forced={"move":Vector3.ZERO,"signature":true}
	await ticks(3)
	check(a.model.swig>0.0 and not ada._root_adjusted and ada._leases.all(func(c):return c.read().is_empty()),"actual milk swig releases tripod and restores authored root")
	a.forced={"move":Vector3.ZERO}
	await ticks(160)
	check(a.model.swig<=0.0 and ada._leases.any(func(c):return not c.read().is_empty()) and ada._root_adjusted,"ordinary tripod resumes after actual milk swig")
	var boots:="cloud_dock_slug_backup_flight_anklets"
	root.get_node("Game").wardrobe.restore({"1":{"owned":[boots],"equipped":{"super_slug":boots}}})
	await ticks(4)
	check(a.cosmetic_wearable._requested.has(boots) and not a.cosmetic_wearable._mounts.is_empty() and ada._leases.all(func(c):return c.read().is_empty()),"actual fitted flight anklets mount without competing contact solver")
	root.get_node("Game").wardrobe.reset()
	await ticks(20)
	check(ada._leases.any(func(c):return not c.read().is_empty()),"normal foot contact resumes after anklets removed")
	a.forced={"move":Vector3.ZERO,"jump":true,"hold":true}
	await ticks(3)
	check(ada._leases.all(func(c):return c.read().is_empty()) and not ada._root_adjusted and not a.is_on_floor(),"actual first jump relinquishes grounded tripod")
	a.forced={"move":Vector3.ZERO,"hold":true}
	await ticks(36)
	check(a.model._air>.5 and a.model._flight>.5 and a.velocity.y>0.0 and not ada._root_adjusted and ada._leases.all(func(c):return c.read().is_empty()),"actual held jump reaches authored powered flight without competing grounding")
	a.forced={"move":Vector3.ZERO}
	var recovered:=0
	while recovered<240 and (not a.is_on_floor() or not ada._root_adjusted):
		await ticks(1);recovered+=1
	check(a.is_on_floor() and a.model._air<.02 and ada._root_adjusted and ada._leases.any(func(c):return not c.read().is_empty()),"actual release lands and restores ordinary tripod")
	a.queue_free();b.queue_free();deck_a.queue_free();deck_b.queue_free();await process_frame
	print("RESULT ",checks-failures,"/",checks);quit(0 if failures==0 else 1)
func measure()->void:
	if not checking:return
	var sa=ada.get_skeleton();var sb=adb.get_skeleton()
	var pa:=Plane(deck_a.global_basis.y,deck_a.global_position)
	var pb:=Plane(deck_b.global_basis.y,deck_b.global_position)
	var scale:float=sb.global_basis.y.length()
	for side in 2:
		if ada._leases[side].read().is_empty():continue
		var g0:=INF;var g1:=INF;var source_height:=INF
		for i in ada._samples[side].size():
			var point:Vector3=sb.to_global(adb.skin_point(sb,side,i))
			source_height=minf(source_height,point.y-b.global_position.y)
			g0=minf(g0,pb.distance_to(point)/pb.normal.y)
			g1=minf(g1,pa.distance_to(sa.to_global(ada.skin_point(sa,side,i)))/pa.normal.y)
		if source_height<.030*scale:
			var wanted=maxf(.002*scale,source_height)
			samples+=1;before_error+=absf(g0-wanted);after_error+=absf(g1-wanted)
		else:
			before_swing+=maxf(0.,-g0);after_swing+=maxf(0.,-g1)
		if ada.applied[side] or ada._root_adjusted:solved+=1
