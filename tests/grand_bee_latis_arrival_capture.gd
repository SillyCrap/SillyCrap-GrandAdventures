extends SceneTree
## Preview the city-only gate and bridge. These are art cameras, not campaign spawn positions.
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var stage:=load("res://scenes/grand_bee_latis_overlook.tscn").instantiate() as Node3D
	stage.set("grand_arrival_art",true)
	root.add_child(stage)
	stage.add_child(preload("res://scripts/grand_bee_latis_arrival.gd").new())
	stage.get_node("CarvedGateScreen").hide()
	root.size=Vector2i(1180,724)
	var world:=WorldEnvironment.new()
	var env:=Environment.new()
	env.background_mode=Environment.BG_SKY
	var sky:=Sky.new()
	var p:=ShaderMaterial.new()
	var sky_gradient:=Shader.new()
	sky_gradient.code="""shader_type sky;
	void sky() {
		float blend = smoothstep(-0.21, 0.28, EYEDIR.y);
		vec3 zenith = vec3(0.38,0.51,0.62);
		vec3 horizon = vec3(0.96,0.80,0.63);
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
	sun.light_energy=.82
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=74
	stage.add_child(sun)
	var cam:=Camera3D.new()
	cam.fov=63.0
	cam.far=178.0
	stage.add_child(cam)
	cam.make_current()
	var shots:=[["Grand Bee-latis - Crossing.png",Vector3(1.02,1.08,-7.8),Vector3(1.6,4.1,-43.5)],
		["Grand Bee-latis - Landing.png",Vector3(2.6,-2.9,-35.1),Vector3(2.52,-3.85,-47.25)],
		["Grand Bee-latis - Above the clouds.png",Vector3(2.76,1.84,-14.2),Vector3(1.15,4.2,-49.5)]]
	for row in shots:
		cam.look_at_from_position(row[1],row[2])
		for j in 3:
			await process_frame
			await RenderingServer.frame_post_draw
		var img:=root.get_texture().get_image()
		assert(img.save_png("user://"+row[0])==OK)
	print("GRAND BEE-LATIS rendered three styled arrival views")
	quit()
