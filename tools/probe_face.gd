extends SceneTree
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.start(false)
	main.stiffles.global_position = Vector3(0, 0.5, 4)
	for i in 10: await physics_frame
	var pl = main.player(1)
	print("pl vp world ", pl.vp.world_3d, " own ", pl.vp.own_world_3d, " root world ", root.world_3d, " main vp ", main.get_viewport())
	main.react(main.stiffles, "OUCH!!", Color(0.95, 0.2, 0.2))
	await process_frame; await process_frame
	var r = pl.view.find_child("Reaction", true, false)
	print("cam ", r.face_cam.global_position, " stiffles ", main.stiffles.global_position, " vp size ", r.vp.size, " cur ", r.face_cam.current, " world ", r.vp.world_3d)
	r.vp.get_texture().get_image().save_png("shots/r2_face_vp.png")
	print("done")
	quit()
