extends SceneTree
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.start(false)
	main.hud.visible = false
	main.level.town_ext.sky.next_straggle = INF
	for i in 60 * 25: await physics_frame                       # let the town walk about and leave tracks
	var shots = [[Vector3(0, 0.5, 6), PI, 0.35, "n1_plaza"], [Vector3(0, 0.5, 26), PI, 0.3, "n2_street"], [Vector3(-6, 0.5, -4), 0.8, 0.45, "n3_plaza_down"]]
	for sh in shots:
		main.stiffles.global_position = sh[0]
		main.players[0].cam.yaw = sh[1]; main.players[0].cam.pitch = sh[2]
		for i in 60: await physics_frame
		await process_frame
		root.get_texture().get_image().save_png("shots/%s.png" % sh[3])
	print("shots done")
	quit()
