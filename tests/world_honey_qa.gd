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
		"AmberBasin1": "Honey Bog basin",
		"ThinAmberSeep": "Honey Bog feeder",
		"HoneyRiverFromCave": "Cave to bog outflow",
		"Honey in the Fractures": "Cave exterior",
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
	var fall := cave.find_child("HoneyOverflowFromLedge_0",true,false) as Node3D
	var pool := cave.find_child("CaveSideHoney_0",true,false) as MeshInstance3D
	var anchor: Vector3 = valley.CAVE
	var aim := fall.position
	camera.look_at_from_position(Vector3(aim.x,anchor.y+2.8,aim.z).lerp(anchor+Vector3.UP*2.8,.55)+Vector3(1.8,0,0),
		Vector3(aim.x,anchor.y+2.5,aim.z))
	await check_motion(out,"Bee Cave - Amber Falls.jpg",pool)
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

	# Actual bog basin builder, with a deliberately plain lighting stage.
	var bog = load("res://scripts/honey_bog.gd").new()
	root.add_child(bog)
	bog.y=bog.SURFACE-.051
	var shore := PackedFloat32Array()
	for i in bog.SHORE_SAMPLES:
		var t := TAU*float(i)/float(bog.SHORE_SAMPLES)
		shore.append(4.0+.28*sin(t*3.0)+.16*cos(t*5.0))
	bog._amber_basin(Vector3(0,0,4),0,load("res://scripts/bog_atmosphere.gd").pool_material(),shore)
	var basin := bog.get_node("AmberBasin1") as MeshInstance3D
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size=Vector2(18,18)
	ground.mesh=plane
	ground.position=Vector3(0,-.22,0)
	ground.material_override=load("res://scripts/mats.gd").stone()
	root.add_child(ground)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-35,-31,0)
	sun.light_color=Color("#fff1d3")
	sun.light_energy=.92
	root.add_child(sun)
	camera.look_at_from_position(Vector3(-5.5,3.2,5.8),Vector3(.0,.03,.0))
	await check_motion(out,"Honey Bog - Basin Material.jpg",basin)

func check_motion(out: String, file: String, target: MeshInstance3D) -> void:
	assert(target!=null)
	var mat := target.material_override as ShaderMaterial
	assert(mat!=null and OPTICS in mat.shader.code)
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
