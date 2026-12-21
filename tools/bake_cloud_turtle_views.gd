extends SceneTree
## Offline alpha capture from the actual varnished, textured cave model.
## godot --path . --rendering-method gl_compatibility -s tools/bake_cloud_turtle_views.gd -- <outdir>
const SIZE := 1024
const ANGLES := 8
const WIDE := 4
const SOURCE := "res://assets/models/props/turtle.glb"

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if DisplayServer.get_name()=="headless" or args.is_empty():
		quit(2)
		return
	root.size=Vector2i(SIZE,SIZE)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.transparent_bg=true
	root.msaa_3d=Viewport.MSAA_4X
	var env:=WorldEnvironment.new()
	env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color("#d1dff2")
	env.environment.ambient_light_energy=.62
	root.add_child(env)
	var light:=DirectionalLight3D.new()
	light.light_energy=1.02
	light.light_color=Color("#fff7e4")
	light.shadow_enabled=true
	light.directional_shadow_max_distance=12.
	light.shadow_bias=.03
	root.add_child(light)
	var fill:=DirectionalLight3D.new()
	fill.light_energy=.18
	fill.light_color=Color("#cfdff9")
	root.add_child(fill)
	var camera:=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=2.95
	camera.near=.1
	camera.far=14.0
	root.add_child(camera)
	camera.make_current()
	var turtle:Node3D=load(SOURCE).instantiate()
	# The cave source rests on its back. Place the shell up but preserve its
	# fore-aft axis (the head faces positive Z after the yaw below).
	turtle.rotation=Vector3(0.,PI,PI)
	turtle.position.y=.50
	root.add_child(turtle)
	load("res://scripts/bee_colossus_turtle.gd").apply_to(turtle)
	var count:=0
	for instance:MeshInstance3D in turtle.find_children("*","MeshInstance3D",true,false):
		for i in instance.mesh.get_surface_count():
			var material:=instance.get_active_material(i) as ShaderMaterial
			if material:
				material.set_shader_parameter("painted_normal",load("res://assets/models/props/turtle_ultra_normal.png"))
				material.set_shader_parameter("surface_response",load("res://assets/models/props/turtle_surface_response.png"))
				material.set_shader_parameter("surface_enabled",true)
				material.set_shader_parameter("normal_strength",.35)
				count+=1
	assert(count>0)
	var sheet:=Image.create_empty(SIZE*WIDE,SIZE*2,false,Image.FORMAT_RGBA8)
	for view in ANGLES:
		var theta:=float(view)*TAU/float(ANGLES)
		var direction:=Vector3(sin(theta),0.,cos(theta))
		camera.look_at_from_position(direction*4.0 + Vector3.UP*1.52,Vector3.UP*.08)
		# This is baked sculpt relief, not baked directional time of day.
		# Bias the studio key with the camera; the runtime grades for sunlight.
		var side:=direction.cross(Vector3.UP)
		light.look_at_from_position(direction*4.+side*2.6+Vector3.UP*5.,Vector3.ZERO)
		fill.look_at_from_position(-direction*3.-side*2.+Vector3.UP*2.,Vector3.ZERO)
		for wait_frame in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		var image:=root.get_texture().get_image()
		image.convert(Image.FORMAT_RGBA8)
		assert(image.get_size()==Vector2i(SIZE,SIZE))
		var silhouette:=image.get_used_rect()
		assert(silhouette.size.x>400 and silhouette.size.y>250 and silhouette.position.x>50 and silhouette.end.x<SIZE-50)
		sheet.blit_rect(image,Rect2i(Vector2i.ZERO,Vector2i(SIZE,SIZE)),Vector2i((view%WIDE)*SIZE,(view/WIDE)*SIZE))
		print("TURTLE ANGLE ",view,": ",silhouette)
	assert(sheet.save_webp(args[0].path_join("Cloud-Turtle-Angles.webp"),true,.94)==OK)
	print("CLOUD TURTLE ATLAS ",sheet.get_size()," (eight studio-backed alpha views)")
	quit()
