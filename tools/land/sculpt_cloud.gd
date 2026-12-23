extends SceneTree
## Both ends of sculpt_cloud.py (see there): "shapes DIR" writes out who the clouds look like; "keep DIR" puts what came of it into assets/models/clouds.
const TO := "res://assets/models/clouds/"
const WHO := {"stiffles": "res://assets/models/stiffles.glb", "larry": "res://assets/models/larry.glb", "frog": "res://assets/models/folk/ralph.glb", "dolphin": "res://assets/models/sky/dolphin_seraphic.glb"}


func _initialize() -> void: _run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	if a[0] == "shapes": _shapes(a[1])
	else: _keep(a[1])
	quit()


func _shapes(dir: String) -> void:
	for who: String in WHO:
		var it: Node = load(WHO[who]).instantiate(); root.add_child(it); var all := PackedVector3Array()
		for m: MeshInstance3D in it.find_children("*", "MeshInstance3D", true, false):
			var at := Transform3D.IDENTITY if m.skin != null else m.global_transform
			for v in m.mesh.get_faces(): all.append(at * v)
		var f := FileAccess.open(dir.path_join(who + ".tris"), FileAccess.WRITE); f.store_buffer(all.to_byte_array()); f.close(); print("CLOUD ", who, " ", all.size() / 3); it.free()


func _keep(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TO))
	for name in DirAccess.get_files_at(dir):
		if not name.ends_with(".cloud"): continue
		var f := FileAccess.open(dir.path_join(name), FileAccess.READ); var next := func() -> PackedByteArray: return f.get_buffer(f.get_32())
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = next.call().to_vector3_array(); a[Mesh.ARRAY_NORMAL] = next.call().to_vector3_array(); var uv := PackedVector2Array()
		for s in next.call().to_float32_array(): uv.append(Vector2(s, 0))                  # (how shut in it is; in UV, because a colour comes out otherwise on phones)
		a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_INDEX] = next.call().to_int32_array(); var own := {}
		var im := ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a); im.generate_lods(60.0, 25.0, [])
		for l in im.get_surface_lod_count(0): own[im.get_surface_lod_size(0, l)] = im.get_surface_lod_indices(0, l)
		var out := ArrayMesh.new(); out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], own); out.resource_name = name.get_basename(); ResourceSaver.save(out, TO + name.get_basename() + ".res", ResourceSaver.FLAG_COMPRESS)
		print("CLOUD ", name.get_basename(), " ", a[Mesh.ARRAY_INDEX].size() / 3, " triangles; plainer: ", own.values().map(func(q): return q.size() / 3))
