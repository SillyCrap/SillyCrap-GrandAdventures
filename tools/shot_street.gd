extends SceneTree
## The lower street and the valley city beyond it.
var out := "shots"
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()
func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.start(false)
	main.stiffles.global_position = Vector3(0, 0.5, 24)
	main.stiffles.facing = Vector3(0, 0, 1)
	main.players[0].cam.yaw = PI
	for i in 200:
		await physics_frame
	main.hud.visible = false
	await process_frame
	root.get_texture().get_image().save_png("%s/st1_street.png" % out)
	main.stiffles.global_position = Vector3(0, 0.5, 56)
	for i in 120:
		await physics_frame
	await process_frame
	root.get_texture().get_image().save_png("%s/st2_lookout.png" % out)
	print("shots done")
	quit()
