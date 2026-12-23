extends SceneTree
## Both ends of sculpt_cloud.py (see there): "shapes DIR" writes out who the clouds look like; "keep DIR" puts what came of it into assets/models/clouds.
const TO := "res://assets/models/clouds/"
const FOLK := preload("res://scripts/world/cloud_folk.gd")


func _initialize() -> void: _run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	if a[0] == "shapes": _shapes(a[1])
	else: _keep(a[1])
	quit()


func _shapes(dir: String) -> void:
	for who: String in FOLK.WHO:
		var it: Node = load(FOLK.WHO[who]).instantiate(); root.add_child(it); var all := PackedVector3Array()
		for m: MeshInstance3D in it.find_children("*", "MeshInstance3D", true, false):
			var at := Transform3D.IDENTITY if m.skin != null else m.global_transform
			for v in m.mesh.get_faces(): all.append(at * v)
		var f := FileAccess.open(dir.path_join(who + ".tris"), FileAccess.WRITE); f.store_buffer(all.to_byte_array()); f.close(); print("CLOUD ", who, " ", all.size() / 3)
		# and what holds every corner of the biggest piece: the cloud hangs on the same bones
		var most: MeshInstance3D = FOLK.main_piece(it)
		f = FileAccess.open(dir.path_join(who + ".held"), FileAccess.WRITE)
		for s in most.mesh.get_surface_count():
			var a: Array = most.mesh.surface_get_arrays(s); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var per: int = a[Mesh.ARRAY_BONES].size() / v.size()
			for i in v.size():
				for x in [v[i].x, v[i].y, v[i].z]: f.store_float(x)
				for k in 4: f.store_float(a[Mesh.ARRAY_BONES][i * per + k])
				for k in 4: f.store_float(a[Mesh.ARRAY_WEIGHTS][i * per + k])
		f.close(); it.free()


func _keep(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TO))
	for name in DirAccess.get_files_at(dir):
		if not name.ends_with(".cloud"): continue
		var f := FileAccess.open(dir.path_join(name), FileAccess.READ); var next := func() -> PackedByteArray: return f.get_buffer(f.get_32())
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = next.call().to_vector3_array(); a[Mesh.ARRAY_NORMAL] = next.call().to_vector3_array(); var uv := PackedVector2Array()
		for s in next.call().to_float32_array(): uv.append(Vector2(s, 0))                  # (how shut in it is; in UV, because a colour comes out otherwise on phones)
		a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_INDEX] = next.call().to_int32_array(); var own := {}; var held := f.get_position() < f.get_length(); var half := 1.0
		if held:                                                                             # (somebody: back to the size they're made in, and on their bones)
			var how: PackedFloat32Array = next.call().to_float32_array(); half = how[3]; var mid := Vector3(how[0], how[1], how[2]); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; for i in v.size(): v[i] = v[i] * half + mid
			a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_BONES] = next.call().to_int32_array(); a[Mesh.ARRAY_WEIGHTS] = next.call().to_float32_array(); _wisps(name.get_basename(), next.call().to_float32_array(), mid, half)
		var im := ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a); im.generate_lods(60.0, 25.0, [])
		for l in im.get_surface_lod_count(0): own[im.get_surface_lod_size(0, l)] = im.get_surface_lod_indices(0, l)
		var out := ArrayMesh.new(); out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], own); out.resource_name = name.get_basename(); if held: out.set_meta("half", half); out.set_meta("mid", out.get_aabb().get_center())
		ResourceSaver.save(out, TO + name.get_basename() + ".res", ResourceSaver.FLAG_COMPRESS)
		print("CLOUD ", name.get_basename(), " ", a[Mesh.ARRAY_INDEX].size() / 3, " triangles; plainer: ", own.values().map(func(q): return q.size() / 3))


## The soft bits that stand off them: a square for each, all four corners in the same spot (the shader opens it out towards whoever's looking).
## UV: which corner. UV2: how big, and a dice. NORMAL: away from the body there. COLOR isn't used (it comes out otherwise on phones).
func _wisps(label: String, rows: PackedFloat32Array, mid: Vector3, half: float) -> void:
	var a := []; a.resize(Mesh.ARRAY_MAX); var p := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var u2 := PackedVector2Array(); var b := PackedInt32Array(); var w := PackedFloat32Array(); var t := PackedInt32Array()
	for r in range(0, rows.size(), 16):
		var i := p.size()
		for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			p.append(Vector3(rows[r], rows[r + 1], rows[r + 2]) * half + mid); n.append(Vector3(rows[r + 3], rows[r + 4], rows[r + 5])); u.append(c); u2.append(Vector2(rows[r + 6] * half, rows[r + 7])); for k in 4: b.append(int(rows[r + 8 + k])); w.append(rows[r + 12 + k])
		t.append_array(PackedInt32Array([i, i + 1, i + 2, i, i + 2, i + 3]))
	a[Mesh.ARRAY_VERTEX] = p; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_TEX_UV2] = u2; a[Mesh.ARRAY_BONES] = b; a[Mesh.ARRAY_WEIGHTS] = w; a[Mesh.ARRAY_INDEX] = t
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); ResourceSaver.save(m, TO + label + "_wisps.res", ResourceSaver.FLAG_COMPRESS); print("CLOUD ", label, " ", rows.size() / 16, " wisps")
