extends SceneTree
## The cliff, from the terrace (and the climb from the town), for looking at the rock.
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.start(false)
	main.hud.visible = false
	main.narrator.bar.visible = false
	main.narrator.queue.clear()
	main.level.town_ext.sky.next_straggle = INF
	var lv = main.level
	var cam = main.players[0].cam
	cam.set_view(2)
	var views := [[Vector3(-4, lv.TERRACE_TOP + 0.6, lv.CLIFF_Z + 5.0), 0.7, 0.15, "c0_cliff_close"],
		[Vector3(3, lv.TERRACE_TOP + 0.6, lv.CLIFF_Z + 12.0), 0.0, -0.05, "c1_cliff"],
		[Vector3(0, 0.6, -6.0), 0.0, -0.12, "c2_climb"],
		[Vector3(0, lv.SHELF_TOP + 0.6, lv.CANYON_Z0 + 6.0), 0.0, 0.0, "c3_canyon"]]
	for v in views:
		main.stiffles.global_position = v[0]
		main.stiffles.velocity = Vector3.ZERO
		cam.yaw = v[1]; cam.pitch = v[2]
		cam.snap()
		for i in 20: await physics_frame
		main.narrator.bar.visible = false
		await process_frame
		root.get_texture().get_image().save_png("shots/%s.png" % v[3])
	print("shots done")
	quit()
