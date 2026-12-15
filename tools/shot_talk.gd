extends SceneTree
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
	await _frames(10)
	main.start(0)
	var s = main.stiffles; var l = main.larry
	s.global_position = Vector3(1, 0.1, 3); l.global_position = Vector3(-1.2, 0.1, 2.5)
	s.facing = Vector3(-1, 0, 0.3).normalized(); l.facing = Vector3(1, 0, 0.3).normalized()
	var cam = main.players[0].cam
	cam.snap(); cam.yaw = 3.0; cam.pitch = -0.15; cam.distance = 5.5
	await _frames(100)
	l.speech.say("I can HEAR you.")
	await _frames(20)
	await _snap("n1_narrator")
	main.narrator.bar.visible = false; main.narrator.busy_until = 1e9
	s.speech.say("Larry, do you ever think about cheese?")
	await _frames(30)
	await _snap("n2_bubble")
	quit()
