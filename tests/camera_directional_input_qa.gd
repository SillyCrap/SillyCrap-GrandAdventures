extends SceneTree
## Real Pet physics/input and PetCamera tracking in two SubViewports on one
## broad, solid test floor. No authored world construction or mocked steering.
## Run with isolated user data and --fixed-fps 60.
var failures := 0
var passed := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("CAMERA INPUT FAIL ",label)
	else:
		passed += 1
		print("CAMERA INPUT PASS ",label)

func frames(n: int) -> void:
	for i in n:
		await process_frame

func axis(device: int, index: JoyAxis, value: float) -> void:
	var ev := InputEventJoypadMotion.new()
	ev.device = device;ev.axis = index;ev.axis_value = value
	Input.parse_input_event(ev)
	Input.flush_buffered_events()

func box(parent: Node3D, at: Vector3, size: Vector3, layer := 1) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = at
	body.collision_layer = layer
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	parent.add_child(body)
	return body

func seat(parent: Node3D, kind: String, prefix: String, at: Vector3) -> Array:
	var p = load("res://scripts/pet.gd").new()
	p.setup(kind,prefix)
	p.position = at
	parent.add_child(p)
	var vp := SubViewport.new()
	vp.size = Vector2i(640,360)
	vp.world_3d = parent.get_world_3d()
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	parent.add_child(vp)
	var c = load("res://scripts/pet_camera.gd").new().setup(p,prefix)
	vp.add_child(c)
	c.cam.current = true
	c.set_view(1)
	c.snap()
	return [p,c]

func rebase(p,c,at: Vector3,heading := Vector3.FORWARD) -> void:
	p.global_position = at
	p.velocity = Vector3.ZERO
	p.facing = heading
	c.snap()
	c.idle_look = 0.0

func run() -> void:
	var world := Node3D.new()
	root.add_child(world)
	box(world,Vector3(0,-.5,0),Vector3(250,1,250))
	var a := seat(world,"stiffles","p1_",Vector3(-12,.02,0))
	var b := seat(world,"larry","p2_",Vector3(12,.02,0))
	var p1 = a[0]
	var c1 = a[1]
	var p2 = b[0]
	var c2 = b[1]
	root.get_node("Game").bind_pad(1,3)
	root.get_node("Game").bind_pad(2,7)
	await frames(40)
	check(p1.is_on_floor() and p2.is_on_floor(),"two actual grounded player bodies and seat cameras")
	# Let the idle-recenter timer expire with rear and lateral movement held,
	# beyond the exact user-reported threshold. Sample peak angular drift, not
	# just endpoints (a full unwanted spin could otherwise look stationary).
	var y1: float = c1.yaw
	var y2: float = c2.yaw
	var at1: Vector3 = p1.global_position
	var at2: Vector3 = p2.global_position
	axis(3,JOY_AXIS_LEFT_Y,.95)
	axis(7,JOY_AXIS_LEFT_X,.95)
	var peak1 := 0.0
	var peak2 := 0.0
	for i in 270:
		await process_frame
		peak1 = maxf(peak1,absf(angle_difference(y1,c1.yaw)))
		peak2 = maxf(peak2,absf(angle_difference(y2,c2.yaw)))
	check(c1.idle_look > c1.RECENTER_AFTER and c2.idle_look > c1.RECENTER_AFTER,"automatic recenter threshold crossed on both seats")
	check(peak1 < .025 and p1.global_position.z > at1.z + 5 and absf(p1.global_position.x-at1.x)<.15,"P1 walks towards the lens without auto-orbit, peak yaw drift %.4f rad" % peak1)
	check(peak2 < .025 and p2.global_position.x > at2.x + 5 and absf(p2.global_position.z-at2.z)<.15,"P2 strafes straight on independent seat, peak yaw drift %.4f rad" % peak2)
	# Still freely turn the camera deliberately while walking backwards. Other
	# seat is unaffected; releasing the look stick does not restart auto-orbit.
	var manual: float = c1.yaw
	var manual_other: float = c2.yaw
	axis(3,JOY_AXIS_RIGHT_X,.85)
	await frames(22)
	axis(3,JOY_AXIS_RIGHT_X,0)
	check(absf(angle_difference(manual,c1.yaw))>.2 and absf(angle_difference(manual_other,c2.yaw))<.025,"manual look is responsive and isolated while walking backwards")
	var released: float = c1.yaw
	for i in 200:
		await process_frame
	check(absf(angle_difference(released,c1.yaw))<.025,"manual look stays put after release with backward input still held")
	axis(3,JOY_AXIS_LEFT_Y,0)
	axis(7,JOY_AXIS_LEFT_X,0)
	await frames(12)
	check(absf(angle_difference(released,c1.yaw))<.025,"stopping a backward walk does not kick the camera")
	rebase(p1,c1,Vector3(-12,.02,-8))
	rebase(p2,c2,Vector3(12,.02,-8))
	await frames(12)
	# Touch controls drive these exact actions through action_press/release.
	# Hold an analog rear diagonal using the same action entry point, while P2
	# walks straight forward; both preserve requested directions.
	var ta: Vector3 = p1.global_position
	var tb: Vector3 = p2.global_position
	var ty1: float = c1.yaw
	var ty2: float = c2.yaw
	Input.action_press("p1_down",.84)
	Input.action_press("p1_left",.65)
	axis(7,JOY_AXIS_LEFT_Y,-.95)
	await frames(270)
	check(absf(angle_difference(ty1,c1.yaw))<.025 and p1.global_position.x < ta.x-2 and p1.global_position.z > ta.z+2,"analog touch-action diagonal rear movement stays straight")
	check(absf(angle_difference(ty2,c2.yaw))<.025 and p2.global_position.z < tb.z-6 and absf(p2.global_position.x-tb.x)<.15,"P2 forward walk remains stable")
	Input.action_release("p1_down")
	Input.action_release("p1_left")
	axis(7,JOY_AXIS_LEFT_Y,0)
	# A world-space motion (scripted path, not camera-relative stick) keeps the
	# old auto-follow behavior.
	rebase(p1,c1,Vector3(-12,.02,0))
	await frames(15)
	c1.idle_look = c1.RECENTER_AFTER + 1.0
	p1.forced = {"move":Vector3.RIGHT}
	await frames(45)
	check(absf(angle_difference(0,c1.yaw))>.5,"independent world-space motion still auto-recenters")
	p1.forced.clear()
	await frames(12)
	# Solid wall behind player, normal camera must still shorten before its
	# sphere reaches the obstruction, then recover after walking away.
	rebase(p1,c1,Vector3(-12,.02,0))
	c1.set_view(3)
	var wall := box(world,Vector3(-12,1.4,2.0),Vector3(7,4,.35))
	await frames(4)
	c1.place_now()
	if bool(ProjectSettings.get_setting("physics/3d/run_on_separate_thread", false)):
		await physics_frame
		await process_frame
	var blocked_reach: float = c1._eye_reach
	check(c1.cam.global_position.z < wall.global_position.z-.16 and blocked_reach < c1.distance-1.0,"world collision still keeps camera in front of the wall")
	axis(3,JOY_AXIS_LEFT_Y,-.95)
	await frames(120)
	axis(3,JOY_AXIS_LEFT_Y,0)
	check(c1._eye_reach > blocked_reach + 1.0,"camera extends smoothly again after leaving obstruction")
	world.queue_free()
	await process_frame
	print("CAMERA INPUT QA %d passed, %d failed" % [passed,failures])
	quit(int(failures>0))
