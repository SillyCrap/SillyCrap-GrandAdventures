extends SceneTree
## Captures the club big screen and the generic opening player.
## godot --path . --rendering-method gl_compatibility --script tools/club_screen_capture.gd

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var dir := OS.get_environment("CINEMATIC_CAPTURE_DIR")
	if dir.is_empty():
		dir = "/tmp/cinematic_capture"
	DirAccess.make_dir_recursive_absolute(dir)
	root.size = Vector2i(1920, 1080)
	await _capture_club(dir)
	await _capture_opening(dir)
	print("CLUB SCREEN CAPTURE ", dir)
	quit(0)

class LocalMountain extends Node3D:
	var source
	func land_face_y(x: float, z: float) -> float:
		var lo := Vector2(floorf(x / 4.0) * 4.0, floorf(z / 4.0) * 4.0)
		var u := (x - lo.x) / 4.0
		var v := (z - lo.y) / 4.0
		var a: float = source.height_at(lo.x, lo.y)
		var b: float = source.height_at(lo.x + 4.0, lo.y)
		var c: float = source.height_at(lo.x, lo.y + 4.0)
		var d: float = source.height_at(lo.x + 4.0, lo.y + 4.0)
		return a + (b - a) * u + (c - a) * v if u + v <= 1.0 else d + (c - d) * (1.0 - u) + (b - d) * (1.0 - v)
	func build() -> void:
		source = load("res://scripts/high_mountain.gd").new()
	func _exit_tree() -> void:
		if source:
			source.free()

func _capture_club(dir: String) -> void:
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#1a1210")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#6a5344")
	environment.ambient_light_energy = 0.85
	env.environment = environment
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	sun.light_energy = 0.9
	world.add_child(sun)
	var ground := LocalMountain.new()
	world.add_child(ground)
	ground.build()
	var club = load("res://scripts/boots_pants_club.gd").install(world, ground)
	var screen: Node = club.get_node_or_null("ClubBigScreen")
	if screen:
		screen.force_active = true
		screen._set_active(true)
	var cam := Camera3D.new()
	cam.fov = 50.0
	world.add_child(cam)
	var focus: Vector3 = club.to_global(Vector3(14.85, 7.35, -4.55))
	cam.global_position = club.to_global(Vector3(14.85, 3.3, 3.6))
	cam.look_at(focus, Vector3.UP)
	cam.current = true
	await _wait(1.8)
	await _shot(dir, "club_big_screen")
	cam.global_position = club.to_global(Vector3(16.4, 2.3, 1.4))
	cam.look_at(focus, Vector3.UP)
	await _wait(0.4)
	await _shot(dir, "club_big_screen_floor")
	world.queue_free()
	await process_frame

func _capture_opening(dir: String) -> void:
	var standin := OS.get_environment("OPENING_STANDIN")
	var cues := OS.get_environment("OPENING_CUES")
	if standin.is_empty() or not ResourceLoader.exists(standin):
		print("OPENING CAPTURE skipped; no stand-in film")
		return
	var intro = load("res://scripts/story/video_intro.gd").new()
	root.add_child(intro)
	intro.play(standin, cues)
	await _wait(1.1)
	await _shot(dir, "opening_generic")
	intro._finish()
	await _wait(0.4)

func _wait(seconds: float) -> void:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		await process_frame

func _shot(dir: String, name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.save_png(dir.path_join(name + ".png"))
	print("SHOT ", name, " ", image.get_width(), "x", image.get_height())
