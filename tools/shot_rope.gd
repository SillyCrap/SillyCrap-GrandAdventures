extends SceneTree
## The rope bridge over the gorge, from the farm terraces' pavilion to the way up to Cloud Dock, and from the side.
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.start(false)
	main.hud.visible = false
	main.level.town_ext.sky.next_straggle = INF
	var br = main.level.farm.made.Bridge
	var cam = main.players[0].cam
	cam.set_view(2)
	var views := [[br.point(0.12) + Vector3(0, 0.6, 0), br.b, -0.15, "b1_rope"], [br.point(0.55) + Vector3(0, 0.6, 0), br.b, -0.25, "b2_mid"]]
	for v in views:
		main.stiffles.global_position = v[0]
		main.stiffles.velocity = Vector3.ZERO
		var d: Vector3 = v[1] - v[0]
		cam.yaw = atan2(-d.x, -d.z) + (0.0 if v[3] == "b1_rope" else 1.2); cam.pitch = v[2]
		cam.snap()
		for i in 12: await physics_frame
		await process_frame
		root.get_texture().get_image().save_png("shots/%s.png" % v[3])
	print("shots done")
	quit()
