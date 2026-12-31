extends "res://tools/land/sculpt_bowl.gd"
## What sculpt_wonder.py worked out, as Godot likes it (assets/models/wonderland/*.res):
##   godot --headless --path . --script res://tools/land/sculpt_wonder.gd -- DIR [ravine ...]

const WOOD := ["crown", "tree", "braid", "shaft_roots", "jaw"]         # (made of limbs: bark, not rock)


func _wood(g: Array) -> ArrayMesh:
	var q := []; q.resize(Mesh.ARRAY_MAX); q[Mesh.ARRAY_VERTEX] = g[0]; q[Mesh.ARRAY_NORMAL] = g[1]; q[Mesh.ARRAY_COLOR] = g[2]; q[Mesh.ARRAY_TEX_UV] = g[3]; q[Mesh.ARRAY_INDEX] = g[4]
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, q, [], {}, 0); return m


func _run() -> void:
	into = "res://assets/models/wonderland/"; var a := OS.get_cmdline_user_args(); var d := a[0]; DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(into)); var what := a.slice(1)
	for name: String in DirAccess.get_files_at(d):
		if not name.ends_with(".bin") or name.ends_with("_h.bin"): continue
		var n := name.trim_suffix(".bin"); if not what.is_empty() and not n in what: continue
		f = FileAccess.open(d + "/" + name, FileAccess.READ); var big := 24.0 if n == "ravine" else 400.0
		for k in [n, n + "_light"]:
			var g := _five(); var none := PackedFloat32Array(); none.resize(g[0].size())
			if n in WOOD: _keep(k, [[_wood(g)]])
			else: _keep(k, _cut(g, big, none))
		if f.get_position() < f.get_length(): _keep_solid(n + "_solid", _five())
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(d + "/plan.json"))
	for n in ["ravine", "roof", "slab"]:                                             # the ground there, as numbers: how high, moss, wet
		if not FileAccess.file_exists(d + "/%s_h.bin" % n): continue
		var how: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(d + "/%s_h.json" % n)); var all := FileAccess.get_file_as_bytes(d + "/%s_h.bin" % n).to_float32_array(); var many := all.size() / 4; var k := 0
		for layer in ["h", "snow", "green", "wet"]: how[layer] = all.slice(k * many, (k + 1) * many); k += 1
		plan[n] = how
	var more := Resource.new(); more.set_meta("plan", plan); ResourceSaver.save(more, into + "plan.res", ResourceSaver.FLAG_COMPRESS); print("kept"); quit()
