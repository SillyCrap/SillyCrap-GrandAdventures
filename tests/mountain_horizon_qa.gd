extends SceneTree
## Real gameplay entry point, two seats using the same sky, then fixed
## views from the actual southern lookout and Glacier Overlook.
const GRADE := preload("res://scripts/visual/daylight_grade.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var game = load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget = true
	root.add_child(game)
	current_scene = game
	while game.pause == null or not game.is_processing():
		await process_frame
	var capture := not args.is_empty() and DisplayServer.get_name() != "headless"
	game.start(0 if capture else 1)
	for i in 10:
		await physics_frame
	game.day.set_process(false)
	game.weather.set_process(false)
	var shader := game.env.sky.sky_material as ShaderMaterial
	assert(shader and shader.shader.resource_path.ends_with("mountain_weather_sky.gdshader"))
	var p = game.player(1)
	assert(p and game.env.sky == p.cam.cam.get_world_3d().environment.sky)
	if not capture:
		var p2 = game.player(2)
		assert(p2 and game.env.sky == p2.cam.cam.get_world_3d().environment.sky)
	grade_at(game, "clear", 0.)
	assert(game.day.elevation() > 37.0 and is_equal_approx(shader.get_shader_parameter(&"dusk"),0.))
	grade_at(game, "clear", .50)
	assert(game.day.elevation() > 0. and game.day.elevation() < 1.0)
	assert(is_equal_approx(shader.get_shader_parameter(&"dusk"),1.0) and game.day._last_glass > .99)
	var ray: Vector3 = shader.get_shader_parameter(&"sun_dir")
	assert(ray.is_equal_approx(game.sun.global_basis.z) and ray.y > 0.)
	grade_at(game, "blizzard",0.)
	assert(shader.get_shader_parameter(&"overcast") > .90 and game.env.fog_density > .01)
	print("MOUNTAIN SKY PASS: live player view, positive low sun, aligned disk, dusk windows and whiteout")
	if capture:
		p.cam.set_process(false)
		p.cam.set_physics_process(false)
		var shot := Camera3D.new()
		shot.fov = 53.
		p.vp.add_child(shot)
		shot.make_current()
		for site in [["Lantern lookout",Vector3(-8.,7.8,70.),Vector3(-1.,-1.7,197.)],
				["Glacier overlook",Vector3(75.6,26.8,-2.7),Vector3(157.,28.,-67.)]]:
			shot.look_at_from_position(site[1],site[2])
			for state in [["Day",0.],["Dusk",.5]]:
				grade_at(game,"clear",state[1])
				for i in 3:
					await process_frame
				await RenderingServer.frame_post_draw
				var path: String = args[0].path_join(site[0]+" - "+state[0]+".png")
				assert(p.vp.get_texture().get_image().save_png(path)==OK)
				print("MOUNTAIN SKY VIEW ", path)
	game.queue_free()
	await process_frame
	quit()

func grade_at(game: Node, kind: String, phase: float) -> void:
	game.weather.set_kind(kind)
	game.weather.apply(1.0)
	game.day._cloud_cover = -1.0 # settle the weather for deterministic paired views
	game.day.t = phase
	game.day._apply()
	GRADE.apply(game.env, kind, game.weather.sunny, game.day.dusk(), 1.0)
	game.sun.light_energy = game.weather.now()[4]*game.day.light
