extends SceneTree
func _initialize() -> void:
	run.call_deferred()
func run() -> void:
	var set := Node3D.new()
	root.add_child(set)
	var station := preload("./honey_patrol_station.gd").new()
	set.add_child(station)
	var scene_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#8197a5")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#cddbef")
	env.ambient_light_energy = 0.65
	scene_env.environment = env
	set.add_child(scene_env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48,-31,0)
	sun.light_color = Color("#ffe1ba")
	sun.light_energy = 0.92
	sun.shadow_enabled = true
	set.add_child(sun)
	var floor := MeshInstance3D.new()
	var slab := PlaneMesh.new()
	slab.size = Vector2(200,200)
	floor.mesh = slab
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("#8a938e")
	floor.material_override = m
	floor.position.y = -0.85
	set.add_child(floor)
	var camera := Camera3D.new()
	camera.fov = 45
	set.add_child(camera)
	if OS.get_environment("BACK_POSTER")=="1":
		camera.position = Vector3(-1.66,1.72,-3.42)
		camera.look_at(Vector3(-1.38,1.39,-1.56))
		camera.fov=39
	else:
		camera.position = Vector3(-6.44,3.01,9.24)
		camera.look_at(Vector3(-1.10,1.63,1.0))
		camera.fov=42
	camera.make_current()
	await process_frame
	await RenderingServer.frame_post_draw
	var err := root.get_texture().get_image().save_png(OS.get_environment("SHOT_PATH"))
	quit(err)
