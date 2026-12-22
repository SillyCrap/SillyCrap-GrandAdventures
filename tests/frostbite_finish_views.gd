extends SceneTree
## Render the unchanged Frostbite geometry with its actual local materials.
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
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(832,468)
	seed(21)
	var high = load("res://scripts/high_mountain.gd").new()
	high.w=int((high.X1-high.X0)/high.STEP)+1
	high.d=int((high.Z1-high.Z0)/high.STEP)+1
	high.heights.resize(high.w*high.d)
	for j in high.d:
		for i in high.w:
			var x:float=high.X0+i*high.STEP
			var z:float=high.Z0+j*high.STEP
			if x>=-159. and x<=-36. and z>=-843. and z<=-696.:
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
		if at.x < -152. or at.x > -43. or at.z < -835. or at.z > -704.:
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
	var towns=load("res://scripts/climb_towns.gd").new()
	high.add_child(towns)
	towns._monastery(towns._pad("monastery"),high)
	assert(towns.houses.size()==5 and towns.wheels.size()==6 and towns.bell!=null)
	var court:=towns.get_node("BentCloisterCourt") as MeshInstance3D
	assert(court.material_override.get_shader_parameter("relief_map")!=null)
	var sky:=WorldEnvironment.new()
	sky.environment=Environment.new()
	sky.environment.background_mode=Environment.BG_COLOR
	sky.environment.background_color=Color("#a8bfd2")
	sky.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_color=Color("#d5e0ea")
	sky.environment.ambient_light_energy=.68
	high.add_child(sky)
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-32,-45,0)
	sun.light_color=Color("#ffe4c1")
	sun.light_energy=1.08
	high.add_child(sun)
	camera=Camera3D.new()
	high.add_child(camera)
	camera.fov=57
	camera.make_current()
	if args.size()>1 and args[1]=="bell":
		var bell:Node3D=towns.bell
		var at:=bell.global_position
		bell.set_physics_process(false)
		var eye:=at+Vector3(.61,1.51,4.06)
		var target:=at+Vector3(0.,2.12,.10)
		var probe:=bell.get_node("CourtyardBronzeReflection") as ReflectionProbe
		var shell:=bell.get_node("Hang/HollowCastBronze") as MeshInstance3D
		assert(probe.update_mode==ReflectionProbe.UPDATE_ONCE and not probe.enable_shadows)
		assert((probe.cull_mask&shell.layers)==0 and (probe.reflection_mask&shell.layers)!=0)
		assert((probe.cull_mask&court.layers)!=0 and (probe.reflection_mask&court.layers)==0)
		probe.hide()
		await shot("bell-without-courtyard-reflection",eye,target)
		probe.show()
		for i in 16:
			await RenderingServer.frame_post_draw
		await shot("courtyard-bell",eye,target)
		quit()
		return
	var hall:=towns.houses[0] as Node3D
	if args.size()>1 and args[1]=="hall":
		await shot("Frostbite - open temple entrance",hall.to_global(Vector3(.12,1.85,7.0)),hall.to_global(Vector3(0,1.62,1.5)))
		await shot("Frostbite - honey offering hall",hall.to_global(Vector3(0,1.59,3.0)),hall.to_global(Vector3(0,1.18,-2.18)))
		await shot("Frostbite - interior towards court",hall.to_global(Vector3(2.20,1.55,-.8)),hall.to_global(Vector3(-.6,1.4,3.45)))
		quit()
		return
	await shot("frostbite-reopened-overview",Vector3(-127.,207.,-735.),Vector3(-82.,188.,-769.))
	await shot("frostbite-pilgrim-gate",Vector3(-105.,high.land_face_y(-105.,-780.)+3.1,-780.),Vector3(-90.,188.,-766.))
	await shot("cloister-approach",Vector3(-70.2,high.land_face_y(-70.2,-760.3)+2.25,-760.3),
		hall.global_position+Vector3(0,1.3,0))
	await shot("cloister-court",Vector3(-82.2,high.land_face_y(-82.2,-764.6)+1.85,-764.6),
		Vector3(-78.0,high.land_face_y(-78.,-768.4)+.36,-768.4))
	quit()


func shot(name_:String, eye:Vector3, target:Vector3) -> void:
	camera.look_at_from_position(eye,target)
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(output.path_join(name_+".png"))==OK)
	print("FROSTBITE FINISH VIEW: ",name_)
