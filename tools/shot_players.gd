extends SceneTree
## The split screens for 1 to 5 players, and someone leaving.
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
	await _frames(20)
	main.start(0)
	await _frames(40)
	await _snap("p1")
	for n in [2, 3, 4, 5]:
		main.join(main.free_slot(), 200 + n)
		await _frames(50)
		await _snap("p%d" % n)
	main.leave(main.player(2))
	await _frames(42)
	await _snap("leave_bang")
	await _frames(100)
	await _snap("leave_fading")
	await _frames(120)
	await _snap("leave_after")
	quit()
