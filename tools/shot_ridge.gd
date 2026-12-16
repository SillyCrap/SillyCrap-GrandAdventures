extends SceneTree
## Up the ridge from Medusa's shrine, and Cloud Dock at the top.
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.start(false)
	main.hud.visible = false
	main.level.town_ext.sky.next_straggle = INF
	var cam = main.players[0].cam
	cam.set_view(3)
	var views := [[Vector3(54, 18.5, -16), Vector3(54, 30, -45), "c1_ridge"], [Vector3(52, 33, -50), Vector3(62, 33, -62), "c2_dock"], [Vector3(58, 33, -60), Vector3(47, 36, -66), "c3_tower"]]
	for v in views:
		main.stiffles.global_position = v[0]
		main.stiffles.velocity = Vector3.ZERO
		var d: Vector3 = v[1] - v[0]
		cam.yaw = atan2(-d.x, -d.z); cam.pitch = -0.2
		cam.snap()
		for i in 15: await physics_frame
		await process_frame
		root.get_texture().get_image().save_png("shots/%s.png" % v[2])
	print("stiffles y ", main.stiffles.global_position.y)
	print("shots done")
	quit()
