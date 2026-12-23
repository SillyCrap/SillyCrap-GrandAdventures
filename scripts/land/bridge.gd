extends RefCounted
## The bridge a road takes over water or a drop. It follows the road, bends and all: stone arches on piers with a low wall each side,
## timber on trestles, or ropes if it's a long way for a small track. {"bridge": "stone" | "wood" | "rope"} on the road picks one.

const SPAN := 8.5                         # metres from pier to pier, about


static func build(land, b: Dictionary, root: Node3D) -> void:
	var line = b.road.line; var wide: float = b.wide + 0.5; var pts := PackedVector3Array(); var from := Vector3(line.at[b.from].x, line.y[b.from], line.at[b.from].y)
	for i in range(b.from, b.to + 1): pts.append(Vector3(line.at[i].x, line.y[i], line.at[i].y) - from)
	var long: float = line.run[b.to] - line.run[b.from]; var kind: String = b.kind; var deepest := 0.0; for p in pts: deepest = maxf(deepest, p.y + from.y - land.height(p.x + from.x, p.z + from.z))
	if kind == "": kind = "rope" if b.road.kind == "track" and long > 18.0 else "wood" if b.road.kind == "track" or long < 7.0 else "stone"
	if kind == "rope":
		var rope = load("res://scripts/props/rope_bridge.gd").new().build(from + pts[0], from + pts[-1], wide * 0.36); root.add_child(rope); return
	var piers := maxi(1, roundi(long / SPAN)); var feet := PackedFloat32Array(); var at := PackedInt32Array(); at.append(0)
	for k in range(1, piers): at.append(roundi(float(k) / piers * (pts.size() - 1)))
	at.append(pts.size() - 1); for i in at: feet.append(minf(land.height(pts[i].x + from.x, pts[i].z + from.z) - from.y, pts[i].y - 0.6))
	var order := {"place": land.place, "seed": land.seed_ + b.from}; var draw := _stone if kind == "stone" else _wood
	var ends := []                                                               # the ground just off each end, so the way onto it isn't a line across the road
	for e in 2:
		var p := pts[0] if e == 0 else pts[-1]; var way := (pts[0] - pts[1]) if e == 0 else (pts[-1] - pts[-2]); way.y = 0.0; way = way.normalized(); var out := PackedVector3Array()
		for i in 8: var q: Vector3 = p + way * i * 0.36; q.y = lerpf(p.y, land.height(q.x + from.x, q.z + from.z) - from.y, smoothstep(0.0, 2.0, float(i))); out.append(q)
		ends.append(out)
	var maker = load("res://scripts/buildings/building_maker.gd"); var node: Node3D = maker.own("bridge %s %s" % [kind, var_to_str(from) + str(hash(pts))], order, draw.bind(pts, at, feet, wide, ends), 130.0); node.name = "Bridge"; node.position = from; root.add_child(node); b["node"] = node


static func _side(pts: PackedVector3Array, i: int) -> Vector3:
	var way := pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]; way.y = 0.0; return way.normalized().cross(Vector3.UP)


static func _stone(s, r, _look, p, pts: PackedVector3Array, at: PackedInt32Array, feet: PackedFloat32Array, wide: float, ends: Array) -> void:
	var half := wide * 0.5; var deck := []; var under := []; var left := []; var right := []; const THICK := 0.62
	for i in pts.size(): var q := _side(pts, i); deck.append([pts[i] - q * half, pts[i] - q * half * 0.4 + Vector3.UP * 0.05, pts[i] + q * half * 0.4 + Vector3.UP * 0.05, pts[i] + q * half])
	for row in deck: for i in row.size(): row[i] -= Vector3.UP * 0.09
	s.sheet(deck, "stone"); _slabs(s, r, pts, half - 0.30); _onto(s, r, ends, half - 0.30, "flag")
	for k in at.size() - 1:                                                     # an arch from each pier to the next
		var a := at[k]; var b := at[k + 1]; var rise := clampf(pts[a].distance_to(pts[b]) * 0.42, 0.6, 4.2); var n := maxi(b - a, 1) * 2; var soffit := []; var faces := [[], []]
		for j in n + 1:
			var u := float(j) / n; var f := a + (b - a) * u; var i := mini(int(f), pts.size() - 2); var c := pts[i].lerp(pts[i + 1], f - i); var q := _side(pts, roundi(f)); var top := c.y - THICK; var foot := maxf(top - rise, maxf(feet[k], feet[k + 1]) - 0.4); var arch := foot + (top - foot) * sqrt(maxf(1.0 - pow(absf(2.0 * u - 1.0), 2.2), 0.0)); var low := Vector3(c.x, arch, c.z)
			soffit.append([low + q * (half - 0.05), low - q * (half - 0.05)])
			for e in 2: var o := q * (half if e else -half); faces[e].append([Vector3(c.x, c.y - 0.02, c.z) + o, Vector3(c.x, lerpf(c.y, arch, 0.4), c.z) + o, low + o])
		s.sheet(soffit, "stone"); s.sheet(faces[0], "stone"); s.sheet(faces[1], "stone", true)
		for e in [-1.0, 1.0]:                                                    # a ring of cut stones round the arch
			for j in n: var u0 := soffit[j][0 if e > 0 else 1] as Vector3; var u1 := soffit[j + 1][0 if e > 0 else 1] as Vector3; var o: Vector3 = _side(pts, a + (b - a) * j / n) * e * 0.10; s.beam(u0 + o + Vector3.UP * 0.12, u1 + o + Vector3.UP * 0.12, 0.26, 0.34, "trim_stone")
	for k in at.size():
		var i := at[k]; var q := _side(pts, i); var way := Vector3.UP.cross(q); var turn := Basis(q, Vector3.UP, -way.normalized()) if way.length() > 0.1 else Basis.IDENTITY; var top: float = pts[i].y - THICK; var low := feet[k] - 1.6
		if k > 0 and k < at.size() - 1:
			var high := top - low; s.box(Vector3(wide + 0.3, high, 1.7), Vector3(pts[i].x, low + high * 0.5, pts[i].z), "stone", turn); s.box(Vector3(wide + 0.7, 0.34, 2.1), Vector3(pts[i].x, clampf(top - minf(high * 0.4, 3.0), low, top), pts[i].z), "trim_stone", turn); s.solid(Vector3(1.7, high, 1.7), Vector3(pts[i].x, low + high * 0.5, pts[i].z))
		else: var high := top - low + 0.4; s.box(Vector3(wide + 0.5, high, 2.2), Vector3(pts[i].x, low + high * 0.5, pts[i].z), "stone", turn)
	_walls(s, r, pts, half, "stone", p)


static func _wood(s, r, _look, p, pts: PackedVector3Array, at: PackedInt32Array, feet: PackedFloat32Array, wide: float, ends: Array) -> void:
	var half := wide * 0.5; var long := 0.0; var next := 0.0
	for i in pts.size() - 1:                                                    # planks, no two quite alike
		var step := pts[i].distance_to(pts[i + 1])
		while next < long + step: var c := pts[i].lerp(pts[i + 1], (next - long) / step); var q: Vector3 = _side(pts, i) * (half + r.randf_range(-0.10, 0.12)); var sag: Vector3 = Vector3.UP * r.randf_range(-0.07, -0.03); s.beam(c - q + sag, c + q + sag, 0.31, 0.09, "floor"); next += 0.34
		long += step
		for e in [-0.38, 0.38]: s.beam(pts[i] + _side(pts, i) * e * wide + Vector3.DOWN * 0.24, pts[i + 1] + _side(pts, i + 1) * e * wide + Vector3.DOWN * 0.24, 0.22, 0.30, "under")
	if p.snow > 0.3:                                                             # (trodden snow down the middle)
		var path := []
		for i in pts.size(): var q := _side(pts, i); var a: float = half * r.randf_range(0.62, 0.86); var b: float = half * r.randf_range(0.62, 0.86); path.append([pts[i] - q * a - Vector3.UP * 0.02, pts[i] - q * a * 0.5 + Vector3.UP * 0.045, pts[i] + q * b * 0.5 + Vector3.UP * 0.045, pts[i] + q * b - Vector3.UP * 0.02])
		for e in [0, path.size() - 1]:                                              # (it doesn't stop dead: it thins out, and there's bare board before the ground)
			var mid: Vector3 = (path[e][1] + path[e][2]) * 0.5; for i in 4: path[e][i] = mid.lerp(path[e][i], 0.45) - Vector3.UP * 0.12
		s.sheet(path, "packed")
	_onto(s, r, ends, half - 0.15, "floor")
	for k in at.size():
		var i := at[k]; var q := _side(pts, i)
		for e in [-1.0, 1.0]:
			var foot: Vector3 = pts[i] + q * e * half * 1.18; foot.y = feet[k] - 1.0; s.beam(foot, pts[i] + q * e * half * 0.8 + Vector3.DOWN * 0.3, 0.26, 0.26, "bark")
		s.beam(pts[i] - q * half * 1.05 + Vector3.DOWN * 0.42, pts[i] + q * half * 1.05 + Vector3.DOWN * 0.42, 0.24, 0.26, "under")
		if pts[i].y - feet[k] > 2.2: s.beam(pts[i] - q * half * 1.05 + Vector3.DOWN * (pts[i].y - feet[k]) * 0.75, pts[i] + q * half * 0.9 + Vector3.DOWN * 0.5, 0.14, 0.16, "under")
	_walls(s, r, pts, half, "wood", p)


## What a stone one's paved with: rows of slabs, broken in different places, each a little up or down from the next.
static func _slabs(s, r: RandomNumberGenerator, pts: PackedVector3Array, half: float) -> void:
	for i in pts.size() - 1:
		var many := maxi(1, roundi(pts[i].distance_to(pts[i + 1]) / 0.62))
		for j in many: _row(s, r, pts[i].lerp(pts[i + 1], float(j) / many), pts[i].lerp(pts[i + 1], (j + 1.0) / many), _side(pts, i), half, "flag", 0.0)


static func _row(s, r: RandomNumberGenerator, a: Vector3, b: Vector3, side: Vector3, half: float, finish: String, gone: float) -> void:
	var x := -half; var way := (b - a).normalized() * 0.013
	while x < half - 0.02:
		var w := minf(r.randf_range(0.5, 0.95), half - x); if half - x - w < 0.3: w = half - x
		s.another(); var at := side * (x + w * 0.5) + Vector3.UP * (r.randf_range(-0.06, -0.035) - gone * r.randf_range(0.0, 0.06)); x += w
		if r.randf() < gone: continue
		s.beam(a + way + at, b - way + at, w - 0.024, 0.14, finish)


## The last bit of road before it: a few more rows of the same, fewer and further sunk in the ground the further off they are.
static func _onto(s, r: RandomNumberGenerator, ends: Array, half: float, finish: String) -> void:
	for out in ends:
		var side: Vector3 = (out[1] - out[0] as Vector3).normalized().cross(Vector3.UP); side.y = 0.0; side = side.normalized(); var rows := 6 if finish == "flag" else 2
		for i in rows: _row(s, r, out[i], out[i + 1], side, half * (1.0 - 0.05 * i) + r.randf_range(-0.12, 0.12), finish, clampf(0.16 * i - 0.05, 0.0, 0.85))


## The deck to walk on, and what stops you walking off it.
static func _walls(s, r, pts: PackedVector3Array, half: float, kind: String, p) -> void:
	var i := 0
	while i < pts.size() - 1:
		var j := mini(i + 2, pts.size() - 1); var way := (pts[j] - pts[i]).normalized(); s.ramp(pts[i] - way * (0.3 if i == 0 else 0.0) - Vector3.UP * 0.02, pts[j] + way * (0.3 if j == pts.size() - 1 else 0.0) - Vector3.UP * 0.02, half * 2.0)          # (they meet edge to edge: over the hump of a bridge, one that ran on past would be a kerb to trip over)
		for e in [-1.0, 1.0]:
			var a: Vector3 = pts[i] + _side(pts, i) * e * (half - 0.16); var b: Vector3 = pts[j] + _side(pts, j) * e * (half - 0.16)
			if kind == "stone":
				s.beam(a + Vector3.UP * 0.42, b + Vector3.UP * 0.42, 0.30, 0.62, "stone"); s.beam(a + Vector3.UP * 0.80, b + Vector3.UP * 0.80, 0.42, 0.16, "trim_stone"); s.box(Vector3(0.42, 1.15, 0.42), a + Vector3.UP * 0.56, "stone"); s.turned(PackedVector2Array([Vector2(0.15, 0.0), Vector2(0.13, 0.05), Vector2(0.19, 0.10), Vector2(0.215, 0.18), Vector2(0.20, 0.26), Vector2(0.14, 0.35), Vector2(0.05, 0.42), Vector2(0.0, 0.45)]), a + Vector3.UP * 1.12, "trim_stone", 12)
				if p.snow > 0.2: s.cushion(Vector2(0.34, a.distance_to(b)), (a + b) * 0.5 + Vector3.UP * 0.88, 0.05 + 0.12 * p.snow, Basis.looking_at((b - a).normalized()))
			else:
				s.post(a - Vector3.UP * 0.1, 1.25, 0.09, "wood", 7); for h in [0.55, 1.02]: s.beam(a + Vector3.UP * h, b + Vector3.UP * (h + r.randf_range(-0.03, 0.03)), 0.09, 0.11, "wood")
			s.ramp(a + Vector3.UP * 1.0, b + Vector3.UP * 1.0, 0.4)
			s.solid(Vector3(0.36, 1.1, 0.36), a + Vector3.UP * 0.55)
		i = j
