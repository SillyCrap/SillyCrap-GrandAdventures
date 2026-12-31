extends RefCounted
## What hangs, floats, leans and grins in Wonderland (docs/wonderland.md). The owner's picture has most of it (docs/refs/wonderland-owner-concept.jpg). Drawn with the building kit (scripts/buildings/shape.gd).
## Everything in metres from the middle of the hollow, like wonderland.gd. Things made for the other way up are drawn the right way up and then hung by their feet.

const MAKER := preload("res://scripts/buildings/building_maker.gd")
const FINE := preload("res://scripts/visual/how_fine.gd")
const PLACE := {"rock": 0.6, "wet": 0.3, "green": 0.5}
## Behind the doors: dry, more or less.
const INDOORS := {"cold": 0.0, "snow": 0.0, "wind": 0.0, "rock": 0.2, "mud": 0.0, "wet": 0.0, "water": 0.0, "slope": 0.0, "ash": 0.0, "dark": 0.8, "green": 0.0, "jade": 0.0}
const GRIMY := {"rock": 0.3, "wet": 0.5, "dark": 0.5}
const IRON := {"bronze": Color("4b3a33"), "copper": Color("6a4030"), "dark": Color("16110f")}
const TEA := {"glow": Color("a040ff"), "glow2": Color("58ff3c"), "cream": Color("efe6d4"), "blue_paint": Color("3c5f8f"), "wood": Color("5a3b26"), "gold": Color("cf9c44")}
const BONE := {"cream": Color("d8ccb0"), "dark": Color("1a120e"), "bamboo": Color("b9a888")}
## Where the upside-down floor is that the table stands on, and the table's middle on it.
const TABLE := Vector3(-9.6, 40.6, 0.0)
const BIG := 1.5                                                       # (everything at the table's a size too large, and so are they)
const LONG := 7.2; const HIGH := 1.30; const WIDE := 2.1


static func own(parent: Node3D, key: String, draw: Callable, at: Vector3, turn := 0.0, far := 90.0, colours := {}, called := "") -> Node3D:
	var n := MAKER.own("wonder " + key, {"style": "temple", "place": GRIMY if key.begins_with("puppet") else INDOORS if key.begins_with("red ") or key.begins_with("in ") else PLACE, "seed": 7, "age": 0.95 if key.begins_with("puppet") else 0.12 if key.begins_with("red ") or key.begins_with("in ") else 0.55, "lit": 1.0, "colours": colours}, draw, far); n.name = called if called != "" else key.to_pascal_case(); n.position = at; n.rotation.y = turn; parent.add_child(n, true)
	if key.begins_with("red "):                                           # (in a room there's nothing else to draw: phones get the round clock too)
		var near := n.get_node("Near") as MeshInstance3D; var gone := maxf(near.visibility_range_end, 62.0); near.visibility_range_end = gone; (n.get_node("Far") as MeshInstance3D).visibility_range_begin = gone
	return n


static func says(on: Node3D, text: String, at: Vector3, size: float, tint := Color("20140c"), far := 45.0) -> Label3D:
	var l := Label3D.new(); l.text = text; l.font_size = 64; l.pixel_size = size; l.outline_size = 0; l.modulate = tint; l.position = at; l.double_sided = false; l.visibility_range_end = far; l.line_spacing = -8.0; on.add_child(l); return l


static func _deep(s) -> void: s.floor_y = -90.0; s.storey = 200.0


## Something bent smoothly through these points, as a list of points.
static func bent(points: Array, many := 12) -> PackedVector3Array:
	var c := Curve3D.new(); for i in points.size(): var way: Vector3 = (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]) * 0.22; c.add_point(points[i], -way, way)
	var out := PackedVector3Array(); var long := c.get_baked_length(); for k in many + 1: out.append(c.sample_baked(long * k / many, true))
	return out


# ------------------------------------------------------------------------------------------------------- the tea

static func table(s, r: RandomNumberGenerator, _look, _p) -> void:
	_deep(s)
	for k in 5:                                                        # planks, none of them as long as the next
		var z := (k - 2) * WIDE / 5.0; var e := r.randf_range(-0.16, 0.10); s.box(Vector3(LONG + e, 0.13 + r.randf_range(-0.01, 0.02), WIDE / 5.0 - 0.03), Vector3(r.randf_range(-0.10, 0.10), HIGH - 0.07, z), "wood", Basis(Vector3.RIGHT, r.randf_range(-0.012, 0.012)))
	for x: float in [-1.0, 1.0]:
		s.box(Vector3(0.20, 0.12, WIDE - 0.10), Vector3(x * LONG * 0.40, HIGH - 0.20, 0), "trim"); s.box(Vector3(0.24, 0.16, WIDE - 0.3), Vector3(x * LONG * 0.40, 0.10, 0), "trim")
		for z: float in [-1.0, 1.0]:
			s.beam(Vector3(x * LONG * 0.40, 0.0, z * WIDE * 0.34), Vector3(x * LONG * 0.40, HIGH - 0.15, z * WIDE * 0.40), 0.21, 0.21, "trim")
			for k in 4: var a := r.randf() * TAU; s.box(Vector3(0.03, 0.03, 0.03), Vector3(x * LONG * 0.40 + 0.05 * cos(a), HIGH + 0.002, z * WIDE * (0.1 + 0.09 * k)), "bronze")
		s.beam(Vector3(x * LONG * 0.40, 0.42, 0), Vector3(x * LONG * 0.12, HIGH - 0.16, 0), 0.12, 0.12, "trim")
	s.box(Vector3(LONG * 0.82, 0.16, 0.12), Vector3(0, 0.42, 0), "trim")
	s.blanket(Vector2(LONG * 0.94, 0.72), Vector3(0, HIGH + 0.012, 0), 0.34, "cloth")
	s.solid(Vector3(LONG, 0.14, WIDE), Vector3(0, HIGH - 0.07, 0))


## What holds the chairs up, or down: ropes. (The table's legs go on, as roots, till they're part of the tree: tools/land/sculpt_wonder.py crown().)
static func hangs(s, _r, _look, _p, seats: Array) -> void:
	_deep(s)
	for q in seats:
		for e in [Vector3(-0.38, 0.0, 0.34), Vector3(0.38, 0.0, 0.34), Vector3(-0.40, 0.0, -0.38), Vector3(0.40, 0.0, -0.38)]:
			var a: Vector3 = q[0] + Basis(Vector3.UP, q[1]) * e; s.tube(PackedVector3Array([a + Vector3.UP * 0.12, a, a.lerp(q[0] + Vector3(0, -5.45, 0), 0.5), q[0] + Vector3(0, -5.45, 0)]), 0.022, "rope", 5); s.turned(PackedVector2Array([Vector2(0.05, 0.02), Vector2(0.075, 0.05), Vector2(0.075, 0.13), Vector2(0.05, 0.16)]), a, "rope", 8)


static func cup(s, at: Vector3, size: float, finish := "cream", tea := "glow") -> void:
	s.at = Transform3D(Basis(Vector3.UP, at.x * 3.1).scaled(Vector3.ONE * size), at)
	s.turned(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.085, 0.0), Vector2(0.150, 0.022), Vector2(0.172, 0.040), Vector2(0.166, 0.044), Vector2(0.09, 0.016), Vector2(0.0, 0.014)]), Vector3.ZERO, finish, 18)
	s.turned(PackedVector2Array([Vector2(0.0, 0.020), Vector2(0.046, 0.020), Vector2(0.050, 0.034), Vector2(0.078, 0.066), Vector2(0.094, 0.112), Vector2(0.102, 0.156), Vector2(0.096, 0.156), Vector2(0.086, 0.112), Vector2(0.076, 0.086)]), Vector3.ZERO, finish, 18)
	s.turned(PackedVector2Array([Vector2(0.0985, 0.128), Vector2(0.1025, 0.133), Vector2(0.1035, 0.142), Vector2(0.1005, 0.146)]), Vector3.ZERO, "gold", 18)
	s.turned(PackedVector2Array([Vector2(0.091, 0.132), Vector2(0.0, 0.134)]), Vector3.ZERO, tea, 14)
	s.tube(bent([Vector3(0.092, 0.132, 0), Vector3(0.140, 0.128, 0), Vector3(0.146, 0.088, 0), Vector3(0.080, 0.060, 0)], 8), 0.011, finish, 7); s.at = Transform3D.IDENTITY


static func pot(s, at: Vector3, size: float, finish := "cream", band := "blue_paint", turn := 0.0) -> void:
	s.at = Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), at)
	s.turned(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.155, 0.0), Vector2(0.160, 0.026), Vector2(0.140, 0.040), Vector2(0.215, 0.105), Vector2(0.258, 0.190), Vector2(0.262, 0.262), Vector2(0.226, 0.340), Vector2(0.160, 0.392), Vector2(0.146, 0.402)]), Vector3.ZERO, finish, 24)
	for q in [[0.262, 0.228, 0.014], [0.2585, 0.276, 0.008], [0.243, 0.158, 0.008]]: s.turned(PackedVector2Array([Vector2(q[0] - 0.003, q[1] - q[2]), Vector2(q[0] + 0.004, q[1]), Vector2(q[0] - 0.003, q[1] + q[2])]), Vector3.ZERO, band, 24)
	s.turned(PackedVector2Array([Vector2(0.172, 0.392), Vector2(0.172, 0.408), Vector2(0.120, 0.444), Vector2(0.050, 0.470), Vector2(0.026, 0.478), Vector2(0.022, 0.494), Vector2(0.044, 0.512), Vector2(0.044, 0.536), Vector2(0.0, 0.552)]), Vector3.ZERO, finish, 20)
	s.turned(PackedVector2Array([Vector2(0.168, 0.404), Vector2(0.176, 0.400), Vector2(0.168, 0.396)]), Vector3.ZERO, band, 20)
	s.tube(bent([Vector3(0.220, 0.150, 0), Vector3(0.330, 0.190, 0), Vector3(0.372, 0.300, 0), Vector3(0.440, 0.392, 0)], 10), PackedFloat32Array([0.066, 0.064, 0.060, 0.055, 0.050, 0.045, 0.041, 0.037, 0.034, 0.032, 0.034]), finish, 12)
	s.tube(bent([Vector3(-0.215, 0.330, 0), Vector3(-0.330, 0.372, 0), Vector3(-0.392, 0.270, 0), Vector3(-0.335, 0.165, 0), Vector3(-0.235, 0.145, 0)], 12), 0.022, finish, 9); s.at = Transform3D.IDENTITY


static func service(s, r: RandomNumberGenerator, _look, _p) -> void:
	_deep(s)
	for q in [[-2.9, 0.62, "cream", "glow"], [-2.0, 0.66, "cream", "glow"], [-1.25, -0.6, "blue_paint", "glow2"], [-0.9, 0.62, "cream", "glow"], [0.9, 0.60, "blue_paint", "glow"], [1.75, 0.64, "cream", "glow2"], [2.75, 0.58, "cream", "glow2"], [2.2, -0.6, "cream", "glow"], [0.2, -0.62, "cream", "glow2"]]: cup(s, Vector3(q[0], HIGH + 0.02, q[1]), r.randf_range(1.55, 1.95), q[2], q[3])
	pot(s, Vector3(0.05, HIGH + 0.02, 0.32), 1.9, "cream", "blue_paint", 0.35); pot(s, Vector3(-2.35, HIGH + 0.02, -0.18), 1.35, "cream", "gold", 2.6)
	for q in [[-1.5, 0.12, 0.42], [1.35, -0.1, 0.36], [3.0, 0.02, 0.32]]:                          # a cake stand, a bun and what's left of a cake
		s.turned(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.13, 0.0), Vector2(0.03, 0.05), Vector2(0.03, 0.20), Vector2(q[2], 0.23), Vector2(q[2], 0.26), Vector2(0.0, 0.25)]), Vector3(q[0], HIGH + 0.02, q[1]), "cream", 20)
		s.turned(PackedVector2Array([Vector2(q[2] * 0.72, 0.25), Vector2(q[2] * 0.76, 0.42), Vector2(q[2] * 0.68, 0.47), Vector2(0.0, 0.48)]), Vector3(q[0], HIGH + 0.02, q[1]), "brown_glass" if q[0] < 0 else "honey", 18)
	for k in 5: var a := r.randf() * TAU; s.box(Vector3(0.20, 0.012, 0.028), Vector3(-3.2 + 1.55 * k, HIGH + 0.03, 0.30 * cos(a)), "gold", Basis(Vector3.UP, a))


static func chair(s, r: RandomNumberGenerator, _look, _p) -> void:
	_deep(s); var w := 0.86; var d := 0.80; var h := 0.86
	s.box(Vector3(w, 0.08, d), Vector3(0, h, 0), "wood"); s.box(Vector3(w - 0.1, 0.05, d - 0.1), Vector3(0, h - 0.06, 0), "trim")
	for x: float in [-1.0, 1.0]:
		s.beam(Vector3(x * w * 0.46, 0, d * 0.44), Vector3(x * w * 0.42, h, d * 0.40), 0.085, 0.085, "trim"); s.tube(bent([Vector3(x * w * 0.47, 0, -d * 0.50), Vector3(x * w * 0.42, h, -d * 0.42), Vector3(x * w * 0.45, h + 0.75, -d * 0.50), Vector3(x * w * 0.50, h + 1.36, -d * 0.66)], 9), PackedFloat32Array([0.050, 0.052, 0.054, 0.054, 0.052, 0.050, 0.048, 0.045, 0.040, 0.030]), "trim", 8)
		s.beam(Vector3(x * w * 0.44, h * 0.42, d * 0.42), Vector3(x * w * 0.44, h * 0.42, -d * 0.46), 0.05, 0.05, "trim")
	s.beam(Vector3(-w * 0.44, h * 0.55, d * 0.42), Vector3(w * 0.44, h * 0.55, d * 0.42), 0.05, 0.05, "trim")
	for q in [[h + 0.42, -0.46], [h + 0.80, -0.51], [h + 1.18, -0.59]]: s.box(Vector3(w * 0.90, 0.15, 0.045), Vector3(0, q[0] + r.randf_range(-0.02, 0.02), d * q[1]), "wood", Basis(Vector3.BACK, r.randf_range(-0.03, 0.03)))
	s.cushion_of(Vector2(w - 0.12, d - 0.12), Vector3(0, h + 0.04, 0), 0.10, "banner"); s.solid(Vector3(w, 0.1, d), Vector3(0, h, 0))


## The rabbit's not here (the rabbit has yet to turn up). Their coat is, over the back of the chair.
static func coat(s, _r, _look, _p) -> void:
	_deep(s); var rows := []
	for i in 9:
		var t := i / 8.0; var row := PackedVector3Array(); for k in 9: var u := k / 8.0 - 0.5; row.append(Vector3(u * (0.96 + 0.30 * t) + 0.03 * sin(k * 2.0 + i), 2.30 - 1.28 * t, -0.60 - 0.02 * i + 0.05 * sin(k * 1.9 + t * 4.0) * t))
		rows.append(row)
	s.sheet(rows, "cloth", false); s.sheet(rows, "cloth", true)
	for x: float in [-1.0, 1.0]: s.tube(bent([Vector3(x * 0.44, 2.28, -0.58), Vector3(x * 0.66, 1.96, -0.62), Vector3(x * 0.62, 1.50, -0.66)], 8), PackedFloat32Array([0.10, 0.105, 0.10, 0.10, 0.095, 0.095, 0.10, 0.105, 0.11]), "cloth", 9); s.turned(PackedVector2Array([Vector2(0.105, 0), Vector2(0.125, 0.02), Vector2(0.125, 0.11), Vector2(0.105, 0.13)]), Vector3(x * 0.62, 1.44, -0.66), "gold", 10)
	for k in 3: s.egg(Vector3(-0.05, 2.06 - 0.24 * k, -0.52), Vector3(0.035, 0.035, 0.02), "gold")


# -------------------------------------------------------------------------------------------------- iron and bone

static func skull(s, at: Transform3D, horns := true) -> void:
	s.at = at
	s.egg(Vector3(0, 0.06, 0), Vector3(0.21, 0.19, 0.18), "cream", Basis.IDENTITY, 14, 9); s.egg(Vector3(0, -0.20, 0.07), Vector3(0.115, 0.26, 0.095), "cream", Basis(Vector3.RIGHT, -0.12), 12, 9); s.egg(Vector3(0, -0.43, 0.115), Vector3(0.095, 0.075, 0.075), "cream", Basis.IDENTITY, 10, 6)
	for x: float in [-1.0, 1.0]:
		s.egg(Vector3(x * 0.125, -0.015, 0.125), Vector3(0.058, 0.066, 0.05), "dark", Basis.IDENTITY, 9, 6); s.egg(Vector3(x * 0.038, -0.40, 0.180), Vector3(0.021, 0.045, 0.02), "dark", Basis.IDENTITY, 7, 5); s.egg(Vector3(x * 0.145, 0.075, 0.12), Vector3(0.075, 0.030, 0.05), "cream", Basis(Vector3.BACK, x * -0.3), 9, 5)
		if horns: s.tube(bent([Vector3(x * 0.15, 0.13, -0.02), Vector3(x * 0.40, 0.20, 0.0), Vector3(x * 0.56, 0.42, 0.06), Vector3(x * 0.50, 0.66, 0.10)], 10), PackedFloat32Array([0.062, 0.062, 0.058, 0.053, 0.048, 0.042, 0.036, 0.029, 0.021, 0.013, 0.004]), "bamboo", 9)
	s.at = Transform3D.IDENTITY


static func spike(s, foot: Vector3, tip: Vector3, wide: float, finish := "bronze", bend := Vector3.ZERO) -> void:
	s.tube(bent([foot, (foot + tip) * 0.5 + bend, tip], 5), PackedFloat32Array([wide, wide * 0.88, wide * 0.70, wide * 0.46, wide * 0.22, 0.002]), finish, 7)


## It hangs under the slab, from its middle: y 0 is where it's bolted on.
static func cage(s, r: RandomNumberGenerator, _look, _p) -> void:
	_deep(s); var R := 1.72; var low := -5.0; var n := 8
	var at := func(k: float, rad: float, y: float) -> Vector3: var a := TAU * k / n; return Vector3(cos(a) * rad, y, sin(a) * rad)
	for q in [[-0.55, 0.20, 0.17], [-0.95, 0.10, 0.09], [low + 0.62, 0.12, 0.10], [low + 0.10, 0.24, 0.20]]:                      # the hoops
		for k in n: if k > 0 or q[0] != low + 0.62: s.beam(at.call(k - 0.02, R, q[0]), at.call(k + 1.02, R, q[0]), q[1], q[2], "bronze")
	for k in n:
		s.beam(at.call(k, R, 0.15), at.call(k, R, low - 0.05), 0.17, 0.17, "bronze"); for y in [-0.55, low + 0.10]: s.egg(at.call(k, R + 0.10, y), Vector3.ONE * 0.075, "copper", Basis.IDENTITY, 8, 5)
		for j in 4:
			if k == 0: continue                                         # (that side's the door)
			var u := k + (j + 1) / 5.0; var bend: float = [0.0, 0.10, 0.0, -0.06][j] if k == 3 else 0.0; s.tube(PackedVector3Array([at.call(u, R * 0.965, -0.5), at.call(u, R * (0.965 + bend), -2.6), at.call(u, R * 0.965, low + 0.1)]), 0.036, "bronze", 7)
		var o: Vector3 = at.call(k, 1.0, 0.0); spike(s, o * (R + 0.05) + Vector3.UP * (low + 0.10), o * (R + 0.74) + Vector3.UP * (low + 0.46), 0.13, "copper", Vector3.DOWN * 0.22)
		for j in 3: var u := k + (j + 0.5) / 3.0; var f: Vector3 = at.call(u, R * 0.94, low + 0.02); spike(s, f, f + Vector3(0, -0.55 - 0.25 * (j % 2), 0), 0.075, "bronze")
		spike(s, o * (R * 0.98) + Vector3.UP * -0.50, o * (R + 0.42) + Vector3.UP * 0.12, 0.09, "copper", o * 0.12)
	var ring := PackedVector2Array(); for k in n: ring.append(Vector2(cos(TAU * k / n), sin(TAU * k / n)) * R * 0.97)
	s.slab(ring, low + 0.02, low + 0.12, "bronze"); s.slab(ring, -0.42, -0.10, "bronze")
	for k in [1, 0]: var a: float = TAU * (k * 1.0 if k else 0.0) / n; skull(s, Transform3D(Basis(Vector3.UP, PI / 2 - a).scaled(Vector3.ONE * 1.25), Vector3(cos(a) * (R + 0.16), -0.42, sin(a) * (R + 0.16))))
	for q in [[3.0, 5], [5.5, 7]]:                                      # links left hanging
		var top: Vector3 = at.call(q[0], R + 0.12, low + 0.05); for k in q[1]: link(s, top - Vector3(0, 0.17 * k + 0.12, 0), Basis(Vector3.UP, (k % 2) * PI / 2 + r.randf_range(-0.2, 0.2)), 0.11)
	s.solid(Vector3(R * 1.85, 0.12, R * 1.85), Vector3(0, low + 0.06, 0))


## The side of it that opens, hung on the post at the end of it: from where it's hung.
static func cage_leaf(s, _r, _look, _p) -> void:
	_deep(s); var R := 1.72; var low := -5.0; var n := 8; s.at = Transform3D(Basis.IDENTITY, Vector3(-R, 0, 0))
	var at := func(k: float, rad: float, y: float) -> Vector3: var a := TAU * k / n; return Vector3(cos(a) * rad, y, sin(a) * rad)
	for j in 5: var u := 0.10 + 0.20 * j; s.tube(PackedVector3Array([at.call(u, R * 0.985, -0.95), at.call(u, R * 0.985, low + 0.62)]), 0.040, "copper", 7)
	for y in [-0.98, -2.25, -3.35, low + 0.66]: s.beam(at.call(0.06, R * 0.985, y), at.call(0.94, R * 0.985, y), 0.11, 0.07, "copper")
	var lock: Vector3 = at.call(0.86, R * 0.95, -2.80); var face := Basis(Vector3.UP, -TAU * 0.5 / n + PI / 2); s.box(Vector3(0.42, 0.50, 0.16), lock + face * Vector3(0, 0, 0.10), "copper", face); s.box(Vector3(0.05, 0.15, 0.02), lock + face * Vector3(0, -0.05, 0.19), "dark", face); s.egg(lock + face * Vector3(0, 0.03, 0.185), Vector3(0.055, 0.055, 0.012), "dark", face)
	s.tube(bent([lock + face * Vector3(-0.13, 0.22, 0.10), lock + face * Vector3(-0.12, 0.46, 0.10), lock + face * Vector3(0.12, 0.46, 0.10), lock + face * Vector3(0.13, 0.22, 0.10)], 8), 0.035, "bronze", 7)
	s.at = Transform3D.IDENTITY


static func link(s, mid: Vector3, turn: Basis, size: float, finish := "bronze") -> void:
	var p := PackedVector3Array(); for k in 11: var a := TAU * k / 10.0; p.append(mid + turn * Vector3(cos(a) * size * 0.62, sin(a) * size + signf(sin(a)) * size * 0.12, 0))
	s.tube(p, size * 0.20, finish, 6)


## A chain between two places, hanging as much as [sag].
static func chain(s, a: Vector3, b: Vector3, sag: float, size: float, finish := "bronze") -> void:
	var c := Curve3D.new(); for k in 17: var t := k / 16.0; c.add_point(a.lerp(b, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0))
	var long := c.get_baked_length(); var n := int(long / (size * 1.62))
	for k in n:
		var at := c.sample_baked(long * (k + 0.5) / n); var way := (c.sample_baked(minf(long * (k + 0.9) / n, long)) - c.sample_baked(long * (k + 0.1) / n)).normalized(); var side := way.cross(Vector3.UP if absf(way.y) < 0.95 else Vector3.RIGHT).normalized(); var turn := Basis(side, way, side.cross(way)).rotated(way, (k % 2) * PI / 2); link(s, at, turn, size, finish)


## A rope ladder, [long] down from where it's tied.
static func ladder(s, r: RandomNumberGenerator, _look, _p, long: float, wide := 0.62) -> void:
	_deep(s); var n := int(long / 0.42); var sway := func(y: float) -> Vector3: return Vector3(0.05 * sin(y * 0.9), 0, 0.06 * sin(y * 1.3 + 1.0))
	for x: float in [-1.0, 1.0]:
		var p := PackedVector3Array()
		for k in n * 2 + 1: var y := -long * k / (n * 2.0); p.append(Vector3(x * wide * 0.5, y, 0) + sway.call(y) * minf(-y, 1.0))
		s.tube(p, 0.026, "rope", 6)
	for k in n:
		if k == n - 3 or r.randf() < 0.05: continue                      # (there's always one gone)
		var y := -0.30 - 0.42 * k; var o: Vector3 = sway.call(y) * minf(-y, 1.0); var tip := r.randf_range(-0.05, 0.05); s.tube(PackedVector3Array([o + Vector3(-wide * 0.62, y - tip, 0), o + Vector3(wide * 0.62, y + tip, 0)]), 0.032, "bark", 7)
		for x: float in [-1.0, 1.0]: s.turned(PackedVector2Array([Vector2(0.032, -0.05), Vector2(0.044, -0.02), Vector2(0.044, 0.03), Vector2(0.032, 0.05)]), o + Vector3(x * wide * 0.5, y, 0), "rope", 7)


# ---------------------------------------------------------------------------------------------- doors and an arch

## The red one: planks in an arch of stones, iron straps, a ring. It stands on y 0 and you'd go in along -z.
static func red_edge(x: float) -> float: return 2.25 + sqrt(maxf(0.98 * 0.98 - x * x, 0.0)) * 0.96
## Only what's round it: the stones, with nothing in them.
static func red_door(s, r: RandomNumberGenerator, _look, _p) -> void:
	_deep(s); var w := 0.98; var up := 2.25
	for x: float in [-1.0, 1.0]:
		for k in 6: var wide := 0.44 + 0.12 * ((k + int(x > 0)) % 2); s.box(Vector3(wide, 0.385, 0.50), Vector3(x * (w + 0.03 + wide * 0.5), 0.19 + 0.392 * k, r.randf_range(-0.03, 0.04)), "hewn", Basis(Vector3.UP, r.randf_range(-0.05, 0.05)) * Basis(Vector3.BACK, r.randf_range(-0.02, 0.02)))
		s.solid(Vector3(0.6, 3.8, 0.5), Vector3(x * (w + 0.33), 1.8, 0))
	for k in 9: var a := PI * (k + 0.5) / 9.0; var turn := Basis(Vector3.BACK, a - PI / 2 + r.randf_range(-0.03, 0.03)); s.box(Vector3(0.42, 0.48 + (0.12 if k == 4 else 0.0), 0.52 + (0.08 if k == 4 else 0.0)), Vector3(cos(a), sin(a) * 0.97, 0) * (w + 0.26) + Vector3(0, up + 0.02, r.randf_range(-0.02, 0.03)), "hewn", turn)
	s.box(Vector3(2.9, 0.22, 1.0), Vector3(0, -0.10, 0.22), "hewn"); s.solid(Vector3(3.0, 0.6, 0.5), Vector3(0, 3.55, 0)); s.solid(Vector3(2.9, 0.22, 1.0), Vector3(0, -0.10, 0.22))


## And the door itself, from its hinges (0) to its latch (1.96): boards, straps, a ring. Shut it's one piece; from behind it's just wood.
static func red_leaf(s, r: RandomNumberGenerator, _look, _p) -> void:
	_deep(s); var w := 0.98; s.at = Transform3D(Basis.IDENTITY, Vector3(w, 0, 0))
	for k in 6: var x0 := -w + k * w / 3.0; var x1 := x0 + w / 3.0 - 0.012; _plank(s, x0, x1, red_edge(x0 * 0.999), red_edge(x1 * 0.999), r.randf_range(-0.012, 0.012))
	for k in 12: var x0 := -w + k * w / 6.0; var x1 := x0 + w / 6.0; s.quad(Vector3(x1, 0.01, 0.0), Vector3(x0, 0.01, 0.0), Vector3(x0, red_edge(x0 * 0.999), 0.0), Vector3(x1, red_edge(x1 * 0.999), 0.0), "wood"); s.quad(Vector3(x0, 0.01, 0.01), Vector3(x1, 0.01, 0.01), Vector3(x1, red_edge(x1 * 0.999), 0.01), Vector3(x0, red_edge(x0 * 0.999), 0.01), "dark")
	for q in [[0.55, 1.45], [2.05, 1.45]]:
		s.box(Vector3(q[1], 0.13, 0.035), Vector3(-w + q[1] * 0.5 + 0.02, q[0], 0.085), "dark"); s.egg(Vector3(-w + q[1] + 0.05, q[0], 0.085), Vector3(0.10, 0.11, 0.025), "dark", Basis.IDENTITY, 8, 5); s.box(Vector3(1.86, 0.20, 0.05), Vector3(0, q[0], -0.03), "wood")
		for k in 5: s.egg(Vector3(-w + 0.16 + k * 0.29, q[0], 0.112), Vector3(0.028, 0.028, 0.02), "bronze", Basis.IDENTITY, 7, 4)
	s.box(Vector3(0.24, 0.34, 0.04), Vector3(0.70, 1.28, 0.085), "dark"); s.box(Vector3(0.035, 0.10, 0.02), Vector3(0.70, 1.20, 0.108), "bronze"); link(s, Vector3(0.70, 1.33, 0.13), Basis.IDENTITY, 0.12); s.at = Transform3D.IDENTITY


static func _plank(s, x0: float, x1: float, y0: float, y1: float, z: float) -> void:
	var f := z + 0.06; var a := Vector3(x0, 0.01, f); var b := Vector3(x1, 0.01, f); var c := Vector3(x1, y1, f); var d := Vector3(x0, y0, f); s.quad(a, b, c, d, "red_paint")
	s.quad(Vector3(x1, 0.01, f), Vector3(x1, 0.01, f - 0.05), Vector3(x1, y1, f - 0.05), Vector3(x1, y1, f), "red_paint"); s.quad(Vector3(x0, 0.01, f - 0.05), Vector3(x0, 0.01, f), Vector3(x0, y0, f), Vector3(x0, y0, f - 0.05), "red_paint")


## Barbed wire, round and round whatever's inside [wide] and [high].
static func wire(s, r: RandomNumberGenerator, _look, _p, wide: float, high: float) -> void:
	_deep(s)
	for turn in 4:
		var p := []; var a0 := r.randf() * TAU
		for k in 27: var a := a0 + TAU * k / 26.0 * (1.0 + 0.04 * turn); var out := 1.0 + 0.10 * sin(a * 3.0 + turn * 2.0) + 0.05 * turn; p.append(Vector3(cos(a) * wide * out, high * 0.52 + sin(a) * high * 0.60 * out, 0.30 + 0.13 * sin(a * 5.0 + turn) + 0.05 * turn))
		s.tube(PackedVector3Array(p), 0.013, "bronze", 5)
		for k in 26:
			for e in 2: var m: Vector3 = p[k].lerp(p[k + 1], 0.25 + 0.5 * e); var d := Vector3(r.randfn(), r.randfn(), r.randfn()).normalized() * 0.075; s.tube(PackedVector3Array([m - d, m + d]), PackedFloat32Array([0.003, 0.008]), "bronze", 4)


## The one like a chessboard. It's come off its hinges, or it never had a wall. It leans back against nothing much.
static func chess_door(s, r: RandomNumberGenerator, _look, _p) -> void:
	_deep(s); var w := 2.3; var h := 4.5; var nx := 6; var ny := 12
	for x: float in [-1.0, 1.0]: s.box(Vector3(0.26, h + 0.3, 0.26), Vector3(x * (w * 0.5 + 0.12), h * 0.5, 0), "trim")
	for y in [-0.02, h + 0.02]: s.box(Vector3(w + 0.62, 0.27, 0.28), Vector3(0, y, 0), "trim")
	var cw := w / nx; var ch := h / ny
	for i in nx:
		for j in ny:
			if (i == 4 and j in [6, 7]) or (i == 1 and j == 1): continue       # (somebody's put a hoof through it)
			var chip := r.randf(); var z := r.randf_range(-0.006, 0.010) - (0.03 if chip > 0.93 else 0.0); s.box(Vector3(cw - 0.012, ch - 0.012, 0.10), Vector3(-w * 0.5 + cw * (i + 0.5), ch * (j + 0.5), z), "cream" if (i + j) % 2 else "dark", Basis(Vector3.BACK, r.randf_range(-0.012, 0.012) * (4.0 if chip > 0.90 else 1.0)))
	s.box(Vector3(w, h, 0.05), Vector3(0, h * 0.5, -0.06), "wood")
	for q in [[0.98, 3.55, 0.35], [0.98, 2.05, -0.22], [0.98, 0.62, 0.10]]:                                    # straps that hold on to nothing
		for e: float in [-1.0, 1.0]: s.tube(bent([Vector3(q[0], q[1], 0.09), Vector3(q[0] - 0.40, q[1] + e * 0.10, 0.11), Vector3(q[0] - 0.86, q[1] + e * 0.30 + q[2] * 0.2, 0.09)], 6), PackedFloat32Array([0.07, 0.062, 0.055, 0.05, 0.042, 0.03, 0.01]), "copper", 7)
		s.box(Vector3(0.26, 0.40, 0.07), Vector3(q[0] + 0.03, q[1], 0.09), "copper")
	s.box(Vector3(0.62, 0.58, 0.03), Vector3(0.08, 3.02, 0.075), "copper", Basis(Vector3.BACK, 0.22)); for k in 8: s.egg(Vector3(0.08, 3.02, 0.095) + Basis(Vector3.BACK, 0.22) * Vector3([-0.26, 0, 0.26, 0.26, 0.26, 0, -0.26, -0.26][k], [0.24, 0.24, 0.24, 0, -0.24, -0.24, -0.24, 0][k], 0), Vector3(0.022, 0.022, 0.016), "bronze", Basis.IDENTITY, 6, 4)
	s.egg(Vector3(-0.90, 2.05, 0.13), Vector3(0.085, 0.085, 0.085), "gold", Basis.IDENTITY, 12, 8); s.box(Vector3(0.16, 0.30, 0.03), Vector3(-0.90, 1.92, 0.07), "bronze"); s.solid(Vector3(w + 0.6, h + 0.3, 0.3), Vector3(0, h * 0.5, 0))


# --------------------------------------------------------------------------------------------------- small things

## A label on a string, like you'd tie to a bottle. The writing goes on after.
static func tag(s, _r, _look, _p, wide := 1.5, high := 0.62) -> void:
	_deep(s); var e := high * 0.32; s.at = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO)
	s.slab(PackedVector2Array([Vector2(-wide * 0.5, -high * 0.5), Vector2(wide * 0.5, -high * 0.5), Vector2(wide * 0.5, high * 0.5), Vector2(-wide * 0.5, high * 0.5), Vector2(-wide * 0.5 - e, high * 0.5 - e), Vector2(-wide * 0.5 - e, -high * 0.5 + e)]), -0.03, 0.03, "label"); s.at = Transform3D.IDENTITY
	s.turned(PackedVector2Array([Vector2(0.05, 0), Vector2(0.085, 0.006), Vector2(0.05, 0.012)]), Vector3(-wide * 0.5 - e * 0.35, 0, 0), "bronze", 10)
	s.tube(bent([Vector3(-wide * 0.5 - e * 0.35, 0, 0.04), Vector3(-wide * 0.35, high * 0.9, 0.05), Vector3(0, high * 1.7, 0.0)], 8), 0.014, "rope", 5); s.tube(bent([Vector3(0, high * 1.7, 0.0), Vector3(wide * 0.36, high * 0.95, 0.05), Vector3(wide * 0.44, high * 0.30, 0.045)], 8), 0.014, "rope", 5)


static func watch(s, _r, _look, _p) -> void:
	_deep(s); s.at = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO)
	s.turned(PackedVector2Array([Vector2(0.0, -0.10), Vector2(0.55, -0.09), Vector2(0.72, 0.0), Vector2(0.71, 0.07), Vector2(0.62, 0.085), Vector2(0.60, 0.045)]), Vector3.ZERO, "gold", 32); s.turned(PackedVector2Array([Vector2(0.61, 0.045), Vector2(0.0, 0.050)]), Vector3.ZERO, "cream", 32); s.at = Transform3D.IDENTITY
	for k in 60: var a := TAU * k / 60.0; var big := k % 5 == 0; s.box(Vector3(0.018 if big else 0.007, 0.075 if big else 0.035, 0.006), Vector3(sin(a), cos(a), 0) * (0.545 if big else 0.565) + Vector3(0, 0, 0.052), "dark", Basis(Vector3.BACK, -a))
	s.turned(PackedVector2Array([Vector2(0.05, 0.70), Vector2(0.05, 0.80), Vector2(0.095, 0.81), Vector2(0.095, 0.89), Vector2(0.0, 0.91)]), Vector3.ZERO, "gold", 14); link(s, Vector3(0, 0.99, 0), Basis.IDENTITY, 0.15, "gold")
	for k in 10: link(s, Vector3(0.02 * sin(k), 1.20 + 0.135 * k, 0), Basis(Vector3.UP, (k % 2) * PI / 2), 0.082, "gold")


## A mushroom out of a bad dream: [high] tall, its cap [wide] across the half, glowing in under.
static func mushroom(s, r: RandomNumberGenerator, _look, _p, high: float, wide: float) -> void:
	_deep(s); var lean := Vector3(r.randf_range(-0.12, 0.12), 0, r.randf_range(-0.12, 0.12)) * high; var top := Vector3(lean.x, high, lean.z)
	s.tube(bent([Vector3(0, -0.25, 0), Vector3(lean.x * 0.1, high * 0.35, lean.z * 0.1), top - Vector3(0, high * 0.10, 0)], 8), PackedFloat32Array([wide * 0.24, wide * 0.19, wide * 0.15, wide * 0.135, wide * 0.13, wide * 0.13, wide * 0.14, wide * 0.16, wide * 0.19]), "petal", 12)
	s.turned(PackedVector2Array([Vector2(wide * 0.17, high * 0.62), Vector2(wide * 0.36, high * 0.56), Vector2(wide * 0.30, high * 0.63), Vector2(wide * 0.15, high * 0.70)]), Vector3(lean.x * 0.62, 0, lean.z * 0.62), "petal", 14)
	var y := top.y; s.turned(PackedVector2Array([Vector2(0.0, y - wide * 0.05), Vector2(wide * 0.5, y - wide * 0.10), Vector2(wide * 0.95, y - wide * 0.20), Vector2(wide, y - wide * 0.17)]), Vector3(top.x, 0, top.z), "glow", 24)
	s.turned(PackedVector2Array([Vector2(wide, y - wide * 0.18), Vector2(wide * 1.01, y - wide * 0.10), Vector2(wide * 0.90, y + wide * 0.13), Vector2(wide * 0.66, y + wide * 0.31), Vector2(wide * 0.36, y + wide * 0.42), Vector2(0.0, y + wide * 0.46)]), Vector3(top.x, 0, top.z), "flower", 24)
	for k in 11: var a := r.randf() * TAU; var t := r.randf_range(0.10, 0.85); var o := t; var up := wide * 0.46 * cos(o * 1.35); var n := Vector3(cos(a) * o, 0.75, sin(a) * o).normalized(); s.egg(top + Vector3(cos(a) * wide * o * 0.92, up - 0.005, sin(a) * wide * o * 0.92), Vector3(1, 0.30, 1) * wide * r.randf_range(0.045, 0.11), "cream", Basis(Quaternion(Vector3.UP, n)), 8, 5)


## Bones on strings: a chime.
static func bones(s, r: RandomNumberGenerator, _look, _p) -> void:
	_deep(s); s.tube(bent([Vector3(-1.1, 0.0, 0), Vector3(0, 0.12, 0), Vector3(1.1, -0.04, 0)], 8), 0.045, "bark", 7)
	for k in 6:
		var x := -0.95 + 0.38 * k; var down := r.randf_range(0.7, 1.7); var long := r.randf_range(0.55, 0.85); var y := -down; s.tube(PackedVector3Array([Vector3(x, 0.05, 0), Vector3(x, y + 0.03, 0)]), 0.008, "rope", 4)
		s.tube(PackedVector3Array([Vector3(x, y, 0), Vector3(x + 0.01, y - long * 0.5, 0), Vector3(x, y - long, 0)]), PackedFloat32Array([0.045, 0.032, 0.045]), "cream", 8)
		for e in [0.0, -long]: for d: float in [-1.0, 1.0]: s.egg(Vector3(x + d * 0.042, y + e, 0), Vector3(0.050, 0.055, 0.046), "cream", Basis.IDENTITY, 8, 6)


static func tooth(s, foot: Vector3, way: Vector3, long: float, wide: float) -> void:
	var side := way.cross(Vector3.RIGHT).normalized(); var p := bent([foot - way * long * 0.35, foot + way * long * 0.35 + side * long * 0.07, foot + way * long], 7); s.tube(p, PackedFloat32Array([wide, wide * 1.02, wide * 0.98, wide * 0.86, wide * 0.68, wide * 0.46, wide * 0.24, 0.004]), "cream", 9)


## A round lantern on a hook: [r_] across the half. Its paper's lit from inside.
static func lantern(s, _r, _look, _p, wide := 0.62) -> void:
	_deep(s); var h := wide * 0.92; var lines := PackedVector2Array(); for k in 15: var a := PI * (0.10 + 0.80 * k / 14.0); lines.append(Vector2(sin(a) * wide * (1.0 + (0.012 if k % 2 else -0.012)), -h - cos(a) * h))
	s.turned(lines, Vector3.ZERO, "glow", 22)
	for y in [-0.05 * h, -1.95 * h]: s.turned(PackedVector2Array([Vector2(wide * 0.30, y - 0.05), Vector2(wide * 0.36, y - 0.045), Vector2(wide * 0.36, y + 0.045), Vector2(wide * 0.30, y + 0.05), Vector2(0.0, y + 0.05)]), Vector3.ZERO, "dark", 14)
	s.tube(PackedVector3Array([Vector3(0, 0.40, 0), Vector3(0, 0, 0)]), 0.014, "dark", 5); s.egg(Vector3(0, -2.10 * h, 0), Vector3(0.06, 0.07, 0.06), "gold", Basis.IDENTITY, 8, 5)
	for k in 7: var a := TAU * k / 7.0; s.tube(PackedVector3Array([Vector3(cos(a) * 0.03, -2.14 * h, sin(a) * 0.03), Vector3(cos(a) * 0.05, -2.14 * h - 0.55, sin(a) * 0.05)]), 0.013, "banner", 4)


## A playing card as big as a tea tray, a good deal chewed. 0 hearts, 1 spades, 2 diamonds, 3 clubs.
static func card(s, r: RandomNumberGenerator, _look, _p, suit := 0, paper := "cream") -> void:
	_deep(s); var w := 0.36; var h := 0.52; var rim := PackedVector2Array()
	for q in [Vector2(-w, -h), Vector2(w, -h), Vector2(w, h), Vector2(-w, h)]: rim.append(q * r.randf_range(0.95, 1.0))
	s.at = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO); s.slab(rim, -0.008, 0.008, paper); var ink := "red_paint" if suit % 2 == 0 else "dark"
	for q in [[Vector2.ZERO, 0.22], [Vector2(-w + 0.09, -h + 0.12), 0.055], [Vector2(w - 0.09, h - 0.12), -0.055]]:
		var at: Vector2 = q[0]; var k: float = q[1]
		for y in [[0.008, 0.013], [-0.013, -0.008]]:
			match suit:
				0, 1:
					var line := PackedVector2Array()
					for i in 30: var a := TAU * i / 30.0; var hx := 0.75 * pow(sin(a), 3.0); var hy := (0.8125 * cos(a) - 0.3125 * cos(2 * a) - 0.125 * cos(3 * a) - 0.0625 * cos(4 * a)); line.append(at + Vector2(hx, -hy if suit == 0 else hy) * k)
					s.slab(line, y[0], y[1], ink)
					if suit == 1: s.slab(PackedVector2Array([at + Vector2(-0.22, 1.0) * k, at + Vector2(0.0, 0.3) * k, at + Vector2(0.22, 1.0) * k]), y[0], y[1], ink)
				2: s.slab(PackedVector2Array([at + Vector2(0, -1.0) * k, at + Vector2(0.72, 0) * k, at + Vector2(0, 1.0) * k, at + Vector2(-0.72, 0) * k]), y[0], y[1], ink)
				_:
					for o in [Vector2(0, -0.45), Vector2(-0.46, 0.22), Vector2(0.46, 0.22)]:
						var line := PackedVector2Array(); for i in 12: line.append(at + (o + Vector2(cos(TAU * i / 12.0), sin(TAU * i / 12.0)) * 0.44) * k)
						s.slab(line, y[0], y[1], ink)
					s.slab(PackedVector2Array([at + Vector2(-0.22, 1.0) * k, at + Vector2(0.0, 0.0) * k, at + Vector2(0.22, 1.0) * k]), y[0], y[1], ink)
	s.at = Transform3D.IDENTITY


static func book(s, r: RandomNumberGenerator, _look, _p) -> void:
	_deep(s); s.box(Vector3(0.50, 0.15, 0.68), Vector3(0.01, 0, 0), "cream"); for y in [-0.092, 0.092]: s.box(Vector3(0.56, 0.026, 0.76), Vector3(0, y, 0), "cloth")
	s.box(Vector3(0.03, 0.20, 0.76), Vector3(-0.28, 0, 0), "cloth"); for z in [-0.25, 0.0, 0.25]: s.box(Vector3(0.036, 0.212, 0.03), Vector3(-0.282, 0, z), "gold")
	for k in 3: s.box(Vector3(0.44, 0.004, 0.6), Vector3(0.10 + 0.03 * k, 0.02 * k - 0.02, 0.05), "cream", Basis(Vector3.UP, r.randf_range(-0.2, 0.2)))
	s.turned(PackedVector2Array([Vector2(0.11, 0.104), Vector2(0.10, 0.112), Vector2(0.0, 0.112)]), Vector3.ZERO, "gold", 6)


static func maple(s, _r, _look, _p) -> void:
	_deep(s); var line := PackedVector2Array()
	for k in 11: var a := PI * (0.5 + k / 5.5 * 1.0); line.append(Vector2(cos(a), -sin(a)) * [0.13, 0.055, 0.12, 0.05, 0.085, 0.03, 0.085, 0.05, 0.12, 0.055, 0.12][k] * 1.25)
	s.slab(line, -0.002, 0.002, "leaf"); s.beam(Vector3(0, 0, 0.03), Vector3(0.01, 0.01, 0.16), 0.007, 0.007, "leaf")


## Crystals out of a crack: a big one, and its children leaning away from it. Six sides each and a point.
static func crystal(s, r: RandomNumberGenerator, _look, _p) -> void:
	_deep(s); var n := 5 if s.low else 11
	for k in n:
		var a := TAU * k / (n - 1.0) + r.randf_range(-0.3, 0.3); var lean := 0.06 if k == 0 else r.randf_range(0.30, 0.95); var way := Vector3(cos(a) * sin(lean), cos(lean), sin(a) * sin(lean)); var long := 1.55 if k == 0 else r.randf_range(0.45, 1.10) * (1.2 - lean * 0.45); var wide := 0.24 if k == 0 else long * r.randf_range(0.13, 0.19)
		s.at = Transform3D(Basis(Quaternion(Vector3.UP, way)) * Basis(Vector3.UP, r.randf() * TAU), Vector3(cos(a), 0, sin(a)) * (0.0 if k == 0 else 0.16) - way * 0.25)
		for f in 6:
			var b := TAU * f / 6.0; var c := TAU * (f + 1) / 6.0; var p := Vector3(cos(b), 0, sin(b)); var q := Vector3(cos(c), 0, sin(c)); var y := long * (0.80 + 0.07 * sin(f * 2.0 + k)); var y2 := long * (0.80 + 0.07 * sin(((f + 1) % 6) * 2.0 + k)); var tip := Vector3(wide * 0.18, long + 0.25, 0)
			var skin := "glow" if (f + k) % 3 == 0 else "ice"; s.quad(q * wide, p * wide, p * wide * 0.94 + Vector3.UP * y, q * wide * 0.94 + Vector3.UP * y2, skin); s.tri(q * wide * 0.94 + Vector3.UP * y2, p * wide * 0.94 + Vector3.UP * y, tip, "ice" if skin == "glow" else "glow")
	s.at = Transform3D.IDENTITY


# --------------------------------------------------------------------------------------------- a clockwork monkey

static func monkey_body(s, _r, _look, _p) -> void:
	_deep(s); s.turned(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.17, 0.0), Vector2(0.21, 0.05), Vector2(0.215, 0.22), Vector2(0.185, 0.30), Vector2(0.20, 0.42), Vector2(0.225, 0.56), Vector2(0.17, 0.66), Vector2(0.07, 0.70), Vector2(0.07, 0.76)]), Vector3.ZERO, "blue_paint", 20)
	for y in [[0.05, 0.215], [0.30, 0.19], [0.565, 0.228]]: s.turned(PackedVector2Array([Vector2(y[1] - 0.004, y[0] - 0.02), Vector2(y[1] + 0.012, y[0]), Vector2(y[1] - 0.004, y[0] + 0.02)]), Vector3.ZERO, "gold", 20)
	s.box(Vector3(0.20, 0.17, 0.03), Vector3(0, 0.43, 0.195), "bronze"); s.at = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0.0, 0.43, 0.21))
	for q in [[Vector2(-0.035, 0.0), 0.055], [Vector2(0.05, -0.02), 0.035]]:
		var line := PackedVector2Array(); for k in 20: line.append(q[0] + Vector2(cos(TAU * k / 20.0), sin(TAU * k / 20.0)) * q[1] * (1.0 if k % 2 else 0.78))
		s.slab(line, -0.006, 0.006, "gold")
	s.at = Transform3D.IDENTITY
	for x: float in [-1.0, 1.0]:                                       # legs, folded over the edge of the chair
		s.tube(bent([Vector3(x * 0.12, 0.06, 0.06), Vector3(x * 0.17, 0.09, 0.32), Vector3(x * 0.17, -0.10, 0.38), Vector3(x * 0.17, -0.26, 0.36)], 9), 0.052, "blue_paint", 10); s.egg(Vector3(x * 0.17, 0.075, 0.345), Vector3(0.066, 0.066, 0.066), "gold", Basis.IDENTITY, 10, 7); s.egg(Vector3(x * 0.17, -0.29, 0.43), Vector3(0.065, 0.045, 0.12), "copper", Basis.IDENTITY, 10, 6)
	for k in 12: var a := TAU * k / 12.0; s.egg(Vector3(cos(a) * 0.218, 0.14, sin(a) * 0.218), Vector3.ONE * 0.012, "gold", Basis.IDENTITY, 6, 4)


static func monkey_head(s, _r, _look, _p) -> void:
	_deep(s); s.egg(Vector3(0, 0.16, 0), Vector3(0.205, 0.185, 0.185), "blue_paint", Basis.IDENTITY, 18, 12); s.egg(Vector3(0, 0.145, 0.085), Vector3(0.155, 0.135, 0.115), "copper", Basis.IDENTITY, 16, 10); s.egg(Vector3(0, 0.075, 0.155), Vector3(0.115, 0.070, 0.075), "cream", Basis.IDENTITY, 14, 9)
	for x: float in [-1.0, 1.0]:
		s.at = Transform3D(Basis(Vector3.BACK, x * -PI / 2), Vector3(x * 0.195, 0.17, 0)); s.turned(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.085, 0.0), Vector2(0.095, 0.025), Vector2(0.06, 0.035), Vector2(0.0, 0.018)]), Vector3.ZERO, "blue_paint", 14); s.at = Transform3D.IDENTITY
		s.at = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(x * 0.072, 0.195, 0.165)); s.turned(PackedVector2Array([Vector2(0.066, 0.0), Vector2(0.070, 0.028), Vector2(0.054, 0.032)]), Vector3.ZERO, "gold", 16); s.turned(PackedVector2Array([Vector2(0.054, 0.024), Vector2(0.0, 0.034)]), Vector3.ZERO, "glow", 16); s.turned(PackedVector2Array([Vector2(0.020 + 0.008 * x, 0.036), Vector2(0.0, 0.040)]), Vector3.ZERO, "dark", 10); s.at = Transform3D.IDENTITY
	for k in 9: var x := -0.076 + 0.019 * k; s.box(Vector3(0.0165, 0.030, 0.012), Vector3(x, 0.066 + 0.010 * absf(x) / 0.076, 0.226 - 1.7 * x * x), "cream")           # (more teeth than it needs)
	s.tube(PackedVector3Array([Vector3(-0.088, 0.088, 0.206), Vector3(0, 0.052, 0.232), Vector3(0.088, 0.088, 0.206)]), 0.006, "dark", 5)
	s.turned(PackedVector2Array([Vector2(0.0, 0.33), Vector2(0.105, 0.33), Vector2(0.11, 0.345), Vector2(0.085, 0.35), Vector2(0.080, 0.44), Vector2(0.0, 0.445)]), Vector3(0.02, 0, 0), "banner", 14); s.turned(PackedVector2Array([Vector2(0.086, 0.352), Vector2(0.090, 0.366), Vector2(0.084, 0.38)]), Vector3(0.02, 0, 0), "gold", 14)


## An arm, from the shoulder out in front, with a saucer for a cymbal.
static func monkey_arm(s, _r, _look, _p, x := 1.0) -> void:
	_deep(s); s.egg(Vector3.ZERO, Vector3.ONE * 0.068, "gold", Basis.IDENTITY, 10, 7); s.tube(bent([Vector3.ZERO, Vector3(x * 0.06, -0.10, 0.16), Vector3(x * 0.01, -0.03, 0.34)], 7), 0.040, "blue_paint", 9); s.egg(Vector3(x * 0.05, -0.095, 0.17), Vector3.ONE * 0.050, "gold", Basis.IDENTITY, 9, 6); s.egg(Vector3(x * 0.005, -0.03, 0.37), Vector3(0.045, 0.055, 0.055), "copper", Basis.IDENTITY, 9, 6)
	s.at = Transform3D(Basis(Vector3.BACK, x * PI / 2), Vector3(-x * 0.045, -0.02, 0.38)); s.turned(PackedVector2Array([Vector2(0.0, 0.035), Vector2(0.045, 0.030), Vector2(0.060, 0.005), Vector2(0.180, -0.012), Vector2(0.182, -0.004), Vector2(0.060, 0.016)]), Vector3.ZERO, "gold", 20); s.at = Transform3D.IDENTITY


static func monkey_key(s, _r, _look, _p) -> void:
	_deep(s); s.tube(PackedVector3Array([Vector3(0, 0, 0.06), Vector3(0, 0, -0.20)]), 0.024, "gold", 9)
	for x: float in [-1.0, 1.0]:
		var p := PackedVector3Array(); for k in 13: p.append(Vector3(x * 0.115 + cos(TAU * k / 12.0) * 0.090, sin(TAU * k / 12.0) * 0.075, -0.22))
		s.tube(p, 0.024, "gold", 8)


static func monkey_tail(s, _r, _look, _p) -> void:
	_deep(s); var p := []
	for k in 15: var t := k / 14.0; var a := t * 7.5; p.append(Vector3(0.10 * sin(t * 3.0) + sin(a) * 0.14 * t * (1.3 - t), 0.05 + 0.30 * t + (1.0 - cos(a)) * 0.13 * t, -0.10 - 0.42 * t * (1.4 - t)))
	s.tube(bent(p, 26), 0.026, "copper", 8)


# ------------------------------------------------------------------------------------------------------- hands (the rabbit's room is full of them)

## How the fingers go: first to little finger, how far each of the three joints is bent; and the thumb (0 out, 1 across).
const POSES := {
	"flat": [[0.10, 0.12, 0.08], [0.06, 0.10, 0.08], [0.10, 0.12, 0.08], [0.18, 0.16, 0.10], 0.0], "rest": [[0.30, 0.45, 0.25], [0.36, 0.50, 0.28], [0.42, 0.55, 0.30], [0.50, 0.60, 0.32], 0.25],
	"fist": [[1.50, 1.72, 0.95], [1.52, 1.74, 0.95], [1.54, 1.74, 0.95], [1.56, 1.72, 0.95], 1.0], "point": [[0.06, 0.06, 0.04], [1.48, 1.70, 0.95], [1.52, 1.72, 0.95], [1.56, 1.72, 0.95], 0.95],
	"hold": [[1.05, 1.15, 0.65], [1.10, 1.18, 0.65], [1.15, 1.20, 0.65], [1.20, 1.20, 0.65], 0.85], "claw": [[0.25, 1.05, 0.75], [0.18, 1.00, 0.75], [0.24, 1.05, 0.75], [0.36, 1.10, 0.75], 0.10],
	"walk": [[-0.30, 0.95, 0.55], [0.62, 0.70, 0.45], [-0.22, 0.95, 0.55], [0.66, 0.70, 0.45], 0.05], "walk2": [[0.58, 0.70, 0.45], [-0.30, 0.98, 0.55], [0.60, 0.70, 0.45], [-0.20, 0.95, 0.55], 0.05]}

## A hand, about .95 from the wrist (at [at]'s middle) to the longest finger's tip, along its +y; the palm looks along +z, the thumb's on the +x side ([side] -1: the other hand).
static func hand(s, at: Transform3D, pose: String, side := 1.0, glove := true, finish := "cream", dark := "dark", round_ := 11) -> void:
	s.at = at; var how: Array = POSES[pose]; var n := 7 if s.low else round_
	s.egg(Vector3(0, 0.255, 0), Vector3(0.225, 0.265, 0.098), finish, Basis.IDENTITY, 16, 10); s.egg(Vector3(side * 0.110, 0.165, 0.040), Vector3(0.105, 0.150, 0.085), finish, Basis(Vector3.BACK, side * -0.35), 12, 8); s.egg(Vector3(side * -0.115, 0.180, 0.035), Vector3(0.080, 0.150, 0.070), finish, Basis.IDENTITY, 12, 8)
	for i in 4:
		var x := side * (0.160 - 0.107 * i); var long: float = [0.415, 0.455, 0.425, 0.335][i]; var thick: float = [0.063, 0.065, 0.062, 0.055][i]; var splay := side * [0.10, 0.02, -0.05, -0.13][i] as float * (1.0 if how[i][0] < 0.9 else 0.25)
		var p := Vector3(x, [0.445, 0.468, 0.450, 0.405][i], 0.0); var line := PackedVector3Array([p - Vector3(0, 0.085, 0), p]); var wide := PackedFloat32Array([thick * 0.96, thick * 1.10]); var a := 0.0
		for j in 3:
			a += how[i][j]; var way := Basis(Vector3.BACK, -splay) * Vector3(0, cos(a), sin(a)); var l: float = long * [0.44, 0.31, 0.25][j]; var q := p + way * l
			line.append(p + way * l * 0.30); wide.append(thick * 0.98); line.append(p + way * l * 0.72); wide.append(thick * 0.95); line.append(q); wide.append(thick * [1.05, 0.99, 0.62][j]); p = q
			if j < 2 and how[i][j + 1] > 0.7: s.egg(q + (Vector3(0, cos(a), sin(a)) * thick * 0.25), Vector3.ONE * thick * 1.04, finish, Basis.IDENTITY, 9, 6)      # (a knuckle, where it's bent)
			if j == 2:
				s.egg(q - way * thick * 0.25, Vector3.ONE * thick * 0.80, finish, Basis.IDENTITY, 9, 6)
				if not glove: var up := Vector3(0, -sin(a), cos(a)); s.egg(q - way * thick * 0.35 - up * thick * 0.60, Vector3(thick * 0.62, thick * 0.80, thick * 0.26), "petal", Basis(Vector3.RIGHT, a), 9, 6)
		if round_ > 11 and not s.low:                                    # (a big one, seen close to: smooth right along the finger)
			var many := line.size() * 3; var more := bent(Array(line), many); var w2 := PackedFloat32Array(); var gone := 0.0; var whole := 0.0; var k := 1; for q in range(1, line.size()): whole += line[q].distance_to(line[q - 1])
			for q in many + 1:
				var want := whole * q / many; while k < line.size() - 1 and gone + line[k].distance_to(line[k - 1]) < want: gone += line[k].distance_to(line[k - 1]); k += 1
				w2.append(lerpf(wide[k - 1], wide[k], clampf((want - gone) / maxf(line[k].distance_to(line[k - 1]), 0.001), 0.0, 1.0)))
			s.tube(more, w2, finish, n)
		else: s.tube(line, wide, finish, n)
	var t: float = how[4]; var root := Vector3(side * 0.135, 0.090, 0.030); var line2 := bent([root, Vector3(side * lerpf(0.275, 0.235, t), lerpf(0.235, 0.255, t), lerpf(0.050, 0.130, t)), Vector3(side * lerpf(0.355, 0.165, t), lerpf(0.350, 0.385, t), lerpf(0.075, 0.215, t)), Vector3(side * lerpf(0.395, 0.015, t), lerpf(0.470, 0.420, t), lerpf(0.090, 0.225, t))], 8)
	s.tube(line2, PackedFloat32Array([0.082, 0.084, 0.080, 0.075, 0.072, 0.074, 0.071, 0.066, 0.046]), finish, n); s.egg(line2[8], Vector3.ONE * 0.050, finish, Basis.IDENTITY, 9, 6)
	if glove:
		for i in 3: var x := side * (0.105 - 0.105 * i); s.tube(bent([Vector3(x * 0.75, 0.20, -0.098), Vector3(x * 0.92, 0.32, -0.094), Vector3(x, 0.43, -0.060)], 5), PackedFloat32Array([0.004, 0.0085, 0.0085, 0.0085, 0.0085, 0.004]), dark, 5)
		s.turned(PackedVector2Array([Vector2(0.128, -0.050), Vector2(0.158, -0.075), Vector2(0.172, -0.040), Vector2(0.166, 0.020), Vector2(0.140, 0.050), Vector2(0.120, 0.045)]), Vector3(0, 0, 0), finish, 16); s.tube(bent([Vector3(0, -0.02, -0.168), Vector3(0.012, 0.03, -0.150), Vector3(0, 0.075, -0.108)], 4), 0.006, dark, 5); s.egg(Vector3(0, -0.018, -0.172), Vector3(0.022, 0.022, 0.012), dark, Basis.IDENTITY, 8, 5)
	else: s.tube(PackedVector3Array([Vector3(0, -0.10, 0), Vector3(0, 0.02, 0), Vector3(0, 0.14, 0)]), PackedFloat32Array([0.112, 0.108, 0.13]), finish, 12)
	s.at = Transform3D.IDENTITY


## A sleeve, from the wrist (at [at]'s middle) back along -y, [long]: it's got folds, and it's wider at the far end.
static func sleeve(s, at: Transform3D, long: float, wide: float, finish: String, cuff := "gold") -> void:
	s.at = at; var line := PackedVector2Array(); var n := 9 if s.low else 22
	for k in n + 1: var t := float(k) / n; line.append(Vector2(lerpf(wide, 0.152, pow(t, 0.8)) * (1.0 + 0.055 * sin(t * long * 26.0) * (1.0 - t * 0.5)), -long * (1.0 - t) - 0.045))
	s.turned(line, Vector3.ZERO, finish, 16); s.turned(PackedVector2Array([Vector2(0.150, -0.075), Vector2(0.186, -0.080), Vector2(0.192, -0.030), Vector2(0.184, 0.010), Vector2(0.146, 0.014)]), Vector3.ZERO, cuff, 16); s.at = Transform3D.IDENTITY
