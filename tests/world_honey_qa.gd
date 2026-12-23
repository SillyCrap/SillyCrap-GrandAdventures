extends SceneTree
## Native regional fixtures, plus campaign coverage checks in headless mode.
const OPTICS := "res://shaders/world_honey_optics.gdshaderinc"
var camera: Camera3D

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	if DisplayServer.get_name()=="headless":
		await campaign()
	else:
		assert(not OS.get_cmdline_user_args().is_empty())
		await captures(OS.get_cmdline_user_args()[0])
	quit()

func campaign() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true
	root.add_child(game)
	current_scene=game
	while game.pause==null or not game.is_processing():
		await process_frame
	for i in 4:
		await physics_frame
	var sections := {
		"CaveSideHoney_0": "Cave pool",
		"WaxEdgeDrops_0": "Cave droplets",
		"AmberSplit": "Honeyvein channel",
		"AmberDripFromOre": "Honeyvein drip",
		"SpiresGroundedHoneyRibbon": "The Spires curtain",
	}
	for label: String in sections:
		var surface := game.find_child(label,true,false) as GeometryInstance3D
		assert(surface!=null, "Missing "+sections[label])
		var finish := surface.material_override as ShaderMaterial
		if finish == null and surface is MeshInstance3D and surface.mesh!=null:
			finish = surface.get_active_material(0) as ShaderMaterial
		if finish == null or not OPTICS in finish.shader.code:
			push_error(sections[label]+" has the old finish")
			quit(4)
			return
	var falls: Array[Node] = game.find_children("SpiresGroundedHoneyRibbon","MeshInstance3D",true,false)
	assert(falls.size()==2 and falls[0].material_override==falls[1].material_override)
	var river = game.level.find_children("*","MeshInstance3D",true,false).filter(
		func(m): return m.material_override is ShaderMaterial and "water_surface" in m.material_override.shader.resource_path)
	for water: MeshInstance3D in river:
		assert(not OPTICS in water.material_override.shader.code)
	var fx = load("res://scripts/water_fx.gd").new()
	fx.kind = "water"
	var water_rings: ShaderMaterial = fx._spread_material()
	assert(water_rings.get_shader_parameter("water_foam")==true)
	assert(is_equal_approx(water_rings.get_shader_parameter("thick"),.043))
	fx.free()
	print("WORLD HONEY CAMPAIGN PASS: ",sections.size()," live surface families and both Spires curtains")
	game.queue_free()
	await process_frame

func captures(out: String) -> void:
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(1280,720)
	var we := WorldEnvironment.new()
	we.environment=Environment.new()
	we.environment.background_mode=Environment.BG_COLOR
	we.environment.background_color=Color("#5f5751")
	we.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color=Color("#e4d1c0")
	we.environment.ambient_light_energy=.31
	root.add_child(we)
	camera=Camera3D.new()
	camera.fov=55.0
	camera.set_cull_mask_value(2,true)
	root.add_child(camera)
	camera.make_current()
	var valley = load("res://scripts/valley.gd").new()
	root.add_child(valley)
	valley._cavern()
	var cave: Node3D = valley.cave_chamber
	var falls := cave.find_children("HoneyDownTheWall*","Node3D",true,false)
	assert(falls.size()>=8,"honey runs down the Queen's walls in many places")
	var pool := falls[0].get_child(0) as MeshInstance3D
	var middle := pool.get_aabb().get_center()
	var toward: Vector3 = (-middle*Vector3(1,0,1)).normalized()
	camera.look_at_from_position(cave.to_global(middle+toward*7.0),cave.to_global(middle))
	await check_motion(out,"Bee Cave - Amber Falls.jpg",pool,"honey_light.gdshaderinc")
	valley.queue_free()
	await process_frame

	var mine = load("res://scripts/jade_honeyvein_lower.gd").new().build()
	root.add_child(mine)
	var channel := mine.get_node("AmberSplit") as MeshInstance3D
	var local_aim := Vector3(-32.5,-.13,-3.05)
	var torch := OmniLight3D.new()
	torch.position=mine.to_global(local_aim+Vector3(0,3.7,1.8))
	torch.light_color=Color("#ffcf9b")
	torch.light_energy=1.7
	torch.omni_range=20.0
	root.add_child(torch)
	camera.look_at_from_position(mine.to_global(local_aim+Vector3(7.6,3.2,6.7)),
		mine.to_global(local_aim+Vector3(-3.3,0.0,0.0)))
	await check_motion(out,"Honeyvein - Lower Channel.jpg",channel)
	torch.queue_free()
	mine.queue_free()
	await process_frame


func check_motion(out: String, file: String, target: MeshInstance3D, optics := OPTICS) -> void:
	assert(target!=null)
	var mat := target.material_override as ShaderMaterial
	assert(mat!=null and optics in mat.shader.code)
	await frames()
	var clean := root.get_texture().get_image()
	await frames()
	var later := root.get_texture().get_image()
	var changed := 0
	for y in range(0,clean.get_height(),4):
		for x in range(0,clean.get_width(),4):
			var a := clean.get_pixel(x,y)
			var b := later.get_pixel(x,y)
			if (absf(a.r-b.r)+absf(a.g-b.g)+absf(a.b-b.b))>.022:
				changed+=1
	assert(changed>35,"No animated detail in "+file)
	assert(clean.save_jpg(out.path_join(file),.95)==OK)
	print("WORLD HONEY RENDER PASS: ",file," (",changed," visibly moving samples)")

func frames() -> void:
	for i in 7:
		await process_frame
	await RenderingServer.frame_post_draw
