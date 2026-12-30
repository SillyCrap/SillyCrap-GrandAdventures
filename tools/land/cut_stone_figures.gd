extends SceneTree
## Makes a light copy of a model to stand about as a carving (scripts/world/old_stone.gd figure()): the same shape with a fraction of the triangles, its foot at nothing and one metre tall. How dark its skin is
## goes in the corners' colours, for petrified.gdshader to carve ("inked").
##   godot --headless --path . --script res://tools/land/cut_stone_figures.gd            -> assets/models/stone/<name>.res
## "goat_big" is ten metres tall and wants a finer one than there is in the game: give it a .glb made with tools/art/refine_model.py --triangles 48000 from the owner's full-size "Stiffles the Goat Guru"
##   ... -- /somewhere/guru.glb            (without one, goat_big stays as it is)
## [model, triangles near by, triangles further off, how it's turned over, only what's above this (as a share of the whole), and that on a lotus of its own]
const FIGURES := {"goat": ["res://assets/models/props/stiffles_guru.glb", 1700, 700, 0.0, 0.47], "goat_big": ["", 9000, 2400, 0.0, 0.47], "turtle": ["res://assets/models/props/turtle.glb", 2600, 800, PI]}


func _initialize() -> void:
	for name_: String in FIGURES:
		var how: Array = FIGURES[name_]; var given := OS.get_cmdline_user_args(); if how[0] == "" and given.is_empty(): continue
		var it: Node3D = _from(given[0]) if how[0] == "" else (load(how[0]) as PackedScene).instantiate(); if how.size() > 3: it.rotation.z = how[3]       # (the turtle was made lying on its back)
		var out := ArrayMesh.new(); var low := ArrayMesh.new(); var parts := []; var all := 0
		for m: MeshInstance3D in it.find_children("*", "MeshInstance3D", true, false):
			var xf := Transform3D.IDENTITY; var n: Node = m
			while n != it: xf = (n as Node3D).transform * xf; n = n.get_parent()
			for i in m.mesh.get_surface_count(): parts.append([m.mesh.surface_get_arrays(i), it.transform * xf, m.mesh.surface_get_material(i)]); all += (m.mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		var floor_ := INF; var top := -INF
		for q in parts: for p: Vector3 in q[0][Mesh.ARRAY_VERTEX]: var w: Vector3 = q[1] * p; floor_ = minf(floor_, w.y); top = maxf(top, w.y)
		for q in parts:
			var a: Array = q[0]; var xf: Transform3D = q[1]; var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var no: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var tall := top - floor_
			for i in v.size(): v[i] = (xf * v[i] - Vector3.UP * floor_) / tall; no[i] = (xf.basis * no[i]).normalized()
			var b := []; b.resize(Mesh.ARRAY_MAX); b[Mesh.ARRAY_VERTEX] = v; b[Mesh.ARRAY_NORMAL] = no; b[Mesh.ARRAY_TEX_UV] = a[Mesh.ARRAY_TEX_UV]; b[Mesh.ARRAY_INDEX] = a[Mesh.ARRAY_INDEX]
			b = _welded(b, _skin(q[2])); if how.size() > 4: b = _above(b, how[4]); all = (b[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
			var im := ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, b); im.generate_lods(60.0, 25.0, []); var share: float = float((a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3) / all if how.size() < 5 else 1.0
			for k in 2:
				var best: PackedInt32Array = b[Mesh.ARRAY_INDEX]
				for l in im.get_surface_lod_count(0): var idx := im.get_surface_lod_indices(0, l); if idx.size() / 3 >= how[1 + k] * share: best = idx
				_put(out if k == 0 else low, b, best, _lotus(k == 1) if how.size() > 4 else [])
		for k in 2:
			var mesh: ArrayMesh = [out, low][k]; var many := 0; for i in mesh.get_surface_count(): many += mesh.surface_get_array_index_len(i) / 3
			var path := "res://assets/models/stone/%s%s.res" % [name_, ["", "_light"][k]]; print("STONE ", path, " ", many, " of ", all, " triangles, box ", mesh.get_aabb(), " saved ", ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS))
		it.free()
	quit()


static func _skin(m: Material) -> Image:
	if not m is BaseMaterial3D or (m as BaseMaterial3D).albedo_texture == null: return null
	var i := (m as BaseMaterial3D).albedo_texture.get_image(); if i.is_compressed(): i.decompress()
	i.clear_mipmaps(); i.resize(512, 512, Image.INTERPOLATE_LANCZOS); return i


## Corners that lie on top of each other made into one (a model has them split wherever its skin's cut, and nothing can be left out there), with its normals smoothed over them and its skin's darkness in their colour.
static func _welded(b: Array, skin: Image) -> Array:
	var v: PackedVector3Array = b[Mesh.ARRAY_VERTEX]; var n: PackedVector3Array = b[Mesh.ARRAY_NORMAL]; var u: PackedVector2Array = b[Mesh.ARRAY_TEX_UV]; var seen := {}; var to := PackedInt32Array(); var v2 := PackedVector3Array(); var n2 := PackedVector3Array(); var ink := PackedFloat32Array(); var many := PackedInt32Array()
	for i in v.size():
		var at := Vector3i((v[i] * 2500.0).round())
		if not seen.has(at): seen[at] = v2.size(); v2.append(v[i]); n2.append(Vector3.ZERO); ink.append(0.0); many.append(0)
		var k: int = seen[at]; to.append(k); n2[k] += n[i]; many[k] += 1
		if skin: var c := skin.get_pixel(clampi(int(fposmod(u[i].x, 1.0) * 512.0), 0, 511), clampi(int(fposmod(u[i].y, 1.0) * 512.0), 0, 511)); ink[k] += c.get_luminance()
	var col := PackedColorArray()
	for k in v2.size(): n2[k] = n2[k].normalized(); var g: float = ink[k] / many[k] if skin else 1.0; col.append(Color(g, g, g))
	var idx := PackedInt32Array(); var had: PackedInt32Array = b[Mesh.ARRAY_INDEX]
	for i in range(0, had.size(), 3):
		var x := to[had[i]]; var y := to[had[i + 1]]; var z := to[had[i + 2]]
		if x != y and y != z and x != z: idx.append_array([x, y, z])
	var out := []; out.resize(Mesh.ARRAY_MAX); out[Mesh.ARRAY_VERTEX] = v2; out[Mesh.ARRAY_NORMAL] = n2; out[Mesh.ARRAY_COLOR] = col; out[Mesh.ARRAY_INDEX] = idx; print("STONE welded ", v.size(), " -> ", v2.size()); return out


## Only the corners that are used.
static func _put(mesh: ArrayMesh, b: Array, idx: PackedInt32Array, more := []) -> void:
	var to := {}; var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedColorArray(); var out := PackedInt32Array()
	for i in idx:
		if not to.has(i): to[i] = v.size(); v.append(b[Mesh.ARRAY_VERTEX][i]); n.append(b[Mesh.ARRAY_NORMAL][i]); u.append(b[Mesh.ARRAY_COLOR][i])
		out.append(to[i])
	for t: Array in more: for q: Array in t: out.append(v.size()); v.append(q[0]); n.append(q[1]); u.append(Color(q[2], q[2], q[2]))
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_COLOR] = u; a[Mesh.ARRAY_INDEX] = out; mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)


## Only who's sitting there, without the hill he sits on: what's above [cut], and as tall as leaves room for a lotus under him.
const SEAT := 0.155
static func _above(b: Array, cut: float) -> Array:
	var v: PackedVector3Array = b[Mesh.ARRAY_VERTEX]; var had: PackedInt32Array = b[Mesh.ARRAY_INDEX]; var idx := PackedInt32Array()
	for i in range(0, had.size(), 3):
		var fits := true
		for k in 3: var p := v[had[i + k]]; if p.y < cut or p.y < 0.535 and Vector2(p.x, p.z + 0.055).length() > 0.165: fits = false      # (his rock's round there, and what grows on it)
		if fits: idx.append_array([had[i], had[i + 1], had[i + 2]])
	idx = _in_one(idx, v.size())
	var up := (1.0 - SEAT) / (1.0 - cut)
	for i in v.size(): v[i] = Vector3(v[i].x * up, (v[i].y - cut) * up + SEAT - 0.012, (v[i].z + 0.05) * up)
	b[Mesh.ARRAY_VERTEX] = v; b[Mesh.ARRAY_INDEX] = idx; print("STONE cut out ", idx.size() / 3, " triangles"); return b


## The biggest piece, without the crumbs.
static func _in_one(idx: PackedInt32Array, many: int) -> PackedInt32Array:
	var root := PackedInt32Array(range(many)); var top := func(i: int) -> int:
		while root[i] != i: root[i] = root[root[i]]; i = root[i]
		return i
	for i in range(0, idx.size(), 3): for k in 2: var a: int = top.call(idx[i]); var b: int = top.call(idx[i + 1 + k]); if a != b: root[a] = b
	var n := {}; for i in range(0, idx.size(), 3): var a: int = top.call(idx[i]); n[a] = n.get(a, 0) + 1
	var out := PackedInt32Array(); for i in range(0, idx.size(), 3): if n[top.call(idx[i])] > 60: out.append_array([idx[i], idx[i + 1], idx[i + 2]])
	return out


## Two rows of petals round a drum: [[corner, normal, how light], x3] ...
static func _lotus(plain: bool) -> Array:
	var out := []; var r := 0.355
	var face := func(a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3, l: Vector3) -> void: out.append([[a, na, l.x], [b, nb, l.y], [c, nc, l.z]])
	var ring := func(r0: float, y0: float, r1: float, y1: float, light: float) -> void:
		var many := 14 if plain else 28
		for i in many:
			var a := TAU * i / many; var b := TAU * (i + 1) / many; var p := [Vector3(cos(a) * r0, y0, sin(a) * r0), Vector3(cos(b) * r0, y0, sin(b) * r0), Vector3(cos(b) * r1, y1, sin(b) * r1), Vector3(cos(a) * r1, y1, sin(a) * r1)]
			var up := Vector3(0, r0 - r1, 0); var side := y1 - y0; var na := (Vector3(cos(a), 0, sin(a)) * side + up).normalized(); var nb := (Vector3(cos(b), 0, sin(b)) * side + up).normalized()
			face.call(p[0], p[1], p[2], na, nb, nb, Vector3.ONE * light); face.call(p[0], p[2], p[3], na, nb, na, Vector3.ONE * light)
	ring.call(r + 0.035, -0.06, r + 0.030, 0.022, 0.55); ring.call(r + 0.030, 0.022, r - 0.05, 0.026, 0.5); ring.call(r - 0.06, 0.02, r - 0.045, SEAT - 0.02, 0.10); ring.call(r - 0.045, SEAT - 0.02, 0.0, SEAT, 0.45)
	for row in 2:
		var many := 13; var across := 4 if plain else 6; var along := 3 if plain else 5
		for i in many:
			var turn := TAU * (i + 0.5 * row) / many; var pts := []; var wide := TAU * r / many * (0.60 if row else 0.56)
			for j in along + 1:
				var t := float(j) / along; var line := []
				for k in across + 1:
					var u := (float(k) / across) * 2.0 - 1.0; var w := wide * sqrt(maxf(0.0, 1.0 - pow(t, 3.2))) * (0.78 + 0.5 * t * (1.0 - t)); var out_ := 0.030 * sin(PI * minf(t * 0.9 + 0.12, 1.0)) * (1.0 - 0.55 * u * u) + (0.022 * t if row else 0.030 * t * t)
					var y := (0.074 + 0.082 * t) if row else (0.078 - 0.060 * t); line.append(Vector3((r - 0.045 + out_), y, u * w).rotated(Vector3.UP, turn))
				pts.append(line)
			for j in along: for k in across:
				var a: Vector3 = pts[j][k]; var b: Vector3 = pts[j][k + 1]; var c: Vector3 = pts[j + 1][k + 1]; var d: Vector3 = pts[j + 1][k]; var n := (c - a).cross(d - b); if n.length() < 1e-9: continue
				n = n.normalized(); var away := Vector3((a.x + c.x) * 0.5, 0, (a.z + c.z) * 0.5).normalized(); var turned := n.dot(away) < 0.0; if turned: n = -n
				var l := func(jj: int, kk: int) -> float: var e: float = absf(float(kk) / across * 2.0 - 1.0); return lerpf(0.50, 0.06, pow(e, 3.0)) * lerpf(0.45, 1.0, float(jj) / along)
				var la: float = l.call(j, k); var lb: float = l.call(j, k + 1); var lc: float = l.call(j + 1, k + 1); var ld: float = l.call(j + 1, k)
				if turned: face.call(a, b, c, n, n, n, Vector3(la, lb, lc)); face.call(a, c, d, n, n, n, Vector3(la, lc, ld))
				else: face.call(a, c, b, n, n, n, Vector3(la, lc, lb)); face.call(a, d, c, n, n, n, Vector3(la, ld, lc))
	return out


static func _from(path: String) -> Node3D: var d := GLTFDocument.new(); var st := GLTFState.new(); d.append_from_file(path, st); return d.generate_scene(st)
