extends SceneTree
## Renders intro and attract frames for visual review.
## godot --path . --rendering-method gl_compatibility --script tools/cinematic_capture.gd

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var dir := OS.get_environment("CINEMATIC_CAPTURE_DIR")
	if dir.is_empty():
		dir = "/tmp/cinematic_capture"
	DirAccess.make_dir_recursive_absolute(dir)
	root.size = Vector2i(1920, 1080)
	await _capture_intro(dir)
	await _capture_attract(dir, 0, "attract_toll")
	await _capture_attract(dir, 1, "attract_jui")
	await _capture_attract(dir, 2, "attract_stomp")
	print("CINEMATIC CAPTURE ", dir)
	quit(0)

func _capture_intro(dir: String) -> void:
	var intro = load("res://scripts/story/grand_intro.gd").new()
	root.add_child(intro)
	await intro.play()
	await _wait(2.4)
	await _shot(dir, "intro_ridge")
	intro._time = 7.0
	intro._advance(1)
	await _wait(2.6)
	await _shot(dir, "intro_heroes")
	intro._time = 13.0
	intro._advance(2)
	await _wait(2.6)
	await _shot(dir, "intro_map")
	intro._finish()
	await _wait(0.5)

func _capture_attract(dir: String, index: int, name: String) -> void:
	var reel = load("res://scripts/story/attract_reel.gd").new()
	root.add_child(reel)
	reel.play(index)
	await _wait(2.2)
	if name == "attract_toll":
		reel._time = 3.4
		reel._toll(0.016)
		reel._camera(0.016)
	elif name == "attract_stomp":
		reel._time = 1.4
	await _wait(0.4)
	await _shot(dir, name)
	reel._finish()
	await _wait(0.3)

func _wait(seconds: float) -> void:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		await process_frame

func _shot(dir: String, name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var path := dir.path_join(name + ".png")
	print("SHOT ", path, " ", image.get_width(), "x", image.get_height(), " err=", image.save_png(path))
