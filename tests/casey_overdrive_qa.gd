extends SceneTree
## The real Main scene, original Pet controllers, local duplicate Casey slots and Booze.
func _initialize() -> void:
	call_deferred("run")

func check(ok: bool,msg: String) -> bool:
	if not ok:
		printerr("CASEY OVERDRIVE FAIL: ",msg)
		quit(1)
	return ok

func ticks(n: int) -> void:
	for i in n: await physics_frame

func run() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	if not check(scene!=null,"main scene did not load"):return
	var game = scene.instantiate()
	game.force_mobile_budget=true
	root.add_child(game)
	current_scene=game
	for i in 480:
		if game.is_processing() and game.pause!=null:break
		await process_frame
	if not check(game.pause!=null and game.is_processing(),"Main never finished setup"):return
	game.start(0,0)
	var s1 = game.player(1)
	var s2 = game.join(2,1)
	if not check(s1!=null and s2!=null and game.play_as(s1,"Casey") and game.play_as(s2,"Casey"),"could not select two local Casey slots"):return
	var p = s1.pet
	var q = s2.pet
	var middle := Vector3(75,260.5,65)
	var floor := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size=Vector3(72,1,36)
	c.shape=b
	floor.add_child(c)
	floor.position=middle-Vector3.UP*.5
	game.add_child(floor)
	p.global_position=middle+Vector3(-12,.15,-3)
	q.global_position=middle+Vector3(-12,.15,4)
	p.facing=Vector3.RIGHT
	q.facing=Vector3.RIGHT
	p.velocity=Vector3.ZERO
	q.velocity=Vector3.ZERO
	p.forced={"move":Vector3.ZERO}
	q.forced={"move":Vector3.ZERO}
	await ticks(19)
	if not check(p.is_on_floor() and q.is_on_floor() and is_instance_valid(p._casey_bottle) and is_instance_valid(q._casey_bottle),"Casey floor or jug missing"):return
	var base_y: float = p._casey_bottle.bottle.global_position.y
	var base_pos: Vector3 = p.global_position
	var idle2: Vector3 = q.global_position
	p.forced={"move":Vector3.RIGHT,"sprint":true}
	var skid_frames:=0
	var peak:=0.0
	var furthest:=0.0
	var highest_tie:=0.0
	var tail_samples: Array[float] = []
	var branch = p._casey_overdrive
	var skin: Skeleton3D = branch.get_skeleton()
	var tip: int = skin.find_bone("casey_tail_tip")
	var hat: int = skin.find_bone("casey_hat")
	var original_bottle: int = skin.find_bone("casey_saddle_bottle")
	var jug = p._casey_bottle
	if not check(original_bottle>=0 and jug.native_saddle_shell and skin.get_bone_parent(original_bottle)==skin.find_bone("hips"),"native bottle is not mounted on the saddle"):return
	if not check(jug.bottle.get_children().all(func(child):return not child.visible),"stand-in bottle still visible"):return
	var native_samples := [0,0,0]
	var error := [0.0]
	branch.modification_processed.connect(func():
		if not jug.bottle.visible: return
		var prop_anchor: Vector3 = skin.global_transform * skin.get_bone_global_pose(original_bottle).origin
		var action_anchor: Vector3 = jug.bottle.global_transform * branch.bottle_anchor
		error[0]=maxf(error[0],prop_anchor.distance_to(action_anchor))
		var i := 0
		if jug.strike_progress>=0.0:i=1
		elif not jug.trick.is_empty():i=2
		native_samples[i]+=1)
	var ear_l: int = skin.find_bone("casey_ear.L")
	var ear_r: int = skin.find_bone("casey_ear.R")
	var head: int = skin.find_bone("head")
	if not check(ear_l>=0 and ear_r>=0 and skin.get_bone_parent(ear_l)==head and skin.get_bone_parent(ear_r)==head,"ears are not attached to Casey's head"):return
	var ear_samples: Array[Vector2] = []
	var strands: Array[Vector2] = []
	var front_tip: int = skin.find_bone("casey_crown_fore_tips")
	var rear_tip: int = skin.find_bone("casey_crown_nape_tips")
	if not check(front_tip>=0 and rear_tip>=0 and skin.get_bone_parent(front_tip)==head and skin.get_bone_parent(rear_tip)==head,"crown locks not independently attached"):return
	var forelock: int = skin.find_bone("casey_forelock")
	if not check(hat>=0 and forelock>=0 and skin.find_bone("casey_mane_back")>=0 and tip>=0,"separate hat, groom or tail joints missing"):return
	var hat_offsets: Array[float] = []
	var hair_angles: Array[float] = []
	var expected_tip := skin.get_bone_global_rest(tip).origin
	branch.modification_processed.connect(func():
		tail_samples.append((skin.get_bone_global_pose(tip).origin-expected_tip).z)
		hat_offsets.append(skin.get_bone_pose_position(hat).distance_to(skin.get_bone_rest(hat).origin))
		var left: float = skin.get_bone_pose_rotation(ear_l).angle_to(skin.get_bone_rest(ear_l).basis.get_rotation_quaternion())
		var right: float = skin.get_bone_pose_rotation(ear_r).angle_to(skin.get_bone_rest(ear_r).basis.get_rotation_quaternion())
		ear_samples.append(Vector2(left,right))
		hair_angles.append(skin.get_bone_pose_rotation(forelock).angle_to(skin.get_bone_rest(forelock).basis.get_rotation_quaternion()))
		if branch.hat_trail>.8:
			var front: float = skin.get_bone_pose_rotation(front_tip).angle_to(skin.get_bone_rest(front_tip).basis.get_rotation_quaternion())
			var rear: float = skin.get_bone_pose_rotation(rear_tip).angle_to(skin.get_bone_rest(rear_tip).basis.get_rotation_quaternion())
			strands.append(Vector2(front,rear)))
	if not check(not p._casey_bottle.bottle.visible and p._casey_bottle.bottle.global_position.distance_to(p._casey_bottle._rest_spot())<.20,"stock bottle is not parked at Casey's side"):return
	for i in 92:
		await physics_frame
		if p._casey_overdrive.face_plant>.92: skid_frames+=1
		peak=maxf(peak,p._casey_bottle.bottle.global_position.y-base_y)
		furthest=maxf(furthest,(p._casey_bottle.saddle_anchor()-p._casey_bottle.bottle.global_position).dot(p.facing))
		var tether_point: Vector3 = jug.bottle.global_transform*branch.bottle_anchor
		highest_tie=maxf(highest_tie,tether_point.y-jug.saddle_anchor().y)
		if not check(q._casey_overdrive.tail_stream==0.0 and q._casey_bottle.overdrive==0.0,"other local seat was affected"):return
	print("CASEY TRAIL: rearward %.3f; vertical tie excursion %.3f; forelock %.3f radians" % [furthest,highest_tie,hair_angles.max()])
	if not check(skid_frames>12 and highest_tie<.26 and furthest>.79 and p._casey_overdrive.tail_stream>.85 and tail_samples.min()<-.14 and hat_offsets.max()>.32 and hair_angles.max()>.21 and p.global_position.x-base_pos.x>7.0 and q.global_position.distance_to(idle2)<.20,"sprint, dust contact, prop lift, or seat isolation failed"):return
	var exposed_ears := 0
	for j in ear_samples.size():
		if hat_offsets[j]>.35 and ear_samples[j].x<.42 and ear_samples[j].y<.42:
			exposed_ears+=1
	if not check(exposed_ears>=12,"ears did not unfold while the hat was away"):return
	var exposure:=0
	var offset:=0
	for t in strands:
		if t.x>.13 and t.y>.10:exposure+=1
		if absf(t.x-t.y)>.035:offset+=1
	print("CASEY GROOM: independent forehead and nape tips, %d loaded samples and %d offset samples" % [exposure,offset])
	if not check(exposure>=8 and offset>=8,"crown front and rear locks move together or not at all"):return
	p.forced={"move":Vector3.ZERO}
	await ticks(58)
	if not check(p._casey_overdrive.tail_lag<.05 and p._casey_overdrive._crown_angle[0].length()<.03 and p._casey_overdrive._crown_angle[1].length()<.03 and p._casey_overdrive.hat_trail==0.0 and p._casey_overdrive.bottle_trail==0.0 and not p._casey_bottle.bottle.visible and p._casey_bottle.bottle.global_position.distance_to(p._casey_bottle._rest_spot())<.24,"props did not return on release"):return
	p.forced={"move":Vector3.RIGHT,"sprint":true}
	await ticks(34)
	p.forced={"move":Vector3.RIGHT,"sprint":true,"jump":true,"hold":true}
	await ticks(6)
	if not check(not p.is_on_floor() and p.velocity.y>0.0 and p._casey_overdrive.drive==0.0,"jump lost control or did not exit overdrive"):return
	p.forced={"move":Vector3.ZERO}
	await ticks(60)
	p.forced={"move":Vector3.ZERO,"action":true}
	await ticks(3)
	if not check(p._casey_arc>=0.0 and jug.strike_progress>=0.0,"existing X bottle swing did not start"):return
	var largest_step := 0.0
	var min_clear := INF
	var prior: Vector3 = jug.strike_point(0.0)
	for n in range(1,121):
		var t := float(n)/120.0
		var next: Vector3 = jug.strike_point(t)
		largest_step=maxf(largest_step,prior.distance_to(next))
		if t>.28 and t<.85:
			min_clear=minf(min_clear,(next-p.global_position).slide(Vector3.UP).length())
		prior=next
	print("CASEY SWING: max sampled step %.3f; outside sweep clearance %.3f" % [largest_step,min_clear])
	if not check(largest_step<.125 and min_clear>.78,"outside swing jumps or crosses Casey's chest"):return
	await ticks(75)
	p.forced={"move":Vector3.ZERO,"signature":true}
	await ticks(4)
	if not check(jug.trick=="flip" and p._casey_arc<0.0,"existing swig did not start independently"):return
	await ticks(220)
	if not check(jug.drinks==1 and jug.trick=="" and q._casey_bottle.drinks==0,"swig did not finish, or reached the other local slot"):return
	if not check(native_samples[0]>=12 and native_samples[1]>=12 and native_samples[2]>=20 and error[0]<.030,
		"original bottle missed sprint/attack/swig marker: %s, error %s" % [native_samples,error[0]]):return
	print("NATIVE BOTTLE PASS: original glass follows the same sprint, strike and swig track: ",native_samples,", anchor error ",error[0])
	print("CASEY OVERDRIVE PASS: actual Main, two Casey slots, flat-floor sprint, muzzle skid, streaming tail and saddle-side bottle return, jump, existing X and RB")
	game.queue_free()
	await process_frame
	quit(0)
