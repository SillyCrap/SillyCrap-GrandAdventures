extends SceneTree
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.start(false)
	main.hud.visible = false
	var sky = main.level.town_ext.sky
	sky.next_straggle = INF
	main.stiffles.global_position = Vector3(3, 0.3, 36)
	main.players[0].cam.yaw = PI; main.players[0].cam.pitch = 0.1
	for i in 60: await physics_frame
	sky.straggle(Vector3(3, 2.5, 30))
	var shot := false
	for i in 60 * 30:
		await physics_frame
		if not sky.straggler.is_empty() and not shot and sky.straggler.node.global_position.distance_to(Vector3(3, 2.5, 30)) < 9.0:
			await process_frame
			root.get_texture().get_image().save_png("shots/s3_straggler.png"); shot = true
		if sky.straggles > 0:
			for j in 6: await process_frame
			root.get_texture().get_image().save_png("shots/s4_poof.png")
			break
	print("shots done ", shot)
	quit()
