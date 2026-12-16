extends SceneTree
## The look of the place (against the poster): up the street to the mountains, the plaza, the cliff.
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.start(false)
	main.hud.visible = false
	main.narrator.queue.clear()
	main.narrator.bar.visible = false
	main.level.town_ext.sky.next_straggle = INF
	var cam = main.players[0].cam
	cam.set_view(1)
	var lv = main.level
	var views := [[Vector3(0, 0.6, 44), 0.0, -0.02, "v1_street"], [Vector3(3, 0.6, 10), -0.3, 0.05, "v2_plaza"],
		[Vector3(-6, lv.TERRACE_TOP + 0.6, lv.CLIFF_Z + 8.0), 0.3, 0.2, "v3_cliff"]]
	for v in views:
		main.stiffles.global_position = v[0]
		main.stiffles.velocity = Vector3.ZERO
		cam.yaw = v[1]; cam.pitch = v[2]
		cam.snap()
		for i in 15: await physics_frame
		main.narrator.bar.visible = false
		await process_frame
		root.get_texture().get_image().save_png("shots/%s.png" % v[3])
	print("shots done")
	quit()
