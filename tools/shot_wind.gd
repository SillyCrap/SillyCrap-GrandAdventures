extends SceneTree
## The wind you can see: a held gust over the plaza and up the path.
var out := "shots"
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()
func _snap(name: String) -> void:
	await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
	print("shot ", name)
func _frames(n: int) -> void:
	for i in n:
		await physics_frame
func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.start(false)
	var w = root.get_node("/root/Wind")
	w.process_mode = Node.PROCESS_MODE_DISABLED
	w.gust = 0.9
	w.current = Vector3(7, 0, 4)
	await _frames(150)
	await _snap("w1_gust")
	w.gust = 0.1
	w.current = Vector3(2.5, 0, 1.5)
	await _frames(120)
	await _snap("w2_breeze")
	quit()
