extends SceneTree
## The town: houses, the pagoda, the gateway.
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
func _cam(at: Vector3, look: Vector3) -> Camera3D:
	var c := Camera3D.new(); c.fov = 60
	root.add_child(c)
	c.global_position = at; c.look_at(look); c.current = true
	return c
func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.title_box.visible = false
	await _frames(150)
	var c := _cam(Vector3(-4, 4.5, 15), Vector3(4, 2.5, -8))
	await _frames(20)
	await _snap("t1_plaza")
	c.global_position = Vector3(6, 2.2, -3); c.look_at(Vector3(-13, 3.5, 4))
	await _frames(10)
	await _snap("t2_houses")
	c.global_position = Vector3(2, 2.5, -2); c.look_at(Vector3(0, 4.0, -14))
	await _frames(10)
	await _snap("t3_gate")
	c.global_position = Vector3(4, 3, 0); c.look_at(Vector3(14, 6, -8.5))
	await _frames(10)
	await _snap("t4_pagoda")
	c.global_position = Vector3(-6, 2.0, 9); c.look_at(Vector3(-10.4, 2.2, 5))
	await _frames(10)
	await _snap("t5_washing")
	c.global_position = Vector3(2, 1.6, 8); c.look_at(Vector3(0, 0, -6))
	await _frames(10)
	await _snap("t6_walkway")
	quit()
