extends SceneTree
## The anime look: the plaza with the cast, and Stiffles charging (speed lines).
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
	await _frames(240)
	await _snap("a1_plaza")
	main.stiffles.charging = 1.0
	main.larry.knocked(Vector3(1, 0, 0))
	await _frames(8)
	await _snap("a2_charge")
	quit()
