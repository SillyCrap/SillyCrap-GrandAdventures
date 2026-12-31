extends RefCounted
## What the bees of Bee-lantis live in, drawn piece by piece (building_maker.gd, own()): straw hives with tiled hats on, towers that are comb right through, the Queen's palace, and the gate
## where the bridge comes in. In each one's own metres: its front looks along +z, its floor's at 0. bee_city.gd puts them up.

const MAKER := preload("res://scripts/buildings/building_maker.gd")
const GATE := preload("res://scripts/world/royal_gate.gd")
const PIECES := preload("res://scripts/buildings/pieces.gd")


static func _n(s, near: int, far: int) -> int: return far if s.low else near
static func _round(a: float, far: float, y := 0.0) -> Vector3: return Vector3(sin(a) * far, y, cos(a) * far)
static func _turned(a: float, at := Vector3.ZERO) -> Transform3D: return Transform3D(Basis(Vector3.UP, a), at)


## A roof with [n] sides, corners [wide] from the middle, up to [inner].
static func pointed(s, n: int, wide: float, y: float, inner: float, up: float, lift: float, turn := 0.0) -> void:
	var out := func(k: int, far: float, h: float) -> Vector3: return _round(turn + TAU * (k - 0.5) / n, far, h)
	for k in n: MAKER._slope(s, out.call(k, wide, y), out.call(k + 1, wide, y), out.call(k + 1, inner, y + up), out.call(k, inner, y + up), lift, Vector2.ONE, 5)
	for k in n: MAKER._hip(s, out.call(k, wide, y), out.call(k, inner, y + up), lift, false)


static func _lantern(s, r, look: Dictionary, at: Vector3, big: float) -> void:
	var was: Transform3D = s.at; s.at = was * Transform3D(Basis.from_scale(Vector3.ONE * big), at); s.hang(0.0, 0.0, 0.5); PIECES._hanging_round_lantern(s, Vector3.ONE, r, look.merged({"lantern": "red_lantern"}, true)); s.unhang(); s.at = was


## A six-sided window: gold round it, light in it, bars across.
static func _window(s, at: Vector3, big: float) -> void:
	GATE._cell(s, at, big, 0.16, "lit"); if s.low: return
	GATE._frame(s, at * Vector3(1, 1, 0), big * 1.16, big * 0.93, at.z - 0.10, at.z + 0.05, "trim")
	for k in 3: var a := PI / 6.0 + PI / 3.0 * k; var o := Vector3(cos(a), sin(a), 0) * big * 0.80; s.beam(at - o + Vector3(0, 0, 0.02), at + o + Vector3(0, 0, 0.02), 0.035, 0.035, "trim")


## A doorway the shape of a cell, shut, with a lit round window in each leaf. Its sill's at [at].
static func _door(s, at: Vector3, big: float) -> void:
	var mid := at + Vector3(0, big * 0.94, 0); var bed := mid * Vector3(1, 1, 0); GATE._frame(s, bed, big * 1.30, big * 1.04, at.z - 0.35, at.z + 0.16, "trim_stone"); GATE._frame(s, bed, big * 1.08, big * 0.94, at.z - 0.35, at.z + 0.10, "gold")
	for k in 6: s.tri(Vector3(mid.x, mid.y, at.z - 0.08), GATE._at(mid, big * 0.98, k) * Vector3(1, 1, 0) + Vector3(0, 0, at.z - 0.08), GATE._at(mid, big * 0.98, k + 1) * Vector3(1, 1, 0) + Vector3(0, 0, at.z - 0.08), "door")
	if s.low: return
	s.box(Vector3(0.05, big * 1.6, 0.05), mid + Vector3(0, 0, -0.06), "gold")
	for e in [-1.0, 1.0]: GATE._cell(s, mid + Vector3(e * big * 0.40, big * 0.18, 0.0), big * 0.27, 0.10, "lit"); s.egg(mid + Vector3(e * 0.13, -big * 0.16, 0.0), Vector3.ONE * 0.06, "gold", Basis.IDENTITY, 8, 6)


## How wide a hive is at [t] (0 the floor, 1 the top), as a share of its widest.
static func bulge(t: float) -> float: return 0.80 + 0.20 * sin(minf(t / 0.30, 1.0) * PI * 0.5) if t < 0.30 else sqrt(maxf(1.0 - pow((t - 0.30) / 0.79, 2.0), 0.0))


## A straw hive to live in: rope upon rope of it, stitched, a belt of comb round its middle, lit windows, a porch, and a tiled hat with a honey dipper on.
## [about]: "belt" (0..1, where), "windows" [[how high 0..1, how many, how big], ...], "hat" how wide, "mill" (a wind wheel instead of a dipper)
static func hive(s, r: RandomNumberGenerator, look: Dictionary, _p, big: float, high: float, about := {}) -> void:
	var rope := 0.30; var many := roundi(high * 0.93 / rope); var n := _n(s, 40, 12); var belt: float = about.get("belt", 0.40); var line := PackedVector2Array(); var top := many * rope
	for k in many:
		var w := big * bulge((k + 0.5) / many * 0.95); var y := k * rope; var soft := r.randf_range(-0.03, 0.03) * big / 3.0
		for q in ([[0.0, 0.01], [0.075, 0.07], [0.10, 0.15], [0.075, 0.23], [0.0, 0.29]] if not s.low else [[0.05, 0.0], [0.05, 0.29]]): line.append(Vector2(w + q[0] + soft, y + q[1]))
	line.append(Vector2(0.0, top)); s.turned(line, Vector3.ZERO, "straw", n)
	s.prism(12, big * 0.92 + 0.42, -0.7, 0.10, "stone"); s.prism(12, big * 0.92 + 0.55, 0.06, 0.22, "trim_stone"); for k in 8: var a := TAU * k / 8.0; s.at = _turned(a); s.solid(Vector3(big * 0.84, high, 0.4), Vector3(0, high * 0.5, big * 0.96 - 0.2))
	s.at = Transform3D.IDENTITY; s.solid(Vector3(big * 1.3, high, big * 1.3), Vector3(0, high * 0.5, 0))
	if not s.low:                                                                                   # the stitches
		for k in range(1, many - 1):
			var w := big * bulge((k + 0.5) / many * 0.95); var round_ := maxi(8, int(w * TAU / 0.62))
			for j in round_: var a := TAU * (j + 0.5 * (k % 2) + r.randf_range(-0.12, 0.12)) / round_; var y := k * rope; var o := _round(a, 1.0); var side := _round(a + PI * 0.5, 0.030); var tilt := _round(a + PI * 0.5, 0.05); var was := PackedVector3Array([o * (w + 0.02) + Vector3.UP * (y - 0.01) - tilt, o * (w + 0.112) + Vector3.UP * (y + 0.10) - tilt * 0.3, o * (w + 0.112) + Vector3.UP * (y + 0.20) + tilt * 0.3, o * (w + 0.02) + Vector3.UP * (y + 0.31) + tilt]); for i in 3: s.quad(was[i] - side, was[i] + side, was[i + 1] + side, was[i + 1] - side, "rope")
	# a belt of comb
	var by := top * belt; var bw := big * bulge(belt * 0.95) + 0.08; s.turned(PackedVector2Array([Vector2(bw - 0.1, by - 0.62), Vector2(bw + 0.10, by - 0.60), Vector2(bw + 0.10, by - 0.48), Vector2(bw + 0.03, by - 0.46), Vector2(bw + 0.03, by + 0.46), Vector2(bw + 0.10, by + 0.48), Vector2(bw + 0.10, by + 0.60), Vector2(bw - 0.1, by + 0.62)]), Vector3.ZERO, "gold", n)
	if not s.low: var cells := int(bw * TAU / 0.80); for k in cells: s.at = _turned(TAU * (k + 0.5) / cells); GATE._cell(s, Vector3(0, by, bw + 0.13), 0.44, 0.12, ["wax", "wax", "lit", "empty"][r.randi() % 4], "trim_stone")
	for q in about.get("windows", [[0.24, 5, 0.42], [0.62, 5, 0.40]]):
		for k in q[1]:
			var a: float = TAU * (k + 0.5) / q[1]; if absf(wrapf(a, -PI, PI)) < 0.62 and q[0] < 0.35: continue
			s.at = _turned(a); _window(s, Vector3(0, top * q[0], big * bulge(q[0] * 0.95) + 0.16), q[2])
	# landing holes for whoever flies home
	s.at = Transform3D.IDENTITY
	if not s.low: for k in 4: var a := 0.5 + k * 1.6; var t := 0.76 + 0.05 * (k % 2); var w := big * bulge(t * 0.95); s.at = _turned(a); s.egg(Vector3(0, top * t, w + 0.02), Vector3(0.20, 0.20, 0.12), "dark", Basis.IDENTITY, 12, 7); s.box(Vector3(0.62, 0.05, 0.42), Vector3(0, top * t - 0.25, w + 0.26), "wood"); s.beam(Vector3(0, top * t - 0.56, w + 0.08), Vector3(0, top * t - 0.28, w + 0.36), 0.05, 0.05, "wood")
	# the porch
	s.at = Transform3D.IDENTITY; var out := big * bulge(0.08) + 0.12; _door(s, Vector3(0, 0.22, out + 0.12), 1.12); s.box(Vector3(3.0, 0.22, 1.5), Vector3(0, 0.11, out + 0.95), "trim_stone"); s.solid(Vector3(3.0, 0.22, 1.5), Vector3(0, 0.11, out + 0.95)); s.box(Vector3(2.4, 0.12, 0.45), Vector3(0, 0.04, out + 1.88), "trim_stone")
	for e in [-1.0, 1.0]: s.post(Vector3(e * 1.28, 0.22, out + 1.45), 2.52, 0.10, "post", _n(s, 12, 6)); s.solid(Vector3(0.24, 2.6, 0.24), Vector3(e * 1.28, 1.4, out + 1.45)); s.beam(Vector3(e * 1.28, 2.68, out + 1.5), Vector3(e * 1.28, 2.68, out - 0.3), 0.14, 0.18, "trim")
	s.beam(Vector3(-1.55, 2.76, out + 1.45), Vector3(1.55, 2.76, out + 1.45), 0.18, 0.22, "trim"); s.at = Transform3D(Basis.IDENTITY, Vector3(0, 2.92, out + 0.70)); MAKER._hipped(s, 2.7, 1.6, 0.0, 1.5, 0.05, 0.85, 0.32, 0.42); s.at = Transform3D.IDENTITY
	s.beam(Vector3(-0.85, 3.80, out + 0.70), Vector3(0.85, 3.80, out + 0.70), 0.14, 0.18, "ridge"); if not s.low: GATE._cell(s, Vector3(0, 2.78, out + 1.60), 0.26, 0.08, "wax"); for e in [-1.0, 1.0]: _lantern(s, r, look, Vector3(e * 1.02, 2.62, out + 1.45), 1.0)
	s.lamp(Vector3(0, 2.2, out + 1.8))
	# its hat
	var hat: float = big * bulge(0.86) + about.get("hat", 0.95); var hy := top * 0.88; s.prism(8, hat * 0.90, hy - 0.02, hy + 0.06, "under"); s.prism(8, big * bulge(0.84) + 0.16, hy - 0.34, hy, "trim"); pointed(s, 8, hat, hy, 0.26, hat * 0.62, 0.34)
	if not s.low: for k in 8: var a := TAU * k / 8.0; s.beam(_round(a, big * bulge(0.84) + 0.05, hy - 0.22), _round(a, hat * 0.86, hy + 0.02), 0.10, 0.12, "trim2")
	s.turned(PackedVector2Array([Vector2(0.42, -0.10), Vector2(0.46, 0.02), Vector2(0.34, 0.14), Vector2(0.20, 0.22), Vector2(0.24, 0.32), Vector2(0.10, 0.40), Vector2(0.0, 0.42)]), Vector3(0, hy + hat * 0.62, 0), "gold", _n(s, 14, 8)); s.socket("tip", Vector3(0, hy + hat * 0.62 + 0.36, 0)); s.socket("eaves", Vector3(hat, hy, 0))
	if not about.get("mill", false): load("res://scripts/world/bee_city.gd").dipper(s, Vector3(0, hy + hat * 0.62 + 0.34, 0), 0.55 + big * 0.26)


## A six-sided tower of comb: [floors] of them, each a bit narrower, tiles between, an open room at the top with a light in, and the comb runs on down under it ([root] metres).
static func comb_tower(s, r: RandomNumberGenerator, look: Dictionary, _p, big: float, floors: int, root := 0.0, high := 2.9) -> void:
	var y := 0.0; var c := cos(PI / 6.0)
	if root > 0.0:
		for k in 7:
			var t := k / 7.0; var w := big * 1.02 * sqrt(1.0 - pow(t, 1.7)); var h := root / 7.0; s.prism(6, w, -(k + 1) * h, -k * h, "honey" if s.low else "trim_stone", w * 1.02)
			if not s.low: for f in 6: s.at = _turned(TAU * f / 6.0); var fit := maxi(1, int(w / 0.62)); for i in fit: GATE._cell(s, Vector3((i - (fit - 1) * 0.5) * 0.60, -(k + 0.5) * h, w * c + 0.10), 0.33, 0.12, ["wax", "wax", "lit"][r.randi() % 3])
			s.at = Transform3D.IDENTITY
	else: s.prism(6, big + 0.35, -0.6, 0.14, "trim_stone")
	for k in floors:
		var w := big * (1.0 - 0.085 * k); var face := w * c; s.prism(6, w - 0.04, y, y + high, "stone"); s.solid(Vector3(w * 1.5, high, w * 1.5), Vector3(0, y + high * 0.5, 0)); s.prism(6, w + 0.12, y, y + 0.22, "gold"); s.prism(6, w + 0.12, y + high - 0.24, y + high, "trim")
		for f in 6:
			s.at = _turned(TAU * f / 6.0); s.post(_round(PI / 6.0, w + 0.02, y), high, 0.13, "post", _n(s, 10, 5))
			if s.low: s.box(Vector3(w * 0.8, high * 0.7, 0.06), Vector3(0, y + high * 0.5, face + 0.02), "honey"); continue
			if k == 0 and f == 0 and root == 0.0: _door(s, Vector3(0, y + 0.14, face + 0.12), 1.02)
			else: GATE._comb(s, r, Rect2(-w * 0.5 + 0.16, y + 0.26, w - 0.32, high - 0.56), face + 0.13, 0.36 if (k + f) % 2 else 0.29)
		s.at = Transform3D.IDENTITY; y += high; var next := w * (0.915 if k < floors - 1 else 0.88); s.prism(6, w + 0.62, y - 0.02, y + 0.04, "under"); pointed(s, 6, w + 0.85, y + 0.02, next * 0.98, 0.72, 0.34); y += 0.62
		if not s.low: for f in 6: if (f + k) % 2 == 0: _lantern(s, r, look, _round(TAU * (f + 0.5) / 6.0, w + 0.78, y - 0.62), 0.9)
	var t := big * (1.0 - 0.085 * floors); s.prism(6, t + 0.10, y, y + 0.16, "trim_stone")            # the room at the top
	for f in 6: s.post(_round(TAU * (f + 0.5) / 6.0, t * 0.92, y), 1.9, 0.10, "post", _n(s, 10, 5)); s.beam(_round(TAU * (f + 0.5) / 6.0, t * 0.92, y + 0.72), _round(TAU * (f + 1.5) / 6.0, t * 0.92, y + 0.72), 0.08, 0.10, "gold"); s.beam(_round(TAU * (f + 0.5) / 6.0, t * 0.96, y + 1.86), _round(TAU * (f + 1.5) / 6.0, t * 0.96, y + 1.86), 0.16, 0.20, "trim")
	s.egg(Vector3(0, y + 0.92, 0), Vector3(t * 0.36, 0.62, t * 0.36), "honey_lit", Basis.IDENTITY, _n(s, 16, 8), 9); s.lamps.append([Vector3(0, y + 1.0, 0), 2.0, 9.0]); y += 1.95; s.prism(6, t + 0.55, y - 0.02, y + 0.04, "under"); pointed(s, 6, t + 0.95, y, 0.2, t * 0.95 + 0.4, 0.42); y += t * 0.95 + 0.32
	load("res://scripts/world/bee_city.gd").dipper(s, Vector3(0, y, 0), 0.9 + big * 0.22)


## The city's gate, where the bridge comes in: two pillars of comb, three roofs, and the biggest cell of all lit over the middle. [half] metres to a pillar.
static func gate(s, r: RandomNumberGenerator, look: Dictionary, _p, half: float) -> void:
	for e in [-1.0, 1.0]:
		var foot := Vector3(e * half, 0, 0); s.at = Transform3D(Basis.IDENTITY, foot); s.prism(6, 0.98, -0.9, 0.34, "trim_stone"); s.prism(6, 0.72, 0.3, 4.5, "stone"); s.solid(Vector3(1.4, 5.4, 1.3), Vector3(0, 2.2, 0)); s.prism(6, 0.86, 0.34, 0.52, "gold"); s.prism(6, 0.86, 4.30, 4.52, "gold")
		for f in 6: s.at = Transform3D(Basis(Vector3.UP, TAU * f / 6.0), foot); s.post(_round(PI / 6.0, 0.74, 0.34), 4.1, 0.09, "post", _n(s, 8, 5)); if not s.low: for k in 6: GATE._cell(s, Vector3(0, 0.90 + k * 0.62, 0.72), 0.33, 0.12, ["wax", "lit", "wax", "empty"][(k * 3 + f) % 4])
		s.at = Transform3D(Basis.IDENTITY, foot + Vector3(0, 4.62, 0)); s.prism(6, 1.35, -0.06, 0.02, "under"); pointed(s, 6, 1.75, 0.0, 0.2, 1.15, 0.36); load("res://scripts/world/bee_city.gd").dipper(s, Vector3(0, 1.12, 0), 0.95)
	s.at = Transform3D.IDENTITY; var w := half * 2.0
	for q in [[3.95, 0.40, 0.42, "trim"], [4.62, 0.30, 0.34, "trim2"]]: s.beam(Vector3(-half, q[0], 0), Vector3(half, q[0], 0), q[1], q[2], q[3])
	if not s.low: for k in 9: GATE._cell(s, Vector3((k - 4) * w / 10.0, 4.28, 0.16), 0.20, 0.08, "wax"); s.at = _turned(PI); GATE._cell(s, Vector3((k - 4) * w / 10.0, 4.28, 0.16), 0.20, 0.08, "wax"); s.at = Transform3D.IDENTITY
	for x in [-w * 0.26, w * 0.26]: s.box(Vector3(0.22, 1.1, 0.26), Vector3(x, 5.2, 0), "post")
	s.beam(Vector3(-w * 0.40, 5.72, 0), Vector3(w * 0.40, 5.72, 0), 0.34, 0.26, "trim"); if not s.low: for k in 7: GATE._bracket(s, Vector3((k - 3) * w * 0.12, 5.80, 0.0))
	for side in [0.0, PI]: s.at = _turned(side); _window(s, Vector3(0, 5.18, 0.30), 0.62)
	s.at = Transform3D(Basis.IDENTITY, Vector3(0, 6.12, 0)); MAKER._hipped(s, w * 0.78, 1.0, 0.0, w * 0.58, 0.05, 1.15, 0.50, 0.95); s.at = Transform3D.IDENTITY; s.beam(Vector3(-w * 0.31, 7.28, 0), Vector3(w * 0.31, 7.28, 0), 0.20, 0.30, "cap"); GATE._skep(s, Vector3(0, 7.36, 0))
	for x in [-1.25, 1.25]: _lantern(s, r, look, Vector3(x, 3.72, 0), 1.05)
	s.lamp(Vector3(0, 3.4, 0.4)); s.lamp(Vector3(0, 3.4, -0.6))


## The hall the Queen's palace stands on. Honey comes out of the biggest cell in its front and falls into the basin before it; the pagoda goes on "roof".
static func palace(s, r: RandomNumberGenerator, look: Dictionary, _p) -> void:
	const W := 13.0; const D := 10.4; const H := 6.0; var f := D * 0.5; s.box(Vector3(W + 1.4, 1.5, D + 1.4), Vector3(0, 0.15, 0), "stone"); s.box(Vector3(W + 1.7, 0.18, D + 1.7), Vector3(0, 0.86, 0), "trim_stone"); s.solid(Vector3(W + 1.4, 1.0, D + 1.4), Vector3(0, 0.45, 0)); s.solid(Vector3(W - 1.6, 12.0, D - 1.6), Vector3(0, 6.5, 0))
	s.box(Vector3(W - 1.5, H + 0.6, D - 1.5), Vector3(0, 0.95 + H * 0.5, 0), "wall"); var z := f - 0.75
	for turn in 4:                                                                                    # each side: pillars, and comb from floor to beam between them
		s.at = _turned(PI * 0.5 * turn); var wide := W if turn % 2 == 0 else D; var far := f if turn % 2 == 0 else W * 0.5; var bays := 5 if turn % 2 == 0 else 4
		for k in bays + 1:
			var x := (float(k) / bays - 0.5) * (wide - 0.7); s.post(Vector3(x, 0.95, far - 0.35), H - 0.3, 0.27, "post", _n(s, 18, 7)); s.solid(Vector3(0.56, H, 0.56), Vector3(x, 0.95 + H * 0.5, far - 0.35)); s.turned(PackedVector2Array([Vector2(0.44, 0.0), Vector2(0.44, 0.16), Vector2(0.36, 0.26), Vector2(0.40, 0.36), Vector2(0.28, 0.46)]), Vector3(x, 0.93, far - 0.35), "trim_stone", _n(s, 18, 7))
			if not s.low: for y in [1.62, 5.70]: s.turned(PackedVector2Array([Vector2(0.27, 0.0), Vector2(0.32, 0.03), Vector2(0.32, 0.10), Vector2(0.29, 0.14), Vector2(0.29, 0.24), Vector2(0.32, 0.28), Vector2(0.32, 0.35), Vector2(0.27, 0.38)]), Vector3(x, y, far - 0.35), "gold", 18)
			if not s.low: GATE._bracket(s, Vector3(x, H + 0.98, far - 0.30))
			if k == bays: break
			var mid := x + (wide - 0.7) / bays * 0.5; var bay := (wide - 0.7) / bays
			if turn == 0 and k == 2: continue                                                          # (where the honey comes out)
			if turn == 0 and k in [0, 4]:
				_door(s, Vector3(mid, 0.95, far - 0.72), 1.05); _window(s, Vector3(mid, 4.95, far - 0.68), 0.55)
			elif s.low: s.box(Vector3(bay - 0.6, H - 1.2, 0.08), Vector3(mid, 0.95 + H * 0.5, far - 0.72), "honey")
			else: GATE._comb(s, r, Rect2(mid - bay * 0.5 + 0.30, 1.15, bay - 0.60, H - 1.0), far - 0.66, 0.36)
		s.beam(Vector3(-wide * 0.5 + 0.1, H + 0.70, far - 0.35), Vector3(wide * 0.5 - 0.1, H + 0.70, far - 0.35), 0.38, 0.46, "trim"); s.beam(Vector3(-wide * 0.5 + 0.2, H + 0.32, far - 0.35), Vector3(wide * 0.5 - 0.2, H + 0.32, far - 0.35), 0.22, 0.22, "gold")
	# the mouth
	s.at = Transform3D.IDENTITY; var m := Vector3(0, 3.95, 0); GATE._frame(s, m, 2.05, 1.62, z - 0.3, f + 0.42, "trim_stone"); GATE._frame(s, m, 1.66, 1.42, z - 1.0, f + 0.62, "gold", "bronze"); GATE._frame(s, m, 2.35, 2.02, z - 0.3, f + 0.20, "trim")
	for k in 6: s.tri(m + Vector3(0, 0, z - 0.9), GATE._at(m, 1.45, k) + Vector3(0, 0, z - 0.9), GATE._at(m, 1.45, k + 1) + Vector3(0, 0, z - 0.9), "honey_lit")
	s.box(Vector3(2.6, 1.9, 1.3), Vector3(0, 1.75, f - 0.2), "trim_stone"); s.lamps.append([Vector3(0, 4.2, f + 1.6), 3.0, 11.0]); s.socket("mouth", Vector3(0, 2.95, f + 0.5))
	if not s.low: for e in [-1.0, 1.0]: for k in 3: GATE._cell(s, Vector3(e * (0.42 + 0.42 * k) * 0.95, 1.55 + 0.02 * k, f + 0.47), 0.23, 0.08, "wax")
	# its roof, a gallery of lit windows, and the roof that carries the tower
	s.box(Vector3(W + 0.3, 0.30, D + 0.3), Vector3(0, H + 1.06, 0), "under"); s.at = Transform3D(Basis.IDENTITY, Vector3(0, H + 1.42, 0)); MAKER._hipped(s, W, D, 0.0, 9.6, 7.6, 1.70, 0.62, 1.30); s.at = Transform3D.IDENTITY; var y := H + 2.9
	s.box(Vector3(9.4, 2.3, 7.4), Vector3(0, y + 0.95, 0), "wall")
	for turn in 4:
		s.at = _turned(PI * 0.5 * turn); var wide := 9.4 if turn % 2 == 0 else 7.4; var far := 3.7 if turn % 2 == 0 else 4.7; var many := 5 if turn % 2 == 0 else 4
		for k in many: _window(s, Vector3((k - (many - 1) * 0.5) * wide / many, y + 1.05, far + 0.12), 0.62)
		for k in many + 1: s.box(Vector3(0.20, 2.2, 0.20), Vector3((float(k) / many - 0.5) * (wide - 0.1), y + 1.0, far + 0.06), "post"); if not s.low: GATE._bracket(s, Vector3((float(k) / many - 0.5) * (wide - 0.3), y + 2.02, far + 0.02))
		s.beam(Vector3(-wide * 0.5, y + 1.98, far + 0.10), Vector3(wide * 0.5, y + 1.98, far + 0.10), 0.24, 0.24, "trim"); s.beam(Vector3(-wide * 0.5, y + 0.22, far + 0.12), Vector3(wide * 0.5, y + 0.22, far + 0.12), 0.14, 0.12, "gold")
	s.at = Transform3D(Basis.IDENTITY, Vector3(0, y + 2.45, 0)); MAKER._hipped(s, 9.4, 7.4, 0.0, 6.0, 5.6, 1.30, 0.55, 1.05); s.at = Transform3D.IDENTITY; s.box(Vector3(6.6, 0.4, 6.2), Vector3(0, y + 3.72, 0), "trim_stone"); s.socket("roof", Vector3(0, y + 3.9, 0))
	for e in [-1.0, 1.0]:
		GATE._guard(s, e, Vector3(e * 2.95, 0.0, f + 1.55)); s.box(Vector3(2.6, 0.32, 0.7), Vector3(e * 4.93, 0.60, f + 1.0), "trim_stone"); s.box(Vector3(2.6, 0.32, 1.3), Vector3(e * 4.93, 0.30, f + 1.05), "trim_stone"); s.ramp(Vector3(e * 4.93, 0.0, f + 2.1), Vector3(e * 4.93, 0.95, f + 0.7), 2.6)
		for x in [6.9, 3.7]: _lantern(s, r, look, Vector3(e * x, H + 0.62 if x < 5.0 else H + 1.20, f + (0.10 if x < 5.0 else 0.6)), 1.9)


# ------------------------------------------------------------------ bridges, and the way out of the mountain

## A hump of stone over a stream of honey, along x.
static func hump(s, r: RandomNumberGenerator, _look, _p, long: float, wide: float, rise: float) -> void:
	var many := 9; var at := func(t: float) -> Vector3: return Vector3((t - 0.5) * long, 0.02 + rise * sin(PI * t), 0)
	for k in many:
		var a: Vector3 = at.call(float(k) / many); var b: Vector3 = at.call((k + 1.0) / many); var x := -wide * 0.5; s.ramp(a if a.y < b.y else b, b if a.y < b.y else a, wide)
		while x < wide * 0.5 - 0.05:
			var w := minf(r.randf_range(0.5, 0.95), wide * 0.5 - x); if wide * 0.5 - x - w < 0.3: w = wide * 0.5 - x
			s.another(); var o := Vector3(0, -0.10 - r.randf() * 0.015, x + w * 0.5); s.beam(a + o + (b - a) * 0.02, b + o - (b - a) * 0.02, w - 0.02, 0.20, "trim_stone" if r.randf() < 0.7 else "stone"); x += w
		for e in [-1.0, 1.0]: s.beam(a + Vector3(0, 0.02, e * (wide * 0.5 + 0.12)), b + Vector3(0, 0.02, e * (wide * 0.5 + 0.12)), 0.24, 0.46, "stone"); s.beam(a + Vector3(0, 0.27, e * (wide * 0.5 + 0.12)), b + Vector3(0, 0.27, e * (wide * 0.5 + 0.12)), 0.30, 0.09, "gold")


## The way out of the mountain: a floor of old planks in the cave's mouth, round timbers lashed together with rope, a walk along the top, lanterns down on ropes, a rail. The floor's ten across.
static func lookout(s, r: RandomNumberGenerator, look: Dictionary, _p) -> void:
	var z0 := -2.33; var z1 := 2.05; var x := -5.0
	while x < 4.98: var w := r.randf_range(0.26, 0.44); w = minf(w, 5.0 - x); s.another(); var over := r.randf_range(0.0, 0.22); s.box(Vector3(w - 0.018, 0.09, z1 - z0 + over), Vector3(x + w * 0.5, -0.055 + r.randf_range(-0.012, 0.0), (z0 + z1) * 0.5 - over * 0.5), "floor"); x += w
	s.solid(Vector3(10.0, 0.58, 4.38), Vector3(0, -0.29, -0.14))
	for z in [-2.0, -0.2, 1.7]: s.beam(Vector3(-5.2, -0.25, z), Vector3(5.2, -0.25, z), 0.30, 0.30, "bark")
	var tie := func(at: Vector3, wide: float, way: Vector3) -> void:
		if s.low: return
		for k in 4:
			var pts := PackedVector3Array(); var side := way.cross(Vector3(0.3, 0.2, 0.93)).normalized(); var up := way.cross(side).normalized(); for i in 11: var a := TAU * i / 10.0; pts.append(at + way * (k * 0.055 - 0.08) + (side * cos(a) + up * sin(a)) * wide)
			s.tube(pts, 0.030, "rope", 5)
	for e in [-1.0, 1.0]:
		# what holds the floor: struts into the rock
		for z in [-1.7, 1.2]: s.tube(PackedVector3Array([Vector3(e * 4.5, -0.4, z), Vector3(e * 4.0, -6.4 - z * 1.3, 4.6)]), PackedFloat32Array([0.21, 0.24]), "bark", _n(s, 10, 6)); tie.call(Vector3(e * 4.47, -0.75, z + 0.06), 0.26, Vector3(e * -0.08, -0.94, 0.33).normalized())
		# the frame of the mouth
		for q in [[3.26, 0.0, 6.4, 0.29], [4.75, 1.65, 6.9, 0.22]]:
			var foot := Vector3(e * q[0], -0.3, q[1]); var bend := PackedVector3Array(); for k in 7: var t := k / 6.0; bend.append(foot + Vector3(e * 0.05 * sin(t * 5.0 + e), t * q[2], 0.05 * sin(t * 4.0)))
			s.tube(bend, PackedFloat32Array([q[3] * 1.12, q[3] * 1.04, q[3], q[3] * 0.98, q[3] * 0.97, q[3] * 0.95, q[3] * 0.94]), "bark", _n(s, 14, 7)); s.solid(Vector3(0.55, 6.4, 0.55), Vector3(e * q[0], 3.1, q[1])); tie.call(foot + Vector3(0, 5.55, 0), q[3] + 0.05, Vector3.UP); s.turned(PackedVector2Array([Vector2(q[3] + 0.16, 0.0), Vector2(q[3] + 0.16, 0.16), Vector2(q[3] + 0.08, 0.26), Vector2(q[3], 0.30)]), foot + Vector3(0, 0.28, 0), "trim_stone", _n(s, 14, 7))
		s.tube(PackedVector3Array([Vector3(e * 3.26, 3.67, 0), Vector3(e * 2.2, 4.85, 0), Vector3(e * 1.2, 5.60, 0)]), 0.15, "bark", 8); tie.call(Vector3(e * 3.2, 3.75, 0), 0.34, Vector3.UP); s.tube(PackedVector3Array([Vector3(e * 3.3, 4.2, 0.1), Vector3(e * 4.7, 5.5, 1.6)]), 0.12, "bark", 7)
		# lanterns on ropes of all lengths
		for q in [[1.15, 5.45, 0.0, 1.35, 1.3], [2.25, 5.45, -0.25, 0.8, 1.0], [4.1, 6.0, 0.9, 2.1, 1.15], [5.7, 5.5, 0.0, 1.5, 1.2]]: var top := Vector3(e * q[0], q[1], q[2]); s.tube(PackedVector3Array([top, top - Vector3(0, q[3], 0)]), 0.020, "rope", 5); _lantern(s, r, look, top - Vector3(0, q[3], 0), q[4])
		s.lamps.append([Vector3(e * 1.15, 3.7, -0.1), 1.4, 7.0])
		# spare rope hung up, a bee box on a stand with a tiled lid
		if not s.low:
			for k in 3:
				var coil := PackedVector3Array(); for i in 15: var a := TAU * i / 14.0; coil.append(Vector3(e * 3.26 + sin(a) * (0.24 + 0.02 * k), 1.75 + cos(a) * (0.40 + 0.03 * k), -0.34 - 0.035 * k))
				s.tube(coil, 0.026, "rope", 5)
		_fence(s, [Vector3(e * 1.88, 0, -2.25), Vector3(e * 4.92, 0, -2.25), Vector3(e * 4.92, 0, 1.2)])
	s.tube(PackedVector3Array([Vector3(-6.7, 5.70, 0.0), Vector3(-2.0, 5.82, 0.03), Vector3(2.4, 5.76, -0.03), Vector3(6.7, 5.72, 0.0)]), PackedFloat32Array([0.33, 0.30, 0.29, 0.31]), "bark", _n(s, 14, 7)); s.tube(PackedVector3Array([Vector3(-5.6, 6.5, 1.65), Vector3(5.6, 6.5, 1.65)]), 0.24, "bark", _n(s, 12, 6))
	x = -5.0                                                                                          # the walk along the top
	while x < 4.9: s.another(); s.box(Vector3(0.36, 0.08, 1.9 + r.randf_range(-0.15, 0.2)), Vector3(x + 0.2, 6.38 + 0.06 * sin(x), 0.85), "wood"); x += 0.40
	for e in [-3.6, -1.2, 1.2, 3.6]: s.post(Vector3(e, 6.35, -0.05), 1.0, 0.06, "bark", 6)
	for h in [6.85, 7.25]: s.tube(PackedVector3Array([Vector3(-5.2, h, -0.05), Vector3(-1.2, h - 0.05, -0.05), Vector3(1.4, h + 0.03, -0.05), Vector3(5.2, h, -0.05)]), 0.045, "bark", 6)
	if not s.low:                                                                                     # old rope slung about up there
		for q in [[Vector3(-5.8, 5.5, -0.35), Vector3(-0.9, 5.45, -0.35), 1.1], [Vector3(0.4, 5.45, -0.36), Vector3(5.6, 5.5, -0.35), 0.8], [Vector3(-3.4, 6.3, 0.4), Vector3(3.2, 6.3, 0.3), 0.9]]:
			var pts := PackedVector3Array(); for i in 15: var t := i / 14.0; pts.append(q[0].lerp(q[1], t) - Vector3.UP * q[2] * 4.0 * t * (1.0 - t))
			s.tube(pts, 0.035, "rope", 6)


## A honey fountain: a skep up on a post, and a spout from it to over a six-sided pan in the floor (the honey itself: bee_city.gd). The honey comes down at the middle.
static func tap(s, _r: RandomNumberGenerator, _look: Dictionary, _p) -> void:
	var six := func(far: float) -> PackedVector2Array: return PackedVector2Array(range(6).map(func(k): return Vector2.from_angle(TAU * k / 6.0) * far))
	s.ring(six.call(1.06), six.call(0.84), -0.25, 0.10, "trim_stone", true); s.ring(six.call(0.90), six.call(0.79), -0.25, 0.135, "gold"); var back := Vector3(0, 0, -1.22)
	s.stand(Vector3(0.62, 0.22, 0.62), back, "trim_stone"); s.stand(Vector3(0.46, 0.20, 0.46), back + Vector3(0, 0.22, 0), "gold"); s.post(back + Vector3(0, 0.4, 0), 2.02, 0.13, "post", _n(s, 12, 6)); s.solid(Vector3(0.5, 2.6, 0.5), back + Vector3(0, 1.3, 0))
	s.stand(Vector3(1.15, 0.09, 1.15), back + Vector3(0, 2.42, 0), "trim"); s.stand(Vector3(1.0, 0.05, 1.0), back + Vector3(0, 2.51, 0), "gold")
	for k in (0 if s.low else 4): var o := _round(TAU * k / 4.0, 1.0); s.beam(back + o * 0.10 + Vector3(0, 1.92, 0), back + o * 0.50 + Vector3(0, 2.42, 0), 0.07, 0.09, "trim2")
	GATE._skep(s, back + Vector3(0, 2.56, 0))
	# the spout: a gutter of gold, open on top, with a lip
	var n := _n(s, 8, 4); var rows := []
	for q in [[-0.74, 2.80, 0.10], [-0.40, 2.735, 0.11], [-0.10, 2.665, 0.12], [0.05, 2.60, 0.15]]:
		var row := []; for k in n + 1: var a := PI + PI * k / n; row.append(Vector3(cos(a) * q[2], q[1] + sin(a) * q[2] * 0.9, q[0]))
		rows.append(row)
	s.sheet(rows, "gold"); s.sheet(rows, "gold", true); s.sheet(rows.map(func(row): return [row[0] + Vector3(0, -0.03, 0), row[-1] + Vector3(0, -0.03, 0)]), "honey_lit", true); s.beam(back + Vector3(0, 2.05, 0.12), Vector3(0, 2.52, -0.30), 0.05, 0.06, "gold")


## Round posts and two rails lashed on, along [pts].
static func _fence(s, pts: Array) -> void:
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]; var b: Vector3 = pts[i + 1]; var many := maxi(1, roundi(a.distance_to(b) / 1.6)); var way := (b - a).normalized(); var was: Transform3D = s.at; s.at = was * Transform3D(Basis(Vector3.UP.cross(way), Vector3.UP, way), (a + b) * 0.5); s.solid(Vector3(0.18, 1.6, a.distance_to(b) + 0.1), Vector3(0, 0.75, 0)); s.at = was
		for k in many + 1: var p := a.lerp(b, float(k) / many); s.post(p - Vector3.UP * 0.35, 1.52, 0.095, "bark", _n(s, 10, 5)); if not s.low: s.egg(p + Vector3.UP * 1.18, Vector3(0.11, 0.06, 0.11), "trim_stone", Basis.IDENTITY, 10, 6); for h in [0.52, 1.0]: s.box(Vector3(0.24, 0.10, 0.24), p + Vector3.UP * h, "rope")
		for h in [0.52, 1.0]: s.tube(PackedVector3Array([a + Vector3.UP * h - way * 0.12, a.lerp(b, 0.5) + Vector3.UP * (h - 0.03), b + Vector3.UP * h + way * 0.12]), 0.055, "bark", _n(s, 8, 5))
