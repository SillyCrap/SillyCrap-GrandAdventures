extends "res://tools/land/sculpt_bowl.gd"
## What sculpt_isles.py worked out, as Godot likes it (assets/models/bee_isles/*.res):
##   godot --headless --path . --script res://tools/land/sculpt_isles.gd -- DIR


func _run() -> void:
	into = "res://assets/models/bee_isles/"; var d := OS.get_cmdline_user_args()[0]; DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(into)); var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(d + "/plan.json"))
	f = FileAccess.open(d + "/great.bin", FileAccess.READ); for name in ["great", "great_light"]:
		var g := _five(); var none := PackedFloat32Array(); none.resize(g[0].size()); _keep(name, _cut(g, 22.0, none))
	_keep_solid("great_solid", _five()); f = FileAccess.open(d + "/small.bin", FileAccess.READ); var near := []; var light := []; var solid: Array = [[], [], [], [], PackedInt32Array()]; var all := PackedVector3Array()
	for name in plan.isles: near.append(_far(_cut(_five(), 400.0)[0])); light.append(_far(_cut(_five(), 400.0)[0])); var g := _five(); for k in g[4]: all.append(g[0][k])
	_keep("small", near); _keep("small_light", light); var s := ConcavePolygonShape3D.new(); s.set_faces(all); s.backface_collision = true; ResourceSaver.save(s, into + "small_solid.res", ResourceSaver.FLAG_COMPRESS)
	f = FileAccess.open(d + "/wax.bin", FileAccess.READ); near = []; light = []; for w in plan.wax: near.append(_far(_cut(_five(), 400.0)[0])); light.append(_far(_cut(_five(), 400.0)[0]))
	_keep("wax", near); _keep("wax_light", light); var more := Resource.new(); more.set_meta("plan", plan); ResourceSaver.save(more, into + "plan.res"); print("kept"); quit()


## The same piece with plainer selves for when it's further off. (Whole pieces only: where two blocks meet, each would lose other corners and there'd be cracks.)
func _far(block: Array) -> Array:
	var im := ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, (block[0] as ArrayMesh).surface_get_arrays(0), [], {}, null, "", Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES); im.generate_lods(60.0, 25.0, []); return [im.get_mesh(), block[1]]
