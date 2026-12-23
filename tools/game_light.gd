extends RefCounted
## The light the game really has (scripts/main.gd, _environment), for the picture tools: what looks right in a picture then looks right in the game.
##   load("res://tools/game_light.gd").on(world)      time: "" (day) | "evening" | "night"      returns the sun


static func on(world: Node3D, time := "", way := Vector2(-27, -40), far := 0.0011) -> DirectionalLight3D:
	var e := Environment.new(); var sky := Sky.new(); var paint := ShaderMaterial.new(); paint.shader = load("res://shaders/mountain_weather_sky.gdshader"); paint.set_shader_parameter(&"alpine", load("res://assets/scenery/west_alpine_parallax/MountDeborah.webp")); paint.set_shader_parameter(&"glacier", load("res://assets/scenery/glacier_parallax/FarTitlis.webp")); sky.sky_material = paint; sky.radiance_size = Sky.RADIANCE_SIZE_256
	e.background_mode = Environment.BG_SKY; e.sky = sky; load("res://scripts/visual/daylight_grade.gd").configure(e)
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.tonemap_exposure = 0.85; e.tonemap_white = 6.0; e.fog_enabled = true; e.fog_light_color = Color(0.64, 0.71, 0.86); e.fog_density = far; e.fog_sky_affect = 0.09
	e.glow_enabled = true; e.glow_intensity = 0.19; e.glow_hdr_threshold = 1.36; e.adjustment_enabled = true; e.adjustment_saturation = 1.04; e.adjustment_contrast = 1.055; e.adjustment_brightness = 1.01
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(way.x, way.y, 0); sun.light_color = Color(1.0, 0.96, 0.90); sun.light_energy = 1.05; sun.shadow_enabled = true; sun.directional_shadow_max_distance = 160.0; sun.directional_shadow_pancake_size = 150.0
	RenderingServer.global_shader_parameter_set(&"window_dusk", 0.0 if time == "" else 1.0)
	if time == "evening": sun.rotation_degrees.x = -5.0; sun.light_color = Color(1.0, 0.71, 0.54); sun.light_energy = 0.5; paint.set_shader_parameter(&"dusk", 1.0)
	if time == "night": sun.light_color = Color("8fa8e0"); sun.light_energy = 0.22; e.background_mode = Environment.BG_COLOR; e.background_color = Color("10182c"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("5a6a9a"); e.ambient_light_energy = 0.5; e.fog_light_color = e.background_color
	paint.set_shader_parameter(&"sun_dir", Basis.from_euler(Vector3(deg_to_rad(sun.rotation_degrees.x), deg_to_rad(sun.rotation_degrees.y), 0)).z)
	sun.light_energy = load("res://scripts/visual/daylight_grade.gd").sun(sun.light_energy)
	var env := WorldEnvironment.new(); env.environment = e; world.add_child(env); world.add_child(sun); return sun
