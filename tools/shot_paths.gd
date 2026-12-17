extends SceneTree
## The worn paths: down the pass, up the high trail, and the fingerpost on the plaza.
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.start(false)
	main.hud.visible = false
	var cam = main.players[0].cam
	cam.set_view(4)
	var views := [[Vector3(-36, 0, -4), Vector3(-66, 0, -30), -0.3, "path1_pass"], [Vector3(14, 0, -232), Vector3(70, 0, -262), -0.3, "path2_high"],
		[Vector3(-4, 0, 15), Vector3(-6, 0, 9), -0.1, "path3_sign"]]
	for vw in views:
		var at: Vector3 = vw[0]
		at.y = main.level.terrain.ground_y(at.x, at.z) + 0.8 if at.z > -238 else main.level.high.ground_y(at.x, at.z) + 0.8
		main.stiffles.global_position = at
		main.stiffles.velocity = Vector3.ZERO
		var d: Vector3 = vw[1] - vw[0]
		cam.yaw = atan2(-d.x, -d.z); cam.pitch = vw[2]
		cam.snap()
		for i in 12: await physics_frame
		await process_frame
		root.get_texture().get_image().save_png("/tmp/claude-0/s/995527284341/scratchpad/%s.png" % vw[3])
		print("shot ", vw[3])
	quit()
