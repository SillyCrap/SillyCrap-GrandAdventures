extends SceneTree
## Developer-only preview. The second camera shot is outside the sealed gate
## for composition inspection, not a valid player position.
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var stage:=load("res://scenes/grand_bee_latis_overlook.tscn").instantiate() as Node3D
	root.add_child(stage)
	var world:=WorldEnvironment.new()
	var env:=Environment.new()
	env.background_mode=Environment.BG_SKY
	var sky:=Sky.new()
	var p:=ShaderMaterial.new()
	var sky_gradient:=Shader.new()
	sky_gradient.code="""shader_type sky;
	void sky() {
		float blend = smoothstep(-0.21, 0.28, EYEDIR.y);
		vec3 zenith = vec3(0.35,0.56,0.69);
		vec3 horizon = vec3(0.91,0.76,0.57);
		COLOR = mix(horizon,zenith,blend);
	}"""
	p.shader=sky_gradient
	sky.sky_material=p
	env.sky=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#e0ecf3")
	env.ambient_light_energy=.43
	env.fog_enabled=true
	env.fog_density=.0023
	env.fog_light_color=Color("#d9c3ae")
	env.fog_sun_scatter=.15
	env.fog_sky_affect=0.0
	world.environment=env
	stage.add_child(world)
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-28,-34,-8)
	sun.light_color=Color("#ffe7ca")
	sun.light_energy=.94
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=74
	stage.add_child(sun)
	var cam:=Camera3D.new()
	cam.fov=63.0
	cam.far=178.0
	stage.add_child(cam)
	cam.make_current()
	var shots:=[["Grand Bee-latis - Closed Gate.png",Vector3(0,1.96,3.55),Vector3(.10,2.95,-42.)],
		["Grand Bee-latis - Skyline Study.png",Vector3(-2.2,1.45,-5.1),Vector3(1.86,1.05,-48.)]]
	for row in shots:
		cam.look_at_from_position(row[1],row[2])
		for j in 3:
			await process_frame
			await RenderingServer.frame_post_draw
		var img:=root.get_texture().get_image()
		assert(img.save_png("user://"+row[0])==OK)
	print("DORMANT BEE-LATIS rendered both developer views")
	quit()
