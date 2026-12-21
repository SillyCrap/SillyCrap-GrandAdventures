extends SceneTree
## Actual Spires districts, bridge and cropped high terrain in Compatibility.
## Compare identical views; only the four bridge timber normal strengths change.
var camera: Camera3D
var output: String


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless":
		quit(2)
		return
	output=args[0]
	seed(21)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(832,468)
	var high=load("res://scripts/high_mountain.gd").new()
	high.w=int((high.X1-high.X0)/high.STEP)+1
	high.d=int((high.Z1-high.Z0)/high.STEP)+1
	high.heights.resize(high.w*high.d)
	for j in high.d:
		for i in high.w:
			var x:float=high.X0+i*high.STEP
			var z:float=high.Z0+j*high.STEP
			if x>=-32. and x<=170. and z>=-689. and z<=-501.:
				high.heights[j*high.w+i]=high.height_at(x,z)
	root.add_child(high)
	var surface:Array=high._mesh()
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var v:PackedVector3Array=surface[Mesh.ARRAY_VERTEX]
	var n:PackedVector3Array=surface[Mesh.ARRAY_NORMAL]
	var c:PackedColorArray=surface[Mesh.ARRAY_COLOR]
	var indices:PackedInt32Array=surface[Mesh.ARRAY_INDEX]
	for base in range(0,indices.size(),3):
		var at:=v[indices[base]]
		if at.x< -26. or at.x>164. or at.z< -682. or at.z> -507.:
			continue
		for j in 3:
			var i:=indices[base+j]
			st.set_color(c[i])
			st.set_normal(n[i])
			st.add_vertex(v[i])
	var land:=MeshInstance3D.new()
	land.mesh=st.commit()
	land.material_override=load("res://scripts/terrain.gd").land_material()
	high.add_child(land)
	var town=load("res://scripts/penguin_town_first_pass.gd").new().build(high)
	high.add_child(town)
	var bridge: Node3D=town.get_node("CoveredEastWindbridge")
	var sky:=WorldEnvironment.new()
	sky.environment=Environment.new()
	sky.environment.background_mode=Environment.BG_COLOR
	sky.environment.background_color=Color("#9db6cc")
	sky.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_color=Color("#d3e2ef")
	sky.environment.ambient_light_energy=.64
	high.add_child(sky)
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-29.,-105.,0.)
	sun.light_color=Color("#ffedcf")
	sun.light_energy=1.13
	high.add_child(sun)
	camera=Camera3D.new()
	high.add_child(camera)
	camera.fov=58.0
	camera.make_current()
	var side:Vector3=bridge._side
	var from:Vector3=bridge.route_point(.31)
	var horizon:Vector3=bridge.route_point(.67)
	camera.look_at_from_position(from+side*.49+Vector3.UP*1.42,horizon-side*.29+Vector3.UP*.33)
	await shot("bridge-relief")
	for tag in ["Plank","Wood Edge","Frame","Red"]:
		var mm:=bridge.get_node(tag) as MultiMeshInstance3D
		var mat:=mm.material_override as ShaderMaterial
		assert(mat.get_shader_parameter("grain_detail")!=null and mat.get_shader_parameter("relief")>.7)
		mat.set_shader_parameter("relief",0.)
	await shot("bridge-flat-normal")
	for tag in ["Plank","Wood Edge","Frame","Red"]:
		var mm:=bridge.get_node(tag) as MultiMeshInstance3D
		var mat:=mm.material_override as ShaderMaterial
		mat.set_shader_parameter("relief",{"Plank":.95,"Wood Edge":1.25,"Frame":.95,"Red":.82}[tag])
	camera.look_at_from_position(bridge.route_point(.26)-side*13.0+Vector3.UP*6.3,
		bridge.route_point(.64)+Vector3.UP*1.15)
	await shot("windbridge-and-galleries")
	quit()


func shot(name_: String) -> void:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(output.path_join(name_+".png"))==OK)
	print("SPIRES FINISH VIEW: ",name_)
