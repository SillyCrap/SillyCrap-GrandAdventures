extends SceneTree
## The Adventure camera (over the shoulder, 35 mm lens) against the old default, in town.
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.start(false)
	main.hud.visible = false
	main.level.town_ext.sky.next_straggle = INF
	var cam = main.players[0].cam
	for v in [[1, "cam_adventure"], [1, "cam_rush"]]:
		cam.set_view(v[0])
		main.stiffles.global_position = Vector3(0, 0.8, 30)
		cam.yaw = 0.0
		cam.snap()
		for i in 20:
			await physics_frame
			if v[1] == "cam_rush":
				main.stiffles.charging = 0.5
				cam._speed_feel(0.05, 8.0)
		await process_frame
		root.get_texture().get_image().save_png("shots/%s.png" % v[1])
	quit()
