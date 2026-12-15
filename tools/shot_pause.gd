extends SceneTree
## The pause menu and a few wanted posters.
var out := "shots"
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()
func _snap(name: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
	print("shot ", name)
func _frames(n: int) -> void:
	for i in n:
		await process_frame
func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.start(false)
	await _frames(60)
	main.pause.open()
	await _frames(20)
	await _snap("p1_menu")
	main.pause._show("posters")
	for i in [0, 2, 12]:
		main.pause._poster(i, 0)
		await _frames(50)
		await _snap("p2_poster_%d" % i)
	quit()
