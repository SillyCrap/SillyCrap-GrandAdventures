extends RefCounted
## Real rocks: lumps that have been broken along flat planes, tall split blocks for cliffs, slabs, and stones a river's rolled smooth.
## Each is a mesh in metres that stands on y = 0 with a third of it below; the same seed always gives the same one. COLOR: a dice for
## each lump (r) and how high up it is (g). What they look like is shaders/land_rock.gdshader. [plain] is the same one with fewer faces, for further off.

static var _paints := {}


static func paint(place: Dictionary, stone := Color.WHITE) -> ShaderMaterial:
	var key := "%.2f %.2f %.2f %s" % [place.get("snow", 0.0), place.get("green", 0.0), place.get("wet", 0.0), stone.to_html()]
	if not _paints.has(key):
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/land_rock.gdshader"); m.set_shader_parameter("ground", load("res://assets/textures/land/ground.webp")); m.set_shader_parameter("ground_n", load("res://assets/textures/land/ground_n.webp")); m.set_shader_parameter("close", load("res://assets/textures/land/close.webp")); m.set_shader_parameter("close_n", load("res://assets/textures/land/close_n.webp"))
		m.set_shader_parameter("stone", stone); m.set_shader_parameter("lush", clampf(place.get("green", 0.0) + 0.5 * place.get("wet", 0.0), 0.0, 1.0)); _paints[key] = m
	return _paints[key]


## One lump: a ball [square] of the way to being a box, with [cuts] flat faces struck off it and its corners chipped. [worn]: how long a river's had it,
## 0 (sharp) to 1 (you could skim it). [deep]: how near the middle the faces are struck, as a share of the way out.
static func lump(r: RandomNumberGenerator, size: Vector3, cuts: int, fine: int, square := 0.4, rough := 0.05, deep := Vector2(0.62, 0.92), worn := 0.0) -> PackedVector3Array:
	var pts := PackedVector3Array(); var planes := []; var n := FastNoiseLite.new(); n.seed = r.randi() % 9999; n.frequency = 1.3; n.fractal_octaves = 3; var round_ := 0.02 + 0.30 * worn
	for i in cuts: planes.append(Plane(Vector3(r.randfn(), r.randfn() * 0.8, r.randfn()).normalized(), r.randf_range(deep.x, deep.y)))
	var slip := Plane(Vector3(r.randfn(), r.randfn() * 0.5, r.randfn()).normalized(), r.randf_range(-0.3, 0.3)); var along := slip.normal.cross(Vector3(r.randfn(), r.randfn(), r.randfn())).normalized() * r.randf_range(0.0, 0.16) * (1.0 - worn); var ball := []
	for f in 6:
		var up := Vector3.ZERO; up[f / 2] = 1.0 if f % 2 else -1.0; var a := Vector3.ZERO; a[(f / 2 + 1) % 3] = 1.0; var b := up.cross(a)
		for j in fine + 1:
			for i in fine + 1:
				var p := up + a * tan((float(i) / fine - 0.5) * PI * 0.5) + b * tan((float(j) / fine - 0.5) * PI * 0.5); p = p.normalized().lerp(p / 1.25, square)
				for q: Plane in planes: p -= q.normal * _over(q.distance_to(p), round_)
				ball.append(p + along * smoothstep(-0.05, 0.05, slip.distance_to(p)))                         # (one side's slipped along a crack)
	if worn < 0.6:                                                                                    # chips off whatever sticks out furthest
		for i in 5 + int(cuts * 0.6):
			var way := Vector3(r.randfn(), r.randfn(), r.randfn()).normalized(); var most := -9.0
			for p: Vector3 in ball: most = maxf(most, way.dot(p))
			var q := Plane(way, most - r.randf_range(0.04, 0.17)); for k in ball.size(): ball[k] -= way * maxf(q.distance_to(ball[k]), 0.0)
	for k in ball.size(): var p: Vector3 = ball[k]; ball[k] = p * (1.0 + rough * n.get_noise_3dv(p * 1.7)) * size * 0.5
	var row := fine + 1
	for f in 6:
		for j in fine:
			for i in fine:
				var k := f * row * row + j * row + i; var a: Vector3 = ball[k]; var b: Vector3 = ball[k + row]; var c: Vector3 = ball[k + 1]; var d: Vector3 = ball[k + row + 1]
				if a.distance_squared_to(d) < b.distance_squared_to(c): pts.append_array(PackedVector3Array([a, b, d, a, d, c]))
				else: pts.append_array(PackedVector3Array([a, b, c, c, b, d]))
	return pts


# how far past, with the turn eased over [k]
static func _over(d: float, k: float) -> float: return d if d > k else 0.0 if d < -k else (d + k) * (d + k) / (4.0 * k)


## Lumps [[points, where, dice, worn], ...] as one mesh. Broken faces are flat and meet at an edge; anything flatter than that runs on round. [soft]: how much the edges
## are eased. [kind]: 0 a cliff, 0.5 a rock, 1 out of a river, for what stone it's painted with.
## COLOR: dice, how high up it, how much it faces the sky (the same for every face that meets there, so the snow on top has no gaps). UV: kind, and how much it
## sticks out there (1 an edge, 0 a crevice, 0.5 flat).
static func mesh(lumps: Array, soft := 0.32, kind := 0.5) -> ArrayMesh:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray(); var uv := PackedVector2Array(); var hi := 0.01
	for l in lumps: for p in l[0]: hi = maxf(hi, (l[1] * p).y)
	for l in lumps:
		var at := {}; var first := v.size(); var pts: PackedVector3Array = l[0]; var face := PackedVector3Array(); var keys := []; var k_: float = l[3] if l.size() > 3 else kind
		for t in range(0, pts.size(), 3):
			var a: Vector3 = l[1] * pts[t]; var b: Vector3 = l[1] * pts[t + 1]; var d: Vector3 = l[1] * pts[t + 2]; var out := (d - a).cross(b - a); var mid := (a + b + d) / 3.0
			for p in [a, b, d]:
				var key: Vector3i = Vector3i((p * 120.0 + Vector3.ONE * 0.37).round()); v.append(p); face.append(out.normalized()); keys.append(key); c.append(Color(l[2], clampf(p.y / hi, 0.0, 1.0), 0.0))
				if at.has(key): at[key][0].append(out); at[key][1] += out; at[key][2] += mid - p; at[key][3] += (mid - p).length()
				else: at[key] = [[out], out, mid - p, (mid - p).length()]
		var limit := 0.80 if k_ < 0.9 else -1.0
		for i in range(first, v.size()):
			var here: Array = at[keys[i - first]]; var f := face[i - first]; var all := (here[1] as Vector3).normalized(); var mine := Vector3.ZERO
			for o: Vector3 in here[0]: if o.dot(f) > limit * o.length(): mine += o
			n.append((mine.normalized() if mine.length_squared() > 1e-14 else f).lerp(all, soft).normalized()); c[i].b = clampf(all.y, 0.0, 1.0); uv.append(Vector2(k_, clampf(0.5 - (here[2] as Vector3).dot(all) / maxf(here[3], 1e-4) * 1.6, 0.0, 1.0)))
	var arrays := []; arrays.resize(Mesh.ARRAY_MAX); arrays[Mesh.ARRAY_VERTEX] = v; arrays[Mesh.ARRAY_NORMAL] = n; arrays[Mesh.ARRAY_COLOR] = c; arrays[Mesh.ARRAY_TEX_UV] = uv; var st := SurfaceTool.new(); st.create_from_arrays(arrays); st.index(); return st.commit()


static func _at(p: Vector3, turn := Vector3.ZERO) -> Transform3D: return Transform3D(Basis.from_euler(turn), p)


# dice of its own for one lump, so that leaving out a small one doesn't change the rest
static func _own(r: RandomNumberGenerator) -> RandomNumberGenerator: var o := RandomNumberGenerator.new(); o.seed = r.randi(); return o


static func _dice(seed_: int) -> RandomNumberGenerator: var r := RandomNumberGenerator.new(); r.seed = seed_ * 7919 + 13; return r


## About a metre and a half across, with what's come off it lying round its foot. [plain]: for further off.
static func boulder(seed_: int, plain := false) -> ArrayMesh:
	var r := _dice(seed_); var l := []; var fine := 4 if plain else 9; var big := Vector3(r.randf_range(1.2, 2.0), r.randf_range(0.9, 1.6), r.randf_range(1.1, 1.7)); var flat := r.randf_range(0.35, 0.65); l.append([lump(r, big, 13, fine, flat, 0.06), _at(Vector3(0, big.y * 0.18, 0), Vector3(r.randf_range(-0.25, 0.25), 0, r.randf_range(-0.25, 0.25))), r.randf()])
	for i in r.randi_range(1, 3): var a := r.randf() * TAU; var s := r.randf_range(0.28, 0.6); l.append([lump(r, big * s * Vector3(1, r.randf_range(0.7, 1.1), 1), 11, 3 if plain else 6, r.randf_range(0.3, 0.7), 0.06), _at(Vector3(cos(a) * big.x * 0.56, big.y * s * 0.12, sin(a) * big.z * 0.56), Vector3(r.randf_range(-0.6, 0.6), r.randf() * 6.0, r.randf_range(-0.4, 0.4))), r.randf()])
	_rubble(r, l, Vector2(big.x, big.z) * 0.5, r.randi_range(6, 11), plain); return mesh(l, 0.12)


## One the river's been at: rounded, but you can still see where it was broken. Cobbles have washed up against it.
static func bank(seed_: int, plain := false) -> ArrayMesh:
	var r := _dice(seed_ + 300); var l := []; var big := Vector3(r.randf_range(1.2, 1.9), r.randf_range(0.7, 1.15), r.randf_range(1.0, 1.5)); l.append([lump(r, big, 7, 4 if plain else 9, r.randf_range(0.2, 0.5), 0.08, Vector2(0.66, 0.95), 0.55), _at(Vector3(0, big.y * 0.10, 0), Vector3(r.randf_range(-0.2, 0.2), 0, r.randf_range(-0.2, 0.2))), r.randf(), 0.8])
	_rubble(r, l, Vector2(big.x, big.z) * 0.5, r.randi_range(5, 9), plain, 1.0); return mesh(l, 0.35)


# What lies about the foot of a big one, mostly in the ground. [worn] as for a lump.
static func _rubble(r: RandomNumberGenerator, l: Array, reach: Vector2, many: int, plain: bool, worn := 0.0) -> void:
	var a := r.randf() * TAU
	for i in many:
		var o := _own(r); a += TAU / many * o.randf_range(0.3, 1.7); var s := 0.09 + 0.30 * pow(o.randf(), 2.2); var out := o.randf_range(0.92, 1.12) + s * 0.4
		if plain and s < 0.17: continue
		var tilt := 0.5 * (1.0 - worn); var where := _at(Vector3(cos(a) * reach.x * out, -s * 0.02, sin(a) * reach.y * out), Vector3(o.randf_range(-tilt, tilt), o.randf() * 6.0, o.randf_range(-tilt, tilt))); var size := Vector3(s * o.randf_range(1.0, 1.6), s * o.randf_range(0.6, 0.95), s)
		l.append([lump(o, size, 3 if worn > 0.5 else 8, 2 if plain else (4 if s > 0.18 else 3), 0.2 if worn > 0.5 else 0.5, 0.05, Vector2(0.62, 0.92), worn), where, o.randf(), 1.0 if worn > 0.5 else 0.5])


# Room for stones: big ones first, then smaller, each up against the ones that are there. Gives [[where, size], ...].
static func _packed(r: RandomNumberGenerator, many: int, small: float, big: float, wide: float) -> Array:
	var out := []
	for i in many:
		var s := lerpf(small, big, pow(r.randf(), 2.6)) if i > 0 else big * r.randf_range(0.75, 1.0); var best := Vector2.ZERO; var good := INF
		for t in 14:
			var q := Vector2.from_angle(r.randf() * TAU) * sqrt(r.randf()) * wide; var gap := INF
			for o in out: gap = minf(gap, q.distance_to(o[0]) - (s + o[1]) * 0.47)
			var score := absf(gap) * 3.0 + q.length() * 0.35 + (9.0 if gap < -0.02 else 0.0) if not out.is_empty() else q.length()
			if score < good: good = score; best = q
		if good < 8.0: out.append([best, s])
	return out


## A scatter of broken stones, from a fist to a loaf.
static func stones(seed_: int, plain := false) -> ArrayMesh:
	var r := _dice(seed_ + 400); var l := []
	for q in _packed(r, r.randi_range(7, 12), 0.05, 0.36, 0.85):
		var s: float = q[1]; var o := _own(r)
		if plain and s < 0.11: continue
		l.append([lump(o, Vector3(s * o.randf_range(0.9, 1.5), s * o.randf_range(0.55, 0.9), s), 8, 2 if plain or s < 0.10 else 4, 0.5, 0.05), _at(Vector3(q[0].x, s * 0.06, q[0].y), Vector3(o.randf_range(-0.5, 0.5), o.randf() * 6.0, o.randf_range(-0.5, 0.5))), o.randf()])
	return mesh(l, 0.1)


## Stones the water's had for a long while, packed where it left them.
static func cobbles(seed_: int, plain := false) -> ArrayMesh:
	var r := _dice(seed_ + 800); var l := []
	for q in _packed(r, r.randi_range(10, 16), 0.06, 0.52, 1.0):
		var s: float = q[1]; var o := _own(r)
		if plain and s < 0.13: continue
		l.append([lump(o, Vector3(s * o.randf_range(0.95, 1.45), s * o.randf_range(0.45, 0.8), s * o.randf_range(0.85, 1.1)), o.randi_range(2, 5), 2 if plain or s < 0.10 else 5 if s > 0.3 else 4, o.randf_range(0.0, 0.35), 0.10, Vector2(0.62, 0.92), 1.0), _at(Vector3(q[0].x, s * 0.03, q[0].y), Vector3(o.randf_range(-0.25, 0.25), o.randf() * 6.0, o.randf_range(-0.25, 0.25))), o.randf(), 1.0])
	return mesh(l, 0.9)


## A flat one, half buried; good to sit on.
static func slab(seed_: int, plain := false) -> ArrayMesh:
	var r := _dice(seed_ + 1200); var l := []; var y := 0.0; var fine := 3 if plain else 7
	for i in r.randi_range(1, 3): var s := Vector3(r.randf_range(1.5, 2.6), r.randf_range(0.32, 0.55), r.randf_range(1.1, 1.9)) * (1.0 - 0.18 * i); l.append([lump(r, s * Vector3(1, 1.3, 1), 12, fine, 0.8), _at(Vector3(r.randf_range(-0.3, 0.3), y + s.y * 0.2, r.randf_range(-0.3, 0.3)), Vector3(r.randf_range(-0.06, 0.06), r.randf_range(-0.5, 0.5), r.randf_range(-0.06, 0.06))), r.randf()]); y += s.y * 0.58
	_rubble(r, l, Vector2(1.0, 0.75), r.randi_range(3, 7), plain); return mesh(l, 0.12)


## Part of a cliff: blocks split off from one another, wide and narrow, each broken off at its own height, steps at their feet. It looks
## out along +z; its back goes in the hill. About 5 m across and up to 5 high.
static func crag(seed_: int, plain := false) -> ArrayMesh:
	var r := _dice(seed_ + 1600); var fine := 3 if plain else 6; var l := []; var x := -2.6; var peak := r.randf_range(-1.6, 1.6); var tip := r.randf_range(-0.10, 0.10)
	while x < 2.4:
		var wide := r.randf_range(0.7, 1.2) if r.randf() < 0.4 else r.randf_range(1.4, 2.7); var high := r.randf_range(3.4, 5.2) * (1.0 - 0.20 * absf(x + wide * 0.5 - peak)); var z := r.randf_range(-0.7, 0.3)
		for k in r.randi_range(1, 3):
			var s := Vector3(wide * 1.18, high + 1.8, r.randf_range(1.5, 2.4)); l.append([lump(r, s, 13, fine, 0.80, 0.05, Vector2(0.70, 1.02)), _at(Vector3(x + wide * 0.5 + r.randf_range(-0.2, 0.2) * k, high * 0.5 - 1.0, z), Vector3(r.randf_range(-0.14, 0.0), r.randf_range(-0.35, 0.35), tip + r.randf_range(-0.06, 0.06))), r.randf()]); high *= r.randf_range(0.25, 0.6); wide *= r.randf_range(0.6, 0.95); z += r.randf_range(0.6, 1.1)
			if high < 0.5: break
		x += maxf(wide, 0.8)
	return mesh(l, 0.12, 0.0)


## A tall one on its own, or a few together.
static func spire(seed_: int, plain := false) -> ArrayMesh:
	var r := _dice(seed_ + 2000); var fine := 3 if plain else 6; var l := []
	for i in r.randi_range(2, 4): var a := r.randf() * TAU; var q := 0.0 if i == 0 else r.randf_range(0.5, 0.95); var high := r.randf_range(3.2, 5.2) * (1.0 if i == 0 else r.randf_range(0.3, 0.7)); var s := Vector3(r.randf_range(0.9, 1.4), high + 1.0, r.randf_range(0.8, 1.3)) * Vector3(1.0 if i == 0 else 0.8, 1, 1); l.append([lump(r, s, 11, fine, 0.75, 0.04, Vector2(0.74, 1.02)), _at(Vector3(cos(a) * q, high * 0.5 - 0.7, sin(a) * q), Vector3(r.randf_range(-0.1, 0.1), r.randf() * 6.0, r.randf_range(-0.1, 0.1))), r.randf()])
	return mesh(l, 0.12, 0.0)


## Wind-packed snow that's crept out over an edge: rounded on top, undercut in front (+z), about 2 m along.
static func cornice(seed_: int) -> ArrayMesh:
	var r := _dice(seed_ + 2400); var l := []
	for i in 4: var x := -0.9 + i * 0.6 + r.randf_range(-0.12, 0.12); var s := Vector3(r.randf_range(0.9, 1.3), r.randf_range(0.42, 0.66), r.randf_range(1.1, 1.7)); l.append([lump(r, s, 3, 4, 0.12, 0.10, Vector2(0.80, 0.98), 0.7), _at(Vector3(x, 0.10, r.randf_range(0.05, 0.35)), Vector3(r.randf_range(0.10, 0.28), r.randf_range(-0.2, 0.2), 0)), r.randf()])
	return mesh(l, 0.95)


## A heap of it: along a road, against a rock.
static func heap(seed_: int) -> ArrayMesh:
	var r := _dice(seed_ + 2800); var l := []
	for i in r.randi_range(3, 5): var s := Vector3(r.randf_range(0.7, 1.4), r.randf_range(0.4, 0.75), r.randf_range(0.6, 1.0)); l.append([lump(r, s, 4, 4, 0.15, 0.10, Vector2(0.78, 0.98), 0.7), _at(Vector3(r.randf_range(-0.8, 0.8), 0.05, r.randf_range(-0.2, 0.2)), Vector3(0, r.randf_range(-0.5, 0.5), 0)), r.randf()])
	return mesh(l, 0.9)
