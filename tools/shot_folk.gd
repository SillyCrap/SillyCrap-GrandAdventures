extends SceneTree
## The folk about town: a lineup by the goats (for size), then each group where they live.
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
	main.title_box.visible = false
	await _frames(30)
	var c := Camera3D.new(); c.fov = 55; root.add_child(c); c.current = true
	# a lineup in a row with Stiffles and Larry, everybody frozen facing the camera
	var f = main.folk
	var row := ["Stiffles", "Larry", "Carl", "Belton", "Alf", "Casey", "Cheeks", "Chick 1", "Gomez", "Walter", "Granny Ram", "Rusty", "Pip", "Queen Bee", "The Bear"]
	var x := -13.0
	for nm in row:
		var n = main.stiffles if nm == "Stiffles" else (main.larry if nm == "Larry" else f.by_name[nm])
		n.process_mode = Node.PROCESS_MODE_DISABLED
		var w: float = 1.0 if not ("height" in n) else maxf(0.9, n.height * 0.7)
		x += w * 0.5
		n.global_position = Vector3(x, 0.0 if nm != "Queen Bee" else 0.6, 7.0)
		if "role" in n:
			n.facing = 0.0
			n.model_root.rotation = Vector3.ZERO
		else:
			n.facing = Vector3(0, 0, 1)
		x += w * 0.5 + 0.3
	c.global_position = Vector3(0, 1.6, 17.5); c.look_at(Vector3(0, 1.0, 7))
	await _frames(10)
	await _snap("f1_lineup")
	for nm in row:
		var n = main.stiffles if nm == "Stiffles" else (main.larry if nm == "Larry" else f.by_name[nm])
		n.process_mode = Node.PROCESS_MODE_INHERIT
		if "home" in n:
			n.global_position = n.home + Vector3(0, 0.3, 0)
	await _frames(200)
	c.global_position = Vector3(-4, 3.0, 15); c.look_at(Vector3(0, 0.5, 2))
	await _frames(5)
	await _snap("f2_plaza")
	c.global_position = Vector3(-4, 1.4, 12.5); c.look_at(Vector3(-4, 0.4, 9))
	await _frames(5)
	await _snap("f3_skipping")
	c.global_position = Vector3(-6.5, 1.6, -7.5); c.look_at(Vector3(-9, 0.6, -10.4))
	await _frames(5)
	await _snap("f4_gomez")
	quit()
