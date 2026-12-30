extends SceneTree
## Medusa's hollow, and the way in from the trail.
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.start(false)
	main.hud.visible = false
	var cam = main.players[0].cam
	cam.set_view(1)
	var c: Vector3 = load("res://scripts/medusa_hollow.gd").CENTER
	var views := [[c + Vector3(2.0, 0, 4.0), c + Vector3(-1, 0, 0), -0.1, "hollow1"], [Vector3(79.6, 27, -263), Vector3(73.4, 26.7, -272), -0.15, "hollow2_ledge"]]
	for vw in views:
		var at: Vector3 = vw[0]
		at.y = main.level.drawn_ground_y(at.x, at.z) + 0.8
		main.stiffles.global_position = at
		main.stiffles.velocity = Vector3.ZERO
		var d: Vector3 = vw[1] - vw[0]
		cam.yaw = atan2(-d.x, -d.z); cam.pitch = vw[2]
		cam.snap()
		for i in 12: await physics_frame
		await process_frame
		root.get_texture().get_image().save_png("/tmp/claude-0/s/995527284341/scratchpad/%s.png" % vw[3])
		print("shot ", vw[3])
	quit()
