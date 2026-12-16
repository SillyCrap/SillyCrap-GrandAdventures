extends SceneTree
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.start(false)
	main.hud.visible = false
	main.level.town_ext.sky.next_straggle = INF
	for i in 60 * 20: await physics_frame
	var shots = [[Vector3(0, 0.5, 15), PI, 0.15, "l1_gate"], [Vector3(0, 0.5, 30), PI, 0.18, "l2_street_shops"], [Vector3(-1, 0.5, 4), 0.9, 0.2, "l3_plaza_statue"]]
	for sh in shots:
		main.stiffles.global_position = sh[0]
		main.players[0].cam.yaw = sh[1]; main.players[0].cam.pitch = sh[2]
		for i in 60: await physics_frame
		await process_frame
		root.get_texture().get_image().save_png("shots/%s.png" % sh[3])
	print("shots done")
	quit()
