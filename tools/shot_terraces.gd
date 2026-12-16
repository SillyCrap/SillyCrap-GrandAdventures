extends SceneTree
## The terraced hillside across the river: from the town side, and from the first tier.
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.start(false)
	main.hud.visible = false
	main.level.town_ext.sky.next_straggle = INF
	var t = main.level.terrain
	var cam = main.players[0].cam
	cam.set_view(3)
	var views := [[Vector3(30, 0, 33), Vector3(60, 10, 33), "t1_hill"], [Vector3(45, 3.6, 36), Vector3(70, 14, 30), "t2_tiers"], [Vector3(58, 10.6, 30), Vector3(76, 17, 33), "t3_top"]]
	for v in views:
		var p: Vector3 = v[0]
		if p.y == 0:
			p.y = t.ground_y(p.x, p.z) + 0.8
		main.stiffles.global_position = p
		main.stiffles.velocity = Vector3.ZERO
		var d: Vector3 = v[1] - p
		cam.yaw = atan2(-d.x, -d.z); cam.pitch = -0.2
		cam.snap()
		main.weather.sunny = main.weather.sunniness(p)                 # (no waiting for it to clear)
		main.weather.apply(1.0)
		for i in 15: await physics_frame
		await process_frame
		root.get_texture().get_image().save_png("shots/%s.png" % v[2])
	print("falls ", main.level.terraces.falls.size(), " stiffles y ", main.stiffles.global_position.y)
	print("shots done")
	quit()
