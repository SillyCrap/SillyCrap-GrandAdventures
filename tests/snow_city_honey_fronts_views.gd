extends SceneTree
## In-engine crop of the real native terrain and the actual camp builder.
## Deliberately excludes the giant neighboring Main scene to make previews
## possible in a software-rendering environment.
func _initialize()->void:run.call_deferred()
func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless":quit(1);return
	root.size=Vector2i(1100,720)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	var level:=Node3D.new();root.add_child(level)
	var env:=WorldEnvironment.new()
	env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR
	env.environment.background_color=Color("#8faac2")
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color("#c0d4e4")
	env.environment.ambient_light_energy=.33
	env.environment.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.environment.tonemap_exposure=.85
	env.environment.tonemap_white=6.0
	env.environment.fog_enabled=true
	env.environment.fog_density=.0020
	env.environment.fog_light_color=Color("#afc2d3")
	level.add_child(env)
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-43,-48,0)
	sun.light_energy=.73
	sun.light_color=Color("#ffe6c6")
	sun.shadow_enabled=true
	level.add_child(sun)
	var high=load("res://scripts/high_mountain.gd").new()
	var plan=load("res://scripts/snow_city_plan.gd")
	high.w=int((high.X1-high.X0)/high.STEP)+1
	high.d=int((high.Z1-high.Z0)/high.STEP)+1
	high.heights.resize(high.w*high.d)
	var x0:=int((-140.-high.X0)/high.STEP)
	var z0:=int((-525.-high.Z0)/high.STEP)
	var cols:=82
	var rows:=64
	for j in rows+1:
		for i in cols+1:
			var x:float=high.X0+(x0+i)*high.STEP
			var z:float=high.Z0+(z0+j)*high.STEP
			high.heights[(z0+j)*high.w+x0+i]=high.height_at(x,z)
	level.add_child(high)
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in rows:
		for i in cols:
			var x:float=high.X0+(x0+i)*high.STEP
			var z:float=high.Z0+(z0+j)*high.STEP
			st.set_color(Color(maxf(high._trail_wear(x,z),plan.ink(Vector2(x,z))),0,0,0))
			st.add_vertex(Vector3(x,high.land_face_y(x,z),z))
	for j in rows-1:
		for i in cols-1:
			var q:=j*cols+i
			for k in [q,q+1,q+cols,q+1,q+cols+1,q+cols]:st.add_index(k)
	st.generate_normals()
	var terrain:=MeshInstance3D.new()
	terrain.mesh=st.commit()
	terrain.material_override=load("res://scripts/terrain.gd").land_material()
	level.add_child(terrain)

	var city=load("res://scripts/snow_city.gd").new()
	city.terrain=high;city.body=StaticBody3D.new();city.add_child(city.body);level.add_child(city)
	city._urban_blocks()
	var shop:Node3D
	for b in city.blocks:
		if b.shop and b.district==0 and b.index%3!=1:shop=b;break
	var near:Array=[]
	for b in city.blocks:
		if b.position.distance_to(shop.position)<25.:near.append(b)
		else:b.free()
	city.blocks=near
	city.batch.install(city,"ActualCityCropFoundations")
	var decor=load("res://scripts/snow_city_honey_fronts.gd").new().build(city);city.add_child(decor)
	for b in city.blocks:
		if not b.shop:continue
		var model:Node3D=load("res://assets/models/folk/rat.glb").instantiate()
		model.scale=Vector3.ONE*.92;model.position=b.transform*b.vendor_at;level.add_child(model)
	env.environment.background_color=Color("#37485d");env.environment.ambient_light_color=Color("#b9b4cb")
	env.environment.ambient_light_energy=.26;env.environment.fog_light_color=Color("#546178")
	sun.light_color=Color("#ffbc82");sun.light_energy=.52
	var camera:=Camera3D.new();level.add_child(camera)
	var shots:=[
		[shop.to_global(Vector3(3.2,1.95,shop.d*.5+6.4)),shop.to_global(Vector3(0.,2.35,shop.d*.5)),57.,"Honey market shop.png"],
		[shop.to_global(Vector3(8.5,2.2,shop.d*.5+9.0)),shop.to_global(Vector3(0.,3.4,shop.d*.5)),64.,"Honey market street.png"],
		[shop.to_global(Vector3(1.5,3.40,shop.d*.5+2.85)),shop.to_global(Vector3(0.,3.10,shop.d*.5+.95)),61.,"Honey eaves.png"]
	]
	for shot in shots:
		camera.fov=shot[2];camera.look_at_from_position(shot[0],shot[1])
		for i in 5:await process_frame
		await RenderingServer.frame_post_draw
		if "--tree-check" in args:
			var samples:Array[float]=[]
			for f in 6:
				var started:=Time.get_ticks_usec()
				await RenderingServer.frame_post_draw
				samples.append((Time.get_ticks_usec()-started)/1000.)
			samples.sort()
			print("FOREST RENDER ",shot[3]," median_ms=",samples[3]," primitives=",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," draw_calls=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		root.get_texture().get_image().save_png(args[0].path_join(shot[3]))
		print("CITY PREVIEW ",shot[3])
	quit(0)
