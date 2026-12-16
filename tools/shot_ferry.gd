extends SceneTree
## The dolphin ferry: waiting off the cargo dock (from the side, and from the deck), then in the air.
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.start(false)
	main.hud.visible = false
	main.level.town_ext.sky.next_straggle = INF
	var f = main.level.ridge.ferry
	var cam = main.players[0].cam
	cam.set_view(3)
	var views := [[f.lands[0] + Vector3(-2, 0.6, 9), f.stops[0], "f1_ferry"], [f.lands[0] + Vector3(-1, 0.6, 0), f.stops[0], "f0_board"]]
	for v in views:
		main.stiffles.global_position = v[0]
		var d: Vector3 = v[1] - v[0]
		cam.yaw = atan2(-d.x, -d.z); cam.pitch = -0.2
		cam.snap()
		for i in 12: await physics_frame
		await process_frame
		root.get_texture().get_image().save_png("shots/%s.png" % v[2])
	main.stiffles.global_position = f.stops[0] + Vector3(0, 0.6, 0)
	for i in 300:
		await physics_frame
		if f.flying > 0.35:
			break
	await process_frame
	root.get_texture().get_image().save_png("shots/f2_flight.png")
	print("shots done")
	quit()
