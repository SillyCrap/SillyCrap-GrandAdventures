extends SceneTree
## Checks the production materials and optional matched close-up.
func _initialize()->void:
	run.call_deferred()

func run()->void:
	var cloud=load("res://scripts/cloud_dock.gd").new()
	var bear=load("res://scripts/bear_wharf.gd").new()
	var crag=load("res://scripts/bear_crag.gd").new()
	root.add_child(cloud.build(Vector3(53.,32.,-76.),Vector3(53.,35.,-86.)))
	root.add_child(bear.build(null))
	root.add_child(crag.build(Vector3(0.,60.,-1010.)))
	var materials:Array[StandardMaterial3D]=[cloud._iron,cloud._trim,cloud._rope,bear.snow,crag._shade]
	for m in materials:
		assert(m.albedo_texture!=null and m.normal_texture!=null and m.normal_enabled)
		assert(m.normal_scale>.4 and m.uv1_triplanar)
	assert(bear.snow.roughness_texture!=null)
	assert(crag._cavity.albedo_texture==null and crag._cavity.shading_mode==BaseMaterial3D.SHADING_MODE_UNSHADED)
	assert(cloud.dock.find_children("*","CollisionShape3D",true,false).size()>1)
	assert(bear.find_children("*","CollisionShape3D",true,false).size()>15)
	print("HARBOR FINISH PASS: five previously blank finishes, mapped normals, preserved cavity and route colliders")
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()!="headless" and not args.is_empty():
		var env:=Environment.new()
		env.background_mode=Environment.BG_COLOR
		env.background_color=Color("#b0c5d9")
		env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color=Color("#d9e4f7")
		env.ambient_light_energy=.69
		var sky:=WorldEnvironment.new()
		sky.environment=env
		root.add_child(sky)
		var sun:=DirectionalLight3D.new()
		sun.rotation_degrees=Vector3(-31,-47,0)
		root.add_child(sun)
		var cam:=Camera3D.new()
		cam.fov=60.
		root.add_child(cam)
		root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
		root.size=Vector2i(960,540)
		cam.look_at_from_position(Vector3(52.85,32.95,-74.4),Vector3(52.12,32.50,-75.86))
		await shot(args[0],"cloud-dock-after")
		cam.look_at_from_position(Vector3(-47.3,194.50,-942.5),Vector3(-42.45,192.86,-941.1))
		await shot(args[0],"bear-wharf-after")
		cam.look_at_from_position(Vector3(42.,253.,-855.),Vector3(0.,260.,-981.))
		await shot(args[0],"bear-crag-after")
	quit()

func shot(path:String,id:String)->void:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(path.path_join(id+".png"))==OK)
	print("HARBOR VIEW ",id)
