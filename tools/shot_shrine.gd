extends SceneTree
## Medusa's shrine in the hills, and the goat-guru statue on the terrace.
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.start(false)
	main.hud.visible = false
	main.level.town_ext.sky.next_straggle = INF
	var cam = main.players[0].cam
	cam.set_view(3)
	var sh = main.level.shrine
	var med = main.folk.by_name["Medusa"]
	print("courtyard ", sh.courtyard, " medusa ", med.global_position)
	var views := [[Vector3(30, 0, 4), "s1_shrine"], [med.global_position + Vector3(-4, 0.5, 0), "s2_medusa"], [Vector3(10.6, 3.0, -27.0), "s3_guru"]]
	for v in views:
		var p: Vector3 = v[0]
		if v[1] == "s1_shrine":
			p.y = main.level.terrain.ground_y(p.x, p.z) + 0.6
		main.stiffles.global_position = p
		var tgt: Vector3 = sh.global_position if v[1] == "s1_shrine" else (med.global_position if v[1] == "s2_medusa" else Vector3(10.6, 3, -32))
		var d: Vector3 = tgt - p
		cam.yaw = atan2(-d.x, -d.z); cam.pitch = -0.15 if v[1] == "s1_shrine" else -0.1
		cam.snap()
		for i in 15: await physics_frame
		await process_frame
		root.get_texture().get_image().save_png("shots/%s.png" % v[1])
	print("shots done")
	quit()
