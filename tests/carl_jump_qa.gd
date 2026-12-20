extends SceneTree
## The real Main scene, original Pet controllers, local duplicate Carl slots and Booze.
func _initialize() -> void:
	call_deferred("run")

func check(ok: bool,msg: String) -> bool:
	if not ok:
		printerr("CARL JUMP FAIL: ",msg)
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
	if not check(s1!=null and s2!=null and game.play_as(s1,"Carl") and game.play_as(s2,"Carl"),"could not select two local Carl slots"):return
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
	if not check(p.is_on_floor() and q.is_on_floor(),"Carl floor or jug missing"):return
	var rig = p._carl_jump
	var other = q._carl_jump
	if not check(rig!=null and other!=null and rig!=other and rig._limbs.size()==4,"rig missing or shared"):return
	var sk: Skeleton3D = rig.get_skeleton()
	if not check(sk.get_bone_count()==22,"missing eight distal pivots"):return
	var meshes: Array[Node] = p.model.find_children("*","MeshInstance3D",true,false)
	var bound_hooves := false
	for mesh in meshes:
		if mesh.skin and mesh.skin.get_bind_count()>=22:
			bound_hooves = true
	if not check(bound_hooves,"new joints not in skin"):return
	var start_height: float = p.global_position.y
	var shape_samples := {"chest":0.0,"all_four":0.0,"rear_first":false,"front_down":false,"cushion":0.0}
	var chest: int = sk.find_bone("chest")
	var chest_rest := sk.get_bone_rest(chest).basis.get_rotation_quaternion()
	rig.modification_processed.connect(func():
		if rig.phase==2:
			var chest_angle := chest_rest.angle_to(sk.get_bone_pose_rotation(chest))
			shape_samples.chest=maxf(shape_samples.chest,chest_angle)
			if rig.four_leg_extension>.87:
				var smallest := PI
				for chain in rig._limbs:
					var upper_joint: int = chain[0]
					smallest=minf(smallest,sk.get_bone_rest(upper_joint).basis.get_rotation_quaternion().angle_to(sk.get_bone_pose_rotation(upper_joint)))
				shape_samples.all_four=maxf(shape_samples.all_four,smallest)
		elif rig.phase==3:
			var heights := []
			for chain in rig._limbs:
				var sole: Vector3 = sk.global_transform*(sk.get_bone_global_pose(chain[3])*Vector3(0,-.043,.017))
				heights.append(sole.y-start_height)
			var front: float = minf(heights[0],heights[1])
			var rear: float = maxf(heights[2],heights[3])
			if rig.age<.065 and absf(rear)<.19 and front-rear>.20:
				shape_samples.rear_first=true
			if shape_samples.rear_first and rig.age>.21 and absf(front)<.19:
				shape_samples.front_down=true
			shape_samples.cushion=maxf(shape_samples.cushion,rig.hind_cushion))
	var collision_basis: Basis = p.global_transform.basis
	var collider_pose: Transform3D = p.col.transform
	p.forced = {"move":Vector3.ZERO,"jump":true,"hold":true}
	await ticks(5)
	if not check(rig.phase==1 and rig.pose_weight>.1 and rig.front_plant_offset>.30 and other.phase==0,"first kick missing or leaked"):return
	var kick_pitch: float = rig.pitch
	p.forced.jump=true
	await ticks(2)
	if not check(rig.phase==2 and p.jumps==0 and rig._kick_carry>.86 and absf(rig.pitch-kick_pitch)<.14,
			"second press did not carry kick pitch/pose continuously"):return
	var fore_push := 0.0
	var flex := 0.0
	var most_flip := 0.0
	var airborne_free := false
	var previous_pitch := 0.0
	var apex := 0.0
	var planted := false
	for i in 68:
		await physics_frame
		if rig.phase==2:
			if not check(rig.pitch>0.0 and rig.pitch>=previous_pitch,"rotation went backward"):return
			previous_pitch=rig.pitch
			fore_push=maxf(fore_push,rig.push_bend)
			flex=maxf(flex,rig.softness.length())
			airborne_free=airborne_free or (rig.pitch>PI and rig.front_plant_offset==0.0 and not p.is_on_floor())
			most_flip = maxf(most_flip,rig.pitch)
		if rig.phase==3:
			planted = planted or (p.is_on_floor() and rig.pitch < -.5)
		apex=maxf(apex,p.global_position.y-start_height)
		if not check(other.phase==0 and p.global_transform.basis.is_equal_approx(collision_basis) and p.col.transform.is_equal_approx(collider_pose),"visual leaked into another slot or into collision"):return
	if not check(is_equal_approx(most_flip,TAU-.56) and planted and airborne_free and fore_push>.85 and flex>.25 and rig.phase==0 and apex>2.3,"flip, hind plant, settle or ledge height failed"):return
	print("CARL FORM ",shape_samples)
	if not check(shape_samples.chest>.30 and shape_samples.all_four>.44 and shape_samples.cushion>.85
			and shape_samples.rear_first and shape_samples.front_down,"spine, star kick, or ordered cushioned contact missing"):return
	# On a flat path, the entire first press looks grounded, not just its
	# launch frame. Its (unchanged) capsule still rises for actual traversal.
	p.forced={"move":Vector3.ZERO,"jump":true,"hold":true}
	var first_capsule_y := 0.0
	var worst_plant := 0.0
	var planted_frames := 0
	var held_kick_frames := 0
	for i in 32:
		await physics_frame
		if rig.phase==1 and not p.is_on_floor():
			var rise: float = p.global_position.y-start_height
			first_capsule_y=maxf(rise,first_capsule_y)
			worst_plant=maxf(worst_plant,absf(rise-rig.front_plant_offset))
			planted_frames+=1
			if rig.pose_weight>.96: held_kick_frames+=1
	if not check(first_capsule_y>.75 and planted_frames>=23 and held_kick_frames>=10 and worst_plant<.12,"first press unplanted on level ground"):return
	await ticks(5)
	# A tap, not a held second press: normal jump shortening still applies,
	# but the animation must finish and put the hind feet down first.
	p.forced={"move":Vector3.ZERO,"jump":true,"hold":true}
	await ticks(6)
	p.forced.jump=true
	await ticks(1)
	p.forced.hold=false
	var tap_flip := 0.0
	var tap_plant := false
	for i in 65:
		await physics_frame
		if rig.phase==2: tap_flip=maxf(tap_flip,rig.pitch)
		if rig.phase==3: tap_plant=tap_plant or rig.pitch<-.5
	if not check(is_equal_approx(tap_flip,TAU-.56) and tap_plant and rig.phase==0,"short press did not complete flip/landing"):return
	p.forced={"move":Vector3.ZERO,"jump":true,"hold":true}
	await ticks(2)
	p.set_meta("jade_cart_ride",true)
	await ticks(2)
	p.remove_meta("jade_cart_ride")
	if not check(rig.phase==0 and p.model.position.is_equal_approx(rig.body_home),"transport kept visual offset"):return
	p.respawn()
	if not check(rig.phase==0 and p.model.position.is_equal_approx(rig.body_home),"respawn kept visual offset"):return
	print("CARL_JUMP_OK bones=",sk.get_bone_count()," apex=",apex," pitch=",most_flip," hind_plant=",planted," short_tap=",tap_flip," short_tap_plant=",tap_plant," first_plant_frames=",planted_frames," forehoof_comp_error=",worst_plant," held_kick_frames=",held_kick_frames," fore_push=",fore_push," secondary_flex=",flex)
	quit()
