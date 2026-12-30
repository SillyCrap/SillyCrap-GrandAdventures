extends Resource
## A whole town as you see it from far off: the plain shapes of everything in it, put together into a few big pieces, so that a town that isn't there yet (its houses go up when
## somebody comes near) can be seen from down the road. It costs a handful of draws instead of hundreds. Nothing in it's solid, and nobody lives there.
##
##   var far = load("res://scripts/buildings/far_town.gd").of(root)       root: the finished town, in the tree or not; ResourceSaver.save(far, "res://assets/land/....res")
##   add_child(load("res://assets/land/....res").show())
##
## tools/land/bake_city_far.gd does it for Three Lantern City. What it was made from is in [from]: a town's test can ask whether it's still true.

const MAKER := preload("res://scripts/buildings/building_maker.gd")
const CELL := 56.0                     # metres across one piece
const SPECK := 0.5                     # nothing thinner than this shows from where you'd see it (unless it's a pole or a rail as long as POLE),
const POLE := 3.2
const BIT := 1.1                       # and nothing that isn't as long as this

@export var pieces: Array = []         # [[ArrayMesh, [what each surface's made of], ...], ...]
@export var from := ""
@export var triangles := 0


static func of(root: Node3D, from_ := ""):
	var it = load("res://scripts/buildings/far_town.gd").new(); it.from = from_; var heaps := {}
	for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null or m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY: continue
		if m.visibility_range_begin <= 0.0 and m.visibility_range_end > 0.0 and m.visibility_range_end < 160.0: continue      # (the fine one: there's a plain one beside it)
		var at := _where(m, root); var middle := at * m.mesh.get_aabb().get_center(); var cell := Vector2i(floori(middle.x / CELL), floori(middle.z / CELL))
		for i in m.mesh.get_surface_count():
			var mat: Material = m.material_override if m.material_override else m.mesh.surface_get_material(i); var what := _called(mat); if what == "": continue
			if not heaps.has(cell): heaps[cell] = {}
			if not heaps[cell].has(what): heaps[cell][what] = [PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedVector2Array(), PackedColorArray(), PackedInt32Array()]
			_pour(heaps[cell][what], m.mesh.surface_get_arrays(i), at)
	for cell in heaps:
		var mesh := ArrayMesh.new(); var named := []
		for what: String in heaps[cell]:
			var h: Array = heaps[cell][what]; var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = h[0]; a[Mesh.ARRAY_NORMAL] = h[1]; a[Mesh.ARRAY_TEX_UV] = h[2]; a[Mesh.ARRAY_TEX_UV2] = h[3]; a[Mesh.ARRAY_COLOR] = h[4]; a[Mesh.ARRAY_INDEX] = h[5]
			if h[5].is_empty(): continue
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); named.append(what); it.triangles += h[5].size() / 3
		if not named.is_empty(): it.pieces.append([mesh, named])
	return it


func show() -> Node3D:
	var root := Node3D.new(); root.name = "FarTown"
	for q in pieces:
		var m := MeshInstance3D.new(); m.mesh = q[0].duplicate(); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root.add_child(m)
		for i in q[1].size(): m.mesh.surface_set_material(i, _made_of(q[1][i]))
	return root


static func _where(n: Node3D, root: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY; var k: Node = n
	while k != root and k is Node3D: t = k.transform * t; k = k.get_parent()
	return t


## Which of the building maker's paints it is, or "" (not one of them: a plant in a pot, a lamp's flame. Too small to miss).
static func _called(mat: Material) -> String:
	var key = MAKER._finish.find_key(mat); if key == null: return ""
	var w: PackedStringArray = key.split(" "); return " ".join([w[0], "0.3", w[2], w[3], w[4], w[5], w[6]])      # (how old each house is can't be told from there)
static func _made_of(what: String) -> Material:
	var w := what.split(" "); return MAKER.surface({"snow": float(w[0]), "age": float(w[1]), "mud": float(w[2]), "moss": float(w[3]), "cover": w[4], "rocks": "jade" if w[5] == "true" else "", "sky": float(w[6])})


## Everything of it that's big enough to be seen.
static func _pour(heap: Array, a: Array, at: Transform3D) -> void:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]; if v.is_empty(): return
	if idx.is_empty():
		for i in v.size(): idx.append(i)
	var up := PackedInt32Array(); up.resize(v.size()); var by := {}                       # (points that are at the same spot belong together)
	for i in v.size():
		var spot := Vector3i((v[i] * 200.0).round()); if by.has(spot): up[i] = by[spot]
		else: by[spot] = i; up[i] = i
	for t in range(0, idx.size(), 3):
		var r := _top(up, idx[t]); up[_top(up, idx[t + 1])] = r; up[_top(up, idx[t + 2])] = r
	var boxes := {}
	for i in v.size():
		var r := _top(up, i); if boxes.has(r): boxes[r] = boxes[r].expand(v[i])
		else: boxes[r] = AABB(v[i], Vector3.ZERO)
	var to := {}; var uv = a[Mesh.ARRAY_TEX_UV]; var uv2 = a[Mesh.ARRAY_TEX_UV2]; var c = a[Mesh.ARRAY_COLOR]
	for t in range(0, idx.size(), 3):
		var s: Vector3 = boxes[_top(up, idx[t])].size; var by_size := [s.x, s.y, s.z]; by_size.sort(); if by_size[2] < BIT or by_size[1] < SPECK and by_size[2] < POLE: continue
		for e in 3:
			var i := idx[t + e]
			if not to.has(i):
				to[i] = heap[0].size(); heap[0].append(at * v[i]); heap[1].append((at.basis * n[i]).normalized()); heap[2].append(uv[i] if uv else Vector2.ZERO); heap[3].append(uv2[i] if uv2 else Vector2.ZERO); heap[4].append(c[i] if c else Color.WHITE)
			heap[5].append(to[i])


static func _top(up: PackedInt32Array, i: int) -> int:
	while up[i] != i: i = up[i]
	return i
