extends SceneTree
## What sculpt_bowl.py worked out, as Godot likes it:
##   godot --headless --path . --script res://tools/land/sculpt_bowl.gd -- DIR mount      (first: the high mountain's heights, for it to stand on)
##   godot --headless --path . --script res://tools/land/sculpt_bowl.gd -- DIR            (after: assets/models/bee_bowl/*.res)
const TO := "res://assets/models/bee_bowl/"
const BLOCK := 44.0                   # the ring's in blocks this big, so you only draw what's in front of you
var f: FileAccess; var into := TO
func _initialize() -> void: _run.call_deferred()
func _next() -> PackedByteArray: return f.get_buffer(f.get_32())


func _run() -> void:
	var a := OS.get_cmdline_user_args(); DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TO))
	if a.size() > 1 and a[1] == "mount": var it = load("res://assets/land/high_mountain.res"); f = FileAccess.open(a[0] + "/mount.bin", FileAccess.WRITE); f.store_buffer(it.h.to_byte_array()); f.close(); quit(); return
	f = FileAccess.open(a[0] + "/ring.bin", FileAccess.READ)
	for name in ["ring", "ring_light"]: var g := _five(); _keep(name, _cut(g, BLOCK, _next().to_float32_array()))
	_keep_solid("ring_solid", _five()); _next(); var more := Resource.new(); more.set_meta("spots", _next().to_float32_array()); more.set_meta("springs", _next().to_float32_array()); var lines := []; for k in more.get_meta("springs").size() / 6: lines.append(_next().to_vector3_array())
	more.set_meta("lines", lines); ResourceSaver.save(more, TO + "spots.res", ResourceSaver.FLAG_COMPRESS)
	f = FileAccess.open(a[0] + "/queen.bin", FileAccess.READ)
	for name in ["queen", "queen_light"]: _keep(name, _cut(_five(), 400.0))
	_keep_solid("queen_solid", _five())
	for name in ["crown", "jar"]:
		var q := []; q.resize(Mesh.ARRAY_MAX); q[Mesh.ARRAY_VERTEX] = _next().to_vector3_array(); q[Mesh.ARRAY_NORMAL] = _next().to_vector3_array(); q[Mesh.ARRAY_INDEX] = _next().to_int32_array()
		var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, q, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES); ResourceSaver.save(m, TO + name + ".res", ResourceSaver.FLAG_COMPRESS)
	print("kept"); quit()


func _five() -> Array: return [_next().to_vector3_array(), _next().to_vector3_array(), _next().to_color_array(), _next().to_vector2_array(), _next().to_int32_array()]


## [inner]: 1 for what faces the city, 0 for what the rest of the world sees: those come apart, so there can be light on the one and not on the other.
func _cut(g: Array, big: float, inner := PackedFloat32Array()) -> Array:
	var v: PackedVector3Array = g[0]; var i: PackedInt32Array = g[4]; var cells := {}
	for k in range(0, i.size(), 3):
		var mid := (v[i[k]] + v[i[k + 1]] + v[i[k + 2]]) / 3.0; var cell := Vector3i(floori(mid.x / big), int(inner[i[k]] > 0.5), floori(mid.z / big)) if big < 300.0 else Vector3i.ZERO
		if not cells.has(cell): cells[cell] = [{}, PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array(), PackedInt32Array()]
		var c: Array = cells[cell]; var to: Dictionary = c[0]
		for j in 3:
			var q := i[k + j]
			if not to.has(q): to[q] = c[1].size(); c[1].append(v[q]); c[2].append(g[1][q]); c[3].append(g[2][q]); c[4].append(g[3][q])
			c[5].append(to[q])
	var out := []
	for cell in cells:
		var c: Array = cells[cell]; var q := []; q.resize(Mesh.ARRAY_MAX); q[Mesh.ARRAY_VERTEX] = c[1]; q[Mesh.ARRAY_NORMAL] = c[2]; q[Mesh.ARRAY_COLOR] = c[3]; q[Mesh.ARRAY_TEX_UV2] = c[4]; q[Mesh.ARRAY_INDEX] = c[5]
		var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, q, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES); out.append([m, cell.y == 1])
	return out


func _keep(name: String, blocks: Array) -> void:
	var all := Resource.new(); all.resource_name = name; all.set_meta("blocks", blocks); ResourceSaver.save(all, into + name + ".res", ResourceSaver.FLAG_COMPRESS); print(name, " ", blocks.size(), " blocks")


func _keep_solid(name: String, g: Array) -> void:
	var faces := PackedVector3Array(); faces.resize(g[4].size()); for k in g[4].size(): faces[k] = g[0][g[4][k]]
	var s := ConcavePolygonShape3D.new(); s.set_faces(faces); s.backface_collision = true; ResourceSaver.save(s, into + name + ".res", ResourceSaver.FLAG_COMPRESS)
