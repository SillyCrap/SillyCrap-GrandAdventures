extends SceneTree
## The skyline (sculpt_far.py's .bin) as assets/land/far_ranges.res: one mesh to a block of 500 m, so that only what's in view is drawn.
## Run by tools/land/lower.sh:  godot --headless --script res://tools/land/bake_far.gd -- <far.bin>
const BLOCK := 500.0

func _initialize() -> void:
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.READ); var head := f.get_buffer(8).to_int32_array(); var v := f.get_buffer(head[0] * 12).to_vector3_array(); var n := f.get_buffer(head[0] * 12).to_vector3_array(); var idx := f.get_buffer(head[1] * 12).to_int32_array(); var blocks := {}
	for t in range(0, idx.size(), 3):
		var mid := (v[idx[t]] + v[idx[t + 1]] + v[idx[t + 2]]) / 3.0; var key := Vector2i(floori(mid.x / BLOCK), floori(mid.z / BLOCK))
		if not blocks.has(key): blocks[key] = [PackedVector3Array(), PackedVector3Array(), PackedInt32Array(), {}]
		var b: Array = blocks[key]
		for q in 3:
			var i := idx[t + q]
			if not b[3].has(i): b[3][i] = b[0].size(); b[0].append(v[i]); b[1].append(n[i])
			b[2].append(b[3][i])
	var it = load("res://scripts/land/baked_land.gd").new(); it.step = 10.0
	for key in blocks:
		var made := []; made.resize(Mesh.ARRAY_MAX); made[Mesh.ARRAY_VERTEX] = blocks[key][0]; made[Mesh.ARRAY_NORMAL] = blocks[key][1]; made[Mesh.ARRAY_INDEX] = blocks[key][2]
		var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, made); it.cells.append([m])
	var error := ResourceSaver.save(it, "res://assets/land/far_ranges.res", ResourceSaver.FLAG_COMPRESS); print("BAKE skyline ", it.cells.size(), " blocks, ", idx.size() / 3, " triangles, saved ", error, ", ", FileAccess.get_file_as_bytes("res://assets/land/far_ranges.res").size() / 1024, " kB"); quit(0 if error == OK else 1)
