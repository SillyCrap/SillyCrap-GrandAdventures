extends SceneTree
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.start(false)
	main.hud.visible = false
	main.level.town_ext.sky.next_straggle = INF
	var shots = [[Vector3(0, 0.5, 56), PI, 0.25, "k1_clouds_valley", "snow"]]
	for sh in shots:
		if main.weather.kind != sh[4]:
			main.weather.set_kind(sh[4])
		main.stiffles.global_position = sh[0]
		main.players[0].cam.yaw = sh[1]; main.players[0].cam.pitch = sh[2]
		for i in (60 * 25 if sh[4] == "clear" else 90): await physics_frame
		await process_frame
		root.get_texture().get_image().save_png("shots/%s.png" % sh[3])
	print("shots done")
	quit()
