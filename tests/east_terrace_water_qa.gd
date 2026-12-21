extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var terrace_type: Script=load("res://scripts/terraces.gd")
	var level: Node3D=load("res://scripts/level.gd").new()
	root.add_child(level)
	level._materials()
	level.snow_ground=load("res://scripts/snow_ground.gd").new()
	level.add_child(level.snow_ground)
	terrace_type.lay(level)
	var terraces: Node3D=terrace_type.new()
	level.add_child(terraces)
	# Same production surface builders; no need to generate the mountain to
	# verify which material is installed at every type of downstream node.
	for i in 4:
		terraces._fall(Vector3(70.0-i*7.5,17.0-i*3.5,33.0),13.5-i*3.5,2.5,true)
	for i in 5:
		var lip:=Vector3(70.0-i*7.5,17.0-i*3.5,33.0)
		terraces._spillway([lip+Vector3(6.0,.05,0),lip+Vector3.UP*.05],[.55,1.2])
	terraces._fall(Vector3(34.0,5.0,63.0),2.0,1.1,false)
	var visible: Node3D=load("res://scripts/terrace_meltwater_readable.gd").new()
	level.add_child(visible)
	visible.install(level)
	visible.active(true)
	var horizontal: Node3D=load("res://scripts/terrace_shallow_water.gd").new()
	level.add_child(horizontal)
	horizontal.install(terraces,visible.stone_beds)
	horizontal.active(true)
	var curtain=load("res://scripts/terrace_water_curtain.gd").new()
	curtain.install(terraces)
	curtain.active(true)
	assert(horizontal.surfaces.size()==9)
	assert(curtain.curtains.size()==5)
	var pools:=0
	for mat in horizontal.finishes:
		if mat.get_shader_parameter("pool"):
			pools+=1
	assert(pools==4)
	assert(curtain.curtains[0].get_instance_shader_parameter("pool_impact")==true)
	assert(curtain.curtains[-1].get_instance_shader_parameter("pool_impact")==false)
	assert(horizontal.bed==visible.stone_beds)
	assert(horizontal.finish_bed.get_shader_parameter("packed_relief")!=null)
	var optics: Script=load("res://scripts/surface_optics.gd")
	optics.apply(true)
	for mat in horizontal.finishes:
		assert(mat.shader.code.contains("hint_screen_texture"))
		assert(mat.shader.code.contains("textureLod(river_scene"))
	assert(not curtain.finish.shader.code.contains("hint_screen_texture"))
	optics.apply(false)
	for mat in horizontal.finishes:
		assert(not mat.shader.code.contains("hint_screen_texture"))
	horizontal.active(false)
	curtain.active(false)
	for i in horizontal.surfaces.size():
		assert(horizontal.surfaces[i].material_override==horizontal.originals[i])
	for i in curtain.curtains.size():
		assert(curtain.curtains[i].material_override==curtain.previous[i])
	print("EAST TERRACE WATER PASS: all 5 spillways, 4 catchpools, 4 pool falls plus drain; refraction toggle and reversible finishes")
	level.free()
	quit()
