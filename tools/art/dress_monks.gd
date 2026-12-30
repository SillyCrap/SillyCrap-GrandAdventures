extends SceneTree
## The monks: Stiffles and Larry with nothing on but a robe. Takes in what dress_monks.py has made (goat.bin, llama.bin) and writes assets/models/monks/{goat,llama}.res:
## one mesh on the old bones, with its lighter versions for far off. scripts/visual/monk_wear.gd puts it on whoever is to wear it.
##   godot --headless --path . --script res://tools/art/dress_monks.gd -- DIR take     (before the .py: writes the two old models into DIR as plain numbers for it)
##   godot --headless --path . --script res://tools/art/dress_monks.gd -- DIR          (after it)
const FROM := {"goat": "stiffles", "llama": "larry"}
const COLLAR := {"llama": [Vector3(0, 0.13, 0.25), Vector3(0, 0.90, 0.43)]}             # (what's further down than this is in the shirt)
var f: FileAccess


func _init() -> void:
	var dir := OS.get_cmdline_user_args()[0]
	if OS.get_cmdline_user_args().size() > 1: _take(dir); quit(); return
	for kind: String in FROM:
		if not FileAccess.file_exists(dir + "/%s.bin" % kind): continue
		f = FileAccess.open(dir + "/%s.bin" % kind, FileAccess.READ); var own: Node3D = (load("res://assets/models/%s.glb" % FROM[kind]) as PackedScene).instantiate(); var body: MeshInstance3D
		for m: MeshInstance3D in own.find_children("Meshy*", "MeshInstance3D", true, false): if m.skin: body = m
		var it := ImporterMesh.new(); var many := {}
		for k in f.get_32():
			var name_ := _word(); var mat := _word(); var a := []; a.resize(Mesh.ARRAY_MAX); var n := f.get_32(); var i := f.get_32(); var has_uv := f.get_32() > 0; var has_c := f.get_32() > 0
			a[Mesh.ARRAY_VERTEX] = f.get_buffer(n * 12).to_vector3_array(); a[Mesh.ARRAY_NORMAL] = f.get_buffer(n * 12).to_vector3_array()
			if has_uv: a[Mesh.ARRAY_TEX_UV] = f.get_buffer(n * 8).to_vector2_array()
			if has_c: a[Mesh.ARRAY_COLOR] = f.get_buffer(n * 16).to_color_array()
			a[Mesh.ARRAY_BONES] = f.get_buffer(n * 16).to_int32_array(); a[Mesh.ARRAY_WEIGHTS] = f.get_buffer(n * 16).to_float32_array(); a[Mesh.ARRAY_INDEX] = f.get_buffer(i * 4).to_int32_array()
			if mat == "robe": a = _tangents(a)
			it.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, null, name_); many[name_] = i / 3
		for s in range(1, body.mesh.get_surface_count()): var a := _above(body.mesh.surface_get_arrays(s), COLLAR.get(kind, [])); it.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, null, "Old%d" % s); many["Old%d" % s] = a[Mesh.ARRAY_INDEX].size() / 3      # (what closes the neck and the mouth stays)
		it.generate_lods(60.0, 25.0, []); var mesh := it.get_mesh(); mesh.resource_name = "monk_" + kind; var out := "res://assets/models/monks/%s.res" % kind; ResourceSaver.save(mesh, out, ResourceSaver.FLAG_COMPRESS)
		print("MONK ", kind, " ", many, " lighter ", range(it.get_surface_count()).map(func(s): return it.get_surface_lod_count(s)), " box ", mesh.get_aabb(), " ", FileAccess.get_file_as_bytes(out).size() / 1024, " kB"); own.free()
	quit()


func _word() -> String: return f.get_buffer(f.get_32()).get_string_from_utf8()


func _tangents(a: Array) -> Array:
	var st := SurfaceTool.new(); st.create_from_arrays(a); st.generate_tangents(); return st.commit_to_arrays()


func _above(a: Array, plane: Array) -> Array:
	if plane.is_empty(): return a
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var n: Vector3 = (plane[1] as Vector3).normalized(); var keep := PackedInt32Array(); var i: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for k in range(0, i.size(), 3):
		var up := -INF; for j in 3: up = maxf(up, (v[i[k + j]] - (plane[0] as Vector3)).dot(n))
		if up > -0.035: for j in 3: keep.append(i[k + j])
	a[Mesh.ARRAY_INDEX] = keep; return a


func _take(dir: String) -> void:
	for who: String in FROM.values():
		var own: Node3D = (load("res://assets/models/%s.glb" % who) as PackedScene).instantiate(); var v := PackedVector3Array(); var idx := PackedInt32Array()
		for m: MeshInstance3D in own.find_children("*", "MeshInstance3D", true, false):
			if m.skin == null or str(m.name).contains("BrassBell"): continue
			for s in m.mesh.get_surface_count():
				var a := m.mesh.surface_get_arrays(s)
				if s > 0 or not str(m.name).begins_with("Meshy"): var o := v.size(); v.append_array(a[Mesh.ARRAY_VERTEX]); for i in a[Mesh.ARRAY_INDEX]: idx.append(i + o)      # (eyes, tongue, and what closes the neck)
				else:
					var n: int = a[Mesh.ARRAY_VERTEX].size(); var bo := PackedInt32Array(a[Mesh.ARRAY_BONES]); f = FileAccess.open(dir + "/%s.bin" % who, FileAccess.WRITE); for x in [n, a[Mesh.ARRAY_INDEX].size(), bo.size() / n]: f.store_32(x)
					for x in [a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_NORMAL], a[Mesh.ARRAY_TEX_UV], a[Mesh.ARRAY_INDEX], bo, PackedFloat32Array(a[Mesh.ARRAY_WEIGHTS])]: f.store_buffer(x.to_byte_array())
					f.close()
		f = FileAccess.open(dir + "/%s_more.bin" % who, FileAccess.WRITE); f.store_32(v.size()); f.store_32(idx.size()); f.store_buffer(v.to_byte_array()); f.store_buffer(idx.to_byte_array()); f.close(); own.free(); print("TOOK ", who)
