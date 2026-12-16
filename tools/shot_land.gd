extends SceneTree
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.start(false)
	main.hud.visible = false
	main.level.town_ext.sky.next_straggle = INF
	var shots = [[Vector3(0, 0.5, 2), PI * 0.5, 0.25, "w1_plaza_east"], [Vector3(0, 0.5, 30), -PI * 0.5, 0.2, "w2_street_west"],
		[Vector3(25, 3.5, 5), PI * 0.5, 0.35, "w3_hills_east"], [Vector3(0, 8.9, -60), 0.0, 0.25, "w4_shelf"],
		[Vector3(0, 0.5, 56), PI, 0.05, "w5_valley"], [Vector3(0, 13.5, -175), 0.0, 0.2, "w6_summit"]]
	for sh in shots:
		main.stiffles.global_position = sh[0]
		main.players[0].cam.yaw = sh[1]; main.players[0].cam.pitch = sh[2]
		for i in 90: await physics_frame
		await process_frame
		root.get_texture().get_image().save_png("shots/%s.png" % sh[3])
	print("shots done")
	quit()
