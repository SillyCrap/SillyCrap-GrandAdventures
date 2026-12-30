extends RefCounted
## Everything that grows, as meshes in metres standing on y = 0: pines with drooping boughs, the leaning pines that hang over a drop,
## blossom and maple, bamboo, bushes, ferns, flowers, reeds, grass; and what's left of them (stumps, logs, dead trees). The same seed
## always gives the same one. The leaves come off a sheet of sixteen (tools/land/paint_plants.py), the numbers below.

enum {BOUGH, BOUGH2, PAD, LEAFY, BAMBOO, FERN, TWIGS, BUSH, BLOSSOM, MEADOW, PLUMES, VINES, LILY, LITTER, DEAD, MAPLE, FAR_PINE, FAR_PINE2, FAR_TALL, FAR_TALL2}      # (the last four: whole trees, photographed by tools/land/bake_trees.gd for far away)
static var framed := Vector2.ZERO      # how wide and how high the last pine's photograph would be

static var _paint: ShaderMaterial


const SPAN := 2.7                       # (a photograph is this many times as wide as the tree's widest bough is long)


static func paint() -> ShaderMaterial:
	if _paint == null: _paint = ShaderMaterial.new(); _paint.shader = load("res://shaders/land_plant.gdshader"); _paint.set_shader_parameter("leaves", load("res://assets/textures/land/plants.webp")); _paint.set_shader_parameter("bark", load("res://assets/textures/land/bark.webp")); _paint.set_shader_parameter("bark_lie", load("res://assets/textures/land/bark_n.webp")); load("res://scripts/land/tread.gd").tell(_paint)
	return _paint


## What a plant's drawn with. Everything in it can bend: [tall] is how high the whole thing is.
class Pen:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray(); var uv := PackedVector2Array(); var uv2 := PackedVector2Array(); var idx := PackedInt32Array(); var tall := 1.0; var r := RandomNumberGenerator.new(); var heart := Vector3.INF
	var thrift := false                   # (fewer twigs and heaps to a bough, for the ones that get planted by the hundred)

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

	## A cane of bamboo along [line]: smooth and green, with joints (the shader puts the rings on it: UV.y counts them).
	func cane(line: PackedVector3Array, thick: float, thin: float, sides := 6, col := Color(0.36, 0.47, 0.17)) -> void:
		var first := v.size(); wood(line, thick, thin, sides); col.a = 0.34; var from := r.randf()
		for i in range(first, v.size()): c[i] = col; uv[i] = Vector2(uv[i].x, from + uv[i].y * 5.6)

	## A trunk that stands in the ground: like wood, but it swells into roots at the foot (they run out into the ground), and it's never quite round.
	func bole(line: PackedVector3Array, thick: float, thin: float, sides := 12, roots := 5) -> void:
		var pts := PackedVector3Array(); var ts := PackedFloat32Array(); var foot: float = line[0].y; var high: float = line[-1].y - foot; var turn := r.randf() * TAU; var col := Color(1, 1, 1, 0); var grow := PackedFloat32Array()
		for q in 6: grow.append(r.randf_range(0.65, 1.25))
		for y: float in [0.0, 0.42, 0.62, 0.85, 1.2, 1.7, 2.6]:
			if y < line[1].y - foot: var t: float = y / (line[1].y - foot); pts.append(line[0].lerp(line[1], t)); ts.append(y / high)
		for i in range(1, line.size()): pts.append(line[i]); ts.append((line[i].y - foot) / high)
		var first := v.size(); var side := Vector3.RIGHT; var run := 0.0; var round_ := maxf(1.0, roundf(thick * 5.0))
		for i in pts.size():
			var way := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized(); side = (side - way * side.dot(way)).normalized(); var up := way.cross(side); run += pts[i].distance_to(pts[maxi(i - 1, 0)]); var up_y: float = pts[i].y; var rad := lerpf(thick, thin, pow(ts[i], 0.92))
			var swell := exp(-maxf(up_y + 0.05, 0.0) / (thick * 1.5))                   # how much root there is at this height
			for k in sides + 1:
				var ang := TAU * (k % sides) / sides; var o := side * cos(ang) + up * sin(ang); var w := cos((ang + turn) * roots); var n_root := int(floorf(fposmod((ang + turn) * roots + PI, TAU * roots) / TAU)); var ridge := pow(maxf(w * 0.5 + 0.5, 0.0), 1.7)
				var more := 1.0 + swell * (0.12 + 0.75 * ridge * grow[n_root % 6]) + 0.045 * sin(ang * 3.0 + up_y * 0.9 + turn) + 0.03 * sin(ang * 2.0 - up_y * 2.3)
				point(pts[i] + o * rad * more, o + Vector3.UP * swell * (0.35 + ridge * 0.9), col, Vector2(float(k) / sides * round_, run * 0.45))
		for i in pts.size() - 1: for k in sides: var a := first + i * (sides + 1) + k; var b := a + sides + 1; idx.append_array([a, a + 1, b, a + 1, b + 1, b])
		for k in roots:                                                             # and each one runs on over the ground a way, bending, before it goes under
			var ang := TAU * k / roots - turn; var o := Vector3(cos(ang), 0, sin(ang)); var s_ := Vector3(-o.z, 0, o.x) * r.randf_range(-0.7, 0.7); var far := thick * r.randf_range(2.6, 4.2) * grow[k % 6]; var up := line[0].lerp(line[1], clampf(-foot / (line[1].y - foot), 0.0, 1.0))
			wood(PackedVector3Array([up + Vector3.UP * thick * 2.3 + o * thick * 0.42, up + Vector3.UP * thick * 1.15 + o * thick * 0.72, up + Vector3.UP * thick * 0.42 + o * thick * 1.28, up + Vector3.UP * thick * 0.10 + o * (thick * 1.35 + far * 0.30) + s_ * far * 0.10, up - Vector3.UP * thick * 0.08 + o * (thick * 1.3 + far * 0.65) + s_ * far * 0.40, up - Vector3.UP * (thick * 0.35 + 0.12) + o * (thick * 1.3 + far) + s_ * far * 0.85]), thick * 0.46, thick * 0.12, 7)

	## A bough of a pine from [at] along [out]: an arm that sags and lifts again at the end, twigs of needles down both sides of it and one at the
	## tip, and the snow that's landed on it ([lump] metres deep when there's plenty). [rise]: how steeply it leaves the trunk.
	func bough(at: Vector3, out: Vector3, long: float, rise: float, sag: float, lump: float, col: Color, dead := 0.012) -> void:
		var arm := PackedVector3Array([at]); var side := Vector3(-out.z, 0, out.x); var bend_ := r.randf_range(-0.22, 0.22)
		for i in 4: var f := (i + 0.5) / 4.0; var way := (out + side * bend_ * f + Vector3.UP * (rise - sag * sin(f * PI * 0.62) + 0.30 * f * f)).normalized(); arm.append(arm[-1] + way * long * 0.22)
		if long > 0.9: wood(arm if long > 1.6 else PackedVector3Array([arm[0], arm[2], arm[4]]), 0.012 + long * 0.012, 0.010, 3)
		var on := func(f: float) -> Vector3: var i := clampi(int(f * 4.0), 0, 3); return arm[i].lerp(arm[i + 1], f * 4.0 - i)
		var pairs := (2 if long > 1.1 else 1) if thrift else 3 if long > 2.1 else 2 if long > 1.1 else 1; var tip := (arm[4] - arm[3]).normalized(); var deep := r.randf_range(0.02, 0.10)
		for k in pairs:
			var f := lerpf(0.30, 0.82, (k + 0.5) / pairs); var size := (long * lerpf(0.50, 0.30, f) + 0.32); var go: Vector3 = (on.call(minf(f + 0.1, 1.0)) - on.call(f - 0.1)).normalized()
			for e: float in [-1.0, 1.0]:
				var q: Vector3 = on.call(clampf(f + r.randf_range(-0.07, 0.07), 0.05, 0.95)); var way := go * r.randf_range(0.55, 0.85) + side * e * r.randf_range(0.7, 0.95) + Vector3.DOWN * deep
				spray(r.randi() % 2 if r.randf() > dead else DEAD, q, way, Vector3.UP + side * e * 0.30, size * r.randf_range(0.85, 1.2), size * 0.95, 0.35, 0.34, 1, col.darkened(0.10 * (1.0 - f)))
		spray(r.randi() % 2 if r.randf() > dead else DEAD, on.call(0.62), tip, Vector3.UP, long * 0.42 + 0.35, long * 0.34 + 0.34, 0.25, 0.34, 2, col)
		for f: float in ([] if thrift else [0.34, 0.68] if long > 1.7 else [0.5] if long > 0.9 else []):      # (and some that hang, so there's something to it from the side)
			var e := r.randf_range(-0.5, 0.5); spray(r.randi() % 2, on.call(f), out * r.randf_range(0.45, 0.8) + side * e + Vector3.DOWN * 0.8, out + Vector3.UP * 0.6, long * 0.24 + 0.30, long * 0.30 + 0.30, 0.2, 0.3, 1, col.darkened(0.16))
		if lump > 0.0: _lump(arm, side, long, lump)

	## Snow on a bough: a few soft heaps that have run together, sat on the arm and the thick of its twigs, no two alike. (UV2.y over 1.5 tells the
	## shader: it's as deep as the tree has snow.)
	func _lump(arm: PackedVector3Array, side: Vector3, long: float, deep: float) -> void:
		var was := heart; var many := (2 if long > 1.6 else 1) if thrift else 3 if long > 2.0 else 2 if long > 1.0 else 1
		for q in many:
			var f := lerpf(0.30, 0.92, (q + r.randf_range(0.15, 0.85)) / many); var i := clampi(int(f * 4.0), 0, 3); var go := (arm[i + 1] - arm[i]).normalized(); var off := r.randf_range(-0.16, 0.16) * long * (1.0 - 0.5 * f); var mid := arm[i].lerp(arm[i + 1], f * 4.0 - i) + side * off - Vector3.UP * absf(off) * 0.12
			var a := (0.17 + long * 0.095) * r.randf_range(0.75, 1.25); mound(mid, go, side, a, a * r.randf_range(0.55, 0.80), deep * r.randf_range(0.75, 1.35))
		heart = was

	## Snow that lies: [a] long along [go], [b] wide along [side], [puff] deep in the middle when there's plenty. Its rim is ragged (COLOR.g runs out to
	## nothing there, and the shader tears it), so it's never a lid. [rings]: 3 for one you stand next to.
	func mound(mid: Vector3, go: Vector3, side: Vector3, a: float, b: float, puff: float, n_ := 6, rings := 2) -> void:
		if go.cross(side).y > 0.0: side = -side      # (or it's inside out)
		var was := heart; heart = Vector3.INF; var first := v.size(); var hold := clampf(0.03 + 0.34 * mid.y / tall + r.randf_range(-0.05, 0.12), 0.02, 0.42); var turn := r.randf() * TAU
		point(mid + go * a * r.randf_range(-0.15, 0.15), Vector3.UP, Color(hold, 1, 1, 1), Vector2.ZERO, 2.0 + puff)
		var wob := PackedFloat32Array(); for k in n_: wob.append(r.randf_range(0.72, 1.22))
		for ring in rings:
			var far: float = ([0.62, 1.0] if rings == 2 else [0.38, 0.72, 1.0])[ring]; var last := ring == rings - 1; var high := 1.0 - far * far * (1.0 if last else 0.82)
			for k in n_:
				var ang := turn + TAU * k / n_; var o := go * cos(ang) * a * lerpf(1.0, wob[k], far) + side * sin(ang) * b * lerpf(1.0, wob[k], far)
				point(mid + o * far - Vector3.UP * ((0.03 + b * 0.10) if last else 0.0), Vector3.UP + o.normalized() * far * clampf(puff / b * 2.2, 0.15, 0.8), Color(hold, 1.0 - far, 1, 1), Vector2.ZERO, 2.0 + puff * high * r.randf_range(0.8, 1.2))
		for k in n_:
			var x := first + 1 + k; var y := first + 1 + (k + 1) % n_; idx.append_array([first, x, y])
			for ring in rings - 1: idx.append_array([x, x + n_, y, y, x + n_, y + n_]); x += n_; y += n_
		heart = was

	## The end of a log, sawn or snapped.
	func cap(at: Vector3, way: Vector3, rad: float, sides := 7, col := Color(0.86, 0.70, 0.50)) -> void:
		col.a = 0.5; var side := way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT).normalized(); var up := way.cross(side); var m := point(at + way * rad * 0.06, way, col, Vector2.ZERO)
		for k in sides + 1: var a := TAU * k / sides; point(at + (side * cos(a) + up * sin(a)) * rad, way, col.darkened(0.25), Vector2.ZERO)
		for k in sides: idx.append_array([m, m + 1 + k, m + 2 + k])

	## A spray of leaves off the sheet, from [at] along [way], [wide] across; [top] is the side that faces up. It droops ([hang]) as it
	## goes, and it's folded along the middle ([fold]) so it's never quite flat.
	func spray(cell: int, at: Vector3, way: Vector3, top: Vector3, long: float, wide: float, hang := 0.0, fold := 0.25, parts := 2, col := Color.WHITE) -> void:
		if cell == DEAD: col = col * Color(0.62, 0.66, 0.74)      # (grey-brown, not a maple)
		col.a = 1.0; way = way.normalized(); var side := way.cross(top).normalized(); var up := side.cross(way); var o := Vector2(cell % 4, cell / 4) * 0.25; var first := v.size(); var p := at; var go := way
		for i in parts + 1:
			var t := float(i) / parts; var lift := side.cross(go).normalized(); var out := lift if heart == Vector3.INF else ((p - heart).normalized() * 0.75 + lift * 0.4 + Vector3.UP * 0.2)
			for e in [-1.0, 0.0, 1.0]: point(p + side * e * wide * 0.5 - lift * absf(e) * wide * 0.5 * fold, out + side * e * 0.35, col, o + Vector2(0.004 + 0.242 * (e * 0.5 + 0.5), 0.246 - 0.242 * t), 0.35 + 0.65 * t)
			go = (go + Vector3.DOWN * hang / parts).normalized(); p += go * long / parts
		for i in parts: for e in 2: var a := first + i * 3 + e; idx.append_array([a, a + 3, a + 1, a + 1, a + 3, a + 4])

	## A whole tree on cards, for so far off that it's a few dozen pixels: its photograph three times over, crossed, and a few boughs lying flat for
	## whoever looks down on it.
	func far(cell: int, wide: float, high: float, low: float) -> void:
		var o := Vector2(cell % 4, cell / 4) * 0.25; var turn := r.randf() * TAU
		for q in 3:
			var ang := turn + PI * q / 3.0; var side := Vector3(cos(ang), 0, sin(ang)); var first := v.size()
			for i in 2: for e in [-1.0, 0.0, 1.0]: point(side * e * wide * 0.5 + Vector3.UP * high * i, side * e * 0.9 + Vector3.UP * (0.45 + 0.4 * i) + side.cross(Vector3.UP) * 0.25, Color.WHITE, o + Vector2(0.002 + 0.246 * (e * 0.5 + 0.5), 0.248 - 0.246 * i), 0.3)
			for e in 2: var a := first + e; idx.append_array([a, a + 3, a + 1, a + 1, a + 3, a + 4])
		for q in 3: var ang := turn + TAU * (q + 0.5) / 3.0; spray(q % 2, Vector3.UP * lerpf(low, high, 0.22 + 0.13 * q), Vector3(cos(ang), -0.25, sin(ang)), Vector3.UP, wide * (0.42 - 0.07 * q), wide * 0.55, 0.0, 0.2, 1, Color.WHITE.darkened(0.12))

	## A bough from a way off: the same shape in three sprays and nothing else.
	func plain_bough(at: Vector3, out: Vector3, long: float, rise: float, sag: float, col: Color) -> void:
		var side := Vector3(-out.z, 0, out.x); var way := (out + Vector3.UP * (rise - sag * 0.45)).normalized(); var mid := at + way * long * 0.30
		for e: float in [-1.0, 1.0]: spray(r.randi() % 2, mid, way * 0.75 + side * e * 0.72, Vector3.UP + side * e * 0.3, long * 0.52 + 0.25, long * 0.50 + 0.25, 0.3, 0.34, 1, col.darkened(0.06))
		spray(r.randi() % 2, at + way * long * 0.38, way, Vector3.UP, long * 0.68 + 0.2, long * 0.42 + 0.3, 0.25, 0.34, 1, col)
		if not thrift: return
		var arm := PackedVector3Array()
		for i in 5: arm.append(at + way * long * 0.22 * i - Vector3.UP * long * 0.012 * i * i)
		_lump(arm, side, long, 0.05 + long * 0.045)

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
static func pine(seed_: int, plain := false, speck := false, thrift := false) -> ArrayMesh:      # (speck: the same tree from so far off that it's a few dozen pixels)
	var p := Pen.new(seed_, 1.0); var r := p.r; var tall := r.randf_range(8.0, 13.0); p.tall = tall; p.thrift = thrift; var trunk := _line(Vector3(0, -0.5, 0), Vector3(r.randf_range(-0.05, 0.05), 1, r.randf_range(-0.05, 0.05)), tall + 0.4, 9, r, 0.025, 0.05)
	if not plain: p.bole(trunk, tall * 0.021 + 0.03, 0.02, 9, 4)
	elif not speck: p.wood(trunk, tall * 0.021 + 0.03, 0.02, 4)
	else: p.wood(PackedVector3Array([trunk[0], trunk[3]]), tall * 0.026 + 0.05, tall * 0.020 + 0.05, 3)      # (a trunk that's only in the picture is too thin to see from there, and then the tree hovers)
	var y := tall * r.randf_range(0.13, 0.22); var low := y; var round_ := 0; var widest := tall * r.randf_range(0.24, 0.32); var bare := r.randf() * TAU; framed = Vector2(widest * SPAN, tall * 1.03)
	if speck: p.far(FAR_PINE + absi(seed_) % 2, framed.x, framed.y, low); return p.done()
	while y < tall * 0.985:
		var t := (y - low) / (tall - low); var i := clampi(int((y + 0.5) / (tall + 0.4) * 9.0), 0, 8); var on := trunk[i].lerp(trunk[i + 1], clampf((y - trunk[i].y) / (trunk[i + 1].y - trunk[i].y), 0.0, 1.0)); var far := widest * pow(1.0 - t, 0.82) * r.randf_range(0.88, 1.10) + 0.28; var many := 5 if t < 0.8 else 4; p.heart = on - Vector3.UP * far * 0.3
		for k in many:
			var a := TAU * (k + 0.5 * (round_ % 2) + r.randf_range(-0.22, 0.22)) / many; var out := Vector3(cos(a), 0, sin(a)); var long := far * r.randf_range(0.78, 1.12)
			if t < 0.45 and (absf(angle_difference(a, bare)) < 0.5 or r.randf() < 0.08): long *= 0.55                      # (the side that's had the weather)
			var tint := Color.WHITE.darkened(0.30 * (1.0 - t))
			if plain: p.plain_bough(on, out, long, lerpf(0.02, 1.15, t * t), lerpf(0.75, 0.2, t), tint)
			else: p.bough(on, out, long, lerpf(0.04, 1.15, t * t), lerpf(0.62, 0.2, t), 0.05 + long * 0.045, tint)
		y += lerpf(0.66, 0.34, t) * tall / 10.5 * (1.3 if plain else 1.0); round_ += 1
	return p.done()


## A few pines on one mesh, for whoever plants the same thing by the hundred and has nothing but a mesh to do it with: [trees] is
## [[seed, where its foot is, how high it is], ...], the biggest first. The simpler ones for further off are in there too, as its levels of
## detail. [snow]: 0 to 1; [light]: for a phone.
static func grove(trees: Array, snow := 0.6, light := false) -> ArrayMesh:
	var all := {}; var levels := []; var parts := [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]
	for fine in 3:
		var idx := PackedInt32Array()
		for t in trees:
			var small: bool = t[2] < 0.45 * trees[0][2]; var second: bool = t[2] < trees[0][2]; var m := pine(t[0], light or fine > 0 or second, fine > 1 or (small and fine > 0), fine == 0 and not (small or (light and second))); var a := m.surface_get_arrays(0); var k: float = t[2] / framed.y; var first: int = all[Mesh.ARRAY_VERTEX].size() if all.has(Mesh.ARRAY_VERTEX) else 0
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var u2: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
			for i in v.size():
				v[i] = v[i] * k + t[1]; if u2[i].y > 1.5: u2[i].y = 2.0 + (u2[i].y - 2.0) * k
			a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_TEX_UV2] = u2
			for i in a[Mesh.ARRAY_INDEX]: idx.append(first + i)
			for q in parts: all[q] = all[q] + a[q] if all.has(q) else a[q]
		levels.append(idx)
	var arrays := []; arrays.resize(Mesh.ARRAY_MAX); arrays[Mesh.ARRAY_INDEX] = levels[0]; var high: float = trees[0][2]; var mesh := ArrayMesh.new()
	for q in all: arrays[q] = all[q]
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {0.0085 * high: levels[1], 0.026 * high: levels[2]}); mesh.surface_set_material(0, paint_one(Vector4(0.5, snow, 0.0, 0.92))); return mesh


## The tall ones you walk about under, 19 to 27 m: a straight bare trunk with a few dead snags on it, and all the green up top.
static func tall_pine(seed_: int, plain := false, speck := false) -> ArrayMesh:
	var p := Pen.new(seed_ + 530, 1.0); var r := p.r; var tall := r.randf_range(19.0, 27.0); p.tall = tall * 1.25; var trunk := _line(Vector3(0, -0.6, 0), Vector3(r.randf_range(-0.03, 0.03), 1, r.randf_range(-0.03, 0.03)), tall + 0.5, 12, r, 0.012, 0.03); var thick := tall * 0.0165 + 0.04
	if speck: p.wood(PackedVector3Array([trunk[0], trunk[8]]), thick * 1.45, thick * 1.1, 3)                 # (or the trunk's lost, and the tree hovers)
	elif plain: p.wood(trunk, thick * 1.02, 0.03, 5)
	else: p.bole(trunk, thick, 0.03, 16, 5)
	var on := func(y: float) -> Vector3: var i := clampi(int((y + 0.6) / (tall + 0.5) * 12.0), 0, 11); return trunk[i].lerp(trunk[i + 1], clampf((y - trunk[i].y) / (trunk[i + 1].y - trunk[i].y), 0.0, 1.0))
	var low := tall * r.randf_range(0.36, 0.52); var y := low * 0.45
	while y < low and not speck:                                                # what's left of the low boughs: sticks, and one or two with something on them
		var a := r.randf() * TAU; var arm := _line(on.call(y), Vector3(cos(a), r.randf_range(-0.25, 0.1), sin(a)), r.randf_range(0.5, 2.0), 3, r, 0.15, -0.1); p.wood(arm, 0.045, 0.012, 3)
		if y > low * 0.72 and r.randf() < 0.6: p.spray(r.randi() % 2 if r.randf() < 0.7 else DEAD, arm[1], arm[-1] - arm[0], Vector3.UP, 1.9, 1.5, 0.8, 0.4, 1 if plain else 2, Color.WHITE.darkened(0.3))
		y += r.randf_range(0.7, 1.7) * (2.0 if plain else 1.0)
	y = low; var round_ := 0; var widest := tall * r.randf_range(0.165, 0.200); framed = Vector2(widest * SPAN, tall * 1.02)
	if speck: p.far(FAR_TALL + absi(seed_) % 2, framed.x, framed.y, low); return p.done()
	while y < tall * 0.985:
		var t := (y - low) / (tall - low); var at: Vector3 = on.call(y); var far := widest * pow(1.0 - t, 0.72) * lerpf(0.72, 1.0, smoothstep(0.0, 0.18, t)) * r.randf_range(0.80, 1.12) + 0.3; var many := (5 if plain else 6) if t < 0.8 else 4; p.heart = at - Vector3.UP * far * 0.3
		for k in many:
			var a := TAU * (k + 0.5 * (round_ % 2) + r.randf_range(-0.25, 0.25)) / many; var out := Vector3(cos(a), 0, sin(a)); var long := far * r.randf_range(0.70, 1.15)
			if t < 0.35 and r.randf() < 0.18: long *= 0.45                       # (gaps, where the light comes through)
			var tint := Color.WHITE.darkened(0.30 * (1.0 - t))
			if plain: p.plain_bough(at, out, long, lerpf(0.16, 1.1, t * t), lerpf(0.55, 0.2, t), tint)
			else: p.bough(at + Vector3.UP * r.randf_range(-0.35, 0.35) * (1.0 - t), out, long, lerpf(0.16, 1.1, t * t), lerpf(0.55, 0.2, t), 0.06 + long * 0.045, tint)
		y += lerpf(1.05, 0.45, t) * (1.35 if plain else 1.0); round_ += 1
	return p.done()


## The one that hangs on at the edge of a cliff: a bent trunk, a few flat clouds of needles. 3 to 5 m.
static func leaner(seed_: int, plain := false, speck := false) -> ArrayMesh:
	var p := Pen.new(seed_ + 50, 4.5); var r := p.r; var line := PackedVector3Array([Vector3(0, -0.4, 0)]); var way := Vector3(0.45, 1, 0.1).normalized(); var out := Vector3(1, 0, 0); var bend := r.randf() * TAU
	for i in 11: way = (way + Vector3(0.20 * cos(i * 0.9 + 0.4), 0.05 if i % 4 else 0.30, 0.24 * cos(i * 0.8 + bend))).normalized(); line.append(line[-1] + way * r.randf_range(0.38, 0.50))
	p.wood(PackedVector3Array([line[0], line[4], line[8], line[11]]) if speck else line, 0.21, 0.045, 3 if speck else 5 if plain else 8)
	# where on the trunk, how long the arm, how wide the cloud on the end of it: each a third of the way round from the last, so that it isn't a column from anywhere; and the widest near the top
	var round_ := r.randf() * TAU
	for q in [[4, 1.75, 1.25], [6, 0.95, 0.95], [7, 1.90, 1.45], [9, 1.10, 1.30], [10, 1.55, 1.60], [11, 0.55, 1.75]]:
		var k: int = q[0]; round_ += 2.4 + r.randf_range(-0.35, 0.35); if r.randf() < 0.16 and k in [6, 9]: continue
		var a := round_; var arm := _line(line[k], Vector3(cos(a), 0.28, sin(a)), q[1] * r.randf_range(0.8, 1.2), 4, r, 0.2, 0.15); if not speck: p.wood(arm, 0.08 - 0.003 * k, 0.03, 4)
		var clouds := [[arm[-1], 1.0]]; if not plain and q[1] > 1.0: clouds.append([arm[2] + Vector3(-sin(a), 0.1, cos(a)) * r.randf_range(-0.3, 0.3), 0.66])
		for c in clouds:
			var at: Vector3 = c[0]; var size: float = q[2] * c[1] * r.randf_range(0.88, 1.12); p.heart = at - Vector3.UP * 0.7; var many := 3 if plain else 6
			for z in many: var b := TAU * (z + r.randf() * 0.5) / many; p.spray(PAD, at - Vector3.UP * 0.06, Vector3(cos(b), r.randf_range(0.10, 0.42), sin(b)), Vector3.UP, size * 0.80, size * 0.95, 0.25, 0.2, 1)
			var spin := r.randf() * TAU; var wide_ := Vector3(cos(spin), 0, sin(spin)); var over := Vector3(-wide_.z, 0, wide_.x)      # (the snow lies over it, thin and torn at the rim, with the needles sticking out through it and all round)
			p.mound(at + Vector3.UP * (0.10 + size * 0.03), wide_, over, size * 0.62, size * 0.50, 0.05 + size * 0.075, 5 if speck else 7 if plain else 10, 2 if plain else 3)
			for z in (0 if plain else 2): var b := spin + 1.2 + z * 2.6; p.mound(at + Vector3(cos(b), 0.24, sin(b)) * size * 0.46, over, wide_, size * 0.26, size * 0.20, 0.03 + size * 0.05, 7, 2)
			p.spray(PAD, at - Vector3.UP * 0.12, Vector3.UP + out * 0.1, Vector3(cos(a), 0, sin(a)), size * 0.36, size * 0.9, 0.0, 0.1, 1); if speck: continue
			p.spray(PAD, at - Vector3.UP * 0.12, Vector3.UP, Vector3(-sin(a), 0, cos(a)), size * 0.36, size * 0.9, 0.0, 0.1, 1)
	for z in (1 if plain else 3): var b := round_ + z * 2.1; p.heart = line[11] - Vector3.UP; p.spray(PAD, line[11] - Vector3.UP * 0.1, Vector3(cos(b) * 0.35, 1.0, sin(b) * 0.35), Vector3(-sin(b), 0, cos(b)), 0.62, 0.70, 0.1, 0.15, 1)      # (and its tip)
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
		p.cane(line, 0.052, 0.012, 5 if plain else 7, Color(0.29, 0.37, 0.16).lerp(Color(0.54, 0.49, 0.23), pow(r.randf(), 1.6)))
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


## The foot of a tree, for a trunk about 0.35 thick: what it's dropped, lying round it; blades of grass that nobody's trodden on; and a ring of snow
## (its shader has that only as high as there's snow). dress.gd puts one under every tree.
static func foot(seed_: int) -> ArrayMesh:
	var p := Pen.new(seed_ + 610, 1.0); var r := p.r; const RINGS := [[0.30, 0.02], [0.52, 0.15], [0.86, 0.20], [1.25, 0.12], [1.75, -0.10]]; const N := 11
	for k in 4: var a := TAU * k / 4.0 + r.randf_range(-0.4, 0.4); var o := Vector3(cos(a), 0, sin(a)); p.spray(LITTER, o * 0.16 + Vector3.UP * (0.030 + 0.008 * k), o, Vector3.UP, r.randf_range(1.25, 1.7), r.randf_range(1.3, 1.7), 0.02, 0.0, 2, Color(0.80, 0.66, 0.48).lerp(Color(0.62, 0.56, 0.42), r.randf()))
	for k in 16: var a := r.randf() * TAU; var q := r.randf_range(0.42, 0.95); var b := a + r.randf_range(-0.7, 0.7); p.blade(Vector3(cos(a) * q, -0.03, sin(a) * q), Vector2(cos(b), sin(b)), r.randf_range(0.16, 0.34), 0.026, r.randf_range(0.3, 0.8), 2, Color(0.115, 0.125, 0.075), Color(0.42, 0.42, 0.24))
	var first := p.v.size(); var wob := PackedFloat32Array(); for k in N: wob.append(r.randf_range(0.78, 1.22))
	for i in RINGS.size(): for k in N:
		var ang := TAU * k / N; var far: float = RINGS[i][0] * lerpf(1.0, wob[k], minf(i * 0.4, 1.0)); var o := Vector3(cos(ang), 0, sin(ang)); var tip: float = [0.6, 0.35, -0.05, -0.35, -0.3][i]
		p.point(o * far - Vector3.UP * (0.0 if i < 4 else 0.10), Vector3.UP - o * tip * -1.0, Color(0.16, [1.0, 1.0, 0.85, 0.42, 0.0][i], 1, 1), Vector2.ZERO, 2.0 + maxf(RINGS[i][1], 0.0) * lerpf(0.75, 1.3, fposmod(wob[k] * 7.0, 1.0)))
	for i in RINGS.size() - 1: for k in N: var k1 := (k + 1) % N; var x := first + i * N + k; var y := first + i * N + k1; p.idx.append_array([x, x + N, y, y, x + N, y + N])
	return p.done()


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
	for z in 3: var u := lerpf(0.18, 0.82, (z + r.randf_range(0.2, 0.8)) / 3.0) * 5.0; var k := mini(int(u), 4); var mid: Vector3 = line[k].lerp(line[k + 1], u - k); p.mound(mid + Vector3.UP * rad * 0.80, (line[k + 1] - line[k]).normalized(), Vector3.BACK, long * r.randf_range(0.18, 0.26), rad * 0.72, 0.05 + rad * 0.20, 9)      # (snow, along the top of it)
	return p.done()


## A twig that's come off a pine, lying along x: a bit of stick, snapped at one end, with the needles still on.
static func twig(seed_: int) -> ArrayMesh:
	var p := Pen.new(seed_ + 900, 400.0); var r := p.r; var long := r.randf_range(0.62, 1.05); var line := PackedVector3Array([Vector3(-long * 0.5, 0, 0)]); var way := Vector3(1, r.randf_range(-0.1, 0.1), r.randf_range(-0.15, 0.15)).normalized(); p.heart = Vector3(0, -0.5, 0)
	for i in 4: way = (way + Vector3(0, r.randf_range(-0.12, 0.12), r.randf_range(-0.2, 0.2))).normalized(); line.append(line[-1] + way * long * 0.25)
	p.wood(line, 0.034, 0.012, 6); p.cap(line[0], Vector3.LEFT, 0.036, 6)
	for q in [[1, 1.0], [2, -1.0], [2, 0.8], [3, -0.8]]: p.spray(r.randi() % 2, line[q[0]], Vector3(0.75, r.randf_range(-0.15, 0.25), q[1] * 0.75), Vector3.UP, long * r.randf_range(0.38, 0.52), long * 0.42, 0.15, 0.3, 1)
	p.spray(r.randi() % 2, line[3], way, Vector3.UP, long * 0.52, long * 0.44, 0.15, 0.3, 2); return p.done()


## The paint for something that isn't one of many: [usual] is its dice, snow, dryness and stiffness.
static func paint_one(usual := Vector4(0.5, 0.0, 0.0, 1.0)) -> ShaderMaterial: var m := paint().duplicate() as ShaderMaterial; m.set_shader_parameter("usual", usual); return m


static func stump(seed_: int) -> ArrayMesh:
	var p := Pen.new(seed_ + 450, 100.0); var r := p.r; var rad := r.randf_range(0.28, 0.46); var high := r.randf_range(0.35, 0.8); p.wood(PackedVector3Array([Vector3(0, -0.3, 0), Vector3(0, 0.06, 0), Vector3(0, high, 0)]), rad * 1.35, rad, 10); p.cap(Vector3(0, high, 0), Vector3(r.randf_range(-0.15, 0.15), 1, 0).normalized(), rad, 10)
	for k in 5: var a := TAU * (k + r.randf() * 0.6) / 5; var o := Vector3(cos(a), 0, sin(a)); p.wood(PackedVector3Array([o * rad * 0.7 + Vector3.UP * 0.28, o * rad * 1.5 + Vector3.UP * 0.08, o * rad * r.randf_range(2.2, 3.2) - Vector3.UP * 0.12]), 0.13, 0.04, 5)
	p.mound(Vector3(0, high + 0.015, 0), Vector3.RIGHT, Vector3.BACK, rad * 1.02, rad * 0.98, 0.07 + rad * 0.20, 10, 3)
	return p.done()


## A dead one, still standing.
static func snag(seed_: int) -> ArrayMesh:
	var p := Pen.new(seed_ + 490, 6.0); var r := p.r; var tall := r.randf_range(4.0, 7.5); var line := _line(Vector3(0, -0.4, 0), Vector3(0.1, 1, 0), tall, 7, r, 0.07); p.wood(line, 0.24, 0.06, 7, Color(1.15, 1.15, 1.2))
	for k in 9: var i := r.randi_range(2, 7); var a := r.randf() * TAU; var arm := _line(line[i], Vector3(cos(a), r.randf_range(-0.1, 0.6), sin(a)), r.randf_range(0.6, 1.9), 4, r, 0.2, 0.2); p.wood(arm, 0.05, 0.012, 4, Color(1.15, 1.15, 1.2)); p.spray(TWIGS, arm[2], (arm[-1] - arm[0]), Vector3.UP, 1.0, 0.9, 0.0, 0.2, 1)
	return p.done()
