extends SceneTree
## The mountains: from the plaza looking up the valley, and from the lookout.
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.start(false)
	main.hud.visible = false
	var shots = [[Vector3(0, 0.5, 8), 0.0, -0.05, "m1_up_the_valley"], [Vector3(0, 0.5, 56), PI, -0.02, "m2_lookout"], [Vector3(0, 8.9, -60), 0.0, 0.05, "m3_shelf"]]
	for sh in shots:
		main.stiffles.global_position = sh[0]
		main.players[0].cam.yaw = sh[1]; main.players[0].cam.pitch = sh[2]
		for i in 120:
			await physics_frame
		await process_frame
		root.get_texture().get_image().save_png("shots/%s.png" % sh[3])
	print("shots done")
	quit()
