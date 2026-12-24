extends RefCounted
## Pieces that only some places call for (places.gd says which). They're plugged in the same way yours would be: a function
## that draws the thing, and PIECES.register to say what it's called and where it goes. A weight of 0: only when asked for.

const PIECES := preload("res://scripts/buildings/pieces.gd")

static func add() -> void:
	for q in [["wall", "rubble", _rubble], ["base", "boulders", _boulders], ["base", "staddles", _staddles], ["steps", "rough", _rough_steps], ["buttress", "stone", _buttress], ["roof_weight", "stones", _stones],
			["path", "duckboards", _duckboards], ["path", "stepping_stones", _stepping_stones], ["path", "jetty", _jetty], ["spout", "rain_chain", _rain_chain],
			["street", "sledge", _sledge], ["street", "snow_shovels", _snow_shovels], ["street", "hoof_scraper", _hoof_scraper], ["street", "fire_buckets", _fire_buckets], ["street", "ore_cart", _ore_cart], ["street", "stone_lantern", _stone_lantern],
			["plant", "glow_shrooms", _glow_shrooms], ["plant", "reeds", _reeds]]:
		PIECES.register(q[0], q[1], q[2], {"weight": 0.0})


## An odd-shaped lump, about [size] across.
static func _lump(s, at: Vector3, size: Vector3, r, finish := "trim_stone") -> void:
	var was: Transform3D = s.at; s.at = was * Transform3D(Basis(Vector3(r.randf_range(-1, 1), r.randf_range(-1, 1), 0.3).normalized(), r.randf() * TAU) , at) * Transform3D(Basis.from_scale(size), Vector3.ZERO)
	s.turned(PackedVector2Array([Vector2(0.0, -0.5), Vector2(0.30, -0.44), Vector2(0.47, -0.20), Vector2(0.50, 0.08), Vector2(0.36, 0.34), Vector2(0.12, 0.47), Vector2(0.0, 0.5)]), Vector3.ZERO, finish, 5 if s.low else 8); s.at = was


static func _rubble(s, size: Vector3, _r, _look) -> void:
	s.stand(Vector3(size.x, size.y, size.z + 0.08), Vector3.ZERO, "rubble"); s.solid(size, Vector3(0, size.y * 0.5, 0))


## Big stones, sloping in as they go up, a course of flat ones along the top.
static func _boulders(s, size: Vector3, r, _look) -> void:
	var a := Vector3(size.x * 0.5, 0, size.z * 0.5); var out := 0.16; var top := size.y - 0.12
	for face in 4:
		var turn := Basis(Vector3.UP, PI * 0.5 * face); var w: float = a.x if face % 2 == 0 else a.z; var d: float = a.z if face % 2 == 0 else a.x
		s.quad(turn * Vector3(-w - out, 0, d + out), turn * Vector3(w + out, 0, d + out), turn * Vector3(w, top, d), turn * Vector3(-w, top, d), "rubble")
	s.stand(Vector3(size.x + 0.08, 0.12, size.z + 0.08), Vector3(0, top, 0), "trim_stone")
	if s.low: return
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]: _lump(s, Vector3(x * a.x, 0.16, z * a.z), Vector3(0.62, minf(0.6, size.y * 0.9), 0.62), r, "stone")


## Up on stones shaped like mushrooms: the mud can't reach it, and nor can the rats.
static func _staddles(s, size: Vector3, _r, look) -> void:
	s.stand(Vector3(size.x, 0.16, size.z), Vector3(0, size.y - 0.16, 0), "wood")
	var nx := maxi(2, int(size.x / 2.0)); var nz := maxi(1, int(size.z / 2.2)); var deep: float = look.get("legs", size.y) - size.y
	for i in nx + 1:
		for j in nz + 1:
			if i > 0 and i < nx and j > 0 and j < nz: continue
			var at := Vector3((float(i) / nx - 0.5) * (size.x - 0.5), -deep, (float(j) / nz - 0.5) * (size.z - 0.5)); var h := size.y - 0.16 + deep
			s.turned(PackedVector2Array([Vector2(0.25, 0), Vector2(0.15, h - 0.20), Vector2(0.30, h - 0.17), Vector2(0.27, h - 0.08), Vector2(0.10, h), Vector2(0, h)]), at, "trim_stone", 10)
	for face in 4:
		var turn := Basis(Vector3.UP, PI * 0.5 * face); var w := size.x if face % 2 == 0 else size.z; var d := (size.z if face % 2 == 0 else size.x) * 0.5
		s.box(Vector3(w, 0.18, 0.10), turn * Vector3(0, size.y - 0.22, d - 0.12), "wood", turn)


static func _rough_steps(s, size: Vector3, r, _look) -> void:
	var n := maxi(1, int(ceil(size.y / 0.17)))
	for i in n:
		var h := size.y * (i + 1) / (n + 1); var x: float = size.x * r.randf_range(0.94, 1.04)
		s.stand(Vector3(x, h, size.z / n + 0.05), Vector3(r.randf_range(-0.05, 0.05), 0, size.z * (1.0 - (i + 0.5) / n)), "trim_stone")
	if s.low: return
	for side in [-1.0, 1.0]:
		for k in 2: _lump(s, Vector3(side * (size.x * 0.5 + 0.12), size.y * (0.42 - 0.3 * k), size.z * (0.35 + 0.5 * k)), Vector3(0.36, 0.42, 0.44) * r.randf_range(0.85, 1.15), r)


## A pier of stone leaning on the wall behind it: [size] wide, high, and as deep at the foot.
static func _buttress(s, size: Vector3, r, _look) -> void:
	var x := size.x * 0.5; var top := 0.16
	for k in [-1.0, 1.0]:
		var a := Vector3(k * x, 0, size.z); var b := Vector3(k * x, 0, 0); var c := Vector3(k * x, size.y, 0); var d := Vector3(k * x, size.y, top)
		if k > 0: s.quad(a, b, c, d, "rubble")
		else: s.quad(b, a, d, c, "rubble")
	s.quad(Vector3(-x, 0, size.z), Vector3(x, 0, size.z), Vector3(x, size.y, top), Vector3(-x, size.y, top), "rubble")
	s.box(Vector3(size.x + 0.12, 0.09, 0.42), Vector3(0, size.y - 0.02, 0.14), "trim_stone", Basis(Vector3.RIGHT, 0.45))
	if not s.low: _lump(s, Vector3(x * 0.5, 0.1, size.z), Vector3(0.4, 0.34, 0.36), r); _lump(s, Vector3(-x * 0.7, 0.08, size.z - 0.1), Vector3(0.3, 0.26, 0.3), r)
	s.solid(Vector3(size.x, size.y, size.z * 0.55), Vector3(0, size.y * 0.5, size.z * 0.275)); s.cushion(Vector2(size.x, 0.34), Vector3(0, size.y + 0.04, 0.16), s.snow * 0.2)


## Ropes over the roof with stones tied in them, so it's still there in the morning. (look.slopes: the slopes of it.)
static func _stones(s, _size: Vector3, r, look) -> void:
	for q in look.get("slopes", []):
		var wide: float = (q[0] as Vector3).distance_to(q[1])
		if wide < 3.2: continue
		for t in [0.13, 0.62]:
			var n := maxi(2, int(wide * (1.0 - 0.3 * t) / 1.15)); var line := PackedVector3Array()
			for i in (n if s.low else n * 2) + 1: line.append(q[4].call(0.06 + 0.88 * i / float(n if s.low else n * 2), t) + Vector3(0, 0.10, 0))
			if not s.low: s.tube(line, 0.024, "rope", 4)
			for i in n:
				var at: Vector3 = q[4].call(0.06 + 0.88 * (i + 0.5) / n, t); var b: float = r.randf_range(0.26, 0.40); _lump(s, at + Vector3(0, 0.05 + b * 0.32, 0), Vector3(b * 1.2, b * 0.8, b), r)


# ------------------------------------------------------------------ from the foot of the steps: [size].x wide, .z long, going out along +Z

static func _duckboards(s, size: Vector3, r, _look) -> void:
	for k in [-1.0, 1.0]: s.box(Vector3(0.12, 0.10, size.z), Vector3(k * size.x * 0.34, 0.03, size.z * 0.5), "wood")
	if s.low:
		s.box(Vector3(size.x, 0.05, size.z), Vector3(0, 0.10, size.z * 0.5), "wood")
		return
	var n := int(size.z / 0.27)
	for i in n: s.box(Vector3(size.x * r.randf_range(0.88, 1.04), 0.05, 0.22), Vector3(r.randf_range(-0.05, 0.05), 0.10 + r.randf_range(-0.008, 0.008), (i + 0.5) / n * size.z), "wood", Basis(Vector3.UP, r.randf_range(-0.07, 0.07)))


static func _stepping_stones(s, size: Vector3, r, _look) -> void:
	var n := maxi(2, int(size.z / 0.62))
	for i in n:
		var b: float = r.randf_range(0.30, 0.42); s.turned(PackedVector2Array([Vector2(b * 1.05, -0.05), Vector2(b, 0.045), Vector2(b * 0.86, 0.065), Vector2(0, 0.07)]), Vector3(sin(i * 1.9 + size.x) * size.x * 0.16, 0, (i + 0.55) / n * size.z), "trim_stone", 5 if s.low else 9)


## A landing: boards on piles, and posts with a rope between.
static func _jetty(s, size: Vector3, r, look) -> void:
	var deep: float = look.get("legs", 1.0); var w := maxf(size.x, 3.0) * 0.5
	s.box(Vector3(w * 2.0, 0.05, size.z), Vector3(0, 0.05, size.z * 0.5), "under"); s.solid(Vector3(w * 2.0, 0.5, size.z), Vector3(0, -0.12, size.z * 0.5))
	var n := 3 if s.low else int(size.z / 0.24)
	for i in n: s.box(Vector3(w * 2.0 + r.randf_range(-0.06, 0.08), 0.06, size.z / n - 0.015), Vector3(0, 0.10, (i + 0.5) / n * size.z), "wood")
	for k in [-1.0, 1.0]:
		for z in [0.25, size.z - 0.2]:
			var high: float = r.randf_range(0.72, 0.92); s.post(Vector3(k * (w - 0.08), -deep, z), deep + high, 0.10, "bark", 8); s.solid(Vector3(0.2, high, 0.2), Vector3(k * (w - 0.08), high * 0.5, z))
			if s.low: continue
			s.turned(PackedVector2Array([Vector2(0.125, 0), Vector2(0.135, 0.04), Vector2(0.125, 0.08)]), Vector3(k * (w - 0.08), high - 0.26, z), "rope", 8); s.cushion(Vector2(0.2, 0.2), Vector3(k * (w - 0.08), high, z), s.snow * 0.14)
		if s.low: continue
		var line := PackedVector3Array()
		for i in 9: var t := i / 8.0; line.append(Vector3(k * (w - 0.08), 0.52 - 0.8 * t * (1.0 - t) * 0.7, lerpf(0.25, size.z - 0.2, t)))
		s.tube(line, 0.022, "rope", 5)


## From the corner of the eaves to the ground: a chain of little cups for the rain to run down, into a butt. It hangs from where it's put.
static func _rain_chain(s, size: Vector3, _r, _look) -> void:
	var up: float = s.over(); var down := size.y; var n := int((down + up - 0.7) / 0.17)
	s.turned(PackedVector2Array([Vector2(0.24, 0), Vector2(0.30, 0.2), Vector2(0.31, 0.42), Vector2(0.27, 0.68), Vector2(0.23, 0.68), Vector2(0.23, 0.60)]), Vector3(0, -down, 0), "door", 12); s.turned(PackedVector2Array([Vector2(0.24, 0), Vector2(0, 0.004)]), Vector3(0, -down + 0.61, 0), "water", 10); s.solid(Vector3(0.52, 0.7, 0.52), Vector3(0, -down + 0.35, 0))
	if s.low: return
	for y in [0.14, 0.50]: s.turned(PackedVector2Array([Vector2(0.305, 0), Vector2(0.318, 0.05)]), Vector3(0, -down + y, 0), "dark", 12)
	s.hang(up, 0.0, 0.16); s.tube(PackedVector3Array([Vector3(0, up, 0), Vector3(0, -down + 0.66, 0)]), 0.007, "bronze", 3)
	for i in n: s.turned(PackedVector2Array([Vector2(0.018, 0), Vector2(0.030, 0.012), Vector2(0.052, 0.085), Vector2(0.046, 0.085)]), Vector3(0, up - 0.14 - i * 0.17, 0), "bronze", 6)
	s.unhang()


# ------------------------------------------------------------------ out on the street

static func _sledge(s, _size: Vector3, r, _look) -> void:
	for k in [-1.0, 1.0]:
		s.tube(PackedVector3Array([Vector3(-0.85, 0.06, k * 0.32), Vector3(0.45, 0.06, k * 0.32), Vector3(0.72, 0.13, k * 0.32), Vector3(0.88, 0.30, k * 0.32), Vector3(0.84, 0.47, k * 0.32)]), 0.035, "wood", 6)
		for x in [-0.6, 0.0, 0.5]: s.box(Vector3(0.06, 0.24, 0.06), Vector3(x, 0.17, k * 0.32), "wood")
	for i in (2 if s.low else 5): s.box(Vector3(1.35 if not s.low else 1.4, 0.035, 0.11 if not s.low else 0.32), Vector3(-0.1, 0.30, (i - (0.5 if s.low else 2.0)) * (0.36 if s.low else 0.155)), "wood")
	s.box(Vector3(0.05, 0.05, 0.72), Vector3(0.84, 0.46, 0), "wood"); s.solid(Vector3(1.7, 0.6, 0.75), Vector3(0, 0.3, 0))
	s.box(Vector3(0.62, 0.36, 0.48), Vector3(-0.38, 0.50, 0), "straw", Basis(Vector3.UP, r.randf_range(-0.12, 0.12))); s.cushion(Vector2(0.56, 0.44), Vector3(-0.38, 0.68, 0), s.snow * 0.22)
	if s.low: return
	for x in [-0.52, -0.24]: s.box(Vector3(0.03, 0.375, 0.50), Vector3(x, 0.50, 0), "rope")
	s.turned(PackedVector2Array([Vector2(0.14, 0), Vector2(0.17, 0.12), Vector2(0.10, 0.24), Vector2(0, 0.27)]), Vector3(0.14, 0.32, 0.10), "cloth", 9)
	s.tube(PackedVector3Array([Vector3(0.84, 0.46, 0.25), Vector3(1.05, 0.20, 0.18), Vector3(1.15, 0.04, 0.0), Vector3(1.05, 0.20, -0.18), Vector3(0.84, 0.46, -0.25)]), 0.018, "rope", 5)      # (a loop to put your neck through)


## Shovels with a loop on the shaft for a hoof, and a bar on the end to bite on.
static func _snow_shovels(s, _size: Vector3, r, _look) -> void:
	for x in [-0.62, 0.62]: s.beam(Vector3(x, 0, 0.12), Vector3(x, 0.95, -0.10), 0.07, 0.07, "wood"); s.beam(Vector3(x, 0, -0.32), Vector3(x, 0.95, -0.10), 0.07, 0.07, "wood")
	s.beam(Vector3(-0.72, 0.92, -0.10), Vector3(0.72, 0.92, -0.10), 0.07, 0.07, "wood"); s.solid(Vector3(1.4, 1.0, 0.6), Vector3(0, 0.5, 0))
	for k in 3:
		var x: float = (k - 1) * 0.42; var foot := Vector3(x + r.randf_range(-0.04, 0.04), 0.10, 0.34); var top := Vector3(x, 1.18 + 0.08 * (k % 2), -0.14); var lie := Basis((top - foot).cross(Vector3.BACK).normalized() * -1.0, (top - foot).normalized(), Vector3.ZERO); lie.z = lie.x.cross(lie.y)
		s.tube(PackedVector3Array([foot.lerp(top, 0.2), top]), 0.020, "bamboo", 6); s.box(Vector3(0.32, 0.36, 0.03), foot.lerp(top, 0.12), "blue_paint" if k % 2 else "door", lie)
		if s.low: continue
		s.box(Vector3(0.20, 0.035, 0.035), top, "wood", lie); s.tube(PackedVector3Array([foot.lerp(top, 0.62), foot.lerp(top, 0.68) + Vector3(0, 0.05, 0.12), foot.lerp(top, 0.78)]), 0.014, "rope", 5)
	s.cushion(Vector2(1.3, 0.10), Vector3(0, 0.96, -0.10), s.snow * 0.14)


## A blade to scrape your hooves on, brushes to scrub them, and boots for those who bother.
## An old stone lantern, waist-high to a horse. Three sorts, by the seed: a tall one on a waisted shaft, a low one on four bowed legs, and one that a turtle carries.
static func _stone_lantern(s, _size: Vector3, r, _look) -> void:
	const HEX := 6; var sort: int = posmod(int(s.spare.seed) - 5, 3); var n := 9 if s.low else 20; var y := 0.0
	if sort == 0:
		s.prism(HEX, 0.40, -0.25, 0.14, "quoin", 0.38); s.turned(PackedVector2Array([Vector2(0.33, 0.14), Vector2(0.35, 0.19), Vector2(0.27, 0.27), Vector2(0.155, 0.33), Vector2(0.130, 0.60), Vector2(0.155, 0.66), Vector2(0.155, 0.71), Vector2(0.130, 0.77), Vector2(0.150, 0.96), Vector2(0.27, 1.02), Vector2(0.37, 1.10), Vector2(0.0, 1.10)]), Vector3.ZERO, "quoin", n); y = 1.10
	elif sort == 1:
		for k in 4:                                                           # (bowed, like a dog's that's been told to stand still)
			var a := TAU * k / 4.0 + PI * 0.25; var out := Vector3(cos(a), 0, sin(a)); s.another(); s.tube(PackedVector3Array([out * 0.56 - Vector3.UP * 0.2, out * 0.54 + Vector3.UP * 0.06, out * 0.50 + Vector3.UP * 0.22, out * 0.36 + Vector3.UP * 0.40, out * 0.16 + Vector3.UP * 0.50]), PackedFloat32Array([0.10, 0.10, 0.085, 0.095, 0.11]), "quoin", 8)
		s.turned(PackedVector2Array([Vector2(0.0, 0.40), Vector2(0.26, 0.42), Vector2(0.44, 0.52), Vector2(0.46, 0.60), Vector2(0.0, 0.60)]), Vector3.ZERO, "quoin", n); y = 0.60
	else:
		s.box(Vector3(1.02, 0.32, 0.78), Vector3(0, 0.02, 0.06), "quoin"); s.egg(Vector3(0, 0.30, 0), Vector3(0.36, 0.25, 0.42), "cliff", Basis.IDENTITY, n, 9); s.egg(Vector3(0, 0.26, 0), Vector3(0.40, 0.10, 0.47), "quoin", Basis.IDENTITY, n, 6)
		s.tube(PackedVector3Array([Vector3(0, 0.27, 0.36), Vector3(0, 0.32, 0.50), Vector3(0, 0.46, 0.58)]), PackedFloat32Array([0.11, 0.09, 0.08]), "quoin", 9); s.egg(Vector3(0, 0.53, 0.63), Vector3(0.105, 0.09, 0.135), "quoin", Basis(Vector3.RIGHT, 0.2), 11, 7)
		for e in [-1.0, 1.0]:
			s.egg(Vector3(e * 0.075, 0.565, 0.68), Vector3(0.022, 0.026, 0.026), "dark", Basis.IDENTITY, 7, 5); for z in [-0.28, 0.27]: s.egg(Vector3(e * 0.37, 0.22, z), Vector3(0.12, 0.09, 0.14), "quoin", Basis(Vector3.UP, e * z * 2.0), 9, 6)
		s.turned(PackedVector2Array([Vector2(0.20, 0.50), Vector2(0.17, 0.62), Vector2(0.14, 0.78), Vector2(0.24, 0.84), Vector2(0.35, 0.92), Vector2(0.0, 0.92)]), Vector3.ZERO, "quoin", n); y = 0.92
	var wide := 0.44 if sort == 1 else 0.33; s.prism(HEX, wide + 0.05, y, y + 0.06, "quoin"); s.prism(HEX, wide - 0.09, y + 0.05, y + 0.40, "lantern")          # where the light is: six posts round it, a sill and a head
	for k in HEX: var a := TAU * k / HEX; s.beam(Vector3(cos(a) * (wide - 0.03), y + 0.04, sin(a) * (wide - 0.03)), Vector3(cos(a) * (wide - 0.03), y + 0.42, sin(a) * (wide - 0.03)), 0.085, 0.085, "quoin")
	if not s.low: for k in HEX: var a := TAU * (k + 0.5) / HEX; var o := Vector3(cos(a), 0, sin(a)); var on: float = (wide - 0.05) * cos(PI / HEX); s.beam(o * on + Vector3.UP * (y + 0.05), o * on + Vector3.UP * (y + 0.40), 0.028, 0.028, "quoin")
	var eave := wide * 1.78; s.prism(HEX, wide + 0.02, y + 0.39, y + 0.45, "quoin"); s.prism(HEX, eave, y + 0.45, y + 0.51, "quoin", eave * 0.97); s.prism(HEX, eave * 0.97, y + 0.51, y + 0.61, "quoin", eave * 0.52); s.prism(HEX, eave * 0.52, y + 0.61, y + 0.74, "quoin", 0.12)
	for k in HEX: var a := TAU * k / HEX; var o := Vector3(cos(a), 0, sin(a)); s.tube(PackedVector3Array([o * 0.12 + Vector3.UP * (y + 0.74), o * eave * 0.53 + Vector3.UP * (y + 0.625), o * eave * 0.95 + Vector3.UP * (y + 0.525), o * eave * 1.10 + Vector3.UP * (y + 0.60)]), PackedFloat32Array([0.045, 0.045, 0.045, 0.022]), "quoin", 6)
	s.turned(PackedVector2Array([Vector2(0.13, 0.0), Vector2(0.15, 0.04), Vector2(0.075, 0.08), Vector2(0.115, 0.15), Vector2(0.095, 0.21), Vector2(0.02, 0.27), Vector2(0.0, 0.29)]), Vector3(0, y + 0.73, 0), "quoin", n)
	s.solid(Vector3(0.62, y + 0.7, 0.62), Vector3(0, (y + 0.7) * 0.5, 0)); s.lamp(Vector3(0, y + 0.25, 0))
	if s.snow > 0.05: for k in 3: var a: float = TAU * k / 3.0 + r.randf(); s.cushion(Vector2(eave * 0.95, eave * 0.72), Vector3(cos(a) * eave * 0.42, y + 0.565, sin(a) * eave * 0.42), 0.05 + 0.09 * s.snow, Basis(Vector3.UP, -a) * Basis(Vector3.BACK, -0.24))


static func _hoof_scraper(s, _size: Vector3, r, _look) -> void:
	for x in [-0.42, 0.42]: s.stand(Vector3(0.20, 0.26, 0.40), Vector3(x, 0, 0), "trim_stone")
	s.box(Vector3(0.70, 0.12, 0.03), Vector3(0, 0.21, 0), "dark"); s.solid(Vector3(1.0, 0.3, 0.45), Vector3(0, 0.15, 0))
	if s.low: return
	for k in [-1.0, 1.0]:                                                     # two brushes, bristles up, to walk your feet between
		s.box(Vector3(0.66, 0.06, 0.12), Vector3(0, 0.03, k * 0.16), "wood")
		for i in 16: s.leaf(Vector3(-0.30 + 0.04 * i, 0.05, k * 0.16), Vector3(-0.30 + 0.04 * i + r.randf_range(-0.02, 0.02), 0.19, k * 0.13), 0.03, "straw")
	for i in 4:                                                              # four boots: one for each foot
		var at := Vector3(0.74 + 0.16 * (i % 2), 0, -0.12 + 0.22 * (i / 2)); s.turned(PackedVector2Array([Vector2(0.066, 0), Vector2(0.070, 0.05), Vector2(0.052, 0.09), Vector2(0.056, 0.26), Vector2(0.046, 0.26), Vector2(0.044, 0.12)]), at, "cloth_green" if i < 2 else "red_paint", 9)


static func _fire_buckets(s, _size: Vector3, _r, _look) -> void:
	for x in [-0.8, 0.8]: s.stand(Vector3(0.09, 1.25, 0.09), Vector3(x, 0, 0), "wood"); s.stand(Vector3(0.12, 0.08, 0.6), Vector3(x, 0, 0), "wood")
	s.box(Vector3(1.8, 0.09, 0.09), Vector3(0, 1.18, 0), "wood"); s.solid(Vector3(1.7, 1.25, 0.45), Vector3(0, 0.62, 0)); s.cushion(Vector2(1.7, 0.1), Vector3(0, 1.23, 0), s.snow * 0.14)
	for k in 4:
		var at := Vector3(-0.54 + 0.36 * k, 0.62, 0.0); s.loosen("wood"); s.hang(1.14, 0.0, 0.5)
		s.turned(PackedVector2Array([Vector2(0.10, 0), Vector2(0.145, 0.24), Vector2(0.132, 0.24), Vector2(0.128, 0.20)]), at, "red_paint", 12); s.turned(PackedVector2Array([Vector2(0.13, 0), Vector2(0, 0.03)]), at + Vector3(0, 0.20, 0), "gravel", 9)
		if not s.low: s.tube(PackedVector3Array([at + Vector3(-0.14, 0.23, 0), at + Vector3(-0.08, 0.42, 0), at + Vector3(0, 0.50, 0), at + Vector3(0.08, 0.42, 0), at + Vector3(0.14, 0.23, 0)]), 0.009, "dark", 4)
		s.unhang(); s.fixed()


static func _ore_cart(s, _size: Vector3, r, _look) -> void:
	for k in [-1.0, 1.0]: s.box(Vector3(2.0, 0.07, 0.06), Vector3(0, 0.075, k * 0.32), "dark")
	for i in 4: s.box(Vector3(0.16, 0.05, 0.95), Vector3(-0.75 + 0.5 * i, 0.02, 0), "wood")
	var was: Transform3D = s.at
	for x in [-0.36, 0.36]:
		for k in [-1.0, 1.0]: s.at = was * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, 0.22, k * 0.32)); s.turned(PackedVector2Array([Vector2(0, -0.03), Vector2(0.14, -0.03), Vector2(0.14, 0.03), Vector2(0, 0.03)]), Vector3.ZERO, "dark", 12)
	s.at = was
	for k in [-1.0, 1.0]: s.box(Vector3(1.2, 0.46, 0.05), Vector3(0, 0.58, k * 0.38), "wood", Basis(Vector3.RIGHT, k * 0.16)); s.box(Vector3(0.05, 0.46, 0.72), Vector3(k * 0.58, 0.58, 0), "wood", Basis(Vector3.BACK, k * -0.10))
	s.box(Vector3(1.14, 0.06, 0.70), Vector3(0, 0.36, 0), "wood"); s.solid(Vector3(1.3, 0.9, 0.9), Vector3(0, 0.45, 0))
	for i in (4 if s.low else 13): var b: float = r.randf_range(0.20, 0.34); _lump(s, Vector3(r.randf_range(-0.42, 0.42), 0.76 + r.randf_range(0.0, 0.14), r.randf_range(-0.24, 0.24)), Vector3(b, b * 0.8, b), r, "jade" if i % 3 else "trim_stone")


# ------------------------------------------------------------------ growing

static func _glow_shrooms(s, size: Vector3, r, _look) -> void:
	for i in (4 if s.low else 9):
		var a: float = i * 2.4; var far: float = 0.09 * sqrt(i) * 1.5; var tall: float = size.y * r.randf_range(0.22, 0.62) * (1.0 - far * 0.7); var b: float = tall * r.randf_range(0.26, 0.40); var foot := Vector3(sin(a) * far, 0, cos(a) * far); var top := foot + Vector3(sin(a) * tall * 0.12, tall, cos(a) * tall * 0.12)
		s.tube(PackedVector3Array([foot, foot.lerp(top, 0.5) + Vector3(0.02, 0, 0), top]), 0.028, "cream", 6)
		s.turned(PackedVector2Array([Vector2(0.02, 0.02), Vector2(b * 0.96, -0.02), Vector2(b, 0.03), Vector2(b * 0.80, b * 0.42), Vector2(b * 0.42, b * 0.66), Vector2(0, b * 0.74)]), top, "glow" if i % 3 else "glow2", 12)
	s.lamp(Vector3(0, 0.7, 0))


static func _reeds(s, size: Vector3, r, _look) -> void:
	for i in (10 if s.low else 34):
		var a: float = r.randf() * TAU; var far: float = sqrt(r.randf()) * size.x * 0.5; var foot := Vector3(sin(a) * far, -0.03, cos(a) * far); var tall: float = size.y * r.randf_range(0.7, 1.25); var lean: Vector3 = Vector3(sin(a), 0, cos(a)) * r.randf_range(0.05, 0.30)
		if i % 6 == 0 and not s.low:
			s.grow(0.3); s.tube(PackedVector3Array([foot, foot + lean * 0.4 + Vector3(0, tall * 1.1, 0)]), 0.012, "leaf2", 4); s.tube(PackedVector3Array([foot + lean * 0.4 + Vector3(0, tall * 1.05, 0), foot + lean * 0.42 + Vector3(0, tall * 1.27, 0)]), 0.034, "bark", 7); s.unhang()
		else: s.leaf(foot, foot + lean + Vector3(0, tall, 0), 0.05 if not s.low else 0.12, "leaf" if i % 3 else "leaf2")
