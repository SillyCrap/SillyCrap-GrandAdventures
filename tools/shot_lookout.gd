extends SceneTree
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.start(false)
	main.stiffles.global_position = Vector3(0, 0.5, 56)
	main.stiffles.facing = Vector3(0, 0, 1)
	main.players[0].cam.yaw = PI
	main.players[0].cam.pitch = -0.05
	for i in 150:
		await physics_frame
	main.hud.visible = false
	await process_frame
	root.get_texture().get_image().save_png("shots/st2_lookout.png")
	print("shot")
	quit()
