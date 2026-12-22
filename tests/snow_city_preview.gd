extends SceneTree
## In-engine crop of the real native terrain and the actual camp builder.
## Deliberately excludes the giant neighboring Main scene to make previews
## possible in a software-rendering environment.
func _initialize()->void:run.call_deferred()
func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless":quit(1);return
	root.size=Vector2i(1000,720) if "--forest" in args else Vector2i(1280,860)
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
	if "--forest" in args:
		# Exact production forest/park only, scoped to avoid retaining
		# all 64 distant guild blocks on a software GPU.
		city.terrain=high
		if "--legacy-forest" in args:city.set_meta("legacy_forest_preview",true)
		city.body=StaticBody3D.new();city.add_child(city.body)
		city.snow.albedo_color=Color("#e3eaf1");city.snow.roughness=.88
		city._park();city._monk_grove()
		city.batch.install(city,"ForestAndParkActualProduction")
	else:city.build(high)
	level.add_child(city)
	var locals=load("res://scripts/snow_city_locals.gd")
	for i in city.vendor_spots.size():
		var k:=posmod(i*5,locals.MODELS.size())
		var m:Node3D=(load("res://assets/models/folk/%s.glb"%locals.MODELS[k]) as PackedScene).instantiate()
		m.scale=Vector3.ONE*locals.HEIGHTS[k];m.position=city.vendor_spots[i][1];level.add_child(m)
	for district in (0 if "--forest" in args else plan.DISTRICTS.size()):
		var row:Array=plan.DISTRICTS[district]
		for k in 10:
			var idx:=posmod(k+district*4,locals.MODELS.size())
			var m:Node3D=(load("res://assets/models/folk/%s.glb"%locals.MODELS[idx]) as PackedScene).instantiate()
			m.scale=Vector3.ONE*locals.HEIGHTS[idx];var q:Vector3=row[k%row.size()];q.x+=sin(k*31.)*.58;q.z+=cos(k*21.)*.48;q.y=high.land_face_y(q.x,q.z);m.position=q;level.add_child(m)
	# Stage the actual five rig types at their production forest stops.
	for i in 5:
		var path:="res://assets/models/stiffles.glb" if i%2==0 else "res://assets/models/folk/ram.glb"
		var m:Node3D=(load(path) as PackedScene).instantiate()
		m.scale=Vector3.ONE*(1.04+float(i%3)*.06);var q:Vector3=plan.FOREST_ROUTE[i*2];q.y=high.land_face_y(q.x,q.z);m.position=q;level.add_child(m)
	for j in city.meditation_spots.size():
		var at:Vector3=city.meditation_spots[j]
		var n=load("res://scripts/npc.gd").new().setup({"name":["Brother Cedar","Brother Frost","Sister Willow","Novice Plum"][j],"role":"dockhand","model":"goat" if j%2==0 else "llama","height":1.06 if j%2==0 else 1.38,"at":at,"voice":"ram","speed":.4,"roam":0.},null)
		level.add_child(n);n.position=at;n.set_physics_process(false);n.set_process(false)
		n.model_root.rotation.y=0. if j<2 else PI
		if n.anim and n.anim.has_animation("sit"):
			n.anim.play("sit");n.anim.seek(.35+float(j)*.13,true)
	var camera:=Camera3D.new();level.add_child(camera)
	var shots:=[
		[Vector3(161.,162.,-254.),Vector3(40.,59.,-373.),54.,"Three Lantern City - four tier overview.png"],
		[Vector3(45.,208.,-304.),Vector3(39.,59.,-373.),57.,"Three Lantern City - four street plan.png"],
		[Vector3(116.,52.,-330.),Vector3(89.,50.,-325.),62.,"Three Lantern City - lower sidewalk.png"],
		[Vector3(79.,65.,-365.),Vector3(43.,58.,-373.),57.,"Three Lantern City - contour shops.png"],
		[Vector3(-4.,72.,-349.),Vector3(-15.,62.5,-361.),65.,"Three Lantern City - willow park.png"],
		[Vector3(-25.,80.,-436.),Vector3(-27.,73.,-423.),66.,"Three Lantern City - monk forest.png"]
	]
	var halls:Array=city.blocks.filter(func(b):return b.stair and b.district==0)
	if not halls.is_empty():
		var hall:Node3D=halls[0]
		shots.append([hall.to_global(Vector3(0.,1.65,hall.d*.5-.22)),hall.to_global(Vector3(.6,1.52,-hall.d*.24)),72.,"Three Lantern City - real guild foyer.png"])
	if not city.links.is_empty():
		var link:Dictionary=city.links[0]
		var at:Vector3=link.upper_from.lerp(link.upper_to,.5)+Vector3.UP*1.52
		shots.append([at,link.b.to_global(Vector3(0.,2.95+1.2,0.)),70.,"Three Lantern City - connected sky gallery.png"])
	if "--forest" in args:
		shots=[
			[Vector3(-122.,141.,-397.),Vector3(-43.,73.,-447.),56.,"Stiffles Monk Forest - mountain overview.png"],
			[Vector3(-43.,70.,-405.),Vector3(-43.,71.,-418.),63.,"Stiffles Monk Forest - wooded approach.png"],
			[Vector3(-76.,78.,-458.),Vector3(-66.,77.,-462.),65.,"Stiffles Monk Forest - rolling cedar trail.png"],
			[Vector3(-59.,82.,-461.),Vector3(-54.,79.,-453.),67.,"Stiffles Monk Forest - Cedar Rest.png"],
			[Vector3(-14.,65.,-363.),Vector3(-19.4,62.6,-360.),65.,"Willow Lantern Park - meditation circle.png"]
		]
	if "--tree-check" in args:
		# Identical native crop before/after; report engine geometry,
		# draw counts and software-render elapsed time after warmup.
		shots=[shots[0],shots[2],shots[3]]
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
