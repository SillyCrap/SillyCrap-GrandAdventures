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
	for bone in ["frontcarpus.L","frontcarpus.R","backhock.L","backhock.R","frontfetlock.L","frontfetlock.R","backfetlock.L","backfetlock.R","carl_jaw","carl_tail_mid","carl_tail_tip","carl_ribbon_flutter","carl_ear_tag_swing","carl_bouquet_head_sway","carl_bouquet_jaw_sway","carl_bell_chest_swing","carl_bell_neck_swing","carl_bell_left_swing","carl_bell_right_swing","carl_bell_clapper_swing","carl_bird_chest_bob","carl_bird_neck_bob","carl_bird_head_bob","carl_bird_look","carl_bird_tail_flick","carl_ear.L","carl_ear.R","carl_eye.L","carl_eye.R","carl_wing.L","carl_wing.R"]:
		if not check(sk.find_bone(bone)>=0,"missing named anatomical control: "+bone):return
	if not check(sk.get_bone_count()==45,"unexpected duplicated or missing pivot"):return
	var meshes: Array[Node] = p.model.find_children("*","MeshInstance3D",true,false)
	var bound_hooves := false
	for mesh in meshes:
		if mesh.skin and mesh.skin.get_bind_count()>=27:
			bound_hooves = true
	if not check(bound_hooves,"new joints not in skin"):return
	# Exercise both new clips through the normal playable entry point, then
	# reset the pose before verifying the previously approved flip.
	for gait: String in ["walk","run"]:
		p.forced={"move":Vector3.RIGHT*(.21 if gait=="walk" else .89)}
		await ticks(24)
		var live: Animation=p.anim.get_animation(gait)
		if not check(p.cur_anim==gait and q.cur_anim=="idle"
				and live.resource_path.ends_with("carl_playable_"+gait+".res"),"ground gait not active on its owning seat"):return
	p.forced={"move":Vector3.ZERO}
	await ticks(32)
	var start_height: float = p.global_position.y
	var collision_basis: Basis = p.global_transform.basis
	var collider_pose: Transform3D = p.col.transform
	p.forced = {"move":Vector3.ZERO,"jump":true,"hold":true}
	await ticks(5)
	if not check(rig.phase==1 and rig.pose_weight>.1 and other.phase==0,"first kick missing or leaked"):return
	p.forced.jump=true
	await ticks(2)
	if not check(rig.phase==2 and p.jumps==0,"second jump did not start"):return
	var most_flip := 0.0
	var apex := 0.0
	var planted := false
	for i in 68:
		await physics_frame
		if rig.phase==2:
			most_flip = minf(most_flip,rig.pitch)
		if rig.phase==3:
			planted = planted or (p.is_on_floor() and rig.pitch < -.5)
		apex=maxf(apex,p.global_position.y-start_height)
		if not check(other.phase==0 and p.global_transform.basis.is_equal_approx(collision_basis) and p.col.transform.is_equal_approx(collider_pose),"visual leaked into another slot or into collision"):return
	if not check(most_flip < -TAU and planted and rig.phase==0 and apex>2.3,"flip, hind plant, settle or ledge height failed"):return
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
		if rig.phase==2: tap_flip=minf(tap_flip,rig.pitch)
		if rig.phase==3: tap_plant=tap_plant or rig.pitch<-.5
	if not check(tap_flip < -TAU and tap_plant and rig.phase==0,"short press did not complete flip/landing"):return
	p.forced={"move":Vector3.ZERO,"jump":true,"hold":true}
	await ticks(2)
	p.set_meta("jade_cart_ride",true)
	await ticks(2)
	p.remove_meta("jade_cart_ride")
	if not check(rig.phase==0 and p.model.position.is_equal_approx(rig.body_home),"transport kept visual offset"):return
	p.respawn()
	if not check(rig.phase==0 and p.model.position.is_equal_approx(rig.body_home),"respawn kept visual offset"):return
	print("CARL_JUMP_OK bones=",sk.get_bone_count()," apex=",apex," pitch=",most_flip," hind_plant=",planted," short_tap=",tap_flip," short_tap_plant=",tap_plant)
	quit()


