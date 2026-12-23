extends SceneTree
## What sculpt_overhang.py worked out, as Godot likes it: godot --headless --path . --script res://tools/land/sculpt_overhang.gd -- overhang.bin
var f: FileAccess
func _initialize() -> void: _run.call_deferred()
func _next() -> PackedByteArray: return f.get_buffer(f.get_32())
func _run() -> void:
	f = FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.READ); var to := "res://assets/models/lantern/"
	for name in ["overhang", "overhang_far", "overhang_solid"]:
		var v := _next().to_vector3_array(); var n := _next().to_vector3_array(); var c := _next().to_color_array(); var uv2 := _next().to_vector2_array(); var i := _next().to_int32_array()
		if name == "overhang_solid":
			var faces := PackedVector3Array(); faces.resize(i.size()); for k in i.size(): faces[k] = v[i[k]]
			var solid := ConcavePolygonShape3D.new(); solid.set_faces(faces); solid.backface_collision = true; ResourceSaver.save(solid, to + name + ".res", ResourceSaver.FLAG_COMPRESS); continue
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_TEX_UV2] = uv2; a[Mesh.ARRAY_INDEX] = i
		var m := ImporterMesh.new(); m.add_surface(Mesh.PRIMITIVE_TRIANGLES, a); if name == "overhang": m.generate_lods(25.0, 60.0, [])
		var out := m.get_mesh(); out.resource_name = name; ResourceSaver.save(out, to + name + ".res", ResourceSaver.FLAG_COMPRESS); print(name, " ", v.size(), " points ", i.size() / 3, " triangles ", out.get_aabb())
	quit()
