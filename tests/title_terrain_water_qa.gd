extends SceneTree
var passed := 0
var failed := 0
func _initialize() -> void: run.call_deferred()
func check(ok: bool, label: String) -> void:
	if ok: passed += 1; print("PASS ",label)
	else: failed += 1; push_error(label)
func run() -> void:
	var title = load("res://scripts/cliffside_title.gd").new()
	var start := Time.get_ticks_msec()
	root.add_child(title)
	print("Title setup milliseconds: ",Time.get_ticks_msec()-start)
	await process_frame
	await physics_frame
	var land: Node3D = title.find_child("ContinuousTitleHill",true,false)
	var grid = title._summit_land.g
	check(land.get_meta("land") == title._summit_land and land.get_node("Ground").get_child_count()>1,"active title ground is a real LandMaker mesh and matching collision")
	check(title._peak_ground.shader.resource_path == "res://shaders/land.gdshader","native land shader is the actual summit surface")
	check(grid.h.size()>20000 and grid.layer("snow").size()==grid.h.size(),"native ground height and snow layers are populated")
	var space = title._camera.get_world_3d().direct_space_state
	for p: Vector2 in [Vector2(-.5,3.0),Vector2(6.4,3.4),Vector2(3.3,1.16),Vector2(2.0,2.14),Vector2(7.0,3.0)]:
		var y: float = title._hill_height(p.x,p.y)
		var at: Vector3 = title._title_world.to_global(Vector3(p.x,y,p.y))
		var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP*2.0,at-Vector3.UP*2.0))
		check(not hit.is_empty() and absf(hit.position.y-at.y)<.045,"collider follows perch/hero height at "+str(p))
	var stream: MeshInstance3D = title.find_child("OneForegroundCreek",true,false)
	var material: ShaderMaterial = stream.mesh.surface_get_material(0)
	check(material.shader.resource_path=="res://shaders/running_water.gdshader" and material.get_shader_parameter("waves") != null and material.get_shader_parameter("foam_tex") != null,"actual shared liquid water shader and simulated wave and foam maps")
	var arrays: Array = stream.mesh.surface_get_arrays(0)
	check(arrays[Mesh.ARRAY_TEX_UV2].size()==840 and arrays[Mesh.ARRAY_COLOR].size()==840,"metre-scale flow, speed, depth and shore mesh data present")
	var max_depth := 0.0
	for x in [0.0,2.0,4.0,6.0,8.0]:
		var center: float = title._creek_z(x)
		var y: float = title._creek_y(x)
		var half: float = title._creek_width(x)
		var depth: float = y-title._hill_height(x,center)
		max_depth=maxf(max_depth,depth)
		check(depth>.12 and title._hill_height(x,center+half+.45)>y,"wet creek center and dry bank at x="+str(x))
	check(max_depth>.20 and title._creek_y(-8.)>title._creek_y(14.),"continuous downhill water, not a flat blue strip")
	var glyphs: Array = title.find_child("SummitTitleLetters",true,false).get_children()+title.find_child("SummitLowerLetters",true,false).get_children()
	check(glyphs.size()==29,"all 29 original readable, independent sculpted glyphs retained")
	var stone: ShaderMaterial = glyphs[0].mesh.surface_get_material(0)
	check(stone.get_shader_parameter("maker_stone")==title._peak_ground.get_shader_parameter("close") and stone.get_shader_parameter("maker_ground")==title._peak_ground.get_shader_parameter("ground"),"letters visibly use shared natural stone and ledge-snow texture sources")
	check(title._title_world.global_position.length()>1000.,"shared ripple and tread coordinates remote from playable world")
	var liquid = load("res://scripts/liquid/liquid.gd").one()
	var old_count: int = liquid._count
	title._shot_clock=0.0; title._next_ice_ring=0.0; title._creek_step(.1)
	check(liquid._count>old_count,"drifting ice sends a real liquid ripple")
	title.queue_free(); await process_frame
	print("TITLE TERRAIN/WATER ",passed,"/",passed+failed)
	quit(1 if failed>0 else 0)
