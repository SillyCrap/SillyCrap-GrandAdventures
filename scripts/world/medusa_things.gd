extends RefCounted
## What's in Medusa's cave (docs/medusa-hollow-art.md), drawn with the building kit: each round its own foot, its front at +Z. medusa_hollow.gd says where it goes.

const PIECES := preload("res://scripts/buildings/pieces.gd")
const GOODS := preload("res://scripts/buildings/goods.gd")


## A snake, thick in the middle, along those points: its head on the last one, looking the way it was going.
static func snake(s, points: PackedVector3Array, fat: float, skin := "jade", eyes := "gold") -> void:
	var n := points.size(); var wide := PackedFloat32Array()
	for i in n: var t := float(i) / (n - 1); wide.append(fat * (0.10 + 0.90 * smoothstep(0.0, 0.34, t)) * (1.0 - 0.32 * smoothstep(0.72, 0.95, t)))
	s.tube(points, wide, skin, 10)
	var at := points[n - 1]; var way := (at - points[n - 2]).normalized(); var side := way.cross(Vector3.UP).normalized(); var turn := Basis(side, side.cross(way), -way)
	s.egg(at + way * fat * 0.6, Vector3(fat * 1.18, fat * 0.72, fat * 1.75), skin, turn, 12, 8); s.egg(at + way * fat * 1.7 - turn.y * fat * 0.08, Vector3(fat * 0.74, fat * 0.44, fat * 0.95), skin, turn, 10, 6)
	if s.low: return
	for e: float in [-1.0, 1.0]:
		s.egg(at + way * fat * 1.35 + (turn.x * e * 0.80 + turn.y * 0.36) * fat, Vector3.ONE * fat * 0.27, eyes, turn, 9, 6); s.egg(at + way * fat * 1.52 + (turn.x * e * 0.93 + turn.y * 0.40) * fat, Vector3(0.06, 0.20, 0.10) * fat, "dark", turn, 6, 5)
		var tip := at + way * fat * 2.6; s.tube(PackedVector3Array([tip, tip + way * fat * 0.7 - Vector3.UP * fat * 0.05, tip + way * fat * 1.2 + side * e * fat * 0.28 - Vector3.UP * fat * 0.16]), PackedFloat32Array([0.09, 0.07, 0.03]), "chilli", 5) if fat > 0.2 else s.tube(PackedVector3Array([tip, tip + way * fat * 0.8, tip + way * fat * 1.4 + side * e * fat * 0.35]), fat * 0.11, "chilli", 4)


## Up a post, round and round, and a look at who's coming.
static func round_post(s, at: Vector3, radius: float, from: float, to: float, turns: float, fat: float, first: float, skin := "jade") -> void:
	var line := PackedVector3Array(); var n := 18 if s.low else int(turns * 16.0) + 8
	for i in n: var t := float(i) / (n - 1); var a := first + TAU * turns * t; var far := radius + fat * 0.72; line.append(at + Vector3(sin(a) * far, lerpf(from, to, t) + 0.03 * sin(t * 17.0), cos(a) * far))
	var end := first + TAU * turns; var out := Vector3(sin(end), 0, cos(end)); var on := Vector3(cos(end), 0, -sin(end))
	for q in [0.10, 0.20, 0.31]: line.append(at + out * (radius + fat * 0.72 + q * 0.75) + on * (0.09 + q * 0.25) + Vector3.UP * (to + 0.05 + 0.09 * sin(q * 8.0)))
	snake(s, line, fat, skin)


## A cloth from one place to another, sagging, gathered at both ends.
static func swag(s, a: Vector3, b: Vector3, drop: float, deep: float, finish: String, out := Vector3.BACK) -> void:
	var n := 6 if s.low else 18; var rows := []; var folds := 2 if s.low else 6
	for j in folds:
		var v := float(j) / (folds - 1); var line := PackedVector3Array()
		for i in n + 1:
			var u := float(i) / n; var belly := 4.0 * u * (1.0 - u); line.append(a.lerp(b, u) - Vector3.UP * (belly * (drop + deep * (1.0 - v)) + 0.05 * (1.0 - v)) + out * (0.03 + 0.09 * belly * sin(v * PI) + 0.022 * sin(v * 13.0 + u * 3.0) * belly))
		rows.append(line)
	s.sheet(rows, finish); s.sheet(rows, finish, true)
	if s.low: return
	for q in [a, b]: s.egg(q + out * 0.05, Vector3(0.075, 0.09, 0.07), "gold", Basis.IDENTITY, 9, 6); for k in 3: s.tube(PackedVector3Array([q + out * 0.05, q + out * (0.07 + 0.02 * k) + Vector3((k - 1) * 0.045, -0.24, 0), q + out * 0.06 + Vector3((k - 1) * 0.06, -0.46 - 0.05 * (k % 2), 0)]), PackedFloat32Array([0.022, 0.036, 0.030]), finish, 6)


## The house has a maker (building_maker.gd). This is what she's done to it: snakes up the posts, red cloth along the eaves. (The house's own metres.)
static func dressing(s, _r, _look, _p, posts: Array, y: float, front: float) -> void:
	for i in posts.size(): round_post(s, Vector3(posts[i].x, 0, posts[i].y), 0.17, 0.72, 2.55 + 0.12 * (i % 2), 2.6, 0.085, 0.4 + i * 1.3)
	for i in posts.size() - 1: swag(s, Vector3(posts[i].x, y, front), Vector3(posts[i + 1].x, y, front), 0.16, 0.34, "cloth")


## Her counter: a roof on four posts, a cloth to the ground, and behind it all the weather there is, by the jar.
static func shop(s, r: RandomNumberGenerator, _look, _p) -> void:
	for x: float in [-1.55, 1.55]:
		for z: float in [0.26, -2.35]: s.stand(Vector3(0.34, 0.16, 0.34), Vector3(x, 0, z), "quoin"); s.post(Vector3(x, 0.14, z), 2.66, 0.095, "red_paint", 14); s.solid(Vector3(0.26, 2.7, 0.26), Vector3(x, 1.35, z))
	round_post(s, Vector3(-1.55, 0, 0.26), 0.095, 0.30, 2.10, 2.4, 0.062, 2.0); round_post(s, Vector3(1.55, 0, 0.26), 0.095, 0.30, 2.02, 2.4, 0.062, 4.4)
	for z: float in [0.26, -2.35]: s.beam(Vector3(-1.85, 2.72, z), Vector3(1.85, 2.72, z), 0.13, 0.17, "wood")
	for x: float in [-1.55, 1.55]: s.beam(Vector3(x, 2.62, -2.55), Vector3(x, 2.62, 0.46), 0.11, 0.13, "wood")
	var was: Transform3D = s.at; s.at = was * Transform3D(Basis.IDENTITY, Vector3(0, 0, -1.04)); PIECES._little_roof(s, 4.3, 3.9, 2.84); s.at = was
	for e: float in [-1.0, 1.0]: s.tri(Vector3(e * 1.72, 2.80, -1.04 - 1.5 * e), Vector3(e * 1.72, 2.80, -1.04 + 1.5 * e), Vector3(e * 1.72, 3.30, -1.04), "wall")
	for k in 3: swag(s, Vector3(-1.5 + k * 1.0, 2.62, 0.36), Vector3(-0.5 + k * 1.0, 2.62, 0.36), 0.10, 0.26, ["cloth", "gold", "cloth"][k])
	# the counter
	s.box(Vector3(2.86, 0.08, 0.66), Vector3(0, 1.00, 0.22), "door"); s.box(Vector3(2.92, 0.05, 0.10), Vector3(0, 0.965, 0.54), "gold"); s.box(Vector3(2.70, 0.92, 0.50), Vector3(0, 0.48, 0.18), "wood"); s.solid(Vector3(2.9, 1.04, 0.66), Vector3(0, 0.52, 0.22)); s.curtain(2.66, 0.86, Vector3(0, 0.95, 0.49), "cloth")
	s.turned(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.15, 0.0), Vector2(0.10, 0.05), Vector2(0.07, 0.08), Vector2(0.12, 0.13), Vector2(0.0, 0.14)]), Vector3(-0.92, 1.04, 0.20), "bronze", 16); s.egg(Vector3(-0.92, 1.33, 0.20), Vector3.ONE * 0.17, "glassware", Basis.IDENTITY, 18, 12); s.egg(Vector3(-0.92, 1.31, 0.20), Vector3(0.10, 0.07, 0.10), "glow2", Basis.IDENTITY, 10, 7)
	for k in 7: s.turned(PackedVector2Array([Vector2(0.032, 0), Vector2(0.034, 0.004), Vector2(0.034, 0.012), Vector2(0.0, 0.013)]), Vector3(0.98 + 0.05 * sin(k * 2.1), 1.04 + 0.0135 * (k % 4), 0.26 + 0.05 * cos(k * 2.1)), "gold", 10)      # (what the last three paid)
	s.box(Vector3(0.50, 0.32, 0.03), Vector3(0.34, 1.21, 0.36), "sign", Basis(Vector3.RIGHT, -0.20)); s.box(Vector3(0.56, 0.035, 0.05), Vector3(0.34, 1.055, 0.38), "gold")
	# the shelves
	s.box(Vector3(3.0, 2.2, 0.05), Vector3(0, 1.25, -2.42), "wood"); s.solid(Vector3(3.1, 2.4, 0.42), Vector3(0, 1.2, -2.26))
	var inside := ["glow2", "snow", "gold", "glass_blue", "brew", "glow", "amber"]
	for j in 3:
		var y := 0.62 + j * 0.60; s.box(Vector3(3.0, 0.045, 0.34), Vector3(0, y, -2.24), "floor"); var x := -1.32
		while x < 1.35:
			var b := r.randf_range(1.25, 2.1); var at := Vector3(x, y + 0.022, -2.24 + r.randf_range(-0.05, 0.05)); jar(s, at, b, inside[r.randi() % inside.size()], r); x += 0.105 * 2.0 * b * 0.9 + r.randf_range(0.02, 0.16)
	for x: float in [-1.5, 1.5]: s.box(Vector3(0.06, 2.0, 0.36), Vector3(x, 1.15, -2.24), "wood")
	s.box(Vector3(2.3, 0.44, 0.06), Vector3(0, 3.12, 1.12), "sign"); for e: float in [-1.0, 1.0]: s.box(Vector3(2.38, 0.05, 0.09), Vector3(0, 3.12 + e * 0.235, 1.12), "gold"); s.beam(Vector3(e * 0.85, 2.66, 0.30), Vector3(e * 0.85, 3.06, 1.08), 0.06, 0.06, "wood")
	s.lamp(Vector3(0, 2.25, -0.8))


## A jar with something in it that ought to be outdoors.
static func jar(s, at: Vector3, big: float, what: String, r: RandomNumberGenerator) -> void:
	if s.low: s.egg(at + Vector3.UP * 0.085 * big, Vector3(0.08, 0.085, 0.08) * big, what); return
	GOODS._lathe(s, at, big, [[0.0, 0.002], [0.070, 0.0], [0.084, 0.008], [0.090, 0.026], [0.090, 0.122], [0.082, 0.144], [0.066, 0.156], [0.064, 0.170], [0.069, 0.175]], "glassware", 14); GOODS._stopper(s, at + Vector3(0, 0.175 * big, 0), big, 0.071, r)
	for k in 3: var a := k * 2.2 + r.randf(); s.egg(at + Vector3(cos(a) * 0.026, 0.055 + 0.018 * k, sin(a) * 0.026) * big, Vector3(0.045, 0.034, 0.045) * big * r.randf_range(0.8, 1.15), what, Basis.IDENTITY, 9, 6)


## A cauldron over a fire that's down to its embers: three legs, two ears, a rim you could stand a mug on, a ladle, and the handle of an umbrella.
static func cauldron(s, r: RandomNumberGenerator, _look, _p) -> void:
	s.turned(PackedVector2Array([Vector2(0.0, 0.30), Vector2(0.24, 0.32), Vector2(0.46, 0.44), Vector2(0.60, 0.66), Vector2(0.61, 0.84), Vector2(0.52, 1.02), Vector2(0.50, 1.07), Vector2(0.57, 1.11), Vector2(0.58, 1.15), Vector2(0.49, 1.15), Vector2(0.47, 1.07), Vector2(0.49, 0.99), Vector2(0.0, 0.95)]), Vector3.ZERO, "copper", 26)
	for y: float in [0.62, 0.90]: s.turned(PackedVector2Array([Vector2(0.60, -0.02), Vector2(0.632, 0.0), Vector2(0.60, 0.02)]), Vector3.UP * y, "bronze", 26)
	for k in 3: var a := k * TAU / 3.0 + 0.5; var o := Vector3(sin(a), 0, cos(a)); s.tube(PackedVector3Array([o * 0.40 + Vector3.UP * 0.46, o * 0.52 + Vector3.UP * 0.30, o * 0.50 + Vector3.UP * 0.12, o * 0.58]), PackedFloat32Array([0.09, 0.075, 0.055, 0.085]), "bronze", 8)
	for e: float in [-1.0, 1.0]: s.tube(PackedVector3Array(range(11).map(func(i): return Vector3(e * (0.56 + 0.05 * sin(PI * i / 10.0)), 1.10 + 0.20 * sin(PI * i / 10.0), cos(PI * i / 10.0) * 0.15))), 0.030, "bronze", 7)
	snake(s, PackedVector3Array(range(15).map(func(i): var t: float = i / 14.0; var a: float = -0.6 + t * 4.4; return Vector3(sin(a) * (0.60 + 0.03 * sin(t * 9.0)), 0.74 + 0.30 * t + 0.02 * sin(t * 22.0), cos(a) * (0.60 + 0.03 * sin(t * 9.0))))), 0.05, "bronze")
	s.tube(PackedVector3Array([Vector3(0.10, 1.00, -0.12), Vector3(0.36, 1.42, -0.34), Vector3(0.47, 1.68, -0.44)]), 0.022, "wood", 6); s.tube(PackedVector3Array([Vector3(-0.20, 0.98, 0.16), Vector3(-0.30, 1.30, 0.22), Vector3(-0.31, 1.40, 0.18), Vector3(-0.27, 1.45, 0.12), Vector3(-0.22, 1.41, 0.09)]), 0.017, "door", 6)
	for k in 9: s.another(); var a := k * TAU / 9.0 + r.randf_range(-0.2, 0.2); var o := Vector3(cos(a), 0, sin(a)); s.tube(PackedVector3Array([o * r.randf_range(0.06, 0.16) + Vector3.UP * 0.10, o * r.randf_range(0.5, 0.68) + Vector3.UP * 0.035]), 0.045, "bark", 7)
	for k in 12: var a := r.randf() * TAU; var o := Vector3(cos(a), 0, sin(a)) * r.randf() * 0.28; s.egg(o + Vector3.UP * 0.05, Vector3(0.055, 0.035, 0.05), "chilli" if k % 3 else "lantern", Basis.IDENTITY, 7, 5)
	for k in 13: s.another(); var a := k * TAU / 13.0; s.egg(Vector3(cos(a), 0.02, sin(a)) * 0.80, Vector3(0.13, 0.09, 0.11) * r.randf_range(0.8, 1.2), "quoin", Basis(Vector3.UP, -a), 9, 6)
	s.solid(Vector3(1.0, 1.2, 1.0), Vector3(0, 0.6, 0)); s.shade(Vector2(1.9, 1.9), Vector3(0, 0.02, 0))


## The one at the foot of her steps: life size, she says. Coiled on a plinth with its hood up.
static func serpent(s, _r, _look, _p) -> void:
	s.stand(Vector3(1.10, 0.14, 1.10), Vector3.ZERO, "quoin"); s.stand(Vector3(0.94, 0.30, 0.94), Vector3(0, 0.14, 0), "hewn"); s.stand(Vector3(1.04, 0.09, 1.04), Vector3(0, 0.44, 0), "quoin"); s.solid(Vector3(1.05, 1.5, 1.05), Vector3(0, 0.75, 0))
	var line := PackedVector3Array(); var n := 30 if s.low else 66
	for i in n: var t := float(i) / (n - 1); var a := t * TAU * 2.6; line.append(Vector3(cos(a) * lerpf(0.40, 0.15, t), 0.63 + 0.38 * t * t + 0.07 * t, sin(a) * lerpf(0.40, 0.15, t)))
	for q in [Vector3(0.02, 1.24, 0.02), Vector3(0.0, 1.46, -0.04), Vector3(0.0, 1.64, 0.02), Vector3(0.0, 1.71, 0.14)]: line.append(q)
	snake(s, line, 0.115, "hewn", "amber")
	for e: float in [-1.0, 1.0]: s.egg(Vector3(e * 0.12, 1.49, -0.06), Vector3(0.15, 0.24, 0.045), "hewn", Basis(Vector3.BACK, e * -0.22), 11, 7)      # (the hood)


## Boards on a post. (falls_place.gd's others are painted by people who can spell.)
static func notice(s, r: RandomNumberGenerator, _look, _p, wide: float, rows: Array) -> void:
	s.tube(PackedVector3Array([Vector3(0, -0.3, -0.05), Vector3(0.02, 1.0, -0.05), Vector3(0.0, 1.86, -0.05)]), PackedFloat32Array([0.075, 0.07, 0.06]), "bark", 9); s.solid(Vector3(0.2, 1.9, 0.2), Vector3(0, 0.95, -0.05))
	for q in rows: s.another(); s.box(Vector3(wide * q[1], q[2], 0.05), Vector3(0, q[0], 0.03), "sign", Basis(Vector3.BACK, r.randf_range(-0.05, 0.05)))
	for k in 6: var a := k * 1.05; s.egg(Vector3(cos(a) * 0.16, 0.02, sin(a) * 0.16), Vector3(0.10, 0.07, 0.09), "quoin", Basis(Vector3.UP, a), 8, 5)


## A round bridge, as if there were a river: [long] over water a cat could jump. Red rails, a stone at every corner.
static func bridge(s, r: RandomNumberGenerator, _look, _p, long: float, wide: float, up: float) -> void:
	var n := 15; var on := func(u: float) -> float: return up * (1.0 - pow(absf(u * 2.0 - 1.0), 2.2))
	for i in n: s.another(); var a := float(i) / n; var b := (i + 0.94) / n; var p := Vector3((a - 0.5) * long, on.call(a), 0); var q := Vector3((b - 0.5) * long, on.call(b), 0); var tilt := atan2(q.y - p.y, q.x - p.x); s.box(Vector3(p.distance_to(q), 0.09, wide + r.randf_range(-0.03, 0.03)), (p + q) * 0.5 - Vector3.UP * 0.03, ["floor", "wood", "floor", "under"][i % 4], Basis(Vector3.BACK, tilt))
	for e: float in [-1.0, 1.0]:
		var z := e * (wide * 0.5 - 0.05); var beam := PackedVector3Array(); var top := PackedVector3Array(); var mid := PackedVector3Array()
		for i in 13: var u := i / 12.0; var x := (u - 0.5) * long; beam.append(Vector3(x, on.call(u) - 0.17, z)); top.append(Vector3(x * 0.94, on.call(0.03 + u * 0.94) + 0.86, z)); mid.append(Vector3(x * 0.94, on.call(0.03 + u * 0.94) + 0.46, z))
		s.tube(beam, 0.105, "door", 8); s.tube(top, 0.052, "red_paint", 9); s.tube(mid, 0.030, "red_paint", 7)
		for i in 5: var u := 0.03 + i * 0.235; var foot := Vector3((u - 0.5) * long, on.call(u) - 0.10, z); s.post(foot, 1.06, 0.050, "red_paint", 10); s.egg(foot + Vector3.UP * 1.10, Vector3(0.068, 0.085, 0.068), "gold", Basis.IDENTITY, 10, 7)
		for x: float in [-1.0, 1.0]: s.stand(Vector3(0.36, 0.34, 0.40), Vector3(x * long * 0.5, -0.20, z), "quoin")
		for i in 4: var u := (i + 0.5) / 4.0; s.solid(Vector3(long / 4.0 + 0.05, 1.0, 0.10), Vector3((u - 0.5) * long, on.call(u) + 0.42, z))
	var m := 6; for i in m: var a := float(i) / m; var b := float(i + 1) / m; s.ramp(Vector3((a - 0.5) * long, on.call(a) + 0.015, 0), Vector3((b - 0.5) * long, on.call(b) + 0.015, 0), wide)
	for x: float in [-1.0, 1.0]: s.ramp(Vector3(x * (long * 0.5 + 0.36), -0.13, 0), Vector3(x * long * 0.5, 0.015, 0), wide)


## The wash: twenty-three snakes, and they all feel the cold. Jumpers, nightcaps, and one that's shrunk.
static func washing(s, r: RandomNumberGenerator, _look, _p, long: float, up: float) -> void:
	var line := PackedVector3Array(); var on := func(u: float) -> Vector3: return Vector3((u - 0.5) * long, up * (u - 0.5) - 0.34 * 4.0 * u * (1.0 - u), 0)
	for i in 15: line.append(on.call(i / 14.0))
	s.tube(line, 0.013, "rope", 5); var skins := ["knit", "knit_blue", "knit_green", "knit_gold", "knit_brown", "knit_cream"]; var n := 5 if s.low else 14
	for i in n:
		var at: Vector3 = on.call((i + 0.8) / (n + 0.6)); var deep := r.randf_range(0.24, 0.40) if i != 9 else 0.12; var skin: String = skins[(i * 5 + r.randi() % 2) % 6]; s.hang(at.y, 0.0, 0.5)
		if i % 4 == 2: s.tube(PackedVector3Array([at, at - Vector3.UP * 0.10, at + Vector3(0.03, -0.20, 0.01), at + Vector3(0.09, -0.29, 0.02)]), PackedFloat32Array([0.055, 0.050, 0.030, 0.012]), skin, 9); s.egg(at + Vector3(0.10, -0.31, 0.02), Vector3.ONE * 0.026, "knit_cream", Basis.IDENTITY, 8, 6)
		else: s.tube(PackedVector3Array([at, at - Vector3.UP * deep * 0.5 + Vector3(0.008, 0, 0.006), at - Vector3.UP * deep]), PackedFloat32Array([0.050, 0.055, 0.050]), skin, 9); s.tube(PackedVector3Array([at - Vector3.UP * deep * 0.98, at - Vector3.UP * (deep + 0.03)]), 0.058, skins[(i + 3) % 6], 9)
		s.unhang(); s.box(Vector3(0.016, 0.06, 0.022), at + Vector3(0.03, 0.005, 0), "wood")


## A cloth off the roof: red, long, and torn off short by something.
static func streamer(s, r: RandomNumberGenerator, _look, _p, long: float, wide: float, finish: String) -> void:
	s.hang(0.0, 0.0, 0.8); var n := 4 if s.low else 14; var rows := []
	for i in n + 1: var t := 1.0 - float(i) / n; var w := wide * (1.0 - 0.25 * t) * 0.5; var x := 0.06 * sin(t * 5.0); var z := 0.07 * sin(t * 7.0 + 1.0) * t; rows.append(PackedVector3Array([Vector3(x - w, -long * t + 0.10 * t, z), Vector3(x - w * 0.35, -long * t, z + 0.05 * t), Vector3(x + w * 0.3, -long * t + 0.03 * t, z - 0.04 * t), Vector3(x + w, -long * t - 0.16 * t, z)]))
	s.sheet(rows, finish); s.sheet(rows, finish, true); s.unhang(); s.tube(PackedVector3Array([Vector3(-wide * 0.6, 0.02, 0), Vector3(wide * 0.6, 0.0, 0)]), 0.03, "bark", 6); s.tube(PackedVector3Array([Vector3(-wide * 0.5, 0.02, 0), Vector3(0, 0.9, 0), Vector3(wide * 0.5, 0.0, 0)]), 0.012, "rope", 4); s.tube(PackedVector3Array([Vector3(0, 0.88, 0), Vector3(0, 3.4, 0)]), 0.014, "rope", 4)


## What the salesman came with: a barrow of mirrors, all with a cloth over by now but the one he was holding up.
static func mirrors(s, r: RandomNumberGenerator, _look, _p) -> void:
	s.box(Vector3(2.0, 0.07, 0.95), Vector3(0, 0.62, 0), "floor"); for z: float in [-0.44, 0.44]: s.beam(Vector3(-1.0, 0.56, z), Vector3(1.75, 0.60, z * 0.8), 0.07, 0.10, "wood")
	for z: float in [-0.56, 0.56]:
		var rim := PackedVector3Array(); for i in 19: var a := TAU * i / 18.0; rim.append(Vector3(-0.25 + cos(a) * 0.40, 0.42 + sin(a) * 0.40, z))
		s.tube(rim, 0.040, "bark", 7); for i in 6: var a := PI * i / 6.0; s.beam(Vector3(-0.25 - cos(a) * 0.38, 0.42 - sin(a) * 0.38, z), Vector3(-0.25 + cos(a) * 0.38, 0.42 + sin(a) * 0.38, z), 0.035, 0.035, "wood")
		s.beam(Vector3(1.0, 0.0, z * 0.8), Vector3(1.0, 0.6, z * 0.8), 0.06, 0.06, "wood")
	s.solid(Vector3(2.0, 1.1, 1.1), Vector3(0, 0.55, 0)); s.shade(Vector2(2.3, 1.3), Vector3(0, 0.02, 0))
	var x := -0.80
	for q in [[0.62, 1.15, "cloth"], [0.50, 0.85, "cloth_blue"], [0.70, 1.35, "cream"], [0.44, 0.72, "cloth_green"]]:
		s.another(); var turn := Basis(Vector3.UP, PI * 0.5 + r.randf_range(-0.12, 0.12)) * Basis(Vector3.RIGHT, -0.16); var w: float = q[0]; var h: float = q[1]; var mid := Vector3(x, 0.66 + h * 0.5, 0); s.box(Vector3(w, h, 0.05), mid, "gold", turn); var rows := []
		for i in 5: var t := i / 4.0; rows.append(PackedVector3Array(range(7).map(func(k): var u: float = k / 6.0 - 0.5; return mid + turn * Vector3(u * w * 1.10, lerpf(-h * 0.46, h * 0.56, t) + 0.03 * sin(k * 2.0 + i), 0.05 + 0.02 * sin(k * 2.3 + i * 0.6)))))
		var top := [rows[4], PackedVector3Array(range(7).map(func(k): return rows[4][k] - turn.z * 0.13)), PackedVector3Array(range(7).map(func(k): return rows[2][k] - turn.z * 0.15))]; for flip in [false, true]: s.sheet(rows, q[2], flip); s.sheet(top, q[2], flip)
		x += 0.44
	s.box(Vector3(0.9, 0.34, 0.04), Vector3(0.2, 0.34, 0.60), "sign", Basis(Vector3.BACK, 0.05))


## Somebody sent her this. She won't sign for it; nobody will. There's a light in it.
static func crate(s, r: RandomNumberGenerator, _look, _p) -> void:
	s.box(Vector3(0.74, 0.60, 0.54), Vector3(0, 0.36, 0), "glow")
	for y in 5: for z: float in [-0.31, 0.31]: s.another(); s.box(Vector3(0.98, 0.125, 0.035), Vector3(r.randf_range(-0.01, 0.01), 0.10 + y * 0.147, z), ["wood", "floor", "under"][y % 3], Basis(Vector3.BACK, r.randf_range(-0.015, 0.015)))
	for y in 5: for x: float in [-0.46, 0.46]: s.another(); s.box(Vector3(0.035, 0.125, 0.60), Vector3(x, 0.10 + y * 0.147, 0), ["floor", "wood", "under"][y % 3])
	for x: float in [-0.44, 0.44]: for z: float in [-0.33, 0.33]: s.box(Vector3(0.09, 0.80, 0.05), Vector3(x, 0.40, z), "bark")
	for k in 5: s.another(); s.box(Vector3(0.175, 0.04, 0.70), Vector3(-0.40 + k * 0.20, 0.82 + (0.05 if k == 3 else 0.0), 0.0), ["wood", "floor"][k % 2], Basis(Vector3.BACK, 0.16 if k == 3 else 0.0))
	s.solid(Vector3(1.0, 0.84, 0.70), Vector3(0, 0.42, 0)); s.shade(Vector2(1.2, 0.9), Vector3(0, 0.02, 0))


## Somewhere to sit by the fire: half a trunk, worn smooth.
static func log_seat(s, _r, _look, _p, long: float) -> void:
	s.tube(PackedVector3Array([Vector3(-long * 0.5, 0.22, 0), Vector3(-long * 0.2, 0.25, 0.02), Vector3(long * 0.5, 0.21, 0)]), PackedFloat32Array([0.24, 0.26, 0.23]), "bark", 14)
	for e: float in [-1.0, 1.0]: s.egg(Vector3(e * long * 0.5, 0.215, 0), Vector3(0.015, 0.225, 0.225), "floor", Basis.IDENTITY, 14, 8)
	s.solid(Vector3(long, 0.46, 0.46), Vector3(0, 0.23, 0)); s.shade(Vector2(long + 0.2, 0.8), Vector3(0, 0.02, 0))


## What they bring her, laid out on a cloth. Only to look at.
static func offerings(s, r: RandomNumberGenerator, _look, _p) -> void:
	for x: float in [-0.62, 0.62]: s.tube(PackedVector3Array([Vector3(x, 0.0, 0.20), Vector3(x * 0.92, 0.32, 0.17), Vector3(x, 0.66, 0.24)]), 0.055, "door", 8); s.tube(PackedVector3Array([Vector3(x, 0.0, -0.20), Vector3(x * 0.92, 0.32, -0.17), Vector3(x, 0.66, -0.24)]), 0.055, "door", 8)
	s.box(Vector3(1.60, 0.09, 0.68), Vector3(0, 0.70, 0), "door"); for e: float in [-1.0, 1.0]: s.tube(PackedVector3Array([Vector3(e * 0.74, 0.735, -0.33), Vector3(e * 0.86, 0.80, -0.33), Vector3(e * 0.90, 0.80, 0.33), Vector3(e * 0.74, 0.735, 0.33)]), 0.035, "door", 7)
	s.box(Vector3(0.70, 0.012, 0.70), Vector3(0, 0.751, 0.0), "cloth_blue"); s.curtain(0.70, 0.30, Vector3(0, 0.752, 0.352), "cloth_blue")
	GOODS._honey_jar(s, Vector3(-0.55, 0.745, 0.10), r); GOODS._honey_jar(s, Vector3(-0.52, 0.745, -0.14), r); GOODS._honey_crock(s, Vector3(0.54, 0.745, -0.05), r); GOODS._bottle(s, Vector3(0.36, 0.745, -0.18), r)
	for k in 3: s.box(Vector3(0.14, 0.010, 0.22), Vector3((k - 1) * 0.13, 0.763 + 0.004 * k, 0.035 * (k % 2)), "gold", Basis(Vector3.UP, (k - 1) * 0.28))      # (three cards, face down: nobody's)
	s.box(Vector3(0.86, 0.27, 0.035), Vector3(0, 0.30, 0.385), "sign"); s.solid(Vector3(1.62, 0.80, 0.70), Vector3(0, 0.40, 0)); s.shade(Vector2(1.8, 0.9), Vector3(0, 0.02, 0))


## Planks over a door and a window, by someone in a hurry who had plenty of nails.
static func nailed_up(s, r: RandomNumberGenerator, _look, _p) -> void:
	for q in [[-0.05, 0.55, 1.75, 0.10], [0.06, 1.05, 1.60, -0.16], [-0.02, 1.52, 1.85, 0.07], [0.04, 1.95, 1.55, -0.05], [1.72, 1.25, 1.35, 0.28], [1.76, 1.35, 1.40, -0.30], [-1.74, 1.30, 1.45, 0.09]]:
		s.another(); var turn := Basis(Vector3.BACK, q[3]); s.box(Vector3(q[2], 0.17, 0.045), Vector3(q[0], q[1], 0.05 + r.randf() * 0.02), ["wood", "floor", "under"][r.randi() % 3], turn)
		if s.low: continue
		for e: float in [-1.0, 1.0]: for k in 2: s.egg(Vector3(q[0], q[1], 0.085) + turn * Vector3(e * (q[2] * 0.5 - 0.09), (k - 0.5) * 0.08, 0), Vector3(0.014, 0.014, 0.012), "dark", Basis.IDENTITY, 6, 4)
	s.solid(Vector3(1.8, 2.2, 0.12), Vector3(0, 1.1, 0.02))


## What the stone ones stand on: a block, not quite square any more, let [deep] into the floor.
static func plinth(s, _r, _look, _p, big: float, deep: float) -> void:
	s.stand(Vector3(0.98 * big, 0.11 + deep, 0.98 * big), Vector3(0, -deep, 0), "rubble"); s.stand(Vector3(0.88 * big, 0.08, 0.88 * big), Vector3(0, 0.11, 0), "hewn"); s.shade(Vector2(1.2 * big, 1.2 * big), Vector3(0, 0.015, 0))


## The board her testers stand on.
static func testers(s, _r, _look, _p, long: float) -> void:
	s.box(Vector3(long, 0.07, 0.62), Vector3(0, 0.035, 0), "floor"); for x: float in [-1.0, 1.0]: s.post(Vector3(x * (long * 0.5 - 0.06), 0, -0.28), 1.42, 0.045, "door", 9)
	s.box(Vector3(long * 0.72, 0.36, 0.04), Vector3(0, 1.20, -0.27), "sign"); for e: float in [-1.0, 1.0]: s.tube(PackedVector3Array([Vector3(e * long * 0.36, 1.33, -0.27), Vector3(e * (long * 0.5 - 0.06), 1.38, -0.28)]), 0.012, "rope", 5)
	s.shade(Vector2(long + 0.2, 0.8), Vector3(0, 0.01, 0))
