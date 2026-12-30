extends SceneTree
## Real production lead hero Pet, normal forced-input transitions and the
## original weighted hide/wardrobe over two matched native sloped decks.
var species:="stiffles"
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
	box.size=Vector3(3,.2,50);c.shape=box;c.position.y=-.1;d.add_child(c)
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
	species=OS.get_environment("HERO")
	var hero_name:="Stiffles" if species=="stiffles" else "Larry"
	a.setup(Characters.named(hero_name),"p1_");b.setup(Characters.named(hero_name),"p2_")
	root.add_child(a);root.add_child(b)
	a.global_position=Vector3(0,.2,-3);b.global_position=Vector3(5,.2,-3)
	for p in [a,b]:
		p.controlled=true;p.next_fidget=10000.;p.next_idle_fart=10000.
	input(Vector3.ZERO)
	ada=a._hero_ground_contact;adb=b._hero_ground_contact
	check(is_instance_valid(ada) and is_instance_valid(adb),"actual Pet enables lead hero on both local seats")
	if not ada or not adb:quit(1);return
	check(ada.get_skeleton()!=adb.get_skeleton(),"independent authentic lead hero rigs and modifiers")
	check(ada.get_skeleton().has_node("CastMaterials") and adb.get_skeleton().has_node("CastMaterials") and a.body_h>1.0,"candidate corrected fitted hide/coat on genuine actors")
	adb.active=false
	ada.modification_processed.connect(measure)
	await ticks(40)
	check(a.is_on_floor() and b.is_on_floor(),"physical actors grounded on sloped surface")
	checking=true
	await ticks(40)
	input(Vector3.BACK*.40);await ticks(65)
	var walked:bool=a.cur_anim=="walk"
	input(Vector3.BACK*.9,true);await ticks(60)
	var ran:bool=a.cur_anim=="run"
	input(Vector3.FORWARD*.85,true);await ticks(55)
	var turned:bool=a.facing.z<-.5
	input(Vector3.ZERO);await ticks(45)
	checking=false
	print("ACTUAL phase states ",walked," ",ran," ",turned," corrections ",solved," stance samples ",samples," error ",before_error," -> ",after_error," swing ",before_swing," -> ",after_swing," body ",roots," vel ",vels)
	check(walked and ran and turned and a.cur_anim=="idle","real alternating lead hero gait walk/run/reverse/idle through ordinary input")
	check(solved>50 and samples>100 and after_error<before_error*.85,"measured skin support improved through actual live Pet motion")
	check(after_swing<=before_swing+.08,"authored airborne stride swing remains unforced")
	check(roots<.01 and vels<.01,"actual local bodies unaffected by visible grounding")
	# Real normal Jui chewing owns the pose; after its original acting
	# timeout, normal movement is eligible again.
	a.chew(true)
	await ticks(5)
	check(a.face_pose.action=="chew" and ada._leases.all(func(c):return c.read().is_empty()),"actual Jui chewing suppresses adaptive hoof contact")
	await ticks(100)
	check(ada._leases.any(func(c):return not c.read().is_empty()),"ordinary footing returns after actual chew")
	a.forced={"move":Vector3.ZERO,"action":true,"action_held":true}
	await ticks(3)
	check(ada._leases.all(func(c):return c.read().is_empty()) and (a.winding if species=="stiffles" else a.scooting),"authentic charge or scoot starts and releases all four hoof contacts")
	if species=="larry":
		a.forced={"move":Vector3.ZERO,"action_held":true}
		await ticks(15)
	else:
		a.forced={"move":Vector3.ZERO,"action_held":true}
		await ticks(10)
	a.forced={"move":Vector3.ZERO}
	var recover:=0
	while recover<240 and not ada._leases.any(func(c):return not c.read().is_empty()):
		await ticks(1);recover+=1
	print("ACTUAL original action recovery ",recover," state ",a.cur_anim," grounded ",a.is_on_floor())
	check(ada._leases.any(func(c):return not c.read().is_empty()),"ordinary stance resumes after original headbutt or scoot")
	if species=="stiffles":
		var boots:="jade_stiffles_bunny_slippers"
		root.get_node("Game").wardrobe.restore({"1":{"owned":[boots],"equipped":{"stiffles":boots}}})
		await ticks(4)
		check(a.cosmetic_wearable._requested.has(boots) and not a.cosmetic_wearable._mounts.is_empty() and ada._leases.all(func(c):return c.read().is_empty()),"actual fitted bunny hoof slippers inhibit contact")
		root.get_node("Game").wardrobe.reset()
		await ticks(20)
		check(ada._leases.any(func(c):return not c.read().is_empty()),"ordinary contact restores after slippers removed")
	else:
		a.forced={"move":Vector3.ZERO,"action":true,"action_held":true}
		await ticks(2)
		a.forced={"move":Vector3.ZERO}
		await ticks(3)
		check(a.glide>0. and ada._leases.all(func(c):return c.read().is_empty()),"actual short tap invokes Larry fart flight without competing hoof solver")
		var glide_recover:=0
		while glide_recover<360 and not ada._leases.any(func(c):return not c.read().is_empty()):
			await ticks(1);glide_recover+=1
		print("ACTUAL Larry flight recovery ",glide_recover," grounded ",a.is_on_floor())
		check(ada._leases.any(func(c):return not c.read().is_empty()),"ordinary footing resumes after actual fart flight")
	a.forced={"move":Vector3.ZERO,"jump":true,"hold":true}
	await ticks(3)
	check(ada._leases.all(func(c):return c.read().is_empty()),"actual jump releases four hooves")
	a.queue_free();b.queue_free();deck_a.queue_free();deck_b.queue_free();await process_frame
	print("RESULT ",checks-failures,"/",checks);quit(0 if failures==0 else 1)
func measure()->void:
	if not checking:return
	var sa=ada.get_skeleton();var sb=adb.get_skeleton()
	var pa:=Plane(deck_a.global_basis.y,deck_a.global_position)
	var pb:=Plane(deck_b.global_basis.y,deck_b.global_position)
	for side in 4:
		if ada._leases[side].read().is_empty():continue
		var g0:=INF;var g1:=INF;var source_height:=INF
		for i in ada._samples[side].size():
			var point:Vector3=sb.to_global(adb.skin_point(sb,side,i))
			source_height=minf(source_height,point.y-b.global_position.y)
			g0=minf(g0,pb.distance_to(point)/pb.normal.y)
			g1=minf(g1,pa.distance_to(sa.to_global(ada.skin_point(sa,side,i)))/pa.normal.y)
		if ada.in_stance(side) and source_height<.026*1.0:
			var wanted=maxf(.002*1.0,source_height)
			samples+=1;before_error+=absf(g0-wanted);after_error+=absf(g1-wanted)
		else:
			before_swing+=maxf(0.,-g0);after_swing+=maxf(0.,-g1)
		if ada.applied[side]:solved+=1
	