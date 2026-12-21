extends SceneTree
## Native Godot crop. Use identical view, light and materials except normal depth.
var output: String
var camera: Camera3D

func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless":
		quit(2)
		return
	output=args[0]
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(864,486)
	var high=load("res://scripts/high_mountain.gd").new()
	high.w=int((high.X1-high.X0)/high.STEP)+1
	high.d=int((high.Z1-high.Z0)/high.STEP)+1
	high.heights.resize(high.w*high.d)
	for j in high.d:
		for i in high.w:
			var x:float=high.X0+i*high.STEP
			var z:float=high.Z0+j*high.STEP
			if x>-79. and x<65. and z>-981. and z<-889.:
				high.heights[j*high.w+i]=high.height_at(x,z)
	root.add_child(high)
	var terrain:=SurfaceTool.new()
	terrain.begin(Mesh.PRIMITIVE_TRIANGLES)
	const START:=Vector2(-72.,-976.)
	const COLS:=31
	const ROWS:=20
	const STEP:=4.0
	for j in ROWS:
		for i in COLS:
			var at:=START+Vector2(i,j)*STEP
			terrain.set_color(Color(0.,0.,0.,0.))
			terrain.add_vertex(Vector3(at.x,high.land_face_y(at.x,at.y),at.y))
	for j in ROWS-1:
		for i in COLS-1:
			var v:=j*COLS+i
			for n in [v,v+1,v+COLS,v+1,v+COLS+1,v+COLS]:
				terrain.add_index(n)
	terrain.generate_normals()
	var ground:=MeshInstance3D.new()
	ground.mesh=terrain.commit()
	ground.material_override=load("res://scripts/terrain.gd").land_material()
	high.add_child(ground)
	var terrace=load("res://scripts/bear_approach.gd").new().build(high)
	high.add_child(terrace)
	var marker:Node3D=terrace.get_node("TerraceWindMarker")
	marker.hide() # no time-varying snow particles in the test pair
	var env:=WorldEnvironment.new()
	env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR
	env.environment.background_color=Color("#8dacc9")
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_sky_contribution=0.
	env.environment.ambient_light_color=Color("#c5d4e9")
	env.environment.ambient_light_energy=.51
	env.environment.fog_enabled=true
	env.environment.fog_light_color=Color("#acbdd3")
	env.environment.fog_density=.014
	root.add_child(env)
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-25,-53,0)
	sun.light_color=Color("#fff0d6")
	sun.light_energy=1.18
	root.add_child(sun)
	camera=Camera3D.new()
	camera.fov=59.
	root.add_child(camera)
	var board:MeshInstance3D=terrace.get_node("Fan-Cut Terrace Planks")
	var reused:MeshInstance3D=terrace.get_node("Replaced Weathered Boards")
	var materials:Array[ShaderMaterial]=[board.material_override,reused.material_override]
	var gains:Array[float]=[]
	for m in materials:
		gains.append(float(m.get_shader_parameter("relief")))
		m.set_shader_parameter("relief",0.)
	var eye:=Vector3(-28.8,194.57,-937.91)
	var target:=Vector3(-34.05,193.33,-938.81)
	await shot("plank-relief-disabled",eye,target)
	for i in materials.size():
		materials[i].set_shader_parameter("relief",gains[i])
	await shot("plank-relief-active",eye,target)
	marker.show()
	await shot("watch-terrace",Vector3(-21.2,196.6,-930.25),Vector3(-30.8,193.45,-938.2))
	quit()


func shot(label:String,eye:Vector3,aim:Vector3)->void:
	camera.look_at_from_position(eye,aim)
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(output.path_join(label+".png"))==OK)
	print("WATCH TERRACE VIEW: ",label)
