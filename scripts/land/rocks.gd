extends RefCounted
## Real rocks: lumps that have been broken along flat planes, tall split blocks for cliffs, slabs, and stones a river's rolled smooth.
## Each is a mesh in metres that stands on y = 0 with a third of it below; the same seed always gives the same one. COLOR: a dice for
## each lump (r) and how high up it is (g). What they look like is shaders/land_rock.gdshader.

static var _paints := {}


static func paint(place: Dictionary, stone := Color.WHITE) -> ShaderMaterial:
	var key := "%.2f %.2f %.2f %s" % [place.get("snow", 0.0), place.get("green", 0.0), place.get("wet", 0.0), stone.to_html()]
	if not _paints.has(key):
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/land_rock.gdshader"); m.set_shader_parameter("ground", load("res://assets/textures/land/ground.webp")); m.set_shader_parameter("ground_n", load("res://assets/textures/land/ground_n.webp"))
		m.set_shader_parameter("stone", stone); m.set_shader_parameter("lush", clampf(place.get("green", 0.0) + 0.5 * place.get("wet", 0.0), 0.0, 1.0)); _paints[key] = m
	return _paints[key]


## One lump: a ball [square] of the way to being a box, with [cuts] flat faces struck off it.
static func lump(r: RandomNumberGenerator, size: Vector3, cuts: int, fine: int, square := 0.4, rough := 0.05, deep := Vector2(0.62, 0.92)) -> PackedVector3Array:
	var pts := PackedVector3Array(); var planes := []; var n := FastNoiseLite.new(); n.seed = r.randi() % 9999; n.frequency = 1.3
	for i in cuts: planes.append(Plane(Vector3(r.randfn(), r.randfn() * 0.8, r.randfn()).normalized(), r.randf_range(deep.x, deep.y)))
	for f in 6:
		var up := Vector3.ZERO; up[f / 2] = 1.0 if f % 2 else -1.0; var a := Vector3.ZERO; a[(f / 2 + 1) % 3] = 1.0; var b := up.cross(a); var grid := []
		for j in fine + 1:
			for i in fine + 1:
				var p := up + a * tan((float(i) / fine - 0.5) * PI * 0.5) + b * tan((float(j) / fine - 0.5) * PI * 0.5); p = p.normalized().lerp(p / 1.25, square)
				for q: Plane in planes: p -= q.normal * maxf(0.0, q.distance_to(p))
				grid.append((p * (1.0 + rough * n.get_noise_3dv(p * 1.7))) * size * 0.5)
		for j in fine:
			for i in fine: var k := j * (fine + 1) + i; pts.append_array(PackedVector3Array([grid[k], grid[k + fine + 1], grid[k + 1], grid[k + 1], grid[k + fine + 1], grid[k + fine + 2]]))
	return pts


## Lumps [[points, where, dice], ...] as one mesh: broken faces stay flat, with their edges just softened. Colour: dice, how high up it, how much it faces the sky
## (the same for every face that meets there, so the snow on top has no gaps).
static func mesh(lumps: Array, soft := 0.32) -> ArrayMesh:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray(); var hi := 0.01
	for l in lumps: for p in l[0]: hi = maxf(hi, (l[1] * p).y)
	for l in lumps:
		var at := {}; var first := v.size(); var pts: PackedVector3Array = l[0]; var face := PackedVector3Array()
		for t in range(0, pts.size(), 3):
			var a: Vector3 = l[1] * pts[t]; var b: Vector3 = l[1] * pts[t + 1]; var d: Vector3 = l[1] * pts[t + 2]; var out := (d - a).cross(b - a)
			for p in [a, b, d]: v.append(p); face.append(out.normalized()); var key: Vector3i = Vector3i((p * 120.0 + Vector3.ONE * 0.37).round()); at[key] = at.get(key, Vector3.ZERO) + out; c.append(Color(l[2], clampf(p.y / hi, 0.0, 1.0), 0.0))
		for i in range(first, v.size()): var all := (at[Vector3i((v[i] * 120.0 + Vector3.ONE * 0.37).round())] as Vector3).normalized(); n.append(face[i - first].lerp(all, soft).normalized()); c[i].b = clampf(all.y, 0.0, 1.0)
	var arrays := []; arrays.resize(Mesh.ARRAY_MAX); arrays[Mesh.ARRAY_VERTEX] = v; arrays[Mesh.ARRAY_NORMAL] = n; arrays[Mesh.ARRAY_COLOR] = c; var st := SurfaceTool.new(); st.create_from_arrays(arrays); st.index(); return st.commit()


static func _at(p: Vector3, turn := Vector3.ZERO) -> Transform3D: return Transform3D(Basis.from_euler(turn), p)


static func _dice(seed_: int) -> RandomNumberGenerator: var r := RandomNumberGenerator.new(); r.seed = seed_ * 7919 + 13; return r


## About a metre and a half across.
static func boulder(seed_: int, fine := 5) -> ArrayMesh:
	var r := _dice(seed_); var l := []; var big := Vector3(r.randf_range(1.3, 1.9), r.randf_range(1.0, 1.5), r.randf_range(1.2, 1.7)); l.append([lump(r, big, 15, fine, 0.45), _at(Vector3(0, big.y * 0.22, 0), Vector3(r.randf_range(-0.2, 0.2), 0, r.randf_range(-0.2, 0.2))), r.randf()])
	for i in r.randi_range(0, 2): var a := r.randf() * TAU; var s := r.randf_range(0.35, 0.7); l.append([lump(r, big * s, 11, maxi(fine - 2, 2), 0.45), _at(Vector3(cos(a) * big.x * 0.55, big.y * s * 0.2, sin(a) * big.z * 0.55), Vector3(r.randf(), r.randf() * 6.0, 0)), r.randf()])
	return mesh(l)


## A handful of broken stones, each the size of a loaf.
static func stones(seed_: int, fine := 2) -> ArrayMesh:
	var r := _dice(seed_ + 400); var l := []
	for i in r.randi_range(4, 7): var s := r.randf_range(0.10, 0.34); var a := r.randf() * TAU; var q := sqrt(r.randf()) * 0.75; l.append([lump(r, Vector3(s * r.randf_range(0.9, 1.5), s * 0.75, s), 8, fine if s > 0.18 else 2, 0.45, 0.0), _at(Vector3(cos(a) * q, s * 0.16, sin(a) * q), Vector3(r.randf_range(-0.4, 0.4), r.randf() * 6.0, r.randf_range(-0.4, 0.4))), r.randf()])
	return mesh(l)


## Stones the water's had for a long while.
static func cobbles(seed_: int) -> ArrayMesh:
	var r := _dice(seed_ + 800); var l := []
	for i in r.randi_range(5, 8): var s := r.randf_range(0.14, 0.46); var a := r.randf() * TAU; var q := sqrt(r.randf()) * 0.95; l.append([lump(r, Vector3(s * r.randf_range(1.0, 1.5), s * r.randf_range(0.5, 0.75), s), 2, 3, 0.1, 0.06, Vector2(0.8, 0.95)), _at(Vector3(cos(a) * q, s * 0.12, sin(a) * q), Vector3(0, r.randf() * 6.0, 0)), r.randf()])
	return mesh(l, 0.85)


## A flat one, half buried; good to sit on.
static func slab(seed_: int, fine := 4) -> ArrayMesh:
	var r := _dice(seed_ + 1200); var l := []; var y := 0.0
	for i in r.randi_range(1, 3): var s := Vector3(r.randf_range(1.5, 2.6), r.randf_range(0.32, 0.55), r.randf_range(1.1, 1.9)) * (1.0 - 0.18 * i); l.append([lump(r, s * Vector3(1, 1.3, 1), 12, fine, 0.8), _at(Vector3(r.randf_range(-0.3, 0.3), y + s.y * 0.2, r.randf_range(-0.3, 0.3)), Vector3(r.randf_range(-0.06, 0.06), r.randf_range(-0.5, 0.5), r.randf_range(-0.06, 0.06))), r.randf()]); y += s.y * 0.75
	return mesh(l)


## Part of a cliff: blocks split off from one another, wide and narrow, each broken off at its own height, steps at their feet. It looks
## out along +z; its back goes in the hill. About 5 m across and up to 5 high.
static func crag(seed_: int, fine := 3) -> ArrayMesh:
	var r := _dice(seed_ + 1600); var l := []; var x := -2.6; var peak := r.randf_range(-1.6, 1.6); var tip := r.randf_range(-0.10, 0.10)
	while x < 2.4:
		var wide := r.randf_range(0.7, 1.2) if r.randf() < 0.4 else r.randf_range(1.4, 2.7); var high := r.randf_range(3.4, 5.2) * (1.0 - 0.20 * absf(x + wide * 0.5 - peak)); var z := r.randf_range(-0.7, 0.3)
		for k in r.randi_range(1, 3):
			var s := Vector3(wide * 1.18, high + 1.8, r.randf_range(1.5, 2.4)); l.append([lump(r, s, 13, fine, 0.80, 0.05, Vector2(0.70, 1.02)), _at(Vector3(x + wide * 0.5 + r.randf_range(-0.2, 0.2) * k, high * 0.5 - 1.0, z), Vector3(r.randf_range(-0.14, 0.0), r.randf_range(-0.35, 0.35), tip + r.randf_range(-0.06, 0.06))), r.randf()]); high *= r.randf_range(0.25, 0.6); wide *= r.randf_range(0.6, 0.95); z += r.randf_range(0.6, 1.1)
			if high < 0.5: break
		x += maxf(wide, 0.8)
	return mesh(l, 0.3)


## A tall one on its own, or a few together.
static func spire(seed_: int, fine := 3) -> ArrayMesh:
	var r := _dice(seed_ + 2000); var l := []
	for i in r.randi_range(2, 4): var a := r.randf() * TAU; var q := 0.0 if i == 0 else r.randf_range(0.5, 0.95); var high := r.randf_range(3.2, 5.2) * (1.0 if i == 0 else r.randf_range(0.3, 0.7)); var s := Vector3(r.randf_range(0.9, 1.4), high + 1.0, r.randf_range(0.8, 1.3)) * Vector3(1.0 if i == 0 else 0.8, 1, 1); l.append([lump(r, s, 11, fine, 0.75, 0.04, Vector2(0.74, 1.02)), _at(Vector3(cos(a) * q, high * 0.5 - 0.7, sin(a) * q), Vector3(r.randf_range(-0.1, 0.1), r.randf() * 6.0, r.randf_range(-0.1, 0.1))), r.randf()])
	return mesh(l, 0.25)


## Wind-packed snow that's crept out over an edge: rounded on top, undercut in front (+z), about 2 m along.
static func cornice(seed_: int) -> ArrayMesh:
	var r := _dice(seed_ + 2400); var l := []
	for i in 4: var x := -0.9 + i * 0.6 + r.randf_range(-0.12, 0.12); var s := Vector3(r.randf_range(0.9, 1.3), r.randf_range(0.42, 0.66), r.randf_range(1.1, 1.7)); l.append([lump(r, s, 3, 4, 0.12, 0.10, Vector2(0.80, 0.98)), _at(Vector3(x, 0.10, r.randf_range(0.05, 0.35)), Vector3(r.randf_range(0.10, 0.28), r.randf_range(-0.2, 0.2), 0)), r.randf()])
	return mesh(l, 0.95)


## A heap of it: along a road, against a rock.
static func heap(seed_: int) -> ArrayMesh:
	var r := _dice(seed_ + 2800); var l := []
	for i in r.randi_range(3, 5): var s := Vector3(r.randf_range(0.7, 1.4), r.randf_range(0.4, 0.75), r.randf_range(0.6, 1.0)); l.append([lump(r, s, 4, 4, 0.15, 0.10, Vector2(0.78, 0.98)), _at(Vector3(r.randf_range(-0.8, 0.8), 0.05, r.randf_range(-0.2, 0.2)), Vector3(0, r.randf_range(-0.5, 0.5), 0)), r.randf()])
	return mesh(l, 0.9)
