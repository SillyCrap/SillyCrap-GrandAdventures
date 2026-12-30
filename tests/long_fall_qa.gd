extends SceneTree
## Run in the normal Main with a pair of real local pets and controlled outdoor height drops.
const BASE := Vector3(3000.0, 180.0, 3000.0)
var observed := [0,0]
var saw_flail := false

func _initialize() -> void:
	run.call_deferred()

func require(ok: bool, issue: String) -> bool:
	if not ok:
		push_error(issue)
		quit(1)
	return ok

func solid(p: Vector3, size: Vector3) -> StaticBody3D:
	var part := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	part.add_child(shape)
	part.position = p
	root.add_child(part)
	return part

func frames(count: int) -> void:
	for i in count:
		await physics_frame

func stage(hero, floor_at: Vector3, height: float) -> StaticBody3D:
	solid(floor_at - Vector3.UP*.4, Vector3(17,.8,17))
	var ledge := solid(floor_at + Vector3.UP*(height-.25), Vector3(3,.5,3))
	hero.revive(floor_at + Vector3.UP*(height+.20))
	hero.forced = {"move":Vector3.ZERO}
	await frames(24)
	if not require(hero.is_on_floor(), "Missing takeoff ledge"):
		return null
	return ledge

func run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget = true
	root.add_child(game)
	current_scene = game
	while game.pause == null or not game.is_processing():
		await process_frame
	game.start(0,0)
	var p1 = game.player(1).pet
	var p2 = game.join(2,101).pet
	p1.respawned.connect(func(): observed[0] += 1)
	p2.respawned.connect(func(): observed[1] += 1)
	p2.event.connect(func(kind): 
		if kind == "fall" and not p2.is_on_floor():
			saw_flail = true
	)
	var ledge := await stage(p1,BASE,20.0)
	if not ledge:
		return
	ledge.queue_free()
	for i in 400:      # (a hard landing takes its time over being flat)
		await physics_frame
		if observed[0]:
			break
	var checkpoint: Vector3 = root.get_node("Game").checkpoint
	if not require(observed == [1,0] and p1.global_position.distance_to(checkpoint) < 4.0,
			"Open 20m drop should return only seat 1 to the checkpoint: %s %s" % [str(observed),p1.global_position]):
		return

	var short_at := BASE + Vector3.RIGHT*25.0
	ledge = await stage(p1,short_at,8.0)
	if not ledge:
		return
	ledge.queue_free()
	await frames(230)
	if not require(observed == [1,0] and p1.global_position.distance_to(short_at) < 5.0,
			"Short open landing should survive: %s %s" % [str(observed),p1.global_position]):
		return

	var shaft := BASE + Vector3.RIGHT*50.0
	ledge = await stage(p2,shaft,52.0)
	if not ledge:
		return
	ledge.queue_free()
	for i in 380:
		await physics_frame
		if observed[1]:
			break
	if not require(observed == [1,1] and saw_flail and p2.global_position.distance_to(checkpoint) < 4.0,
			"52m ragdoll fall should reset seat 2 only: %s flail=%s at=%s" % [str(observed),saw_flail,p2.global_position]):
		return

	var glide_land := BASE + Vector3.RIGHT*75.0
	ledge = await stage(p2,glide_land,20.0)
	if not ledge:
		return
	ledge.queue_free()
	for i in 100:
		await physics_frame
		if p2.global_position.y <= glide_land.y + 6.0:
			break
	p2.glide = .14
	p2.facing = Vector3.FORWARD
	await frames(220)
	if not require(observed == [1,1] and p2.global_position.distance_to(glide_land) < 6.0,
			"An active glide should break the unassisted descent: %s %s" % [str(observed),p2.global_position]):
		return

	var ride_land := BASE + Vector3.RIGHT*100.0
	ledge = await stage(p2,ride_land,20.0)
	if not ledge:
		return
	p2.set_meta("passing",true)
	p2.frozen = true
	ledge.queue_free()
	await frames(3)
	p2.global_position = ride_land + Vector3.UP*.4
	await frames(4)
	p2.frozen = false
	p2.remove_meta("passing")
	await frames(90)
	if not require(observed == [1,1] and p2.global_position.distance_to(ride_land) < 3.0,
			"A scripted mine transfer should clear the old fall distance"):
		return
	print("LONG FALL PASS: 20m open drop, 8m survive, 52m ragdoll drop, split seat isolation, glide and scripted transport")
	game.queue_free()
	await process_frame
	quit()
