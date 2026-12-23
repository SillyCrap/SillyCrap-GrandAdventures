extends SceneTree
## What sculpt_hive.py worked out, as Godot likes it: godot --headless --path . --script res://tools/land/sculpt_hive.gd -- hive.bin
const TO := "res://assets/models/hive/"
const SEAM := 30.0                    # south of this (metres from the hall's middle) it's the way down, north of it the hall: so you only ever draw what you might see
const BLOCK := 24.0                   # and both in blocks this big: a phone only lights each with the eight lamps nearest to it
var f: FileAccess
func _initialize() -> void: _run.call_deferred()
func _next() -> PackedByteArray: return f.get_buffer(f.get_32())


func _run() -> void:
	f = FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.READ); DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TO))
	for name in ["rock", "rock_light", "solid"]:
		var v := _next().to_vector3_array(); var n := _next().to_vector3_array(); var c := _next().to_color_array(); var uv2 := _next().to_vector2_array(); var i := _next().to_int32_array()
		if name == "solid":
			var faces := PackedVector3Array(); faces.resize(i.size())
			for k in i.size(): faces[k] = v[i[k]]
			var solid := ConcavePolygonShape3D.new(); solid.set_faces(faces); solid.backface_collision = true; ResourceSaver.save(solid, TO + "solid.res", ResourceSaver.FLAG_COMPRESS); continue
		for part in ["down", "hall"]:
			var cells := {}
			for k in range(0, i.size(), 3):
				var mid := (v[i[k]] + v[i[k + 1]] + v[i[k + 2]]) / 3.0
				if (mid.z > SEAM) != (part == "down"): continue
				var cell := Vector2i(floori(mid.x / BLOCK), floori(mid.z / BLOCK)); if not cells.has(cell): cells[cell] = [{}, PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array(), PackedInt32Array()]
				var c6: Array = cells[cell]; var to: Dictionary = c6[0]
				for j in 3:
					var q := i[k + j]
					if not to.has(q): to[q] = c6[1].size(); c6[1].append(v[q]); c6[2].append(n[q]); c6[3].append(c[q]); c6[4].append(uv2[q])
					c6[5].append(to[q])
			var blocks := []
			for cell in cells:
				var c6: Array = cells[cell]; var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = c6[1]; a[Mesh.ARRAY_NORMAL] = c6[2]; a[Mesh.ARRAY_COLOR] = c6[3]; a[Mesh.ARRAY_TEX_UV2] = c6[4]; a[Mesh.ARRAY_INDEX] = c6[5]
				var out := ArrayMesh.new(); out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); blocks.append(out)
			var all := Resource.new(); all.resource_name = name + "_" + part; all.set_meta("blocks", blocks); ResourceSaver.save(all, TO + name + "_" + part + ".res", ResourceSaver.FLAG_COMPRESS); print(name, " ", part, " ", blocks.size(), " blocks")
	var more := Resource.new(); var flat := _next().to_float32_array(); var spots := []
	for k in range(0, flat.size(), 5): spots.append([Vector3(flat[k], flat[k + 1], flat[k + 2]), flat[k + 3], flat[k + 4]])      # where, how much daylight, how far from the nearest way
	more.set_meta("spots", spots); more.set_meta("tips", _next().to_vector4_array()); var many := _next().to_int32_array(); var ways := {}; var runs := []
	for k in many[0]: var key := _next().get_string_from_utf8(); ways[key] = _next().to_vector3_array()
	var q4 := _next().to_float32_array(); more.set_meta("deep_at", q4); more.set_meta("deep", _next().to_float32_array())      # x, z, metres to a square, how many across; how deep the honey is on each
	var lv := _next().to_vector3_array(); var lc := _next().to_color_array(); var li := _next().to_int32_array(); var la := []; la.resize(Mesh.ARRAY_MAX); la[Mesh.ARRAY_VERTEX] = lv; la[Mesh.ARRAY_COLOR] = lc; la[Mesh.ARRAY_INDEX] = li; var ln := PackedVector3Array(); ln.resize(lv.size()); ln.fill(Vector3.UP); la[Mesh.ARRAY_NORMAL] = ln
	var lu := PackedVector2Array(); for p in lv: lu.append(Vector2(p.x, p.z))
	la[Mesh.ARRAY_TEX_UV] = lu; var lake := ArrayMesh.new(); lake.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, la); ResourceSaver.save(lake, TO + "lake.res", ResourceSaver.FLAG_COMPRESS)
	for k in many[1]: var line := _next().to_vector3_array(); var q := _next().to_float32_array(); runs.append([line, Vector3(q[0], q[1], q[2]), q[3]])
	more.set_meta("ways", ways); more.set_meta("runs", runs); ResourceSaver.save(more, TO + "spots.res", ResourceSaver.FLAG_COMPRESS); _turtle(); print("spots ", spots.size(), " ways ", ways.keys(), " honey ", runs.size()); quit()


## The turtle as something to walk on: its own shape, plainer. (It's asleep: only its neck and its feet ever move, a little.)
func _turtle() -> void:
	var it: Node3D = load("res://assets/models/props/turtle_rigged.glb").instantiate(); var made := ImporterMesh.new(); var v := PackedVector3Array(); var i := PackedInt32Array()
	for m in it.find_children("*", "MeshInstance3D", true, false):
		var place := Transform3D.IDENTITY; var up: Node = m
		while up is Node3D: place = up.transform * place; up = up.get_parent()
		for s in m.mesh.get_surface_count():
			var a: Array = m.mesh.surface_get_arrays(s); var first := v.size(); for p in a[Mesh.ARRAY_VERTEX]: v.append(place * p)
			for k in a[Mesh.ARRAY_INDEX]: i.append(first + k)
	var seen := {}; var own := PackedVector3Array(); var to := PackedInt32Array()                      # (one point where there were several, or it can't be made plainer)
	for p in v: var key := p.snappedf(0.0005); if not seen.has(key): seen[key] = own.size(); own.append(p)
	for p in v: to.append(seen[p.snappedf(0.0005)])
	for k in i.size(): i[k] = to[i[k]]
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); for p in own: st.add_vertex(p)
	for k in i: st.add_index(k)
	st.generate_normals(); var arrays := st.commit_to_arrays(); made.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays); made.generate_lods(60.0, 25.0, []); var best := i
	for l in made.get_surface_lod_count(0): var q := made.get_surface_lod_indices(0, l); if q.size() / 3 >= 2600: best = q
	var faces := PackedVector3Array(); for k in best: faces.append(own[k])
	var solid := ConcavePolygonShape3D.new(); solid.set_faces(faces); solid.backface_collision = true; ResourceSaver.save(solid, TO + "turtle_solid.res", ResourceSaver.FLAG_COMPRESS); var box := AABB(own[0], Vector3.ZERO); for p in own: box = box.expand(p)
	print("turtle tri ", i.size() / 3, " -> ", best.size() / 3, " ", box)
