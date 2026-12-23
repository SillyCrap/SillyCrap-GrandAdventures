extends SceneTree
## Focused timer regression: run both complete 120-second visits at 60 Hz,
## independent of the authored checkpoint jump approach in bubble_world_qa.gd.
var failed := 0
func _initialize() -> void:
	call_deferred("_run")
func check(ok: bool, label: String) -> void:
	if ok: print("PASS ",label)
	else: failed += 1; push_error("FAIL " + label)
func quiet(n: Node) -> void:
	n.set_process(false)
	n.set_physics_process(false)
	for c in n.get_children(): quiet(c)
func _run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget = true
	root.add_child(game)
	current_scene = game
	while game.pause == null or not game.is_processing(): await process_frame
	game.start(1,0)
	await physics_frame
	var world = game.bubble_world
	var first = game.player(1)
	var second = game.player(2)
	var a = first.pet
	var b = second.pet
	quiet(game)
	var a_origin: Vector3 = a.global_position
	var b_origin: Vector3 = b.global_position
	var a_facing: Vector3 = a.facing
	var b_facing: Vector3 = b.facing
	var checkpoint1: Vector3 = root.get_node("Game").checkpoint_for(1)
	var checkpoint2: Vector3 = root.get_node("Game").checkpoint_for(2)
	check(world.DURATION == 120.0, "exact 120-second duration")
	world.enter(first)
	var s: Dictionary = world.visits[a]
	check(s.remaining == 120.0 and s.timer.text.contains("2:00") and s.timer.text.contains("Jump to dash"), "fresh two-minute clock/tutorial")
	var input := {"move":Vector3.ZERO,"jump":false,"action":false}
	for tick in range(180): world.fly(a,input,1.0/60.0)
	check(absf(s.remaining-117.0)<0.001, "P1 counts down independently")
	world.enter(second)
	var t: Dictionary = world.visits[b]
	check(t.remaining == 120.0 and t.timer.text.contains("2:00") and t.timer.get_parent()==second.view and s.timer.get_parent()==first.view,"P2 has own two-minute clock")
	for tick in range(180,7199):
		world.fly(a,input,1.0/60.0)
		world.fly(b,input,1.0/60.0)
		if tick == 420:
			check(not s.timer.text.contains("Jump to dash") and s.timer.text.contains("pops"),"tutorial ends after opening six seconds")
		if tick % 500 == 0: await process_frame
	check(world.visits.has(a) and world.visits.has(b),"P1 stays until final frame")
	world.fly(a,input,1.0/60.0)
	world.fly(b,input,1.0/60.0)
	check(not world.visits.has(a) and world.visits.has(b), "P1 returns precisely at 120 seconds while P2 stays")
	check(a.global_position.distance_to(a_origin)<0.01 and a.facing.is_equal_approx(a_facing), "P1 exact safe position and facing")
	check(absf(t.remaining-3.0)<0.001, "P2 retains its remaining three seconds")
	for tick in range(179): world.fly(b,input,1.0/60.0)
	check(world.visits.has(b), "P2 not released early")
	world.fly(b,input,1.0/60.0)
	check(not world.visits.has(b) and world.visits.is_empty() and world.garden==null,"P2 returns at its own 120 seconds; garden released")
	check(b.global_position.distance_to(b_origin)<0.01 and b.facing.is_equal_approx(b_facing), "P2 exact safe position and facing")
	check(root.get_node("Game").checkpoint_for(1).is_equal_approx(checkpoint1) and root.get_node("Game").checkpoint_for(2).is_equal_approx(checkpoint2),"neither visit changed checkpoint saves")
	print("BUBBLE DURATION ",failed," failures")
	quit(0 if failed==0 else 1)
