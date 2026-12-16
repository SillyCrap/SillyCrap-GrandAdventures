extends SceneTree
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.start(false)
	main.hud.visible = false
	var w = root.get_node("/root/Wind")
	w.process_mode = Node.PROCESS_MODE_DISABLED
	w.gust = 1.0; w.current = Vector3(7, 0, 2)
	var shots = [[Vector3(0, 0.5, 56), PI, 0.14, "s1_sky"], [Vector3(0, 0.5, 30), PI * 0.5, 0.0, "s2_wind_lines"]]
	for sh in shots:
		main.stiffles.global_position = sh[0]
		main.players[0].cam.yaw = sh[1]; main.players[0].cam.pitch = sh[2]
		for i in 150:
			await physics_frame
		await process_frame
		root.get_texture().get_image().save_png("shots/%s.png" % sh[3])
	print("shots done")
	quit()
