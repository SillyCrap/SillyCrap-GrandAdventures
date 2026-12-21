extends SceneTree
## Cropped production builders and surveyed terrain, for rendering without
## loading all the towns and pets at once. Never call these full map shots.
var out:String
var camera:Camera3D
var sun:DirectionalLight3D

func _initialize()->void:
	run.call_deferred()

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless":
		quit(2)
		return
	out=args[0]
	seed(49)
	root.size=Vector2i(960,540)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	var env:=WorldEnvironment.new()
	env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR
	env.environment.background_color=Color("#a2b5cf")
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_sky_contribution=0.
	env.environment.ambient_light_color=Color("#a3b5d1")
	env.environment.ambient_light_energy=.54
	env.environment.fog_enabled=true
	env.environment.fog_density=.006
	env.environment.fog_light_color=Color("#a7b9ce")
	root.add_child(env)
	sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-25.,48.,0.)
	sun.light_color=Color("#ffdbc1")
	sun.light_energy=1.11
	root.add_child(sun)
	camera=Camera3D.new()
	root.add_child(camera)
	var stage:=Node3D.new()
	root.add_child(stage)
	var field=load("res://scripts/terrain.gd").new()
	field.floors=[[-20.,-14.,20.,64.,0.],[44.,-70.,66.,-48.5,32.]]
	field.noise=FastNoiseLite.new()
	field.noise.seed=9
	field.noise.frequency=.018
	field.noise.fractal_octaves=4
	load("res://scripts/river.gd").levels(field._raw_height)
	stage.add_child(surface(field,Rect2(39.,-78.,41.,37.)))
	var cloud:Node3D=load("res://scripts/cloud_dock.gd").new().build(Vector3(58,32.15,-79),Vector3(4,13.,-171.))
	stage.add_child(cloud)
	var dock:=cloud.get_node("GoldRoofDispatchHall") as Node3D
	var pane:=dock.get_node("ParallaxRoomPanes") as MeshInstance3D
	var finish:ShaderMaterial=pane.material_override
	finish.set_shader_parameter("activity_preview",0.)
	RenderingServer.global_shader_parameter_set(&"window_dusk",.78)
	await shot("Cloud Dock - Dispatch Hall",Vector3(55.35,36.1,-67.85),dock.global_position+Vector3(.45,1.68,-.17),52.)
	finish.set_shader_parameter("activity_preview",8.25)
	await close("Cloud Dock - Dispatcher and Ferry Chart",pane)
	stage.queue_free()
	field.free()
	await process_frame
	stage=Node3D.new()
	root.add_child(stage)
	var high=load("res://scripts/high_mountain.gd").new()
	var heights:=PackedFloat32Array()
	high.w=int((high.X1-high.X0)/high.STEP)+1
	high.d=int((high.Z1-high.Z0)/high.STEP)+1
	heights.resize(high.w*high.d)
	for j in range(int((-978.-high.Z0)/high.STEP),int((-902.-high.Z0)/high.STEP)+2):
		for i in range(int((-79.-high.X0)/high.STEP),int((25.-high.X0)/high.STEP)+2):
			heights[j*high.w+i]=high.height_at(high.X0+i*high.STEP,high.Z0+j*high.STEP)
	high.heights=heights
	stage.add_child(surface(high,Rect2(-72.,-970.,84.,61.)))
	var bear:Node3D=load("res://scripts/bear_wharf.gd").new().build(high)
	stage.add_child(bear)
	var refuge:=bear.find_child("ParallaxRoomPanes",true,false) as MeshInstance3D
	var pos:=refuge.global_position
	sun.rotation_degrees=Vector3(-25.,-19.,0.)
	RenderingServer.global_shader_parameter_set(&"window_dusk",.90)
	finish.set_shader_parameter("activity_preview",0.)
	await shot("Bear Wharf - Summit Refuge",pos+Vector3(-4.95,3.85,-6.45),pos+Vector3(-.13,1.63,.63),56.)
	finish.set_shader_parameter("activity_preview",8.85)
	await close("Bear Wharf - Bear and Kettle",refuge,.58)
	stage.queue_free()
	high.free()
	await process_frame
	stage=Node3D.new()
	root.add_child(stage)
	var land=load("res://scripts/terrain.gd").new()
	land.floors=[[-20.,-14.,20.,64.,0.]]
	land.noise=FastNoiseLite.new()
	land.noise.seed=9
	land.noise.frequency=.018
	land.noise.fractal_octaves=4
	load("res://scripts/river.gd").levels(land._raw_height)
	land.w=int((land.X1-land.X0)/land.STEP)+1
	land.d=int((land.Z1-land.Z0)/land.STEP)+1
	var camp_heights:=PackedFloat32Array()
	camp_heights.resize(land.w*land.d)
	for j in range(99,119):
		for i in range(72,93):
			camp_heights[j*land.w+i]=land.height_at(land.X0+i*land.STEP,land.Z0+j*land.STEP)
	land.heights=camp_heights
	stage.add_child(surface(land,Rect2(-38.,19.,47.,37.)))
	var camp=load("res://scripts/chick_camp.gd").new()
	camp.position=camp.ENTRY
	stage.add_child(camp)
	camp._yard(land)
	camp._roost()
	camp.frame.install(camp,"Palisade")
	var roost:=camp.get_node("ParallaxRoomPanes") as MeshInstance3D
	var light:=camp.get_node("RoostLamplight") as OmniLight3D
	load("res://scripts/visual/dusk_spill.gd").apply(self,.88)
	assert(light.light_energy>.80)
	RenderingServer.global_shader_parameter_set(&"window_dusk",.88)
	sun.rotation_degrees=Vector3(-30.,30.,0.)
	finish.set_shader_parameter("activity_preview",8.50)
	var loc:Vector3=camp.position+camp.DOOR
	await shot("Chick Camp - Roost Entrance",loc+Vector3(5.,4.35,7.58),loc+Vector3(0.,1.26,.36),54.)
	await close("Chick Camp - Salute Window",roost,.455)
	finish.set_shader_parameter("activity_preview",-1.)
	land.free()
	quit()

func surface(field, area:Rect2)->MeshInstance3D:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const STEP := .95
	var cols:=ceili(area.size.x/STEP)+1
	var rows:=ceili(area.size.y/STEP)+1
	for j in rows:
		for i in cols:
			var p:=area.position+Vector2(i*STEP,j*STEP)
			st.set_color(Color(0.,0.,0.,0.))
			st.add_vertex(Vector3(p.x,field.height_at(p.x,p.y),p.y))
	for j in rows-1:
		for i in cols-1:
			var v:=j*cols+i
			for index in [v,v+1,v+cols,v+1,v+cols+1,v+cols]:
				st.add_index(index)
	st.generate_normals()
	var land:=MeshInstance3D.new()
	land.mesh=st.commit()
	land.material_override=load("res://scripts/terrain.gd").land_material()
	return land

func close(label:String,pane:MeshInstance3D,side:=.44)->void:
	var data:=pane.mesh.surface_get_arrays(0)
	var vn:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
	var vv:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var at:=Vector3.ZERO
	for i in 6:
		at+=pane.to_global(vv[i])/6.
	var outward:Vector3=pane.global_basis*vn[0]
	await shot(label,at+outward*1.66+outward.cross(Vector3.UP)*side,at,50.)

func shot(label:String,eye:Vector3,at:Vector3,fov_:float)->void:
	camera.fov=fov_
	camera.look_at_from_position(eye,at)
	for j in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(out.path_join(label+".png"))==OK)
	print("HARBOR CROP ",label)
