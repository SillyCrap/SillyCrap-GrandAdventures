extends SceneTree
## Calls the real Jade Valley and mine builders on two cropped terrain samples.
## godot --rendering-method gl_compatibility --script res://tests/jade_texture_sweep_views.gd -- /absolute/output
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
	var terrain = load("res://scripts/terrain.gd").new()
	terrain.floors=[[-20.0,-14.0,20.0,64.0,0.0],[-14.0,-44.0,14.0,-14.0,2.4]]
	terrain.noise=FastNoiseLite.new()
	terrain.noise.seed=9
	terrain.noise.frequency=.018
	terrain.noise.fractal_octaves=4
	load("res://scripts/river.gd").levels(terrain._raw_height)
	var field_rect := Rect2(-160.,-101.,87.,79.)
	sample(terrain,field_rect)
	stage.add_child(terrain)
	var valley = load("res://scripts/valley.gd").new()
	stage.add_child(valley)
	valley._city(terrain)
	stage.add_child(load("res://scripts/jade_river_market.gd").new().build(terrain))
	await shot("water-gate",Vector3(-110.7,-30.75,-30.0),Vector3(-122.5,-31.35,-35.2))
	await shot("market-lane",Vector3(-119.0,-30.2,-49.4),Vector3(-117.0,-29.1,-36.4))
	terrain.hide()
	valley.hide()
	stage.get_node("JadeRiverMarket").hide()
	var high = load("res://scripts/high_mountain.gd").new()
	sample(high,Rect2(-188.,-819.,38.,39.))
	stage.add_child(high)
	var mine = load("res://scripts/jade_mine.gd").new()
	stage.add_child(mine)
	mine._jade=load("res://scripts/mats.gd").jadeite()
	mine._mouth({"high":high})
	await shot("mine-approach",Vector3(-160.2,163.7,-796.7),Vector3(-173.1,162.3,-800.0))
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
	print("Jade material view: ",name_)
