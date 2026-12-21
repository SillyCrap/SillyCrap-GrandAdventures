extends SceneTree
## Calls the live East Terraces builders on a cropped terrain sample.
## godot --rendering-method gl_compatibility --script res://tests/east_terrace_texture_views.gd -- /absolute/output
var out: String
var cam: Camera3D
var stage: Node3D

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless":
		quit(2)
		return
	out=args[0]
	seed(21)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(832,468)
	stage=Node3D.new()
	root.add_child(stage)
	var env := WorldEnvironment.new()
	env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR
	env.environment.background_color=Color("#879caf")
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color("#c8d7e6")
	env.environment.ambient_light_energy=.77
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-44,-35,0)
	sun.light_color=Color("#fff0d4")
	sun.light_energy=1.17
	root.add_child(sun)
	cam=Camera3D.new()
	cam.fov=55.0
	root.add_child(cam)
	var level = load("res://scripts/level.gd").new()
	stage.add_child(level)
	level._materials()
	level.snow_ground=load("res://scripts/snow_ground.gd").new()
	level.add_child(level.snow_ground)
	var terrace_type: Script=load("res://scripts/terraces.gd")
	terrace_type.lay(level)
	var terrain = load("res://scripts/terrain.gd").new()
	terrain.floors=level.floors.duplicate()
	terrain.floors.append([-20.,-14.,20.,64.,0.])
	terrain.noise=FastNoiseLite.new()
	terrain.noise.seed=9
	terrain.noise.frequency=.018
	terrain.noise.fractal_octaves=4
	load("res://scripts/river.gd").levels(terrain._raw_height)
	sample(terrain,Rect2(30.0,14.0,57.0,55.0))
	level.terrain=terrain
	level.add_child(terrain)
	var terraces = terrace_type.new().build(level)
	level.add_child(terraces)
	var visible = load("res://scripts/terrace_meltwater_readable.gd").new()
	level.add_child(visible)
	visible.install(level)
	visible.active(true)
	var shallow = load("res://scripts/terrace_shallow_water.gd").new()
	level.add_child(shallow)
	shallow.install(terraces,visible.stone_beds)
	shallow.active(true)
	var curtains = load("res://scripts/terrace_water_curtain.gd").new()
	curtains.install(terraces)
	curtains.active(true)
	await shot("lower-flight",Vector3(45.5,5.5,38.4),Vector3(51.5,6.55,33.5))

	quit()

func sample(field, area: Rect2) -> void:
	field.w=int((field.X1-field.X0)/field.STEP)+1
	field.d=int((field.Z1-field.Z0)/field.STEP)+1
	var hs := PackedFloat32Array()
	hs.resize(field.w*field.d)
	for j in range(maxi(0,floori((area.position.y-field.Z0)/field.STEP)-2),mini(field.d,ceili((area.end.y-field.Z0)/field.STEP)+3)):
		for i in range(maxi(0,floori((area.position.x-field.X0)/field.STEP)-2),mini(field.w,ceili((area.end.x-field.X0)/field.STEP)+3)):
			hs[j*field.w+i]=field.height_at(field.X0+i*field.STEP,field.Z0+j*field.STEP)
	field.heights=hs
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const STEP := .85
	var cols := ceili(area.size.x/STEP)+1
	var rows := ceili(area.size.y/STEP)+1
	for j in rows:
		for i in cols:
			var p := area.position+Vector2(i*STEP,j*STEP)
			st.set_color(Color(0.10,0.,0.,0.))
			st.add_vertex(Vector3(p.x,field.ground_y(p.x,p.y),p.y))
	for j in rows-1:
		for i in cols-1:
			var v := j*cols+i
			for index in [v,v+1,v+cols,v+1,v+cols+1,v+cols]:
				st.add_index(index)
	st.generate_normals()
	var terrain_skin := MeshInstance3D.new()
	terrain_skin.mesh=st.commit()
	terrain_skin.material_override=load("res://scripts/terrain.gd").land_material()
	field.add_child(terrain_skin)

func shot(name_: String, eye: Vector3, target: Vector3) -> void:
	cam.look_at_from_position(eye,target)
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(out.path_join(name_+".png"))==OK)
	print("East Terraces material view: ",name_)
