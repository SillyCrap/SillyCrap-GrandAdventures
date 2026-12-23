extends SceneTree
## What sculpt_cave.py worked out, as Godot likes it: godot --headless --path . --script res://tools/land/sculpt_cave.gd -- cave.bin
var f: FileAccess
func _initialize() -> void: _run.call_deferred()
func _next() -> PackedByteArray: return f.get_buffer(f.get_32())
func _run() -> void:
	f = FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.READ); var to := "res://assets/models/bog/"
	for name in ["cave_rock", "cave_rock_far", "cave_solid", "cave_comb"]:
		var v := _next().to_vector3_array(); var n := _next().to_vector3_array(); var c := _next(); var uv2 := _next().to_vector2_array(); var i := _next().to_int32_array()
		if name == "cave_solid":
			var faces := PackedVector3Array(); faces.resize(i.size()); for k in i.size(): faces[k] = v[i[k]]
			var solid := ConcavePolygonShape3D.new(); solid.set_faces(faces); solid.backface_collision = true; ResourceSaver.save(solid, to + name + ".res", ResourceSaver.FLAG_COMPRESS); continue
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TEX_UV2] = uv2; a[Mesh.ARRAY_INDEX] = i
		if name == "cave_comb": a[Mesh.ARRAY_TEX_UV] = c.to_vector2_array()
		else: a[Mesh.ARRAY_COLOR] = c.to_color_array()
		var m := ImporterMesh.new(); m.add_surface(Mesh.PRIMITIVE_TRIANGLES, a); if name != "cave_rock_far": m.generate_lods(25.0, 60.0, [])
		var out := m.get_mesh(); out.resource_name = name; ResourceSaver.save(out, to + name + ".res", ResourceSaver.FLAG_COMPRESS); print(name, " ", v.size(), " points ", i.size() / 3, " triangles ", out.get_aabb())
	var more := Resource.new(); more.set_meta("spots", _next().to_vector3_array()); more.set_meta("hung", _next().to_vector3_array()); ResourceSaver.save(more, to + "cave_spots.res", ResourceSaver.FLAG_COMPRESS)
	var honey := ArrayMesh.new()
	while f.get_position() < f.get_length():
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = _next().to_vector3_array(); a[Mesh.ARRAY_NORMAL] = _next().to_vector3_array(); a[Mesh.ARRAY_TEX_UV] = _next().to_vector2_array(); a[Mesh.ARRAY_TEX_UV2] = _next().to_vector2_array(); var fat := _next().to_float32_array(); var c := PackedColorArray(); for t in fat: c.append(Color(1, 1, 1, minf(t / 0.36, 1.0)))
		a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_INDEX] = _next().to_int32_array(); var st := SurfaceTool.new(); st.create_from_arrays(a); st.generate_tangents(); st.commit(honey)
	honey.resource_name = "cave_honey"; ResourceSaver.save(honey, to + "cave_honey.res", ResourceSaver.FLAG_COMPRESS); print("cave_honey ", honey.get_surface_count(), honey.get_aabb()); quit()
