extends SceneTree
## godot --headless --fixed-fps 60 --script tests/gloom_eye_mine_door_qa.gd
## Check the ordinary Jadeite Mine portal, not Golden Honey Chasm's second gate.
func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> bool:
	if not ok:
		push_error(message)
		quit(1)
	return ok

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func walk(pet, dest: Vector3, portal: bool) -> bool:
	for i in 360:
		if pet.has_meta("passing"):
			return portal
		var delta: Vector3 = (dest-pet.global_position).slide(Vector3.UP)
		if delta.length() < .28 and not portal:
			pet.forced = {"move":Vector3.ZERO}
			return true
		pet.forced = {"move":delta.normalized()*.78}
		await physics_frame
	pet.forced = {"move":Vector3.ZERO}
	print("GLOOM WALK STALLED ",pet.char_name," at ",pet.global_position," destination ",dest)
	for i in pet.get_slide_collision_count():
		print("  contact ",pet.get_slide_collision(i).get_collider())
	return false

func run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget = true
	root.add_child(game)
	current_scene = game
	while game.pause == null or not game.is_processing():
		await process_frame
	game.start(0,0)
	var seats := [game.player(1),game.join(2,101)]
	var gloom = game.level.gloom
	var mine = game.level.mine
	var forward: Vector3 = gloom.facing
	var side := forward.cross(Vector3.UP)
	var mouth: Vector3 = gloom.tunnel_end + forward*10.4
	await frames(3)
	var space := root.get_world_3d().direct_space_state
	for x: float in [-1.65,-1.0,0.0,1.0,1.65]:
		var at := mouth + side*x + Vector3.UP*1.08
		var ray := PhysicsRayQueryParameters3D.create(at+forward*2.6,at-forward*4.2,1)
		var obstruction := space.intersect_ray(ray)
		if not check(obstruction.is_empty(), "Eye-side mine lane %.2f blocked by %s" % [x, str(obstruction.get("collider"))]):
			return
	if OS.get_environment("GLOOM_PROBE_ONLY") == "1":
		print("GLOOM EYE MINE PROBE PASS")
		quit()
		return
	for i in 2:
		var pet = seats[i].pet
		var lateral := side*(-1.0 if i==0 else 1.0)
		var yard := mouth + forward*2.15 + lateral
		pet.global_position = yard + Vector3.UP*.17
		pet.velocity = Vector3.ZERO
		pet.forced = {"move":Vector3.ZERO}
		await frames(10)
		var gate: Vector3 = gloom.mine_area.global_position - forward*.45 + lateral
		if not await walk(pet,gate,true):
			check(false,"Could not walk in from the Eye: "+pet.char_name)
			return
		await frames(58)
		if not check(pet.global_position.distance_to(mine.far_inside)<4.5,"Eye-side gate did not land in the mine"):
			return
		if not await walk(pet,mine.far_area.global_position,true):
			check(false,"Could not take the mine exit back toward Gloom")
			return
		await frames(58)
		if not check(pet.global_position.distance_to(gloom.arrive) < 5.0,"Mine exit did not return to Mount Gloom"):
			return
		var lane: Vector3 = gloom.arrive + forward*2.2 + lateral
		if not await walk(pet,lane,false) or not await walk(pet,yard,false):
			check(false,"Could not walk through the mouth to the Eye: "+pet.char_name)
			return
		print("GLOOM DOOR ROUND TRIP ",pet.char_name)
	print("GLOOM EYE MINE DOOR PASS: five clear lane rays and both heroes used the ordinary gate both ways")
	game.queue_free()
	await process_frame
	quit()
