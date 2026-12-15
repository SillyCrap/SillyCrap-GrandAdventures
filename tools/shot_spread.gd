extends SceneTree
## The town from above: is everyone spread out?
var out := "shots"
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()
func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.start(false)
	for i in 400:
		await physics_frame
	var c := Camera3D.new(); c.fov = 60; root.add_child(c); c.current = true
	c.global_position = Vector3(0, 34, 2); c.look_at(Vector3(0, 0, -12))
	main.hud.visible = false
	for i in 6:
		await process_frame
	root.get_texture().get_image().save_png("%s/s1_from_above.png" % out)
	print("shot s1_from_above")
	quit()
