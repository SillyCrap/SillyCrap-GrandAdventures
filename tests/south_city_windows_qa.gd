extends SceneTree
## Builds the exact two strips attached to Lantern Town, not the main
## plaza: the ten playable-lane fronts and the distant six-tier city.
func _initialize()->void:
	run.call_deferred()

func run()->void:
	var level=load("res://scripts/level.gd").new()
	level._materials()
	level.snow_ground=load("res://scripts/snow_ground.gd").new()
	level.add_child(level.snow_ground)
	root.add_child(level)
	var town=load("res://scripts/town_ext.gd").new()
	town.level=level
	level.add_child(town)
	town._street()
	town._skyline()
	assert(town.shophouses.size()==10)
	var near_count:=0
	for shop:Node3D in town.shophouses:
		assert(shop.has_node("RecessedClosedGlass") and shop.has_node("SharedClosedInterior"))
		near_count+=int(shop.get_node("RecessedClosedGlass").mesh.surface_get_array_len(0)/6.)
	var district:=town.get_node("FarSouthSkyline") as MultiMeshInstance3D
	var galleries:=town.get_node("SouthCityTowerInteriors") as MeshInstance3D
	var marker:=0
	for tint:Color in district.multimesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]:
		if tint.a<.01:marker+=1
	assert(district.multimesh.instance_count>250 and marker>30)
	assert(galleries.mesh.get_surface_count()==1 and district.multimesh.mesh.get_surface_count()==1)
	assert(not district.has_node("CollisionShape3D") and not galleries.has_node("CollisionShape3D"))
	print("SOUTH WINDOW PASS: ",near_count," panes in ten lower-street shops, ",
		district.multimesh.instance_count," instanced houses and five tower galleries")
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless":
		quit()
		return
	root.size=Vector2i(880,495)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	var env:=WorldEnvironment.new()
	env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color("#d5e0ef")
	env.environment.ambient_light_energy=.61
	env.environment.fog_enabled=true
	env.environment.fog_density=.00116
	root.add_child(env)
	var light:=DirectionalLight3D.new()
	root.add_child(light)
	var cam:=Camera3D.new()
	cam.fov=53.
	cam.far=610.
	root.add_child(cam)
	for strip in [["Lower Lantern Street",Vector3(-5.,6.9,15.4),Vector3(1.,1.54,41.)],
			["South Valley City",Vector3(-8.,7.3,70.),Vector3(-1.,-3.8,197.)]]:
		cam.look_at_from_position(strip[1],strip[2])
		for state in 2:
			RenderingServer.global_shader_parameter_set(&"window_dusk",float(state))
			light.rotation_degrees=Vector3(-35 if state==0 else -7,-35 if state==0 else -112,0)
			light.light_energy=1.10 if state==0 else .68
			light.light_color=Color("#fff0d7") if state==0 else Color("#f1a880")
			env.environment.background_color=Color("#aabed3") if state==0 else Color("#ac768d")
			env.environment.fog_light_color=env.environment.background_color
			for i in 2:
				await process_frame
			await RenderingServer.frame_post_draw
			var file:String=strip[0]+(" - Day.png" if state==0 else " - Dusk.png")
			assert(root.get_texture().get_image().save_png(args[0].path_join(file))==OK)
			print("SOUTH WINDOW VIEW ",file)
	quit()
