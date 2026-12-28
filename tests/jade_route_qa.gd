extends SceneTree
## A split party walks through the Exchange to the Ash Adit arch. Both
## viewport prompts and clipping ranges must follow their own character.
## godot --headless --fixed-fps 60 --script tests/jade_route_qa.gd
var main
var failed := false


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _run() -> void:
	seed(49)
	main = load("res://scenes/main.tscn").instantiate()
	main.force_mobile_budget = true
	root.add_child(main)
	await process_frame
	main.start(true)
	await _frames(30)
	var mine = main.level.mine
	var hub = mine.line_hub
	var path: Array[Vector3] = []
	# Walk the actual signed route around the unchanged solid checkpoint
	# kettle, rather than forcing the hero through the old bowl centerline.
	path.assign(load("res://scripts/jade_route.gd").EXCHANGE_WALK)
	for route in [hub.routes[2],hub.ash.track]:
		for i in range(0,route.size(),4):
			if route[i].z > hub.ash.exit.z+3.7:
				path.append(route[i]+Vector3.LEFT*1.88)
	path.append(hub.ash.exit+Vector3.BACK*1.8)
	path.append(hub.ash.exit)
	_check(hub.has_node("LineThreeGantry") and hub.has_node("GloomExit"),"Missing Line 3 or exit arch")
	for pl in main.players:
		var other = main.players[1 if pl.slot == 1 else 0]
		var far_before: float = pl.cam.cam.far
		var pet = pl.pet
		pet.global_position = mine.entry+Vector3.UP*0.14
		pet.velocity = Vector3.ZERO
		pet.facing = Vector3.FORWARD
		pl.cam.snap()
		await _frames(32)
		_check(pl.route_hint.visible and "Line 3" in pl.route_hint.text,"Missing entry directions")
		_check(not other.route_hint.visible and other.cam.cam.far == far_before,"Surface player affected")
		_check(pl.cam.cam.far <= 140.0,"Surface still in the underground view")
		var saw_exit := false
		var saw_cart := false
		var missed := false
		for destination in path:
			for step in 520:
				if pet.has_meta("passing"):
					_check(false,"Unwanted transfer in Ash Adit")
					break
				saw_exit = saw_exit or "gold arch" in pl.route_hint.text
				if not saw_cart and ("Jump into" in pl.route_hint.text or "call the cart" in pl.route_hint.text):
					saw_cart = true
					print(pet.char_name," saw ",pl.route_hint.text)
				var delta: Vector3 = (destination-pet.global_position).slide(Vector3.UP)
				if delta.length() < 0.48:
					break
				pet.forced = {"move": delta.normalized()}
				await physics_frame
				if step == 519:
					_check(false,"%s stalled at %s heading to %s" % [pet.char_name,pet.global_position,destination])
					missed = true
			if missed or pet.has_meta("passing"):
				break
		if not pet.has_meta("passing"):
			pet.forced = {}
		await _frames(60)
		_check(saw_exit and saw_cart,"Missed boarding or exit directions for " + pet.char_name)
		_check(pet.global_position.distance_to(hub.ash.exit)<1.2,"Did not reach Ash Adit arch")
		_check(hub.shuttles[2]._path[-1].distance_to(main.level.gloom.arrive)<10.,"Gloom track stops short")
		# Full rides are in jade_express_qa. Also check that leaving the
		# underground region restores just this player's far plane.
		pet.global_position = main.level.gloom.arrive+Vector3.UP*.2
		await _frames(32)
		_check(not pl.route_hint.visible and pl.cam.cam.far == far_before,"View failed to reset on exit")
		print("Jade route ",pet.char_name," ended at ",pet.global_position)
	print("JADE ROUTE ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
