extends SceneTree
## Use real collision and movement from the existing south drill stop.
## Isolate this leg from combat, the wagon and random civilian errands.

func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	seed(49)
	var game = load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget = true
	root.add_child(game)
	current_scene = game
	while not game.is_processing():
		await process_frame
	game.start(1)
	for i in 8: await physics_frame
	var boss = game.folk.by_name["Cheeks"]
	var squad: Array = game.folk.all.filter(func(n): return n.role=="chick")
	boss.routine_i = 2
	boss.extra.clear()
	boss.velocity = Vector3.ZERO
	boss.position = boss.routine[1][0] + Vector3.UP*.12
	boss.victim = null
	paused = true
	PhysicsServer3D.set_active(true)
	boss.process_mode = Node.PROCESS_MODE_ALWAYS
	for c in squad:
		c.position = boss.position + Vector3(cos(c.extra.slot),0,sin(c.extra.slot))*.95
		c.velocity = Vector3.ZERO
		c.process_mode = Node.PROCESS_MODE_ALWAYS
	var previous := 1
	var assembled := 0
	var returned := 0
	var ok := squad.size()==10
	for i in 10500:
		await physics_frame
		if not boss.extra.get("at_stop",false):
			continue
		if boss.routine_i in [5,11] and i%12 == 0:
			var near := 0
			for c in squad:
				if c.global_position.distance_to(boss.global_position)<3.0:
					near += 1
			if boss.routine_i == 5:
				assembled = maxi(assembled,near)
			else:
				returned = maxi(returned,near)
		if boss.routine_i != previous:
			var distance: float = boss.global_position.distance_to(boss.routine[boss.routine_i][0])
			print("Drill stop ",boss.routine_i," distance ",distance)
			ok = ok and boss.routine_i == previous+1 and distance < 1.05
			previous = boss.routine_i
		if previous == 11 and returned == 10:
			break
	paused = false
	for i in 45: await physics_frame
	print("Drill followers ",assembled,"/10 assembled, ",returned,"/10 returned")
	game.queue_free()
	await process_frame
	if not ok or previous != 11 or assembled != 10 or returned != 10:
		push_error("Incomplete drill detour or squad")
		quit(1)
		return
	print("CHICK DRILL PASS")
	quit()
