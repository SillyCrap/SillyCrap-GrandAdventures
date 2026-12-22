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
	game.menu_for(2).close()
	# he's one voice: both places get said aloud, one after the other, each with its words on its own player's view
	n.queue.clear()
	n.local_queue = n.local_queue.filter(func(e): return e.beat in ["honey_bog","gloom"])
	n.recorded = 0
	var heard: Array[String] = []
	for i in 60 * 40:
		await process_frame
		for b in ["honey_bog","gloom"]:
			if n.voiced.has(b) and not b in heard:
				heard.append(b)
				if not check(n.busy_until > n.clock and heard.size() == n.recorded, "Two lines at once, or one with no voice (%s)" % b):
					return
		if heard.size() == 2:
			break
	if not check(heard.size() == 2, "A place was never said aloud in split screen: %s" % [heard]):
		return
	# the next player to get there reads it, but he doesn't say it all again
	p1.pet.global_position = p2.pet.global_position
	if not check(n.beat("honey_bog",p1.pet), "The second player to arrive got no words"):
		return
	for i in 60 * 20:
		await process_frame
		if n.local_queue.is_empty() and n.clock > n.busy_until + 1.0:
			break
	if not check(n.voiced.honey_bog < n.clock - 1.0 and n.local_panels.has(1), "The second player to arrive got no words"):
		return
	print("LOCAL NARRATION PASS: P2 Bog and P3 Mount Gloom stay on their views; P1 gets neither; both are said aloud, one at a time; party story still queues")
	game.queue_free()
	await process_frame
	quit()
