extends SceneTree
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.start(false)
	main.hud.visible = false
	main.level.town_ext.sky.next_straggle = INF
	var t = main.level.terrain
	main.stiffles.global_position = Vector3(16.0, t.ground_y(16.0, 28.0) + 0.6, 28.0)
	main.players[0].cam.yaw = -PI * 0.5 + 0.3; main.players[0].cam.pitch = 0.3
	for i in 60: await physics_frame
	await process_frame
	root.get_texture().get_image().save_png("shots/p1_patch.png")
	print("shots done")
	quit()
