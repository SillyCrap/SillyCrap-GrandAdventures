extends SceneTree
## The honey bog, and Jade Valley from the pass.
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.start(false)
	main.hud.visible = false
	main.level.town_ext.sky.next_straggle = INF
	var cam = main.players[0].cam
	cam.set_view(4)
	var views := [[Vector3(-150, 0, -96), Vector3(-175, 0, -96), -0.32, "bog1"], [Vector3(-160, 0, -40), Vector3(-172, 0, -100), -0.25, "bog2"],
		[Vector3(-60, 0, -18), Vector3(-130, 0, -70), -0.22, "bog3_pass"]]
	for vw in views:
		var at: Vector3 = vw[0]
		at.y = main.level.terrain.ground_y(at.x, at.z) + 0.8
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
