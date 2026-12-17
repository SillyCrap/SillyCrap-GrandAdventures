extends SceneTree
## Lantern Pass and Frostbite Monastery.
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.start(false)
	main.hud.visible = false
	var cam = main.players[0].cam
	cam.set_view(4)
	var HM = load("res://scripts/high_mountain.gd")
	var lp: Array = HM.PADS["lantern_pass"]; var mo: Array = HM.PADS["monastery"]
	var views := [[Vector3(lp[0] + 18, 0, lp[1] + 14), Vector3(lp[0], 0, lp[1]), -0.08, "town1_lantern_pass"],
		[Vector3(lp[0] - 6, 0, lp[1] - 4), Vector3(lp[0] + 10, 0, lp[1] - 10), 0.05, "town2_lanterns_up"],
		[Vector3(mo[0] + 14, 0, mo[1] + 12), Vector3(mo[0], 0, mo[1]), -0.12, "town3_monastery"]]
	for vw in views:
		var at: Vector3 = vw[0]
		at.y = main.level.high.ground_y(at.x, at.z) + 0.8
		main.stiffles.global_position = at
		main.stiffles.velocity = Vector3.ZERO
		var d: Vector3 = vw[1] - vw[0]
		cam.yaw = atan2(-d.x, -d.z); cam.pitch = vw[2]
		cam.snap()
		for i in 4: await physics_frame
		await process_frame
		root.get_texture().get_image().save_png("/tmp/claude-0/s/995527284341/scratchpad/%s.png" % vw[3])
		print("shot ", vw[3])
	quit()
