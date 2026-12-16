extends SceneTree
## Jade Valley: down the pass, the city, the forest path, and inside the bee cave.
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.start(false)
	main.hud.visible = false
	main.level.town_ext.sky.next_straggle = INF
	var v = main.level.valley
	var cam = main.players[0].cam
	cam.set_view(3)
	var views := [[Vector3(-26, 0.0, -5), Vector3(-60, -12, -22), "j1_pass"], [Vector3(-108, -15.4, -64), Vector3(-130, -12, -64), "j2_city"],
		[Vector3(-119, -15.4, -95), Vector3(-120, -12, -134), "j3_forest"], [v.cave_entry + Vector3(0, 0.6, 0), v.nest, "j4_cave"]]
	for vw in views:
		var at: Vector3 = vw[0]
		if at.y > -100.0:
			at.y = main.level.terrain.ground_y(at.x, at.z) + 0.8
		main.stiffles.global_position = at
		main.stiffles.velocity = Vector3.ZERO
		var d: Vector3 = vw[1] - vw[0]
		cam.yaw = atan2(-d.x, -d.z); cam.pitch = -0.1
		cam.snap()
		for i in 15: await physics_frame
		await process_frame
		root.get_texture().get_image().save_png("shots/%s.png" % vw[2])
	print("qb at ", main.folk.by_name["Queen Bee"].global_position, " nest ", v.nest)
	print("shots done")
	quit()
