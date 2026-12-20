extends SceneTree
## godot --headless --fixed-fps 60 --script tests/local_narration_qa.gd

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, reason: String) -> bool:
	if not ok:
		push_error(reason)
		quit(1)
	return ok

func run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget = true
	root.add_child(game)
	current_scene = game
	while game.pause == null or not game.is_processing():
		await process_frame
	game.start(0,0)
	var p1 = game.player(1)
	var p2 = game.join(2,101)
	var p3 = game.join(3,102)
	p1.pet.global_position = Vector3(0,.5,4)
	p2.pet.global_position = Vector3(-177,-31,-112)
	p3.pet.global_position = Vector3(200,150,-850)
	var n = game.narrator
	n.queue.clear()
	if not check(n.beat("honey_bog",p2.pet) and n.beat("gloom",p3.pet), "Could not route separate location beats"):
		return
	if not check(n.queue.is_empty() and not n.local_panels.has(1), "Location beat leaked to root or P1"):
		return
	var bog: Dictionary = n.local_panels[2]
	var gloom: Dictionary = n.local_panels[3]
	if not check(bog.panel.get_parent() == p2.view and "honey bog" in bog.label.text.to_lower()
			and gloom.panel.get_parent() == p3.view and "mount gloom" in gloom.label.text.to_lower(),
			"Local subtitle did not stay with the seat at that location"):
		return
	if not check(n.beat("map1",p2.pet) and n.queue.size() == 1, "Party-wide story beat was incorrectly localized"):
		return
	if not check(not n.beat("fall",p2.pet), "A related quip can spam an active local caption"):
		return
	game.open_menu(2)
	n._tick_seat_panels()
	if not check(not bog.panel.visible and gloom.panel.visible, "Pause affected another seat's narration"):
		return
	print("LOCAL NARRATION PASS: P2 Bog and P3 Mount Gloom stay on their views; P1 gets neither; party story still queues")
	game.queue_free()
	await process_frame
	quit()
