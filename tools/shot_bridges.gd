extends SceneTree
## The bridges between Lantern Town and the farm terraces, from a free camera.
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
	var fp: Vector3 = load("res://scripts/world/farm_place.gd").FLUME[-1]      # (the farm's flume, where the water comes down off it)
	var sp = main.level.river.find_children("Splash", "", true, false)
	var rp: Vector3 = sp[0].global_position if not sp.is_empty() else Vector3(10, 0, 88)
	var a := TAU * 0.3 / 5.0
	var foot := c + Vector3(cos(a) * 26.6, 0, sin(a) * 26.6)
	var b0 := Vector3(34.0, 3.2, 26.6); var b1 := Vector3(35.5, 3.2, 47.0); var wh: Vector3 = main.level.farm.made.Bridge.point(0.5)      # (Lantern Town's stone bridge and its wooden one; the farm's rope bridge)
	var views := [[b0 + Vector3(-9, 4, 3), b0, "b1_bridge"], [b1 + Vector3(8, 4, -6), b1, "b2_bridge"], [wh + Vector3(-9, 3, 4), wh, "b3_rope"]]
	for v in views:
		main.stiffles.global_position = v[0] + Vector3(0, 30, 0)
		for i in 50:
			await physics_frame
			cam.global_position = v[0]
			cam.look_at(v[1])
		await process_frame
		root.get_texture().get_image().save_png("shots/%s.png" % v[2])
	quit()
