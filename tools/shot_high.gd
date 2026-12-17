extends SceneTree
## The high mountain: from town, from Summit Camp up the trail, Lantern Pass, the Spires, the Bear's Peak.
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.start(false)
	main.hud.visible = false
	main.level.town_ext.sky.next_straggle = INF
	var hm = main.level.high
	print("TRAIL ", hm.trail_length(), " PLANTS ", hm.plants)
	var rig = main.players[0].cam
	rig.process_mode = Node.PROCESS_MODE_DISABLED
	var cam: Camera3D = rig if rig is Camera3D else rig.find_children("*", "Camera3D", true, false)[0]
	var lp: Vector3 = hm.pad("lantern_pass"); var sb: Vector3 = hm.pad("spire_b"); var bp: Vector3 = hm.pad("bear_peak")
	var views := [[Vector3(0, 12, 30), Vector3(0, 80, -500), "h1_from_town"], [Vector3(-10, 22, -170), Vector3(60, 30, -270), "h2_camp_trail"],
		[lp + Vector3(30, 18, 30), lp, "h3_lantern"], [sb + Vector3(-20, 10, 30), sb, "h4_spires"], [bp + Vector3(40, 25, 60), bp, "h5_peak"]]
	for v in views:
		main.stiffles.global_position = v[0] + Vector3(0, 30, 0)
		for i in 30:
			await physics_frame
			cam.global_position = v[0]
			cam.look_at(v[1])
		await process_frame
		root.get_texture().get_image().save_png("shots/%s.png" % v[2])
	quit()
