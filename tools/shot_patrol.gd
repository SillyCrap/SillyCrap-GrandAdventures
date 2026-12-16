extends SceneTree
## The Honey Patrol: parked at the top of the street, then out on patrol.
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.start(false)
	main.hud.visible = false
	main.level.town_ext.sky.next_straggle = INF
	var cam = main.players[0].cam
	cam.set_view(2)
	var pt = main.folk.patrol
	print("WAGON ", pt.wagon.global_position, " YAK ", pt.yak.global_position)
	var views := [[Vector3(2.5, 0.8, 21), "p1_parked", false], [Vector3(3.5, 0.8, 34), "p2_patrol", true]]
	for v in views:
		if v[2]:
			pt.board(); pt.s = 22.0
		main.stiffles.global_position = v[0]
		main.stiffles.velocity = Vector3.ZERO
		for i in 90: await physics_frame
		print("YAK facing ", pt.yak.facing, " face ", pt.yak.extra.get("face"), " state ", pt.yak.state, " pos ", pt.yak.global_position, " pull ", pt.yak.extra.get("pull_to"), " wagon yaw ", pt.wagon.rotation.y, " cop ", pt.cop.global_position, " riding ", pt.cop.riding)
		var d: Vector3 = pt.wagon.global_position - main.stiffles.global_position
		cam.yaw = atan2(-d.x, -d.z); cam.pitch = -0.15
		cam.snap()
		for i in 5: await physics_frame
		await process_frame
		root.get_texture().get_image().save_png("shots/%s.png" % v[1])
	quit()
