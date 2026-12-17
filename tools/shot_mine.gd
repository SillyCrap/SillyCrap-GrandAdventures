extends SceneTree
## The jadeite mine, Mount Gloom, and Stiffles' secret shrine.
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.start(false)
	main.hud.visible = false
	var lv = main.level
	var cam = main.players[0].cam
	cam.set_view(4)
	var M = load("res://scripts/jade_mine.gd")
	var ch: Vector3 = M.INSIDE + Vector3(0, 0, -M.SHAFT - M.HALL)
	var g = lv.gloom
	var gs = lv.goat_shrine
	var views := [[M.MOUTH + Vector3(9, 0, 4), M.MOUTH, 0.0, "mine1_mouth"],
		[M.INSIDE + Vector3(0, 0, -6), M.INSIDE + Vector3(0, 0, -30), 0.0, "mine2_shaft"],
		[ch + Vector3(4, 0, 17), ch + Vector3(-3, 0, -6), 0.15, "mine3_chamber"],
		[g.arrive + g.facing * 2.0, g.c + g.facing * 4.0, 0.05, "gloom1"],
		[g.c + g.facing * 8.0, g.c - g.facing * 12.0, 0.12, "gloom2_eye"],
		[gs.statue.position + Vector3(1.0, 0, 5.0), gs.statue.position, -0.05, "shrine1"]]
	for vw in views:
		var at: Vector3 = vw[0]
		if at.y > -100.0:
			at.y = (lv.high.ground_y(at.x, at.z) if at.z < -238.0 else lv.terrain.ground_y(at.x, at.z)) + 0.8
		else:
			at.y += 0.8
		main.stiffles.global_position = at
		main.stiffles.velocity = Vector3.ZERO
		var d: Vector3 = vw[1] - vw[0]
		cam.yaw = atan2(-d.x, -d.z); cam.pitch = vw[2]
		cam.snap()
		for i in 4: await physics_frame
		await process_frame
		root.get_texture().get_image().save_png("/tmp/claude-0/s/995527284341/scratchpad/%s.png" % vw[3])
		print("shot ", vw[3])
	quit()
