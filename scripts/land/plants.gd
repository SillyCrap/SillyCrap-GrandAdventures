extends RefCounted
## Everything that grows, as meshes in metres standing on y = 0: pines with drooping boughs, the leaning pines that hang over a drop,
## blossom and maple, bamboo, bushes, ferns, flowers, reeds, grass; and what's left of them (stumps, logs, dead trees). The same seed
## always gives the same one. The leaves come off a sheet of sixteen (tools/land/paint_plants.py), the numbers below.

enum {BOUGH, BOUGH2, PAD, LEAFY, BAMBOO, FERN, TWIGS, BUSH, BLOSSOM, MEADOW, PLUMES, VINES, LILY, LITTER, DEAD, MAPLE}

static var _paint: ShaderMaterial


static func paint() -> ShaderMaterial:
	if _paint == null: _paint = ShaderMaterial.new(); _paint.shader = load("res://shaders/land_plant.gdshader"); _paint.set_shader_parameter("leaves", load("res://assets/textures/land/plants.webp")); _paint.set_shader_parameter("bark", load("res://assets/textures/land/bark.webp")); load("res://scripts/land/tread.gd").tell(_paint)
	return _paint


## What a plant's drawn with. Everything in it can bend: [tall] is how high the whole thing is.
class Pen:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray(); var uv := PackedVector2Array(); var uv2 := PackedVector2Array(); var idx := PackedInt32Array(); var tall := 1.0; var r := RandomNumberGenerator.new(); var heart := Vector3.INF

	func _init(seed_: int, tall_ := 1.0) -> void: r.seed = seed_ * 6131 + 7; tall = tall_
	func bend(y: float) -> float: return pow(clampf(y / tall, 0.0, 1.0), 1.4)

	func point(p: Vector3, out: Vector3, col: Color, q: Vector2, loose := 0.0) -> int:
		v.append(p); n.append(out.normalized()); c.append(col); uv.append(q); uv2.append(Vector2(bend(p.y), loose)); return v.size() - 1

	## Wood, from thick to thin along [line].
	func wood(line: PackedVector3Array, thick: float, thin: float, sides := 6, col := Color(1, 1, 1, 0)) -> void:
		col.a = 0.0; var first := v.size(); var run := 0.0; var side := Vector3.RIGHT
		for i in line.size():
			var way := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized(); side = (side - way * side.dot(way)).normalized(); var up := way.cross(side); var t := float(i) / (line.size() - 1); var rad := lerpf(thick, thin, t); run += line[i].distance_to(line[maxi(i - 1, 0)])
			for k in sides + 1: var a := TAU * k / sides; var o := side * cos(a) + up * sin(a); point(line[i] + o * rad, o, col, Vector2(float(k) / sides * maxf(1.0, roundf(thick * 5.0)), run * 0.45))
		for i in line.size() - 1: for k in sides: var a := first + i * (sides + 1) + k; var b := a + sides + 1; idx.append_array([a, a + 1, b, a + 1, b + 1, b])

	## The end of a log, sawn or snapped.
	func cap(at: Vector3, way: Vector3, rad: float, sides := 7, col := Color(0.86, 0.70, 0.50)) -> void:
		col.a = 0.5; var side := way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT).normalized(); var up := way.cross(side); var m := point(at + way * rad * 0.06, way, col, Vector2.ZERO)
		for k in sides + 1: var a := TAU * k / sides; point(at + (side * cos(a) + up * sin(a)) * rad, way, col.darkened(0.25), Vector2.ZERO)
		for k in sides: idx.append_array([m, m + 1 + k, m + 2 + k])

	## A spray of leaves off the sheet, from [at] along [way], [wide] across; [top] is the side that faces up. It droops ([hang]) as it
	## goes, and it's folded along the middle ([fold]) so it's never quite flat.
	func spray(cell: int, at: Vector3, way: Vector3, top: Vector3, long: float, wide: float, hang := 0.0, fold := 0.25, parts := 2, col := Color.WHITE) -> void:
		col.a = 1.0; way = way.normalized(); var side := way.cross(top).normalized(); var up := side.cross(way); var o := Vector2(cell % 4, cell / 4) * 0.25; var first := v.size(); var p := at; var go := way
		for i in parts + 1:
			var t := float(i) / parts; var lift := side.cross(go).normalized(); var out := lift if heart == Vector3.INF else ((p - heart).normalized() * 0.75 + lift * 0.4 + Vector3.UP * 0.2)
			for e in [-1.0, 0.0, 1.0]: point(p + side * e * wide * 0.5 - lift * absf(e) * wide * 0.5 * fold, out + side * e * 0.35, col, o + Vector2(0.004 + 0.242 * (e * 0.5 + 0.5), 0.246 - 0.242 * t), 0.35 + 0.65 * t)
			go = (go + Vector3.DOWN * hang / parts).normalized(); p += go * long / parts
		for i in parts: for e in 2: var a := first + i * 3 + e; idx.append_array([a, a + 3, a + 1, a + 1, a + 3, a + 4])

	func blade(at: Vector3, way: Vector2, high: float, wide: float, lean: float, parts: int, low: Color, tip: Color) -> void:
		var side := Vector3(-way.y, 0, way.x) * wide * 0.5; var o := Vector3(way.x, 0, way.y); var first := v.size(); low.a = 0.5; tip.a = 0.5; var out := (Vector3.UP * 1.2 + o * 0.5).normalized()
		for i in parts + 1:
			var t := float(i) / parts; var p := at + Vector3.UP * high * t * (1.0 - 0.25 * lean * t) + o * lean * high * t * t; var k := low.lerp(tip, t)
			for e in ([-1.0, 1.0] if i < parts else [0.0]): v.append(p + side * e * (1.0 - 0.55 * t)); n.append(out); c.append(k); uv.append(Vector2.ZERO); uv2.append(Vector2(t, t * 0.35))
		for i in parts: var a := first + i * 2; idx.append_array([a, a + 1, a + 2] if i == parts - 1 else [a, a + 1, a + 2, a + 1, a + 3, a + 2])

	func done() -> ArrayMesh:
		var arrays := []; arrays.resize(Mesh.ARRAY_MAX); arrays[Mesh.ARRAY_VERTEX] = v; arrays[Mesh.ARRAY_NORMAL] = n; arrays[Mesh.ARRAY_COLOR] = c; arrays[Mesh.ARRAY_TEX_UV] = uv; arrays[Mesh.ARRAY_TEX_UV2] = uv2; arrays[Mesh.ARRAY_INDEX] = idx
		var mesh := ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays); return mesh


static func _line(from: Vector3, way: Vector3, long: float, parts: int, r: RandomNumberGenerator, wob := 0.08, up := 0.0) -> PackedVector3Array:
	var out := PackedVector3Array([from]); way = way.normalized()
	for i in parts: way = (way + Vector3(r.randf_range(-wob, wob), up / parts + r.randf_range(-wob, wob) * 0.4, r.randf_range(-wob, wob))).normalized(); out.append(out[-1] + way * long / parts)
	return out


## 8 to 13 m. Boughs in rounds, the low ones long and hanging, the top ones short and reaching up. [plain]: for far off.
static func pine(seed_: int, plain := false, speck := false) -> ArrayMesh:      # (speck: the same tree from so far off that it's a few dozen pixels)
	var p := Pen.new(seed_, 1.0); var r := p.r; var tall := r.randf_range(8.0, 13.0); p.tall = tall; var trunk := _line(Vector3(0, -0.5, 0), Vector3(r.randf_range(-0.05, 0.05), 1, r.randf_range(-0.05, 0.05)), tall + 0.4, 9, r, 0.025, 0.05); p.wood(PackedVector3Array([trunk[0], trunk[9]]) if speck else trunk, tall * 0.021 + 0.03, 0.02, 3 if speck else 4 if plain else 7)
	var y := tall * r.randf_range(0.10, 0.20); var low := y; var round_ := 0; var widest := tall * r.randf_range(0.24, 0.32); var bare := r.randf() * TAU
	while y < tall * 0.985:
		var t := (y - low) / (tall - low); var i := clampi(int((y + 0.5) / (tall + 0.4) * 9.0), 0, 8); var on := trunk[i].lerp(trunk[i + 1], clampf((y - trunk[i].y) / (trunk[i + 1].y - trunk[i].y), 0.0, 1.0)); var far := widest * pow(1.0 - t, 0.82) * r.randf_range(0.88, 1.10) + 0.28; var many := 3 if speck else (4 if plain else 6) if t < 0.8 else 4; p.heart = on - Vector3.UP * far * 0.3
		for k in many:
			var a := TAU * (k + 0.5 * (round_ % 2) + r.randf_range(-0.22, 0.22)) / many; var out := Vector3(cos(a), 0, sin(a)); var long := far * r.randf_range(0.78, 1.12)
			if t < 0.45 and (absf(angle_difference(a, bare)) < 0.5 or r.randf() < 0.08): long *= 0.55                      # (the side that's had the weather)
			p.spray(r.randi() % 2 if r.randf() > 0.06 or t > 0.3 else DEAD, on, out + Vector3.UP * lerpf(-0.02, 1.15, t * t), Vector3.UP, long, long * lerpf(0.72, 0.95, t) * (1.7 if speck else 1.0), lerpf(0.85, 0.35, t), 0.42, 1 if plain else 2, Color.WHITE.darkened(0.30 * (1.0 - t)))
		y += lerpf(0.62, 0.30, t) * tall / 10.5 * (3.0 if speck else 1.7 if plain else 1.0); round_ += 1
	return p.done()


## The tall ones you walk about under, 19 to 27 m: a straight bare trunk with a few dead snags on it, and all the green up top.
static func tall_pine(seed_: int, plain := false, speck := false) -> ArrayMesh:
	var p := Pen.new(seed_ + 530, 1.0); var r := p.r; var tall := r.randf_range(19.0, 27.0); p.tall = tall * 1.25; var trunk := _line(Vector3(0, -0.6, 0), Vector3(r.randf_range(-0.03, 0.03), 1, r.randf_range(-0.03, 0.03)), tall + 0.5, 12, r, 0.012, 0.03); var thick := tall * 0.0165 + 0.04
	if not speck: p.wood(PackedVector3Array([trunk[0], trunk[0].lerp(trunk[1], 0.45)]), thick * 1.55, thick, 5 if plain else 10)
	p.wood(PackedVector3Array([trunk[0], trunk[6], trunk[12]]) if speck else trunk, thick * 1.02, 0.03, 3 if speck else 5 if plain else 10)
	for k in (0 if plain else 5): var a := TAU * (k + r.randf() * 0.5) / 5; var o := Vector3(cos(a), 0, sin(a)); p.wood(PackedVector3Array([o * thick * 0.6 + Vector3.UP * 0.55, o * thick * 1.7 + Vector3.UP * 0.12, o * thick * r.randf_range(2.6, 3.6) - Vector3.UP * 0.2]), 0.17, 0.05, 5)      # (its feet)
	var on := func(y: float) -> Vector3: var i := clampi(int((y + 0.6) / (tall + 0.5) * 12.0), 0, 11); return trunk[i].lerp(trunk[i + 1], clampf((y - trunk[i].y) / (trunk[i + 1].y - trunk[i].y), 0.0, 1.0))
	var low := tall * r.randf_range(0.36, 0.52); var y := low * 0.45
	while y < low:                                                              # what's left of the low boughs: sticks, and one or two with something on them
		var a := r.randf() * TAU; var arm := _line(on.call(y), Vector3(cos(a), r.randf_range(-0.25, 0.1), sin(a)), r.randf_range(0.5, 2.0), 3, r, 0.15, -0.1); if not speck: p.wood(arm, 0.045, 0.012, 3)
		if y > low * 0.72 and r.randf() < 0.6 and not speck: p.spray(r.randi() % 2 if r.randf() < 0.7 else DEAD, arm[1], arm[-1] - arm[0], Vector3.UP, 1.9, 1.5, 0.8, 0.4, 1 if plain else 2, Color.WHITE.darkened(0.3))
		y += r.randf_range(0.7, 1.7) * (2.0 if plain else 1.0)
	y = low; var round_ := 0; var widest := tall * r.randf_range(0.150, 0.185)
	while y < tall * 0.985:
		var t := (y - low) / (tall - low); var at: Vector3 = on.call(y); var far := widest * pow(1.0 - t, 0.72) * lerpf(0.72, 1.0, smoothstep(0.0, 0.18, t)) * r.randf_range(0.80, 1.12) + 0.3; var many := 3 if speck else (4 if plain else 6) if t < 0.8 else 4; p.heart = at - Vector3.UP * far * 0.3
		for k in many:
			var a := TAU * (k + 0.5 * (round_ % 2) + r.randf_range(-0.25, 0.25)) / many; var out := Vector3(cos(a), 0, sin(a)); var long := far * r.randf_range(0.70, 1.15)
			if t < 0.35 and r.randf() < 0.18: long *= 0.45                       # (gaps, where the light comes through)
			p.spray(r.randi() % 2 if r.randf() > 0.05 or t > 0.3 else DEAD, at, out + Vector3.UP * lerpf(-0.05, 1.1, t * t), Vector3.UP, long, long * lerpf(0.66, 0.95, t) * (1.7 if speck else 1.0), lerpf(0.75, 0.35, t), 0.42, 1 if plain else 2, Color.WHITE.darkened(0.30 * (1.0 - t)))
		y += lerpf(1.18, 0.42, t) * (2.9 if speck else 1.65 if plain else 1.0); round_ += 1
	return p.done()


## The one that hangs on at the edge of a cliff: a bent trunk, a few flat clouds of needles. 3 to 5 m.
static func leaner(seed_: int, plain := false, speck := false) -> ArrayMesh:
	var p := Pen.new(seed_ + 50, 4.5); var r := p.r; var line := PackedVector3Array([Vector3(0, -0.4, 0)]); var way := Vector3(0.35, 1, 0.1).normalized(); var out := Vector3(1, 0, 0)
	for i in 11: way = (way + Vector3(0.16 * cos(i * 1.1 + 0.4), 0.05 if i % 4 else 0.35, r.randf_range(-0.22, 0.22))).normalized(); line.append(line[-1] + way * r.randf_range(0.38, 0.52))
	p.wood(PackedVector3Array([line[0], line[4], line[8], line[11]]) if speck else line, 0.20, 0.05, 3 if speck else 5 if plain else 8)
	for k in [4, 6, 7, 8, 10, 11]:
		var a := (r.randf_range(-1.0, 1.0) + (PI if k % 2 else 0.0)) if k < 10 else r.randf_range(-0.6, 0.6); var arm := _line(line[k], Vector3(cos(a), 0.25, sin(a)), r.randf_range(0.8, 1.7) * (1.0 - 0.05 * k) + 0.2, 4, r, 0.2, 0.15); if not speck: p.wood(arm, 0.075, 0.03, 4)
		for q in ([arm[-1]] if plain else [arm[-1], arm[2]]):
			var size := r.randf_range(1.1, 1.7); p.heart = q - Vector3.UP * 0.7
			for z in (3 if plain else 6): var b := TAU * (z + r.randf() * 0.5) / (3 if plain else 6); p.spray(PAD, q - Vector3.UP * 0.06, Vector3(cos(b), r.randf_range(0.18, 0.5), sin(b)), Vector3.UP, size * 0.72, size * 0.95, 0.25, 0.2, 1)
			p.spray(PAD, q - Vector3.UP * 0.12, Vector3.UP + out * 0.1, Vector3(cos(a), 0, sin(a)), size * 0.42, size * 0.9, 0.0, 0.1, 1); if speck: continue
			p.spray(PAD, q - Vector3.UP * 0.12, Vector3.UP, Vector3(-sin(a), 0, cos(a)), size * 0.42, size * 0.9, 0.0, 0.1, 1)
	return p.done()


## A spreading tree, 4 to 7 m, in whatever leaf you like: BLOSSOM, MAPLE, LEAFY, TWIGS (winter).
static func spreading(seed_: int, leaf := LEAFY, plain := false) -> ArrayMesh:
	var p := Pen.new(seed_ + 90 + leaf * 17, 5.5); var r := p.r; var tall := r.randf_range(4.2, 6.6); p.tall = tall; var trunk := _line(Vector3(0, -0.4, 0), Vector3(r.randf_range(-0.2, 0.2), 1, r.randf_range(-0.2, 0.2)), tall * 0.42, 5, r, 0.12, 0.1); p.wood(trunk, 0.055 * tall * 0.75, 0.032 * tall * 0.75, 5 if plain else 8); var tips := []; var mid := trunk[-1] + Vector3.UP * tall * 0.18
	for k in 6: var a := TAU * (k + r.randf_range(-0.3, 0.3)) / 6; var arm := _line(trunk[4 + k % 2], Vector3(cos(a), r.randf_range(0.35, 1.0), sin(a)), tall * r.randf_range(0.34, 0.50), 5, r, 0.16, 0.12); p.wood(arm, 0.022 * tall * 0.75, 0.012, 4 if plain else 5); tips.append_array([arm[5], arm[3]]); if not plain: tips.append(arm[4] + Vector3(r.randf_range(-0.5, 0.5), 0.35, r.randf_range(-0.5, 0.5)))
	tips.append(mid + Vector3.UP * tall * 0.22); p.heart = mid - Vector3.UP * 0.5
	for q in tips:
		for z in (2 if plain else 4): var b := r.randf() * TAU; var w: Vector3 = (Vector3(cos(b), r.randf_range(-0.1, 0.9), sin(b)) + (q - mid).normalized() * 0.7).normalized(); var size := r.randf_range(1.1, 1.75) * tall / 5.5 * (1.35 if plain else 1.0); p.spray(leaf, q - w * size * 0.35, w, Vector3(r.randfn(), 1.2, r.randfn()).normalized(), size, size, 0.3, 0.3, 1)
	return p.done()


## A clump, 4 to 7 m.
static func bamboo(seed_: int, plain := false) -> ArrayMesh:
	var p := Pen.new(seed_ + 130, 6.0); var r := p.r; p.heart = Vector3(0, 2.5, 0)
	for k in (5 if plain else 11):
		var a := r.randf() * TAU; var q := sqrt(r.randf()) * 0.95; var tall := r.randf_range(3.6, 6.8); var out := Vector3(cos(a), 0, sin(a)); var line := PackedVector3Array(); var lean := r.randf_range(0.06, 0.32)
		for i in 8: var t := i / 7.0; line.append(out * q + Vector3.UP * (tall * t - 0.3) + out * lean * tall * t * t * t)
		p.wood(line, 0.055, 0.018, 4 if plain else 6, Color(1.35, 1.75, 0.80).lerp(Color(2.0, 1.85, 1.0), r.randf()))
		for i in range(3, 8): for z in (1 if plain else 2): var b := r.randf() * TAU; p.spray(BAMBOO, line[i], Vector3(cos(b), r.randf_range(0.0, 0.7), sin(b)), Vector3.UP, r.randf_range(0.9, 1.5), 1.25, 0.9, 0.25, 1 if plain else 2)
	return p.done()


## A bush: 0.6 to 1.1 m. BUSH, LEAFY, TWIGS, MAPLE.
static func bush(seed_: int, leaf := BUSH) -> ArrayMesh:
	var p := Pen.new(seed_ + 170 + leaf * 31, 1.0); var r := p.r; var high := r.randf_range(0.7, 1.1); p.tall = high; p.heart = Vector3(0, high * 0.1, 0)
	for k in 9: var a := TAU * (k + r.randf_range(-0.3, 0.3)) / 9.0 * 2.0; var steep := 2.4 if k > 6 else r.randf_range(0.5, 1.3); p.spray(leaf, Vector3(cos(a), 0, sin(a)) * 0.10 - Vector3.UP * 0.08, Vector3(cos(a), steep, sin(a)), Vector3.UP - Vector3(cos(a), 0, sin(a)), high * r.randf_range(0.9, 1.15), high * 1.05, 0.35, 0.3, 2)
	return p.done()


static func fern(seed_: int) -> ArrayMesh:
	var p := Pen.new(seed_ + 210, 0.6); var r := p.r
	for k in 9: var a := TAU * (k + r.randf_range(-0.25, 0.25)) / 9.0; p.spray(FERN, Vector3.DOWN * 0.03, Vector3(cos(a), r.randf_range(0.9, 1.7), sin(a)), Vector3.UP - Vector3(cos(a), 0, sin(a)) * 0.3, r.randf_range(0.65, 1.0), 0.42, 1.5, 0.35, 3)
	return p.done()


## Upright things on crossed cards: MEADOW flowers, PLUMES, TWIGS.
static func stand(seed_: int, leaf := MEADOW, high := 0.75) -> ArrayMesh:
	var p := Pen.new(seed_ + 250 + leaf, high); var r := p.r
	for k in 4: var a := PI * k / 4.0 + r.randf_range(-0.3, 0.3); p.spray(leaf, Vector3(r.randf_range(-0.12, 0.12), -0.03, r.randf_range(-0.12, 0.12)), Vector3(r.randf_range(-0.2, 0.2), 1, r.randf_range(-0.2, 0.2)), Vector3(cos(a), 0, sin(a)), high * r.randf_range(0.8, 1.15), high * 0.95, 0.0, 0.12, 2)
	return p.done()


## Flat on the ground or the water: LITTER, LILY.
static func flat(leaf := LITTER, size := 1.2, up := 0.03) -> ArrayMesh:
	var p := Pen.new(1, 100.0); p.spray(leaf, Vector3(0, up, size * 0.5), Vector3(0, 0, -1), Vector3.UP, size, size, 0.0, 0.0, 1); return p.done()


## Hanging off a ledge.
static func vines(seed_: int) -> ArrayMesh:
	var p := Pen.new(seed_ + 290, 1.0); var r := p.r
	for k in 3: var x := (k - 1) * 0.8 + r.randf_range(-0.2, 0.2); var long := r.randf_range(1.3, 2.3); p.spray(VINES, Vector3(x, -long, 0.25 + r.randf_range(0.0, 0.2)), Vector3(0, 1, -0.10), Vector3(0, 0.1, 1), long, 1.4, 0.0, 0.1, 2)
	for i in p.uv2.size(): p.uv2[i] = Vector2(clampf(-p.v[i].y * 0.35, 0.0, 0.6), 0.4)
	return p.done()


static func tuft(seed_: int, blades := 9, parts := 3, high := 0.42, wide := 0.032, low := Color(0.105, 0.125, 0.075), tip := Color(0.36, 0.41, 0.22)) -> ArrayMesh:
	var p := Pen.new(seed_ + 330, high); var r := p.r
	for k in blades: var a := r.randf() * TAU; var q := sqrt(r.randf()) * 0.24; var b := a + r.randf_range(-0.9, 0.9); var t := r.randf_range(-0.12, 0.12); p.blade(Vector3(cos(a) * q, -0.03, sin(a) * q), Vector2(cos(b), sin(b)), high * r.randf_range(0.55, 1.15), wide * r.randf_range(0.8, 1.25), r.randf_range(0.15, 0.75), parts, low, tip.lightened(maxf(t, 0.0)).darkened(maxf(-t, 0.0)))
	return p.done()


static func reeds(seed_: int) -> ArrayMesh:
	var p := Pen.new(seed_ + 370, 1.3); var r := p.r
	for k in 15: var a := r.randf() * TAU; var q := sqrt(r.randf()) * 0.35; p.blade(Vector3(cos(a) * q, -0.1, sin(a) * q), Vector2(cos(a), sin(a)), r.randf_range(0.8, 1.5), 0.04, r.randf_range(0.05, 0.4), 3, Color(0.14, 0.16, 0.09), Color(0.40, 0.42, 0.24))
	for k in 4:
		var a := r.randf() * TAU; var q := r.randf() * 0.2; var h := r.randf_range(1.2, 1.7); var b := Vector3(cos(a) * q, 0, sin(a) * q); var top := b * 1.8 + Vector3.UP * h; var long := r.randf_range(0.13, 0.19); p.wood(PackedVector3Array([b, top, top + Vector3.UP * (long + 0.12)]), 0.008, 0.003, 3, Color(1.2, 1.4, 0.8)); var first := p.v.size()
		for e in [[0.0, 0.004], [0.012, 0.015], [long * 0.5, 0.018], [long - 0.012, 0.016], [long, 0.004]]: for i in 7: var t := TAU * i / 6; var o := Vector3(cos(t), 0, sin(t)); p.point(top + Vector3.UP * e[0] + o * e[1], o, Color(0.30, 0.15, 0.07, 0.5), Vector2.ZERO)      # (a velvet head, and the bare tip above it)
		for e in 4: for i in 6: var c := first + e * 7 + i; p.idx.append_array([c, c + 1, c + 7, c + 1, c + 8, c + 7])
	return p.done()


## A weeping willow, 8 to 11 m: a crooked trunk, limbs that go up and over, and curtains of thin leaves hanging off them nearly to the ground.
static func willow(seed_: int, plain := false) -> ArrayMesh:
	var p := Pen.new(seed_ + 610, 1.0); var r := p.r; var tall := r.randf_range(8.0, 11.0); p.tall = tall * 1.1; var lean := r.randf() * TAU; var trunk := _line(Vector3(0, -0.5, 0), Vector3(cos(lean) * 0.28, 1, sin(lean) * 0.28), tall * 0.46, 6, r, 0.13, 0.1); var thick := tall * 0.036
	p.wood(PackedVector3Array([trunk[0], trunk[0].lerp(trunk[1], 0.6)]), thick * 1.7, thick * 1.05, 6 if plain else 10); p.wood(trunk, thick * 1.08, thick * 0.62, 6 if plain else 10); var top := trunk[-1]; p.heart = top + Vector3.UP * tall * 0.05
	for k in (0 if plain else 5): var a := TAU * (k + r.randf() * 0.5) / 5; var o := Vector3(cos(a), 0, sin(a)); p.wood(PackedVector3Array([o * thick * 0.6 + Vector3.UP * 0.5, o * thick * 1.9 + Vector3.UP * 0.10, o * thick * r.randf_range(3.0, 4.6) - Vector3.UP * 0.25]), thick * 0.45, 0.04, 5)
	var many := 7 if plain else 11
	for k in many:
		var inner := k % 3 == 2; var a := TAU * (k + r.randf_range(-0.3, 0.3)) / many; var out := Vector3(cos(a), 0, sin(a)); var long := tall * (r.randf_range(0.44, 0.56) if inner else r.randf_range(0.42, 0.60)); var way := (out * (0.22 if inner else 0.55) + Vector3.UP * r.randf_range(1.0, 1.4)).normalized(); var arm := PackedVector3Array([trunk[-1 - k % 2]])
		for i in 6: way = (way + out * 0.20 + Vector3.DOWN * (0.06 + 0.075 * i)).normalized(); arm.append(arm[-1] + way * long / 6.0)      # up, and over
		p.wood(arm, thick * 0.36, 0.02, 3 if plain else 5)
		for i in range(2, 7):
			var shade := Color(1.25, 1.22, 0.62).darkened(r.randf() * 0.22 + (0.18 if inner else 0.0))
			if not plain or i % 2: p.spray(BAMBOO, arm[i], out + Vector3.UP * 0.3, Vector3.UP, 1.5, 1.7, 1.2, 0.5, 1 if plain else 2, shade)      # (so it isn't bald on top)
			for e in (1 if plain else 3 if i > 2 else 2):
				var from := arm[i] + Vector3(r.randf_range(-0.7, 0.7), r.randf_range(-0.05, 0.25), r.randf_range(-0.7, 0.7)) * (0.4 + 0.12 * i); var down := clampf((from.y - 0.4) * r.randf_range(0.45, 0.95), 1.2, 6.5); var face := out.rotated(Vector3.UP, r.randf_range(-1.2, 1.2))
				p.spray(BAMBOO, from, Vector3.DOWN * 0.75 + face * 0.65, face, down, (1.9 if plain else 1.15) * r.randf_range(0.8, 1.15), 0.9, 0.25, 1 if plain else 3, shade)
	return p.done()


static func log_(seed_: int) -> ArrayMesh:
	var p := Pen.new(seed_ + 410, 100.0); var r := p.r; var long := r.randf_range(2.4, 4.6); var rad := r.randf_range(0.20, 0.36); var line := _line(Vector3(-long * 0.5, rad * 0.55, 0), Vector3(1, 0, 0), long, 5, r, 0.05); p.wood(line, rad, rad * 0.78, 9); p.cap(line[0], (line[0] - line[1]).normalized(), rad, 9); p.cap(line[-1], (line[-1] - line[-2]).normalized(), rad * 0.78, 9)
	for k in 3: var i := r.randi_range(1, 4); var a := r.randf_range(0.3, 2.8); var arm := _line(line[i], Vector3(r.randf_range(-0.3, 0.6), sin(a), cos(a)), r.randf_range(0.4, 0.9), 2, r, 0.2); p.wood(arm, 0.07, 0.035, 5); p.cap(arm[-1], (arm[-1] - arm[-2]).normalized(), 0.035, 5)
	return p.done()


static func stump(seed_: int) -> ArrayMesh:
	var p := Pen.new(seed_ + 450, 100.0); var r := p.r; var rad := r.randf_range(0.28, 0.46); var high := r.randf_range(0.35, 0.8); p.wood(PackedVector3Array([Vector3(0, -0.3, 0), Vector3(0, 0.06, 0), Vector3(0, high, 0)]), rad * 1.35, rad, 10); p.cap(Vector3(0, high, 0), Vector3(r.randf_range(-0.15, 0.15), 1, 0).normalized(), rad, 10)
	for k in 5: var a := TAU * (k + r.randf() * 0.6) / 5; var o := Vector3(cos(a), 0, sin(a)); p.wood(PackedVector3Array([o * rad * 0.7 + Vector3.UP * 0.28, o * rad * 1.5 + Vector3.UP * 0.08, o * rad * r.randf_range(2.2, 3.2) - Vector3.UP * 0.12]), 0.13, 0.04, 5)
	return p.done()


## A dead one, still standing.
static func snag(seed_: int) -> ArrayMesh:
	var p := Pen.new(seed_ + 490, 6.0); var r := p.r; var tall := r.randf_range(4.0, 7.5); var line := _line(Vector3(0, -0.4, 0), Vector3(0.1, 1, 0), tall, 7, r, 0.07); p.wood(line, 0.24, 0.06, 7, Color(1.15, 1.15, 1.2))
	for k in 9: var i := r.randi_range(2, 7); var a := r.randf() * TAU; var arm := _line(line[i], Vector3(cos(a), r.randf_range(-0.1, 0.6), sin(a)), r.randf_range(0.6, 1.9), 4, r, 0.2, 0.2); p.wood(arm, 0.05, 0.012, 4, Color(1.15, 1.15, 1.2)); p.spray(TWIGS, arm[2], (arm[-1] - arm[0]), Vector3.UP, 1.0, 0.9, 0.0, 0.2, 1)
	return p.done()
