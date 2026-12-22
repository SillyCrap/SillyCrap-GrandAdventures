extends SceneTree
## Actual wharf builder on a cropped caldera. Identical lights and camera
## for the on/off normal pair; this isn't the full-world atlas shot.
var out: String
var camera: Camera3D


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless":
		quit(2)
		return
	out=args[0]
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(864,486)
	var high=load("res://scripts/high_mountain.gd").new()
	root.add_child(high)
	var scene:=SurfaceTool.new()
	scene.begin(Mesh.PRIMITIVE_TRIANGLES)
	const START:=Vector2(-268.,-972.)
	const COLS:=39
	const ROWS:=34
	for j in ROWS:
		for i in COLS:
			var at:=START+Vector2(i,j)*4.0
			scene.set_color(Color(0.,.86,0.,0.))
			scene.add_vertex(Vector3(at.x,high.height_at(at.x,at.y),at.y))
	for j in ROWS-1:
		for i in COLS-1:
			var a:=j*COLS+i
			for n in [a,a+1,a+COLS,a+1,a+COLS+1,a+COLS]:
				scene.add_index(n)
	scene.generate_normals()
	var skin:=MeshInstance3D.new()
	skin.mesh=scene.commit()
	skin.material_override=load("res://scripts/terrain.gd").land_material()
	root.add_child(skin)
	var wharf=load("res://scripts/mount_gloom_wharf.gd").new()
	var lava:ShaderMaterial=load("res://scripts/mount_gloom.gd").lava_material()
	wharf.build(Vector3(-205.,172.,-905.),load("res://scripts/bear_wharf.gd").SADDLE,lava)
	root.add_child(wharf)
	wharf.set_process(false)
	var sky:=WorldEnvironment.new()
	sky.environment=Environment.new()
	sky.environment.background_mode=Environment.BG_COLOR
	sky.environment.background_color=Color("#8c7778")
	sky.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_sky_contribution=0.
	sky.environment.ambient_light_color=Color("#d6c4bb")
	sky.environment.ambient_light_energy=.43
	sky.environment.fog_enabled=true
	sky.environment.fog_light_color=Color("#97787a")
	sky.environment.fog_density=.014
	root.add_child(sky)
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-25,-106,0)
	sun.light_color=Color("#ffd3aa")
	sun.light_energy=1.31
	root.add_child(sun)
	camera=Camera3D.new()
	camera.fov=57.
	root.add_child(camera)
	camera.current=true
	await shot(wharf,"Brassworks - mountain shelf",Vector3(24.,31.,20.),Vector3(-18.,2.,38.))
	var stone=skin.material_override
	stone.set_shader_parameter("brassworks_basalt_gain",0.)
	await shot(wharf,"Brassworks - old wall mapping",Vector3(-7.,5.0,32.),Vector3(-22.,2.1,40.))
	stone.set_shader_parameter("brassworks_basalt_gain",1.)
	await shot(wharf,"Brassworks - recovered apron",Vector3(-7.,5.0,32.),Vector3(-22.,2.1,40.))
	await shot(wharf,"Brassworks - workshop entrance",Vector3(-14.5,2.7,34.1),Vector3(-23.,1.9,38.4))
	quit()


func shot(wharf: Node3D,label: String, eye: Vector3, aim: Vector3) -> void:
	camera.look_at_from_position(wharf.to_global(eye),wharf.to_global(aim))
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(out.path_join(label+".png"))==OK)
	print("GLOOM WHARF VIEW ",label)
