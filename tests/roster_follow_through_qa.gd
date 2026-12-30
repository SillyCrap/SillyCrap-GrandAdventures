extends "res://tests/jui_contact_qa.gd"
## godot --headless --fixed-fps 60 -s tests/roster_follow_through_qa.gd
## Real local players, level floor, no world or save. Sample the weighted
## skin after the modifiers, including the separate right hoof surface.
var driver
var catch_poses := []
var flight_poses := []
var paddle
var brim_clearance := INF
var toe_fan := Vector2.ZERO

func run():
	setup_stage()
	m.add_to_group("stiffles_graphics_host")
	await spawn(Characters.named("Casey"))
	await casey()
	p.queue_free()
	await frames(3)
	await spawn(Characters.named("Walter"))
	await walter()
	p.queue_free()
	await frames(3)
	await spawn(Characters.named("Cheeks"))
	await cheeks()
	s.cam.free()
	m.queue_free()
	await frames(3)
	print("FOLLOW THROUGH QA ",checks-failures,"/",checks)
	quit(1 if failures else 0)


func hoof_sample():
	if not marked: return
	marked = false
	if driver.hat_trail>.95:
		var center := sk.get_bone_global_pose(driver._hat).origin
		brim_clearance = minf(brim_clearance,center.y-sk.get_bone_global_rest(driver._hat).origin.y)
	if driver.catch_age<0.0 or driver.catch_age>.52: return
	var poses: Array[Transform3D] = []
	for id in sk.get_bone_count():
		poses.append(sk.global_transform*sk.get_bone_global_pose(id))
	var heights := Vector2(INF,INF)
	for i in 2:
		for point in soles[i]:
			var y := 0.0
			for link in point:
				y += (poses[link[0]]*link[1]).y*link[2]
			heights[i] = minf(heights[i],y)
	var chin: Vector3 = poses[driver._head]*driver.chin_marker
	catch_poses.append([driver.catch_age,heights,chin.y])


func examine_catch(label: String) -> int:
	var hit := Vector2(-1,-1)
	var peak := Vector2.ZERO
	var low := INF
	var early := INF
	var late := 0.0
	for row in catch_poses:
		var at: float = row[0]
		for i in 2:
			var y: float = row[1][i]
			low = minf(low,y)
			peak[i] = maxf(peak[i],y)
			if peak[i]>.09 and hit[i]<0.0 and absf(y)<.009:
				hit[i] = at
		if at<.12: early = minf(early,row[2])
		if at>.30: late = maxf(late,row[2])
	print(label," contact (s) ",hit," lowest (m) ",low," peak (m) ",peak)
	verify(hit.x>0.0 and hit.y>0.0,label+" both visible soles lift and land")
	verify(absf(minf(hit.x,hit.y)-driver.STEP_TIME)<.026 and absf(maxf(hit.x,hit.y)-driver.STEP_TIME-driver.CATCH_SPACING)<.026,label+" first and second contact windows")
	verify(absf(hit.x-hit.y)>.045 and absf(hit.x-hit.y)<.13,label+" distinct contacts")
	verify(low>-.013,label+" no deep floor intrusion during the catch")
	verify(early<.07 and late>.48,label+" chin rises after brace")
	catch_poses.clear()
	return 0 if hit.x<hit.y else 1


func reach_skid():
	p.forced={"move":Vector3.FORWARD,"sprint":true}
	for tick in 85:
		await physics_frame
		if driver.face_plant>.995 and driver.face_time<.85: return
	verify(false,"entered skid")


func casey():
	setup_feet()
	driver = p._casey_overdrive
	driver.modification_processed.connect(mark_pose)
	sk.skeleton_updated.connect(hoof_sample)
	await reach_skid()
	await frames(44)
	var first := examine_catch("held")
	verify(driver.drive==1.0 and p.velocity.length()>6.0,"continuous sprint")
	await reach_skid()
	p.forced={"move":Vector3.ZERO}
	await frames(16)
	verify(p.velocity.length()<.01 and driver.catch_age>.20,"stop independent of pose")
	verify(driver.hat_trail>.96 and driver.bottle_trail<.90 and p._casey_bottle.bottle.visible,"jug leads brim")
	verify(not is_instance_valid(p._casey_dust),"skid plume ends on release")
	await frames(15)
	verify(first!=examine_catch("release"),"other hoof leads next catch")
	await frames(27)
	verify(brim_clearance>.14,"floating hat stays above the saddle through skid and brace")
	verify(driver.blend==0.0 and driver.hat_trail==0.0 and driver.bottle_trail==0.0 and not p._casey_bottle.bottle.visible,"hat and original bottle settle")
	sk.skeleton_updated.disconnect(hoof_sample)
	driver.modification_processed.disconnect(mark_pose)
	await reach_skid()
	p.forced={"move":Vector3.ZERO}
	await frames(5)
	var at: float = driver.catch_age
	p.forced={"move":Vector3.FORWARD,"sprint":true}
	await frames(6)
	verify(at>0 and driver.drive==1.0 and driver.catch_age>at,"retap carries contact phase")
	p.forced={"jump":true,"hold":true}
	await frames(3)
	verify(not p.is_on_floor() and p.velocity.y>0.0 and driver.blend==0.0 and driver.catch_age<0.0,"jump wins")
	p.forced={"move":Vector3.ZERO}
	await frames(53)
	await reach_skid()
	p.forced={"action":true}
	await frames(3)
	verify(p._casey_arc>=0.0 and driver.blend==0.0 and driver.catch_age<0.0,"saddle cast wins")
	await frames(65)
	verify(p._casey_arc<0.0,"strike ends")


func flight_sample():
	if not marked: return
	marked = false
	if p.walter_flight<.25 or paddle.flutter_cycles<.6: return
	var left := sk.get_bone_global_pose(sk.find_bone("foot.L"))
	var right := sk.get_bone_global_pose(sk.find_bone("foot.R"))
	var scarf := sk.get_bone_pose_rotation(sk.find_bone("walter_scarf_tip"))
	var tip := sk.get_bone_pose_rotation(sk.find_bone("walter_flipper_tip.L"))
	flight_poses.append([p.lean,scarf,tip,left.origin.z-right.origin.z,
		maxf((left.basis*paddle.TOE_DIRECTION).y,(right.basis*paddle.TOE_DIRECTION).y)])


func check_spray(burst, label: String):
	verify(is_instance_valid(burst),label+" effect created")
	if not is_instance_valid(burst): return
	verify(burst.top_level and burst.feathers.size()==10,label+" single world burst")
	var origin: Vector3 = burst.global_position
	await frames(9)
	verify(is_instance_valid(burst) and burst.global_position.distance_to(origin)<.001,label+" stays at contact")
	if not is_instance_valid(burst): return
	verify(burst.feathers[0].position.distance_to(burst.feathers[5].position)>.45,label+" separated arcs")
	verify(burst.feathers.all(func(q):return q.global_position.y>0. and q.global_transform.is_finite()),label+" clear of ground")


func walter():
	sk=p.face_pose.get_skeleton()
	paddle=sk.get_node("WalterAirPaddle")
	p.forced={"jump":true,"hold":true,"move":Vector3.FORWARD}
	await frames(8)
	verify(p._walter_from_jump and p.walter_flight==0.0,"belly hop first")
	for tick in 50:
		await physics_frame
		if p.is_on_floor(): break
	var puff=p.get_node_or_null("WalterFlopFeathers")
	await check_spray(puff,"Walter")
	await frames(24)
	verify(not is_instance_valid(puff),"belly feathers cleared")
	paddle.modification_processed.connect(mark_pose)
	sk.skeleton_updated.connect(flight_sample)
	p.forced={"jump":true,"hold":true,"move":Vector3.FORWARD}
	await frames(9)
	p.forced={"jump":true,"hold":true,"move":Vector3.FORWARD}
	await frames(16)
	var before: float=p.walter_flight
	p.forced={"jump":true,"move":Vector3.RIGHT}
	await frames(14)
	verify(before>1.0 and p.walter_flight<before-.15 and p.jumps==0,"no third boost")
	p.forced={"move":Vector3.FORWARD}
	await frames(39)
	var bank := Vector2.ZERO
	var spread := Vector2.ZERO
	var kicks := Vector2.ZERO
	var toe := -INF
	for row in flight_poses:
		bank.x = minf(bank.x,row[0])
		bank.y = maxf(bank.y,row[0])
		spread.x = maxf(spread.x,row[1].angle_to(flight_poses[0][1]))
		spread.y = maxf(spread.y,row[2].angle_to(flight_poses[0][2]))
		kicks.x = minf(kicks.x,row[3])
		kicks.y = maxf(kicks.y,row[3])
		toe = maxf(toe,row[4])
	print("Walter bank ",bank," scarf and flipper rad ",spread," toe ",toe)
	verify(bank.x<-.12 and bank.y>.12 and bank.x>=-.441 and bank.y<=.441,"banks both ways within limits")
	verify(spread.x>.13 and spread.y>.14,"scarf and folded tips respond")
	verify(kicks.x<-.04 and kicks.y>.04 and toe<0.0,"alternating feet, toes down")
	p.forced={"move":Vector3.ZERO}
	await frames(91)
	verify(p.is_on_floor() and paddle.flutter_cycles==0.0 and absf(p.lean)<.01,"flight releases to waddle")
	verify(not p.has_node("WalterFlopFeathers"),"normal landing causes no second flop")
	sk.skeleton_updated.disconnect(flight_sample)
	paddle.modification_processed.disconnect(mark_pose)


func sample_fan():
	var air=p._cheeks_air
	if air.beat!=air.Beat.REBOUND: return
	for i in 2:
		var bone: int = air.toes[i]
		if bone<0: continue
		var neutral := sk.get_bone_rest(bone).basis.get_rotation_quaternion()
		toe_fan[i] = maxf(toe_fan[i],neutral.angle_to(sk.get_bone_pose_rotation(bone)))


func cheeks():
	var air=p._cheeks_air
	sk=air.get_skeleton()
	air.modification_processed.connect(sample_fan)
	var move:=Vector3.FORWARD
	p.forced={"jump":true,"hold":true,"move":move}
	await frames(8)
	verify(air.beat==air.Beat.HOP and p.velocity.y>0.0,"little hop")
	var previous: float=air.pitch()
	p.forced={"jump":true,"hold":true,"move":move}
	await frames(1)
	verify(air.beat==air.Beat.GATHER and absf(air.pitch()-previous)<.09,"no snap into gather")
	var baby=p._baby_cheeks
	for tick in 22:
		await physics_frame
		if baby.popped: break
	verify(baby.popped and air.beat==air.Beat.REBOUND and p.velocity.y>10.0,"rebound on Baby contact")
	verify(baby.global_position.distance_to(baby.contact_at)<.001,"burst at cap")
	p.forced={"move":Vector3.RIGHT,"jump":true}
	await check_spray(baby,"Cheeks")
	air.modification_processed.disconnect(sample_fan)
	verify(minf(toe_fan.x,toe_fan.y)>.18,"both toe fans open on rebound")
	verify(p.jumps==0 and p._baby_cheeks==baby and absf(p.lean)>.06,"bank, no extra rebound")
	for tick in 90:
		await physics_frame
		if p.is_on_floor(): break
	verify(not is_instance_valid(baby) and air._running_land>=0.0 and air.beat==air.Beat.REST,"moving landing keeps stride")
	await frames(17)
	verify(air._running_land<0.0,"horns settle")
	p.forced={"move":Vector3.ZERO}
	await frames(17)
	p.forced={"jump":true,"hold":true}
	await frames(8)
	for tick in 28:
		await physics_frame
		if p.is_on_floor(): break
	verify(air.beat==air.Beat.LAND,"stationary landing crouch")
	await frames(18)
	verify(air.beat==air.Beat.REST and air.pitch()==0.0,"settled pose")
