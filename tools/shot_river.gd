extends SceneTree
## The river: from the town's east side, across the bridge, and down to the falls.
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.start(false)
	main.hud.visible = false
	main.level.town_ext.sky.next_straggle = INF
	var t = main.level.terrain
	for b in main.level.river.bridges: print("BR ", b.global_position, " ", b.global_rotation.y)
	var cam = main.players[0].cam
	cam.set_view(2)
	var views := [[Vector2(22, 26), Vector2(36, 32), "r1_river"], [Vector2(26, 23), Vector2(34.7, 26.6), "r2_bridge"], [Vector2(18, 64), Vector2(10, 88), "r3_falls"]]
	for v in views:
		var p: Vector2 = v[0]; var look: Vector2 = v[1]
		main.stiffles.global_position = Vector3(p.x, t.ground_y(p.x, p.y) + 0.8, p.y)
		main.stiffles.velocity = Vector3.ZERO
		var d := look - p
		cam.yaw = atan2(-d.x, -d.y); cam.pitch = -0.25
		cam.snap()
		for i in 15: await physics_frame
		await process_frame
		root.get_texture().get_image().save_png("shots/%s.png" % v[2])
	print("bridges ", main.level.river.bridges.size())
	print("shots done")
	quit()
