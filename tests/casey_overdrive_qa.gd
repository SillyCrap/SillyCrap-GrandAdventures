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

func compare_actual_walk_clips() -> bool:
	var base := (load("res://assets/models/folk/casey.glb") as PackedScene).instantiate()
	var new := (load("res://assets/models/folk/casey_overdrive.glb") as PackedScene).instantiate()
	root.add_child(base)
	root.add_child(new)
	var a0 := base.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
	var a1 := new.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
	var sk0 := base.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	var sk1 := new.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	var walk := preload("res://scripts/character_walk.gd")
	walk.apply(a0,"casey")
	var compare_lib := a1.get_animation_library(&"").duplicate() as AnimationLibrary
	compare_lib.remove_animation(&"walk")
	compare_lib.add_animation(&"walk",walk._rebase_casey_walk(a0.get_animation("walk"),sk1,false))
	a1.remove_animation_library(&"")
	a1.add_animation_library(&"",compare_lib)
	a0.play("walk")
	a1.play("walk")
	var longest := a0.get_animation("walk").length
	var worst := 0.0
	var front := Vector2(INF,-INF)
	for i in range(24):
		var at := longest*float(i)/24.0
		a0.seek(at,true)
		a1.seek(at,true)
		for bone: String in ["frontupper.L","frontlower.L","frontupper.R","frontlower.R","backlower.L","backlower.R"]:
			var p0 := sk0.get_bone_global_pose(sk0.find_bone(bone)).origin
			var p1 := sk1.get_bone_global_pose(sk1.find_bone(bone)).origin
			worst=maxf(worst,p0.distance_to(p1))
		var foot := sk1.get_bone_global_pose(sk1.find_bone("forefetlock.L")).origin
		front=Vector2(minf(front.x,foot.z),maxf(front.y,foot.z))
	base.queue_free()
	new.queue_free()
	print("CASEY WALK REBASE: worst matched legacy joint error ",worst," forehoof sweep ",front.y-front.x)
	# A rebuilt neutral mesh intentionally no longer reproduces positions
	# from the curled stock bind. Both stance tracks still need a stride.
	var lf := sk1.get_bone_global_rest(sk1.find_bone("frontlower.L")).origin
	var rf := sk1.get_bone_global_rest(sk1.find_bone("frontlower.R")).origin
	return absf(lf.x+rf.x)<.002 and absf(lf.y-rf.y)<.002 and absf(lf.z-rf.z)<.002 and front.y-front.x>.07



func verify_horse_walk_poles(sk: Skeleton3D, ap: AnimationPlayer) -> bool:
	var peak_height: Array[float] = []
	var pole: Array[float] = []
	var length := ap.get_animation("walk").length
	ap.play("walk")
	for side in ["L","R"]:
		for fore in [true,false]:
			var prefix := "fore" if fore else "hind"
			var top := sk.find_bone(("foreelbow" if fore else "hindstifle")+"."+side)
			var joint := sk.find_bone(("frontlower" if fore else "hindhock")+"."+side)
			var foot := sk.find_bone(prefix+"fetlock."+side)
			var phase: float = (.25 if fore else 0.0)+(.50 if side=="R" else 0.0)
			ap.seek(fposmod(phase+.31,1.0)*length,true)
			var stance := sk.get_bone_global_pose(foot).origin.y
			ap.seek(fposmod(phase+.81,1.0)*length,true)
			var a := sk.get_bone_global_pose(top).origin
			var b := sk.get_bone_global_pose(joint).origin-a
			var c := sk.get_bone_global_pose(foot).origin-a
			var signed := Vector2(c.z,c.y).normalized().cross(Vector2(b.z,b.y))
			pole.append(signed)
			peak_height.append(c.y+a.y-stance)
			if not ((signed>.025 if fore else signed<-.025) and peak_height[-1]>(.040 if fore else .045)):
				printerr("CASEY GAIT WRONG BEND: ",prefix," ",side,", pole ",signed,", lift ",peak_height[-1])
				return false
	print("CASEY HORSE GAIT: pole offsets ",pole,", swing above stance ",peak_height)
	return true



## Read actual imported skin weights, not a proxy bone above the hoof.
func verify_weighted_hooves_and_spine(model: Node3D, sk: Skeleton3D, ap: AnimationPlayer, gait: String = "walk") -> bool:
	var hoof_names := ["forecoffin.L","forecoffin.R","hindcoffin.L","hindcoffin.R"]
	var axial_names := ["casey_lumbar","casey_withers","casey_upper_neck"]
	var count := [0,0,0]
	var samples: Array[Array] = [[],[],[],[]]
	for part in model.find_children("*","MeshInstance3D",true,false):
		var mesh := part as MeshInstance3D
		var skin := mesh.skin
		if skin==null:
			continue
		var ids := PackedInt32Array()
		for i in skin.get_bind_count():
			var bone := sk.find_bone(skin.get_bind_name(i))
			ids.append(bone if bone>=0 else skin.get_bind_bone(i))
		for j in mesh.mesh.get_surface_count():
			var a := mesh.mesh.surface_get_arrays(j)
			var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			if a[Mesh.ARRAY_BONES]==null or a[Mesh.ARRAY_BONES].is_empty():continue
			var joints: PackedInt32Array = a[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
			@warning_ignore("integer_division")
			var width := joints.size()/p.size()
			for v in p.size():
				for k in width:
					var bind := joints[v*width+k]
					var w := weights[v*width+k]
					if w<.04 or ids[bind]<0:
						continue
					var name := String(sk.get_bone_name(ids[bind]))
					var axial := axial_names.find(name)
					if axial>=0: count[axial]+=1
					var hoof := hoof_names.find(name)
					if hoof>=0 and w>.30 and p[v].y<.025:
						samples[hoof].append([p[v],joints.slice(v*width,(v+1)*width),weights.slice(v*width,(v+1)*width),skin,ids])
	var worst := 0.0
	var rear_clear := 1.0
	var duration := ap.get_animation(gait).length
	ap.play(gait)
	for i in 4:
		if samples[i].size()<10: return false
		var contact := (.25 if i<2 else 0.0)+(.50 if i%2==1 else 0.0)
		for phi in [.12,.26,.38,.49,.81]:
			ap.seek(fposmod(contact+phi,1.0)*duration,true)
			var sole := INF
			for e in samples[i]:
				var point := Vector3.ZERO
				for j in e[1].size():
					var bind: int = e[1][j]
					var bone: int = e[4][bind]
					if e[2][j]>0 and bone>=0:
						point += (sk.get_bone_global_pose(bone)*(e[3] as Skin).get_bind_pose(bind)*e[0])*float(e[2][j])
				sole=minf(sole,point.y)
			if phi<.62:
				worst=maxf(worst,absf(sole))
			else:
				rear_clear=minf(rear_clear,sole)
	print("CASEY WEIGHTED RIG ",gait,": axial samples ",count,", stance sole max error ",worst,", swing min sole height ",rear_clear)
	return count.min()>80 and worst<.024 and rear_clear>.018


func run() -> void:
	if not check(compare_actual_walk_clips(),"baked walk not correctly rebased"):return
	await process_frame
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
	var walker = p._casey_overdrive
	var walk_skeleton: Skeleton3D = walker.get_skeleton()
	var probe: Node3D = (load("res://assets/models/folk/casey_overdrive.glb") as PackedScene).instantiate()
	root.add_child(probe)
	var ps := probe.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	var pa := probe.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
	preload("res://scripts/character_walk.gd").apply(pa,"casey",ps)
	var valid := verify_horse_walk_poles(ps,pa) and verify_weighted_hooves_and_spine(probe,ps,pa) \
		and verify_weighted_hooves_and_spine(probe,ps,pa,"run")
	probe.queue_free()
	if not check(valid,"incorrect fore carpus or hind hock direction"):return
	var limbs := [walk_skeleton.find_bone("forefetlock.L"),walk_skeleton.find_bone("forefetlock.R")]
	var walk_probes: Array[Vector4] = []
	var digit_angles: Array[float] = []
	var sprint_digit_angles: Array[float] = []
	var digits: Array[int] = []
	for end in ["fore","hind"]:
		for side in ["L","R"]:
			var fetlock := walk_skeleton.find_bone(end+"fetlock."+side)
			var pastern := walk_skeleton.find_bone(end+"pastern."+side)
			var coffin := walk_skeleton.find_bone(end+"coffin."+side)
			if not check(mini(pastern,coffin)>=0 and walk_skeleton.get_bone_parent(pastern)==fetlock and walk_skeleton.get_bone_parent(coffin)==pastern,"missing articulated hoof hierarchy"):return
			digits.append_array([pastern,coffin])
			digit_angles.append_array([0.0,0.0])
			sprint_digit_angles.append_array([0.0,0.0])
	walker.modification_processed.connect(func():
		if p.cur_anim=="walk" and walker.blend==0.0:
			var l := walk_skeleton.get_bone_global_pose(limbs[0]).origin
			var r := walk_skeleton.get_bone_global_pose(limbs[1]).origin
			walk_probes.append(Vector4(l.z,r.z,l.y,r.y))
			for i in digits.size():
				var rest := walk_skeleton.get_bone_rest(digits[i]).basis.get_rotation_quaternion()
				var actual := walk_skeleton.get_bone_pose_rotation(digits[i])
				digit_angles[i]=maxf(digit_angles[i],rest.angle_to(actual))
		elif walker.blend>.80:
			for i in digits.size():
				var rest := walk_skeleton.get_bone_rest(digits[i]).basis.get_rotation_quaternion()
				var actual := walk_skeleton.get_bone_pose_rotation(digits[i])
				sprint_digit_angles[i]=maxf(sprint_digit_angles[i],rest.angle_to(actual)))
	p.forced={"move":Vector3.RIGHT*.34}
	await ticks(75)
	var gmin := Vector4(INF,INF,INF,INF)
	var gmax := Vector4(-INF,-INF,-INF,-INF)
	for sample in walk_probes:
		gmin=Vector4(minf(gmin.x,sample.x),minf(gmin.y,sample.y),minf(gmin.z,sample.z),minf(gmin.w,sample.w))
		gmax=Vector4(maxf(gmax.x,sample.x),maxf(gmax.y,sample.y),maxf(gmax.z,sample.z),maxf(gmax.w,sample.w))
	print("CASEY DIGITAL JOINTS: eight independently animated pastern and coffin pivots ",digit_angles)
	if not check(digit_angles.min()>.11,"hoof joints existed but did not flex during gameplay"):return
	var sweep := gmax-gmin
	print("CASEY ACTUAL WALK: samples ",walk_probes.size()," forward sweeps ",sweep.x," / ",sweep.y," plants ",gmin.z," / ",gmin.w)
	if not check(walk_probes.size()>=45 and sweep.x>.08 and sweep.y>.08 and gmin.z<.13 and gmin.w<.13,"front hooves still curled or not walking in Main"):return
	# Use the same moving Pet, not a stand-in player, to catch phase resets
	# and cadence jumps at the normal walk/run threshold in both directions.
	var locomotion_before: String = p.cur_anim
	var previous_phase: float = p.gait_phase
	var previous_rate: float = p.gait_rate
	var switches := 0
	var phase_jump := 0.0
	var speed_jump := 0.0
	for k in 64:
		p.forced={"move":Vector3.RIGHT*(.89 if k<32 else .34)}
		await physics_frame
		var clip_name: String = p.cur_anim
		var rate: float = p.gait_rate
		speed_jump=maxf(speed_jump,absf(rate-previous_rate))
		previous_rate=rate
		if clip_name in ["walk","run"] and locomotion_before in ["walk","run"] and clip_name!=locomotion_before:
			switches+=1
			phase_jump=maxf(phase_jump,absf(wrapf(float(p.gait_phase)-previous_phase,-.5,.5)))
		previous_phase=p.gait_phase
		locomotion_before=clip_name
	print("CASEY GAIT HANDOFF: ",switches," switches; largest phase jump ",phase_jump," cadence step ",speed_jump)
	if not check(switches==2 and phase_jump<.08 and speed_jump<.30,"Casey stride reset or snapped at the run threshold"):return
	p.forced={"move":Vector3.ZERO}
	await ticks(12)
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
	var free_lock_peak := [0.0]
	var free_lock_samples := [0]
	var free_lock_root_errors := [0.0]
	var lock_mid: int = skin.find_bone("casey_lock_2_1")
	var lock_tip: int = skin.find_bone("casey_lock_2_2")
	var lock_base: int = skin.find_bone("casey_lock_2_0")
	if not check(lock_mid>=0 and lock_tip>=0 and lock_base>=0,"native spring-lock bones missing"):return
	var head_bind := skin.get_bone_global_rest(head).affine_inverse()
	var static_tip := head_bind*skin.get_bone_global_rest(lock_tip).origin
	var static_root := head_bind*skin.get_bone_global_rest(lock_base).origin
	branch.modification_processed.connect(func():
		if branch.hat_trail<.65:return
		var h := skin.get_bone_global_pose(head)
		var tip_pose := skin.get_bone_global_pose(lock_tip).origin
		var base_pose := skin.get_bone_global_pose(lock_base).origin
		var delta := tip_pose.distance_to(h*static_tip)
		free_lock_peak[0]=maxf(free_lock_peak[0],delta)
		free_lock_root_errors[0]=maxf(free_lock_root_errors[0],base_pose.distance_to(h*static_root))
		if delta>.018:free_lock_samples[0]+=1)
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
	print("CASEY SPRINT DIGITS: ",sprint_digit_angles)
	if not check(sprint_digit_angles.min()>.045 and sprint_digit_angles.max()<.32,"missing or uncontrolled hoof follow-through in sprint"):return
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
	print("CASEY FREE LOCKS: %d independently simulated, tip travel %.3f, rooted error %.5f (%d frames)" % [branch._locks.size(),free_lock_peak[0],free_lock_root_errors[0],free_lock_samples[0]])
	if not check(branch._locks.size()>=6 and free_lock_peak[0]>.025 and free_lock_samples[0]>=12 and free_lock_root_errors[0]<.003,"free locks are still fused or detach from scalp"):return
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
