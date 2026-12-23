extends SceneTree

const ARRIVAL := "res://scripts/bee_latis_arrival.gd"
const ACCESS := preload("res://scripts/bee_latis_view_access.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless":
		await layout()
	else:
		await captures(args[0])
	quit()

func layout() -> void:
	var city:=load(ARRIVAL).new() as Node3D
	city.process_mode=Node.PROCESS_MODE_DISABLED
	root.add_child(city)
	var part:=city.get_node("TieredEavesAndCarvedHoneycomb") as MeshInstance3D
	var layer:=part.mesh.surface_get_arrays(0)
	var colors:PackedColorArray=layer[Mesh.ARRAY_COLOR]
	var count:=[0,0,0,0,0,0]
	for tint in colors:
		var t:=tint.a
		var slot:=0 if t<.12 else (1 if t<.24 else (2 if t<.38 else (3 if t<.53 else (4 if t<.69 else 5))))
		count[slot]+=1
	for n in count:
		assert(n>90,"Missing a live city material family: "+str(count))
	for label in ["CaveFrameAndIslands","TieredEavesAndCarvedHoneycomb","CarvedComb","HoneyFinialsAndLanterns"]:
		var mesh:=city.get_node(label) as MeshInstance3D
		var coat:=mesh.material_override as ShaderMaterial
		assert(coat and coat.get_shader_parameter(&"honey_finish"))
	var fluid := city.get_node("HoneyCascades") as MeshInstance3D
	var uv := fluid.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV] as PackedVector2Array
	var glaze := [0,0]
	for q in uv:
		if q.y >= 15.0:
			glaze[1]+=1
		elif q.y >= 13.0:
			glaze[0]+=1
	assert(city.honey_glazed_homes == 12 and city.honey_glazed_roofs >= 40 and city.honey_glazed_rocks == 36)
	assert(glaze[0] > 3000 and glaze[1] > 1300 and fluid.mesh.get_surface_count()==1)
	print("HONEY DISTRICT GLAZE PASS: ",city.honey_glazed_homes," homes, ",city.honey_glazed_roofs,
		" roof tiers, ",city.honey_glazed_rocks," rocks or islands, ",glaze," translucent mesh samples")
	var stone_mesh := city.get_node("CaveFrameAndIslands") as MeshInstance3D
	var stone_colors := stone_mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR] as PackedColorArray
	var ochre := 0
	for color in stone_colors:
		if color.a > .14 and color.a < .20 and color.r > color.g * 1.4 and color.g > color.b * 1.7:
			ochre += 1
	assert(ochre > 850, "The orange grade should cover both cave shoulders and the lintel")
	assert(city.get_node("CloudSea").get_child(0).material_override.shader.resource_path.ends_with("bee_latis_honey_cloud_sea.gdshader"))
	print("ORANGE CAVE PALETTE PASS: ",ochre," tagged rock vertices")
	assert(city.has_node("HoneyCloudWrap") and city.has_node("HoneycliffMassif"))
	var preview:=load("res://scripts/grand_bee_latis_overlook.gd").new() as Node3D
	assert(not preview.get("honey_city_finish") and preview.get("honey_glazed_homes")==0)
	preview.free()
	print("HONEY CITY MATERIAL PASS: ",count," tagged verts across six opaque finishes; only active city opted in")
	city.queue_free()
	await process_frame

func captures(out: String) -> void:
	Engine.time_scale=.00001
	root.size=Vector2i(1920,1080)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	var game=load("res://scripts/main.gd").new()
	game._environment()
	var stage:=Node3D.new()
	root.add_child(stage)
	for node in game.get_children():
		game.remove_child(node)
		stage.add_child(node)
	game.sun.rotation_degrees=Vector3(-34,-32,0)
	game.sun.light_color=Color("#ffe3ae")
	game.sun.light_energy=1.13
	var city:=load(ARRIVAL).new() as Node3D
	city.process_mode=Node.PROCESS_MODE_DISABLED
	stage.add_child(city)
	var cam:=Camera3D.new()
	cam.fov=54.
	cam.far=140.
	cam.set_cull_mask_value(ACCESS.LAYER,true)
	stage.add_child(cam)
	cam.make_current()
	cam.look_at_from_position(Vector3(.45,2.8,-14.8),Vector3(0.,1.7,-56.5))
	await frames()
	var after:=root.get_texture().get_image()
	var mats: Array[ShaderMaterial]=[]
	for label in ["CaveFrameAndIslands","TieredEavesAndCarvedHoneycomb","CarvedComb","HoneyFinialsAndLanterns"]:
		mats.append(city.get_node(label).material_override)
	for mat in mats:
		mat.set_shader_parameter(&"honey_finish",false)
	await frames()
	var before:=root.get_texture().get_image()
	assert(before.get_size()==after.get_size())
	var count:=0
	# Coarse image samples make the native comparison reproducible.
	for y in range(0,after.get_height(),4):
		for x in range(0,after.get_width(),4):
			var a:=after.get_pixel(x,y)
			var b:=before.get_pixel(x,y)
			if absf(a.r-b.r)+absf(a.g-b.g)+absf(a.b-b.b)>.095:
				count+=1
	assert(count>1800,"Material changes should register from the actual entrance framing.")
	print("HONEY CITY RENDER PASS: ",count," visibly changed sampled pixels")
	assert(before.save_jpg(out.path_join("Bee-latis - Previous Materials.jpg"),.94)==OK)
	assert(after.save_jpg(out.path_join("Bee-latis - Glazed District.jpg"),.94)==OK)
	for mat in mats:
		mat.set_shader_parameter(&"honey_finish",true)
	cam.look_at_from_position(Vector3(-4.1,-2.1,-28.2),Vector3(-2.0,-2.5,-49.5))
	await frames()
	assert(root.get_texture().get_image().save_jpg(out.path_join("Bee-latis - Honey on Homes and Eaves.jpg"),.95)==OK)
	cam.fov=61.0
	cam.look_at_from_position(Vector3(4.9,2.5,-15.0),Vector3(1.2,5.9,7.1))
	await frames()
	assert(root.get_texture().get_image().save_jpg(out.path_join("Bee-latis - Orange Cave Mouth.jpg"),.95)==OK)
	game.free()

func frames()->void:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
