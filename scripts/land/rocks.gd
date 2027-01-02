extends RefCounted
## Real rocks: lumps that have been broken along flat planes, tall split blocks for cliffs, slabs, and stones a river's rolled smooth.
## Each is a mesh in metres that stands on y = 0 with a third of it below; the same seed always gives the same one. COLOR: a dice for
## each lump (r) and how high up it is (g). What they look like is shaders/land_rock.gdshader. [plain] is the same one with fewer faces, for further off.

const FINE := preload("res://scripts/visual/how_fine.gd")
const SPOM_NATIVE := preload("res://scripts/visual/spom_native_land.gd")
static var _paints := {}



## What heaps of snow are made of: the same as the snow on the ground.
static var _white: ShaderMaterial
static func white() -> ShaderMaterial:
	if _white == null: _white = ShaderMaterial.new(); _white.shader = load("res://shaders/land_snow.gdshader"); _white.set_shader_parameter("ground", load("res://assets/textures/land/ground.webp")); _white.set_shader_parameter("ground_n", load("res://assets/textures/land/ground_n.webp"))
	return _white


static func paint(place: Dictionary, stone := Color.WHITE, weather := false, spom_mode:=0) -> ShaderMaterial:      # (weather: how mossy it is and which stone is up to climate.gd)
	var key := "%.2f %.2f %.2f %s" % [place.get("snow", 0.0), place.get("green", 0.0), place.get("wet", 0.0), stone.to_html()] if not weather else "weather"
	if spom_mode>0 and not preload("res://scripts/visual/spom_painted_materials.gd").capable_renderer():spom_mode=0
	if spom_mode>0:key+=" spom%d"%spom_mode
	if not _paints.has(key):
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/land_rock.gdshader"); m.set_shader_parameter("ground", load("res://assets/textures/land/ground.webp")); m.set_shader_parameter("ground_n", load("res://assets/textures/land/ground_n.webp")); m.set_shader_parameter("close", load("res://assets/textures/land/close.webp")); m.set_shader_parameter("close_n", load("res://assets/textures/land/close_n.webp"))
		m.set_shader_parameter("stone", stone); m.set_shader_parameter("lush", clampf(place.get("green", 0.0) + 0.5 * place.get("wet", 0.0), 0.0, 1.0));
		if weather: load("res://scripts/land/climate.gd").tell(m)
		if spom_mode>0:m=SPOM_NATIVE.make_variant(m,2,spom_mode==2,true)
		_paints[key] = m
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
	var r := _dice(seed_); var l := []; var fine := 4 if plain else FINE.cuts(9); var big := Vector3(r.randf_range(1.2, 2.0), r.randf_range(0.9, 1.6), r.randf_range(1.1, 1.7)); var flat := r.randf_range(0.35, 0.65); l.append([lump(r, big, 13, fine, flat, 0.06), _at(Vector3(0, big.y * 0.18, 0), Vector3(r.randf_range(-0.25, 0.25), 0, r.randf_range(-0.25, 0.25))), r.randf()])
	for i in r.randi_range(1, 3): var a := r.randf() * TAU; var s := r.randf_range(0.28, 0.6); l.append([lump(r, big * s * Vector3(1, r.randf_range(0.7, 1.1), 1), 11, 3 if plain else FINE.cuts(6), r.randf_range(0.3, 0.7), 0.06), _at(Vector3(cos(a) * big.x * 0.56, big.y * s * 0.12, sin(a) * big.z * 0.56), Vector3(r.randf_range(-0.6, 0.6), r.randf() * 6.0, r.randf_range(-0.4, 0.4))), r.randf()])
	_rubble(r, l, Vector2(big.x, big.z) * 0.5, r.randi_range(6, 11), plain); return mesh(l, 0.12)


## One the river's been at: rounded, but you can still see where it was broken. Cobbles have washed up against it.
static func bank(seed_: int, plain := false) -> ArrayMesh:
	var r := _dice(seed_ + 300); var l := []; var big := Vector3(r.randf_range(1.2, 1.9), r.randf_range(0.7, 1.15), r.randf_range(1.0, 1.5)); l.append([lump(r, big, 7, 4 if plain else FINE.cuts(9), r.randf_range(0.2, 0.5), 0.08, Vector2(0.66, 0.95), 0.55), _at(Vector3(0, big.y * 0.10, 0), Vector3(r.randf_range(-0.2, 0.2), 0, r.randf_range(-0.2, 0.2))), r.randf(), 0.8])
	_rubble(r, l, Vector2(big.x, big.z) * 0.5, r.randi_range(5, 9), plain, 1.0); return mesh(l, 0.35)


# What lies about the foot of a big one, mostly in the ground. [worn] as for a lump.
static func _rubble(r: RandomNumberGenerator, l: Array, reach: Vector2, many: int, plain: bool, worn := 0.0) -> void:
	var a := r.randf() * TAU
	for i in many:
		var o := _own(r); a += TAU / many * o.randf_range(0.3, 1.7); var s := 0.09 + 0.30 * pow(o.randf(), 2.2); var out := o.randf_range(0.92, 1.12) + s * 0.4
		if plain and s < 0.17: continue
		var tilt := 0.5 * (1.0 - worn); var where := _at(Vector3(cos(a) * reach.x * out, -s * 0.02, sin(a) * reach.y * out), Vector3(o.randf_range(-tilt, tilt), o.randf() * 6.0, o.randf_range(-tilt, tilt))); var size := Vector3(s * o.randf_range(1.0, 1.6), s * o.randf_range(0.6, 0.95), s)
		l.append([lump(o, size, 3 if worn > 0.5 else 8, 2 if plain else FINE.cuts(4 if s > 0.18 else 3), 0.2 if worn > 0.5 else 0.5, 0.05, Vector2(0.62, 0.92), worn), where, o.randf(), 1.0 if worn > 0.5 else 0.5])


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
		l.append([lump(o, Vector3(s * o.randf_range(0.9, 1.5), s * o.randf_range(0.55, 0.9), s), 8, (2 if s > 0.22 else 1) if plain else 2 if s < 0.10 else FINE.cuts(4), 0.5, 0.05), _at(Vector3(q[0].x, s * 0.06, q[0].y), Vector3(o.randf_range(-0.5, 0.5), o.randf() * 6.0, o.randf_range(-0.5, 0.5))), o.randf()])
	return mesh(l, 0.1)


## Stones the water's had for a long while, packed where it left them.
static func cobbles(seed_: int, plain := false) -> ArrayMesh:
	var r := _dice(seed_ + 800); var l := []
	for q in _packed(r, r.randi_range(10, 16), 0.06, 0.52, 1.0):
		var s: float = q[1]; var o := _own(r)
		if plain and s < 0.13: continue
		l.append([lump(o, Vector3(s * o.randf_range(0.95, 1.45), s * o.randf_range(0.45, 0.8), s * o.randf_range(0.85, 1.1)), o.randi_range(2, 5), (2 if s > 0.24 else 1) if plain else 2 if s < 0.10 else FINE.cuts(5 if s > 0.3 else 4), o.randf_range(0.0, 0.35), 0.10, Vector2(0.62, 0.92), 1.0), _at(Vector3(q[0].x, s * 0.03, q[0].y), Vector3(o.randf_range(-0.25, 0.25), o.randf() * 6.0, o.randf_range(-0.25, 0.25))), o.randf(), 1.0])
	return mesh(l, 0.9)


## One step of a stair, [wide] metres across: two or three rough blocks, side by side, tops at y = 0, their fronts to +z. Worn, chipped, none quite level.
static func step(seed_: int, wide: float, plain := false) -> ArrayMesh:
	var r := _dice(seed_ + 3600); var l := []; var x := -wide * 0.5; var many := maxi(1, roundi(wide / 1.25)); var cuts_ := []
	for i in many: cuts_.append(r.randf_range(0.7, 1.3))
	var all := 0.0; for q in cuts_: all += q
	for q in cuts_:
		var o := _own(r); var w: float = wide * q / all; var deep_ := o.randf_range(0.86, 0.98)
		l.append([lump(o, Vector3(w * 1.24, 0.62, deep_ * 1.25), 3, 2 if plain else FINE.cuts(6), 0.94, 0.025, Vector2(0.92, 1.08), 0.12), _at(Vector3(x + w * 0.5, -0.255 + o.randf_range(-0.02, 0.012), o.randf_range(-0.03, 0.03)), Vector3(o.randf_range(-0.012, 0.012), o.randf_range(-0.03, 0.03), o.randf_range(-0.018, 0.018))), o.randf()]); x += w
	return mesh(l, 0.12)


## A stone set by the side of a road, a third of it in the ground.
static func kerb(seed_: int, plain := false) -> ArrayMesh:
	var r := _dice(seed_ + 4000); return mesh([[lump(r, Vector3(r.randf_range(0.5, 0.9), r.randf_range(0.36, 0.55), r.randf_range(0.36, 0.5)), 8, 2 if plain else FINE.cuts(5), r.randf_range(0.5, 0.85), 0.05, Vector2(0.66, 0.95), 0.25), _at(Vector3(0, 0.06, 0), Vector3(r.randf_range(-0.12, 0.12), r.randf_range(-0.2, 0.2), r.randf_range(-0.12, 0.12))), r.randf()]], 0.2)


## A flat one, half buried; good to sit on.
static func slab(seed_: int, plain := false) -> ArrayMesh:
	var r := _dice(seed_ + 1200); var l := []; var y := 0.0; var fine := 3 if plain else FINE.cuts(7)
	for i in r.randi_range(1, 3): var s := Vector3(r.randf_range(1.5, 2.6), r.randf_range(0.32, 0.55), r.randf_range(1.1, 1.9)) * (1.0 - 0.18 * i); l.append([lump(r, s * Vector3(1, 1.3, 1), 12, fine, 0.8), _at(Vector3(r.randf_range(-0.3, 0.3), y + s.y * 0.2, r.randf_range(-0.3, 0.3)), Vector3(r.randf_range(-0.06, 0.06), r.randf_range(-0.5, 0.5), r.randf_range(-0.06, 0.06))), r.randf()]); y += s.y * 0.58
	_rubble(r, l, Vector2(1.0, 0.75), r.randi_range(3, 7), plain); return mesh(l, 0.12)


## Part of a cliff: blocks split off from one another, wide and narrow, each broken off at its own height, steps at their feet. It looks
## out along +z; its back goes in the hill. About 5 m across and up to 5 high.
static func crag(seed_: int, plain := false, speck := false) -> ArrayMesh:
	var r := _dice(seed_ + 1600); var fine := 2 if speck else 3 if plain else FINE.cuts(6); var l := []; var x := -2.6; var peak := r.randf_range(-1.6, 1.6); var tip := r.randf_range(-0.10, 0.10)
	while x < 2.4:
		var wide := r.randf_range(0.7, 1.2) if r.randf() < 0.4 else r.randf_range(1.4, 2.7); var high := r.randf_range(3.4, 5.2) * (1.0 - 0.20 * absf(x + wide * 0.5 - peak)); var z := r.randf_range(-0.7, 0.3)
		for k in r.randi_range(1, 3):
			var s := Vector3(wide * 1.18, high + 1.8, r.randf_range(1.5, 2.4)); l.append([lump(r, s, 13, fine, 0.80, 0.05, Vector2(0.70, 1.02)), _at(Vector3(x + wide * 0.5 + r.randf_range(-0.2, 0.2) * k, high * 0.5 - 1.0, z), Vector3(r.randf_range(-0.14, 0.0), r.randf_range(-0.35, 0.35), tip + r.randf_range(-0.06, 0.06))), r.randf()]); high *= r.randf_range(0.25, 0.6); wide *= r.randf_range(0.6, 0.95); z += r.randf_range(0.6, 1.1)
			if high < 0.5: break
		x += maxf(wide, 0.8)
	return mesh(l, 0.12, 0.0)


## A tall one on its own, or a few together.
static func spire(seed_: int, plain := false) -> ArrayMesh:
	var r := _dice(seed_ + 2000); var fine := 3 if plain else FINE.cuts(6); var l := []
	for i in r.randi_range(2, 4): var a := r.randf() * TAU; var q := 0.0 if i == 0 else r.randf_range(0.5, 0.95); var high := r.randf_range(3.2, 5.2) * (1.0 if i == 0 else r.randf_range(0.3, 0.7)); var s := Vector3(r.randf_range(0.9, 1.4), high + 1.0, r.randf_range(0.8, 1.3)) * Vector3(1.0 if i == 0 else 0.8, 1, 1); l.append([lump(r, s, 11, fine, 0.75, 0.04, Vector2(0.74, 1.02)), _at(Vector3(cos(a) * q, high * 0.5 - 0.7, sin(a) * q), Vector3(r.randf_range(-0.1, 0.1), r.randf() * 6.0, r.randf_range(-0.1, 0.1))), r.randf()])
	return mesh(l, 0.12, 0.0)


## Snow built out over a drop: flush with the ground behind, a round lip in front, curling back underneath, and nothing at either end, so one runs into
## the next. The edge is along x and the drop's at +z. About 2.8 m of it.
static func cornice(seed_: int, plain := false) -> ArrayMesh:
	var r := _dice(seed_ + 2400); var n := FastNoiseLite.new(); n.seed = r.randi() % 9999; n.frequency = 0.55; n.fractal_octaves = 3; var rows := []; var many := 8 if plain else 20
	for i in many + 1:
		var u := float(i) / many * 2.0 - 1.0; var x := u * 1.4; var ends := smoothstep(0.0, 0.75, 1.0 - absf(u)); var a := n.get_noise_1d(x * 1.6); var b := n.get_noise_1d(x * 3.4 + 40.0); var out: float = ends * (0.52 + 0.55 * a + 0.16 * b); var up: float = ends * (0.30 + 0.20 * b); var low := (1.0 - ends) * 0.22; var row := []
		for q in [[-1.55, -0.20], [-1.15, -0.05], [-0.72, up * 0.30], [-0.30, up * 0.68], [0.08 + out * 0.15, up * 0.95], [out * 0.62, up], [out * 0.92, up * 0.80], [out * 1.04, up * 0.42], [out * 0.98, up * 0.04], [out * 0.74, -0.10 * ends], [out * 0.36, -0.20 * ends], [0.02, -0.42], [-0.12, -0.75]]: row.append(Vector3(x + 0.06 * b, q[1] - low, q[0]))
		rows.append(row)
	return _snow(rows, r.randf())


## Snow the wind's left: long, low, steeper on the lee side, running out to nothing all round.
static func heap(seed_: int, plain := false) -> ArrayMesh:
	var r := _dice(seed_ + 2800); var n := FastNoiseLite.new(); n.seed = r.randi() % 9999; n.frequency = 0.6; n.fractal_octaves = 3; var rows := []; var many := 8 if plain else 18; var over := 4 if plain else 9; var long := r.randf_range(1.5, 2.0); var wide := r.randf_range(0.8, 1.15); var high := r.randf_range(0.34, 0.55); var lee := r.randf_range(0.15, 0.45)
	for i in many + 1:
		var u := float(i) / many * 2.0 - 1.0; var x := u * long; var row := []; var bow := 0.35 * u * u + 0.25 * n.get_noise_1d(x + 70.0); var girth: float = wide * sqrt(maxf(1.0 - u * u, 0.0)) * (1.0 + 0.4 * n.get_noise_1d(x * 1.3)) + 0.02
		for j in over + 3:
			var v := (j - 1.0) / over * 2.0 - 1.0; var rim := j == 0 or j == over + 2; v = clampf(v, -1.0, 1.0); var z := v * girth + bow; var w := v - lee * (1.0 - v * v); var h: float = high * pow(maxf(1.0 - w * w, 0.0), 1.35) * pow(maxf(1.0 - u * u, 0.0), 0.9) * (1.0 + 0.55 * n.get_noise_2d(x * 1.2, z * 1.6))
			row.append(Vector3(x, h - 0.05 if not rim else -0.34, z + (0.16 * signf(v) if rim else 0.0)))
		rows.append(row)
	return _snow(rows, r.randf(), true)


## Rows of points as one smooth skin of snow, painted the way mesh() above does.
static func _snow(rows: Array, dice: float, torn := false) -> ArrayMesh:      # (torn: its rim's ragged, where it runs out on the ground: shaders/land_snow.gdshader)
	var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray(); var uv := PackedVector2Array(); var idx := PackedInt32Array(); var many: int = rows[0].size(); var hi := 0.01
	for row in rows: for p: Vector3 in row: v.append(p); hi = maxf(hi, p.y)
	n.resize(v.size())
	for i in rows.size() - 1: for j in many - 1: var k := i * many + j; idx.append_array([k, k + many, k + 1, k + many, k + many + 1, k + 1])
	for t in range(0, idx.size(), 3): var o := v[idx[t]]; var f := (v[idx[t + 2]] - o).cross(v[idx[t + 1]] - o); for q in 3: n[idx[t + q]] += f
	var most := 0.0
	for p in n: most += p.y
	if most < 0.0: idx.reverse(); for i in n.size(): n[i] = -n[i]
	for i in v.size(): n[i] = n[i].normalized() if n[i].length_squared() > 1e-12 else Vector3.UP; c.append(Color(1.0 if torn else dice, clampf(v[i].y / hi, 0.0, 1.0), 1.0 if torn else clampf(n[i].y, 0.0, 1.0))); uv.append(Vector2(0.95, 1.0 if torn else 0.5))
	var arrays := []; arrays.resize(Mesh.ARRAY_MAX); arrays[Mesh.ARRAY_VERTEX] = v; arrays[Mesh.ARRAY_NORMAL] = n; arrays[Mesh.ARRAY_COLOR] = c; arrays[Mesh.ARRAY_TEX_UV] = uv; arrays[Mesh.ARRAY_INDEX] = idx; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays); return m


## A box of living rock, [size] and standing where [middle] is in the world (the same columns, beds and cracks run on from one to the next, and
## into the land round it: skin.gd): for ledges, gateposts, whatever has to be just so big. [top]: with a top, or that's covered by something.
static func hewn(size: Vector3, middle: Vector3, top := true) -> ArrayMesh:
	var skin = load("res://scripts/land/skin.gd"); if skin._rock == null: skin._dice(47)
	var half := size * 0.5; var pts := PackedVector3Array(); var step := clampf(sqrt((size.x + size.z) * 2.0 * size.y / 1100.0), 0.42, 1.5); var much := clampf(minf(size.x, size.z) * 0.9, 0.5, 2.4); var small := FastNoiseLite.new(); small.frequency = 0.9; small.seed = 3
	var put := func(p: Vector3) -> Vector3:
		var q := (p / half).clampf(-1.0, 1.0); var n := Vector3(signf(q.x) * pow(absf(q.x), 9.0), 0.0, signf(q.z) * pow(absf(q.z), 9.0)); var y := smoothstep(0.0, 0.45, half.y - p.y)
		if n.length_squared() < 1e-6: return p + Vector3.UP * 0.05 * small.get_noise_3dv(p + middle)
		n = n.normalized(); var out: Vector3 = skin.push(p + middle, n, much) * 0.62; out.y *= y; var round_ := 0.16 * (1.0 - y); return p + (out + n * 0.10 * small.get_noise_3dv((p + middle) * 1.7)) * lerpf(0.45, 1.0, y) - n * round_
	for f in 5 if top else 4:
		var a: Vector3 = [Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD, Vector3.UP][f]; var u: Vector3 = [Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT][f]; var v := a.cross(u); var wide := absf(u.dot(size)); var high := absf(v.dot(size)); var nu := maxi(2, roundi(wide / step)); var nv := maxi(2, roundi(high / step))
		var at := func(i: int, j: int) -> Vector3: return put.call(a * absf(a.dot(half)) + u * (float(i) / nu - 0.5) * wide + v * (float(j) / nv - 0.5) * high)
		for j in nv:
			for i in nu:
				var p00: Vector3 = at.call(i, j); var p10: Vector3 = at.call(i + 1, j); var p01: Vector3 = at.call(i, j + 1); var p11: Vector3 = at.call(i + 1, j + 1)
				if p00.distance_squared_to(p11) < p10.distance_squared_to(p01): pts.append_array(PackedVector3Array([p00, p01, p11, p00, p11, p10]))
				else: pts.append_array(PackedVector3Array([p00, p01, p10, p10, p01, p11]))
	return mesh([[pts, Transform3D.IDENTITY, fposmod(middle.x * 0.37 + middle.z * 0.73, 1.0)]], 0.30, 0.0)


## One rock, drawn by itself (they're made to be strewn by the hundred): [how] is its dice, how snowy, how wet, how mossy.
static func one(m: ArrayMesh, place: Dictionary, how := Vector4(0.4, 0.6, 0.1, 0.3), stone := Color.WHITE) -> MultiMeshInstance3D:
	var it := MultiMeshInstance3D.new(); it.multimesh = load("res://scripts/land/dress.gd").many(m, PackedFloat32Array([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 1, 1, 1, 1, how.x, how.y, how.z, how.w])); it.material_override = paint(place, stone); return it


## Icicles off the edges of a box like that, [under] its top: here a cluster, there one, never a comb.
static func fringe(size: Vector3, seed_: int, under := 0.32) -> MultiMeshInstance3D:
	var ICE = load("res://scripts/land/ice.gd"); var r := _dice(seed_ + 5500); var some := PackedFloat32Array(); var half := size * 0.5
	for f in 4:
		var turn := f * PI * 0.5; var b := Basis(Vector3.UP, turn); var wide := size.x if f % 2 == 0 else size.z; var deep := half.z if f % 2 == 0 else half.x; var u := r.randf_range(0.8, 2.4)
		while u < wide - 0.8:
			var s := r.randf_range(0.45, 1.25); var t := (b * Basis(Vector3.UP, r.randf_range(-0.2, 0.2))).scaled(Vector3.ONE * s); var at := b * Vector3(u - wide * 0.5, 0, deep + r.randf_range(0.05, 0.16)) + Vector3.UP * (half.y - under); some.append_array(PackedFloat32Array([t.x.x, t.y.x, t.z.x, at.x, t.x.y, t.y.y, t.z.y, at.y, t.x.z, t.y.z, t.z.z, at.z, 1, 1, 1, 1, r.randf(), 0.6, 0.0, 0.9])); u += r.randf_range(1.3, 4.6)
	var it := MultiMeshInstance3D.new(); it.multimesh = load("res://scripts/land/dress.gd").many(ICE.icicles(seed_ % 4), some); it.material_override = ICE.paint(); it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; it.visibility_range_end = 70.0; return it
