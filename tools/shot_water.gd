extends SceneTree
## The water and the honey, from a free camera: a terrace waterfall's splash, the river's white water, a honey
## fall down the cave wall, honey dripping into the lake.
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.start(false)
	main.hud.visible = false
	main.level.town_ext.sky.next_straggle = INF
	var rig = main.players[0].cam
	rig.process_mode = Node.PROCESS_MODE_DISABLED
	var cam: Camera3D = rig if rig is Camera3D else rig.find_children("*", "Camera3D", true, false)[0]
	var c: Vector3 = main.level.valley.CAVE
	var fp: Vector3 = main.level.terraces.falls[0].global_position
	var sp = main.level.river.find_children("Splash", "", true, false)
	var rp: Vector3 = sp[0].global_position if not sp.is_empty() else Vector3(10, 0, 88)
	var a := TAU * 0.3 / 5.0
	var foot := c + Vector3(cos(a) * 26.6, 0, sin(a) * 26.6)
	print("FALLS ", main.level.terraces.falls.map(func(f): return f.global_position))
	fp = main.level.terraces.falls[1].global_position
	var views := [[fp + Vector3(-9, -1.0, 5), fp + Vector3(-2.4, -2.5, 0), "w1_fall"], [rp + Vector3(4, 9, -10), rp, "w2_river"],
		[c + Vector3(cos(a) * 16.0, 5, sin(a) * 16.0), foot + Vector3(0, 4, 0), "w3_honey"], [c + Vector3(9, 5, 9), c + Vector3(0, 1, 0), "w4_lake"], [c + Vector3(0, 6, 27), c + Vector3(0, 6, 0), "w5_cave"]]
	for v in views:
		main.stiffles.global_position = v[0] + Vector3(0, 30, 0)
		for i in 50:
			await physics_frame
			cam.global_position = v[0]
			cam.look_at(v[1])
		await process_frame
		root.get_texture().get_image().save_png("shots/%s.png" % v[2])
	quit()
