extends SceneTree
## In-engine crop of the real native terrain and the actual camp builder.
## Deliberately excludes the giant neighboring Main scene to make previews
## possible in a software-rendering environment.
func _initialize()->void:run.call_deferred()
func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless":quit(1);return
	root.size=Vector2i(1280,860)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	var level:=Node3D.new();root.add_child(level)
	var env:=WorldEnvironment.new()
	env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR
	env.environment.background_color=Color("#8faac2")
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color("#c0d4e4")
	env.environment.ambient_light_energy=.33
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
	var plan=load("res://scripts/chick_camp_landform.gd")
	high.w=int((high.X1-high.X0)/high.STEP)+1
	high.d=int((high.Z1-high.Z0)/high.STEP)+1
	high.heights.resize(high.w*high.d)
	var x0:=int((-32.-high.X0)/high.STEP)
	var z0:=int((-574.-high.Z0)/high.STEP)
	var cols:=49
	var rows:=54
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
			st.set_color(Color(high._trail_wear(x,z),0,0,0))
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
	var boss=load("res://scripts/npc.gd").new()
	var camp=load("res://scripts/chick_camp.gd").new().build(high,boss)
	level.add_child(camp)
	# Preview the actual imported characters at the same formation marks.
	for i in 11:
		var model:Node3D=(load("res://assets/models/folk/%s.glb"%("cheeks" if i==10 else "chick")) as PackedScene).instantiate()
		model.scale=Vector3.ONE*(.8 if i==10 else .42)
		model.position=plan.ORIGIN+(Vector3(-3.3,0.,2.1) if i==10 else plan.formation(i))
		model.rotation.y=0. if i==10 else PI
		level.add_child(model)
	for trainer:Array in plan.TRAINING.TRAINERS:
		var p:Vector3=trainer[2][0][0]
		var coach:Node3D=(load("res://assets/models/folk/chick.glb") as PackedScene).instantiate()
		coach.scale=Vector3.ONE*float(trainer[1])
		coach.position=p
		level.add_child(coach)
	for gi in plan.TRAINING.SQUADS.size():
		for slot in 10:
			var model:Node3D=(load("res://assets/models/folk/chick.glb") as PackedScene).instantiate()
			model.scale=Vector3.ONE*(.43+float((slot*3+gi)%5)*.026)
			model.position=plan.TRAINING.mark(gi,0,slot)
			model.rotation.y=0.
			level.add_child(model)
	var camera:=Camera3D.new()
	level.add_child(camera)
	camera.fov=53.
	camera.look_at_from_position(Vector3(133,157,-417),Vector3(64,86,-506))
	for i in 5:await process_frame
	await RenderingServer.frame_post_draw
	var first:=args[0].path_join("Cheeks Highland Camp - wide.png")
	root.get_texture().get_image().save_png(first)
	camera.fov=58.
	camera.look_at_from_position(Vector3(65,88.5,-459),Vector3(64,87,-491))
	for i in 4:await process_frame
	await RenderingServer.frame_post_draw
	var second:=args[0].path_join("Cheeks Highland Camp - gate.png")
	root.get_texture().get_image().save_png(second)
	camera.fov=55.
	camera.look_at_from_position(Vector3(134.,118.,-457.),Vector3(104.,86.,-503.))
	for i in 4:await process_frame
	await RenderingServer.frame_post_draw
	var third:=args[0].path_join("Cheeks Highland Camp - obstacle terraces.png")
	root.get_texture().get_image().save_png(third)
	camera.fov=59.
	camera.look_at_from_position(Vector3(65.,190.,-459.),Vector3(65.,84.,-506.))
	for i in 4:await process_frame
	await RenderingServer.frame_post_draw
	var fourth:=args[0].path_join("Cheeks Highland Camp - site overview.png")
	root.get_texture().get_image().save_png(fourth)
	camera.fov=57.
	camera.look_at_from_position(Vector3(33.,96.,-491.),Vector3(21.5,82.5,-481.))
	for i in 4:await process_frame
	await RenderingServer.frame_post_draw
	var fifth:=args[0].path_join("Cheeks Snow Guard - western drill.png")
	root.get_texture().get_image().save_png(fifth)
	camera.fov=55.
	camera.look_at_from_position(Vector3(77.,98.,-524.),Vector3(66.,92.8,-534.5))
	for i in 4:await process_frame
	await RenderingServer.frame_post_draw
	var sixth:=args[0].path_join("Cheeks Ridge Runners - north drill.png")
	root.get_texture().get_image().save_png(sixth)
	print("CAMP PREVIEW ",first," ",second," ",third," ",fourth," ",fifth," ",sixth)
	boss.free()
	quit(0)
