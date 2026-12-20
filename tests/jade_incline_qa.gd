extends SceneTree
## XDG_DATA_HOME=<test-temp> godot --headless --fixed-fps 60 --script tests/jade_incline_qa.gd
func _initialize() -> void: run.call_deferred()

func require(ok: bool, error: String) -> bool:
	if not ok:
		push_error(error)
		quit(1)
	return ok

func frames(n: int) -> void:
	for _i in n:
		await physics_frame

func walk(pet, goal: Vector3) -> bool:
	for _i in 330:
		if pet.has_meta("jade_incline_ride"):
			return true
		var d: Vector3 = (goal-pet.global_position).slide(Vector3.UP)
		pet.forced = {"move":d.normalized()*.62}
		await physics_frame
	print("TRIGGER MISSED position ",pet.global_position," goal ",goal)
	return false

func run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget = true
	root.add_child(game)
	current_scene = game
	while game.pause == null or not game.is_processing():
		await process_frame
	game.start(0,0)
	var seat = game.player(1)
	var other = game.join(2,101)
	var mine = game.level.mine
	var pet = seat.pet
	other.pet.forced = {"move":Vector3.ZERO}
	other.pet.global_position = mine.entry + Vector3(0,.21,-7.5)
	other.pet.velocity = Vector3.ZERO
	other.pet.frozen = true
	await frames(8)
	var parked: Vector3 = other.pet.global_position
	var original_layer: int = pet.collision_layer
	var original_mask: int = pet.collision_mask
	pet.global_position = mine.mouth_end + Vector3(6.0,.25,0)
	pet.velocity = Vector3.ZERO
	pet.forced = {"move":Vector3.ZERO}
	await frames(8)
	for index in 2:
		var portal: Vector3 = mine.mouth_area.global_position if index == 0 else mine.exit_area.global_position
		if not require(await walk(pet,portal), "Live station not triggered"):
			return
		var last: Vector3 = pet.global_position
		var far: Vector3 = pet.get_meta("jade_incline_ride").to
		var traveled := 0.0
		var count := 0
		var last_dist := last.distance_to(far)
		while pet.has_meta("jade_incline_ride") and count < 900:
			var dt: float = ((pet.global_position as Vector3)-last).length()
			var remain: float = (pet.global_position as Vector3).distance_to(far)
			if not require(dt <= 2.3 and remain <= last_dist+.02, "Incline snapped or moved backwards: " + str(dt)):
				return
			traveled += dt
			last_dist = remain
			last = pet.global_position
			count += 1
			if count > 2:
				if not require(seat.vp.get_camera_3d().name == "JadeInclinePassengerView" and other.vp.get_camera_3d() == other.cam.cam, "Passenger camera affected another player's viewport"):
					return
			await physics_frame
		await frames(8)
		if not require(count > 500 and count < 900 and traveled > 800. and pet.global_position.distance_to(far) < .55, "Fewer than expected continuous travel samples or wrong terminal: %.1f / %d / %s" % [traveled,count,str(pet.global_position)]):
			return
		if not require(pet.collision_layer == original_layer and pet.collision_mask == original_mask and not pet.frozen and seat.vp.get_camera_3d() == seat.cam.cam, "Rider controls/camera/collisions did not restore"):
			return
		if not require(other.pet.global_position.distance_to(parked) < .25 and not other.pet.has_meta("jade_incline_ride"),"Other player moved or boarded without approaching the station"):
			return
		print("JADE INCLINE VERIFIED: ", "in" if index == 0 else "out", " ", traveled," m, ",count," continuous samples; P2 unaffected; controls/collisions restored")
	quit()
