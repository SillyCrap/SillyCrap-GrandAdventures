extends SceneTree
## A tour of the kit-pack dressing: the street, the terraces, Cloud Dock, the camp, Jade Valley, the summit, the cave.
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
	var c: Vector3 = main.level.valley.CAVE
	var b: Vector3 = main.folk.by_name["The Bear"].home
	var views := [[Vector3(0, 0.8, 22), Vector3(0, 1, 45), "d1_street"], [Vector3(44, 3.8, 24), Vector3(60, 8, 36), "d2_terraces"],
		[Vector3(55, 33, -49.5), Vector3(55, 33, -64), "d3_dock"], [Vector3(-40, -3.0, -6), Vector3(-44, -4.6, -13.5), "d4_camp"],
		[Vector3(-120, -15, -45), Vector3(-120, -15, -75), "d5_valley"], [b + Vector3(0, 0.8, 13), b, "d6_summit"],
		[c + Vector3(0, 1, 26), c + Vector3(0, 6, 0), "d7_cave"]]
	for v in views:
		main.stiffles.global_position = v[0]
		main.stiffles.velocity = Vector3.ZERO
		var d: Vector3 = v[1] - v[0]
		cam.yaw = atan2(-d.x, -d.z); cam.pitch = -0.12
		cam.snap()
		for i in 12: await physics_frame
		main.stiffles.global_position = v[0]
		await process_frame
		root.get_texture().get_image().save_png("shots/%s.png" % v[2])
	quit()
