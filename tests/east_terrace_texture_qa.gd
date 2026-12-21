extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var mats: Script=load("res://scripts/mats.gd")
	var terrace_type: Script=load("res://scripts/terraces.gd")
	var level: Node3D=load("res://scripts/level.gd").new()
	root.add_child(level)
	level._materials()
	level.snow_ground=load("res://scripts/snow_ground.gd").new()
	level.add_child(level.snow_ground)
	var original_rock: Material=level.rock_mat
	var child_start:=level.get_child_count()
	terrace_type.lay(level)
	assert(level.rock_mat==original_rock)
	var first_footing := level.get_child(child_start) as StaticBody3D
	var n_rock := 0
	for n in first_footing.get_children():
		if n is MeshInstance3D:
			assert(n.material_override==mats.east_terrace_face(n.mesh is BoxMesh))
			n_rock+=1
	assert(n_rock==2)
	var rims:=0
	for child in level.get_children():
		if child is StaticBody3D:
			for part in child.get_children():
				if not part is MeshInstance3D or not part.mesh is BoxMesh:
					continue
				var mat := part.material_override as ShaderMaterial
				if mat and mat.shader.resource_path.ends_with("east_terrace_ledge.gdshader"):
					assert(is_equal_approx(part.mesh.size.y,.26))
					assert(mat.get_shader_parameter("snow_normal")!=null)
					rims+=1
	assert(rims==5)
	var terraces: Node3D=terrace_type.new()
	level.add_child(terraces)
	var toe:=Vector3(43.8,3.0,39.5)
	var crest:=Vector3(49.0,6.5,39.5)
	terraces._stairs(toe,crest,2.4,true)
	var stairs: StaticBody3D=terraces.stairs[0]
	var c := stairs.get_child(0) as CollisionShape3D
	var box := c.shape as BoxShape3D
	assert(box.size.is_equal_approx(Vector3(2.4,.3,toe.distance_to(crest))))
	var local_top := c.transform.origin+c.transform.basis.y*.15
	assert((local_top-c.transform.basis.z*box.size.z*.5).is_zero_approx())
	assert(stairs.get_meta("stair_target")==crest)
	var tread := stairs.get_child(1) as MeshInstance3D
	assert(tread.get_active_material(0)==mats.east_terrace_tread())
	assert(stairs.get_child(stairs.get_child_count()-1).get_active_material(0)==mats.east_terrace_tread(true))
	var glaze := load("res://scripts/east_step_snow.gd").apply(stairs) as ShaderMaterial
	assert(tread.material_override==glaze)
	assert(glaze.get_shader_parameter("tex")==mats.east_terrace_tread().get_shader_parameter("tex"))
	assert(glaze.get_shader_parameter("snow_tex").resource_path.ends_with("snow_02_color.webp"))
	assert(glaze.get_shader_parameter("terrace_powder_tracks")!=null)
	var mask_layer: Node3D=load("res://scripts/terrace_meltwater_readable.gd").new()
	level.add_child(mask_layer)
	mask_layer.install(level)
	assert(mask_layer.sheets.size()==5)
	mask_layer.active(true)
	for i in mask_layer.sheets.size():
		var mat := mask_layer.sheets[i].material_override as ShaderMaterial
		assert(mat.get_shader_parameter("shelf_snow_photo").resource_path.ends_with("snow_02_color.webp"))
		assert(mat.shader.code.contains("if (terrace_water_gap(xz)) discard;"))
		assert(mat.shader.code.contains("VERTEX.y += height_at"))
	mask_layer.active(false)
	for i in mask_layer.sheets.size():
		assert(mask_layer.sheets[i].material_override==mask_layer.originals[i])
	var water: Node3D=load("res://scripts/terrace_shallow_water.gd").new()
	level.add_child(water)
	water.install(terraces,mask_layer.stone_beds)
	water.active(true)
	assert(water.bed==mask_layer.stone_beds)
	assert(water.finish_bed.get_shader_parameter("packed_relief")!=null)
	assert(water.finish_bed.shader.code.contains("caustic"))
	print("EAST TERRACE TEXTURE PASS: reactive treads and all five powder shelves, existing meltwater cuts and ramp endpoints")
	level.free()
	quit()
