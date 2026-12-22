extends RefCounted
## What people put beside a road in the mountains: lantern posts, a rail of rope or chain along the drop with ribbons and lucky padlocks on
## it, prayer flags strung across where it tops a rise or comes to a bridge, a little shrine on a bend, piled stones, steps where it's steep.
## All of it's made of the building maker's stuff, so it swings, breaks and takes the snow like everything else.
##
## Where there's snow, it's been ploughed into banks you can wade through (scripts/snow).
##
## On a road: {"beside": {"lamps": 26.0, "rail": true, "flags": 2, "shrines": 1, "cairns": 3, "banks": 5}}, or false for a bare road.

const USUAL := {"lamps": 26.0, "rail": true, "flags": 2, "shrines": 1, "cairns": 3, "banks": 5}


static func build(land, root: Node3D) -> void:
	for road in land.roads:
		var want: Variant = road.order.get("beside", {})
		if want is bool and not want: continue
		_road(land, road, USUAL.merged(want if want is Dictionary else {}, true), root)


static func _put(land, root: Node3D, name: String, key: String, draw: Callable, at: Vector3, yaw: float, kinds := 3) -> void:
	var n: Node3D = load("res://scripts/buildings/building_maker.gd").own("wayside " + key, {"place": land.place, "seed": land.seed_ % 7 + absi(hash(at)) % kinds}, draw, 90.0); n.name = name; n.add_to_group("wayside"); n.set_meta("what", name); n.position = at; n.rotation.y = yaw; root.add_child(n)


static func _road(land, road: Dictionary, want: Dictionary, root: Node3D) -> void:
	var line = road.line; var n: int = line.at.size(); var half: float = road.half; var how: PackedByteArray = road.how; var r := RandomNumberGenerator.new(); r.seed = land.seed_ * 31 + n; var used := []
	var clear := func(i: int, more: int) -> bool:                              # on the ground, with a bit either side
		for k in range(i - more, i + more + 1): if k < 0 or k >= n or how[k] != 0: return false
		return true
	var beside := func(i: int, side: float, off: float) -> Vector3: var p: Vector2 = line.at[i] + line.way(i).orthogonal() * side * (half + off); return Vector3(p.x, land.height(p.x, p.y), p.y)
	var free := func(p: Vector3, gap: float) -> bool:
		if not land.g.box().grow(-1.5).has_point(Vector2(p.x, p.z)): return false
		for q in used: if q.distance_to(p) < gap: return false
		for q in land.flats: if q.at.distance_to(Vector2(p.x, p.z)) < q.reach: return false
		return true
	# across the way: before a bridge, and where it tops a rise
	var tops := []
	for s in road.spans: if s[0] == 1: tops.append(s[1] - 4)
	for i in range(12, n - 12): if line.y[i] > line.y[i - 12] + 0.5 and line.y[i] > line.y[i + 12] + 0.5 and (tops.is_empty() or absi(i - tops[-1]) > 24): tops.append(i)
	for i in tops.slice(0, want.flags):
		if not clear.call(clampi(i, 0, n - 1), 1): continue
		var a: Vector3 = beside.call(i, 1.0, 0.9); var b: Vector3 = beside.call(i, -1.0, 0.9)
		if free.call(a, 3.0) and free.call(b, 3.0) and absf(a.y - b.y) < 2.5: var mid := (a + b) * 0.5; _put(land, root, "PrayerFlags", "flags %.1f %.1f" % [a.distance_to(b), a.y - b.y], _flags.bind(Vector2(a.x - b.x, a.z - b.z).length(), a.y - b.y), mid, atan2(-(a.z - b.z), a.x - b.x), 5); used.append(a); used.append(b)
	# one shrine, on the outside of a bend that has room for it
	var left: int = want.shrines; var order := range(8, n - 8); if left > 0: order.sort_custom(func(p, q): return absf(line.bend(p)) > absf(line.bend(q)))
	for i in order:
		if left <= 0: break
		var side := -signf(line.bend(i) + 0.001); var p: Vector3 = beside.call(i, side, 1.5)
		if not clear.call(i, 2) or not free.call(p, 6.0) or absf(p.y - line.y[i]) > 0.8: continue
		var to: Vector2 = line.at[i] - Vector2(p.x, p.z); _put(land, root, "Shrine", "shrine", _shrine, p - Vector3.UP * 0.08, atan2(to.x, to.y)); used.append(p); left -= 1
	# lamps, first one side and then the other
	if want.lamps > 0.0:
		var side := 1.0; var next: float = want.lamps * 0.4
		for i in n:
			if line.run[i] < next: continue
			for s in [side, -side]:
				var p: Vector3 = beside.call(i, s, 0.55)
				if not clear.call(i, 1) or not free.call(p, 4.0) or absf(p.y - line.y[i]) > 0.9: continue
				var to: Vector2 = line.at[i] - Vector2(p.x, p.z); _put(land, root, "Lamp", "lamp", _lamp, p - Vector3.UP * 0.1, atan2(to.x, to.y)); used.append(p); next = line.run[i] + want.lamps * r.randf_range(0.8, 1.25); side = -s; break
	# piled stones
	for k in want.cairns:
		var i := r.randi_range(4, maxi(n - 5, 4)); var p: Vector3 = beside.call(mini(i, n - 1), -1.0 if r.randf() < 0.5 else 1.0, r.randf_range(0.8, 1.6))
		if clear.call(mini(i, n - 1), 1) and free.call(p, 3.0) and absf(p.y - line.y[mini(i, n - 1)]) < 1.0: _put(land, root, "Cairn", "cairn", _cairn, p - Vector3.UP * 0.05, r.randf() * TAU, 4); used.append(p)
	# snow ploughed to the side
	if not land.g.lies.has("snow"): want.banks = 0
	for k in want.banks * 3:
		if want.banks <= 0: break
		var i := r.randi_range(6, maxi(n - 7, 6)); var side := -1.0 if r.randf() < 0.5 else 1.0; var long := r.randf_range(4.0, 6.5); var wide := r.randf_range(1.3, 1.8)
		if i >= n or not clear.call(i, 4): continue
		var p: Vector3 = beside.call(i, side, wide * 0.5 + 0.1)
		if not free.call(p, long * 0.5 + 0.9) or absf(p.y - line.y[i]) > 0.8 or land.g.read(land.g.layer("snow"), p.x, p.z) < 0.45 or absf(line.bend(i)) > 0.12: continue
		var way: Vector2 = line.way(i); var yaw := atan2(-way.y, way.x); var turn := Basis(Vector3.UP, yaw); var heap: Node3D = load("res://scripts/snow/snow.gd").bank({"size": Vector2(long, wide), "high": r.randf_range(0.45, 0.70), "seed": r.randi() % 999, "at": p, "yaw": yaw, "on": func(x: float, z: float) -> float: var q := p + turn * Vector3(x, 0, z); return land.height(q.x, q.z) - p.y - 0.01}); heap.add_to_group("wayside"); heap.set_meta("what", "Bank"); root.add_child(heap); used.append(p); want.banks -= 1
	# a rail along the drop
	if want.rail:
		for side in [1.0, -1.0]:
			var run := []
			for i in range(0, n + 2, 2):
				var falls := false
				if i < n and how[i] == 0: var a: Vector2 = line.at[i] + line.way(i).orthogonal() * side * (half + 3.2); falls = line.y[i] - land.height(a.x, a.y) > 1.9
				if falls: run.append(beside.call(i, side, 0.05)); continue
				if run.size() >= 3: _rail(land, root, run)
				run = []
	# steps where it's steep
	var i := 0
	while i < n - 1:
		var j := i
		while j < n - 1 and how[j] == 0 and absf(line.y[j + 1] - line.y[j]) > 0.21 * (line.run[j + 1] - line.run[j]): j += 1
		if j - i >= 3: _steps(land, root, road, i, j)
		i = maxi(j, i + 1)


static func _rail(land, root: Node3D, run: Array) -> void:
	for from in range(0, run.size() - 1, 8):                                     # (in lengths, so that far ones can be dropped)
		var some := run.slice(from, from + 9); if some.size() < 2: return
		var at: Vector3 = some[0]; var pts := PackedVector3Array(); for p in some: pts.append(p - at)
		_put(land, root, "Rail", "rail " + str(hash(pts)), _chain.bind(pts), at, 0.0, 5)


static func _steps(land, root: Node3D, road: Dictionary, a: int, b: int) -> void:
	var line = road.line; var from := Vector3(line.at[a].x, line.y[a], line.at[a].y); var treads := []; var long: float = line.run[b] - line.run[a]; var n := maxi(1, int(long / 0.62)); var i := a
	for k in n + 1:
		var s: float = line.run[a] + long * k / n
		while i < b and line.run[i + 1] < s: i += 1
		var where: float = i + (s - line.run[i]) / maxf(line.run[mini(i + 1, b)] - line.run[i], 0.01) if i < b else float(b); var p: Vector2 = line.spot(where); var way: Vector2 = line.way(where); treads.append([Vector3(p.x, line.level(where), p.y) - from, atan2(way.x, way.y)])
	_put(land, root, "Steps", "steps " + str(hash(treads)), _treads.bind(treads, road.half), from, 0.0, 1)


# ---------------------------------------------------------------- drawing them (buildings/shape.gd). They face +z, the road.

static func _pieces() -> GDScript: return load("res://scripts/buildings/pieces.gd")


static func _lamp(s, r, look, p) -> void:
	var tall: float = r.randf_range(2.5, 2.9); var tilt: float = r.randf_range(-0.05, 0.05)
	s.box(Vector3(0.62, 0.34, 0.62), Vector3(0, 0.10, 0), "masonry"); s.box(Vector3(0.46, 0.16, 0.46), Vector3(0, 0.33, 0), "trim_stone")
	var top := Vector3(tilt, tall, 0.0); s.tube(PackedVector3Array([Vector3(0, 0.3, 0), Vector3(tilt * 0.3, tall * 0.5, -0.02), top]), PackedFloat32Array([0.085, 0.075, 0.065]), "wood", 7)
	var tip := top + Vector3(0, 0.16, 0.82); s.tube(PackedVector3Array([top - Vector3(0, 0.32, 0), top + Vector3(0, -0.02, 0.35), tip - Vector3(0, 0.10, 0)]), 0.045, "wood", 6); s.box(Vector3(0.08, 0.08, 0.2), tip - Vector3(0, 0.08, 0.04), "red_paint")
	for q in [-1.0, 1.0]: s.quad(top + Vector3(-0.30, 0.02, 0.24 * q), top + Vector3(0.30, 0.02, 0.24 * q), top + Vector3(0.30, 0.20, 0), top + Vector3(-0.30, 0.20, 0), "roof"); s.quad(top + Vector3(-0.30, 0.20, 0), top + Vector3(0.30, 0.20, 0), top + Vector3(0.30, 0.02, 0.24 * q), top + Vector3(-0.30, 0.02, 0.24 * q), "roof")
	if p.snow > 0.15: s.cushion(Vector2(0.62, 0.42), top + Vector3(0, 0.15, 0), 0.07 + 0.10 * p.snow)
	var was: Transform3D = s.at; s.at = was * Transform3D(Basis.IDENTITY, tip - Vector3(0, 0.14, 0)); s.hang(0.0, 0.0, 0.8); s.loosen("lantern"); _pieces()._hanging_round_lantern(s, Vector3.ONE, r, look.merged({"lantern": "red_lantern" if r.randf() < 0.4 else "lantern"}, true)); s.fixed(); s.unhang(); s.at = was
	s.lamp(tip - Vector3(0, 0.6, 0)); s.solid(Vector3(0.5, 0.45, 0.5), Vector3(0, 0.2, 0)); s.solid(Vector3(0.18, tall, 0.18), Vector3(0, tall * 0.5, 0))


static func _flags(s, r, look, p, wide: float, rise: float) -> void:
	for e in [-1.0, 1.0]:
		var foot := Vector3(e * wide * 0.5, e * rise * 0.5, 0); s.tube(PackedVector3Array([foot - Vector3(0, 0.4, 0), foot + Vector3(-e * 0.03, 1.8, 0), foot + Vector3(e * 0.05, 3.7, 0)]), PackedFloat32Array([0.095, 0.08, 0.06]), "wood", 7); s.solid(Vector3(0.2, 3.6, 0.2), foot + Vector3(0, 1.8, 0))
		for k in 5: var a: float = TAU * k / 5.0 + e; _stone(s, r, foot + Vector3(cos(a) * 0.24, 0.02, sin(a) * 0.24), r.randf_range(0.24, 0.36))
		if p.snow > 0.15: s.cushion(Vector2(0.2, 0.2), foot + Vector3(e * 0.05, 3.7, 0), 0.10)
	var was: Transform3D = s.at
	for k in 2: s.at = was * Transform3D(Basis.IDENTITY, Vector3(0, 3.5 - 0.75 * k, 0.06 * k)); _pieces()._strung_prayer_flags(s, Vector3(wide, 0.35 + 0.12 * k, rise), r, look)
	s.unhang(); s.at = was


static func _shrine(s, r, look, p) -> void:
	for k in 7: var a := TAU * k / 7.0; _stone(s, r, Vector3(cos(a) * 0.72, 0.02, sin(a) * 0.55), r.randf_range(0.3, 0.5))
	s.box(Vector3(1.25, 0.5, 0.95), Vector3(0, 0.16, 0), "masonry"); s.box(Vector3(1.4, 0.12, 1.1), Vector3(0, 0.46, 0), "trim_stone")
	for e in [-1.0, 1.0]: s.box(Vector3(0.14, 0.82, 0.6), Vector3(e * 0.42, 0.92, -0.06), "trim_stone")
	s.box(Vector3(0.9, 0.82, 0.1), Vector3(0, 0.92, -0.34), "trim_stone"); s.box(Vector3(1.0, 0.1, 0.76), Vector3(0, 1.36, -0.04), "wood")
	for q in [-1.0, 1.0]:
		var a: Vector3 = Vector3(-0.68, 1.36, 0.56 * q); var b: Vector3 = Vector3(0.68, 1.36, 0.56 * q); var c: Vector3 = Vector3(0.56, 1.74, 0); var d: Vector3 = Vector3(-0.56, 1.74, 0); s.quad(a, b, c, d, "roof"); s.quad(d, c, b, a, "roof")
	s.beam(Vector3(-0.62, 1.76, 0), Vector3(0.62, 1.76, 0), 0.10, 0.10, "ridge")
	if p.snow > 0.15: s.cushion(Vector2(1.3, 0.9), Vector3(0, 1.62, 0), 0.10 + 0.16 * p.snow); s.cushion(Vector2(0.4, 0.2), Vector3(-0.5, 0.52, 0.42), 0.08)
	# whoever it's for: a goat, sat down, in bronze; a honey jar and a bowl in front, and a candle
	s.turned(PackedVector2Array([Vector2(0, 0), Vector2(0.17, 0.01), Vector2(0.19, 0.10), Vector2(0.13, 0.26), Vector2(0.07, 0.36), Vector2(0, 0.38)]), Vector3(0, 0.52, -0.12), "bronze", 10); s.turned(PackedVector2Array([Vector2(0, 0), Vector2(0.075, 0.03), Vector2(0.085, 0.10), Vector2(0.05, 0.17), Vector2(0, 0.19)]), Vector3(0, 0.86, -0.09), "bronze", 9); s.box(Vector3(0.07, 0.06, 0.12), Vector3(0, 0.92, 0.01), "bronze")
	for e in [-1.0, 1.0]: s.tube(PackedVector3Array([Vector3(e * 0.035, 1.02, -0.10), Vector3(e * 0.08, 1.12, -0.14), Vector3(e * 0.12, 1.13, -0.23)]), PackedFloat32Array([0.022, 0.016, 0.004]), "bronze", 5)
	s.loosen("clay"); s.turned(PackedVector2Array([Vector2(0, 0), Vector2(0.09, 0.0), Vector2(0.12, 0.09), Vector2(0.10, 0.18), Vector2(0.06, 0.20), Vector2(0.07, 0.23), Vector2(0, 0.23)]), Vector3(0.36, 0.52, 0.34), "honey", 10); s.fixed(); s.loosen("clay"); s.turned(PackedVector2Array([Vector2(0, 0), Vector2(0.05, 0.0), Vector2(0.10, 0.06), Vector2(0.085, 0.06), Vector2(0, 0.02)]), Vector3(-0.05, 0.52, 0.38), "cream", 10); s.fixed()
	for x in [-0.30, -0.22]: s.post(Vector3(x, 0.52, 0.30), 0.13 + 0.05 * r.randf(), 0.022, "red_paint", 6); s.turned(PackedVector2Array([Vector2(0, 0), Vector2(0.012, 0.015), Vector2(0, 0.05)]), Vector3(x, 0.68, 0.30), "lantern", 5)
	s.lamp(Vector3(-0.2, 0.95, 0.45)); s.solid(Vector3(1.3, 1.7, 1.0), Vector3(0, 0.85, 0))


static func _cairn(s, r, _look, p) -> void:
	var y := 0.0; var wide: float = r.randf_range(0.42, 0.6); var off := Vector2.ZERO
	for k in 7: var a := TAU * k / 7.0; _stone(s, r, Vector3(cos(a) * wide * 0.8, 0.02, sin(a) * wide * 0.8), r.randf_range(0.26, 0.40))
	for k in r.randi_range(4, 6): var tall: float = wide * r.randf_range(0.34, 0.5); off += Vector2(r.randf_range(-0.05, 0.05), r.randf_range(-0.05, 0.05)); s.loosen("clay"); s.turned(PackedVector2Array([Vector2(0, 0), Vector2(wide * 0.38, 0.01), Vector2(wide * 0.52, tall * 0.45), Vector2(wide * 0.36, tall * 0.95), Vector2(0, tall)]), Vector3(off.x, y, off.y), ["stone", "trim_stone"][k % 2], 8); s.fixed(); y += tall * 0.94; wide *= r.randf_range(0.70, 0.86)
	if p.snow > 0.15: s.cushion(Vector2(wide, wide), Vector3(off.x, y - 0.02, off.y), 0.07)
	s.solid(Vector3(0.6, y, 0.6), Vector3(0, y * 0.5, 0))


static func _stone(s, r, at: Vector3, size: float) -> void:
	s.turned(PackedVector2Array([Vector2(size * 0.42, -0.12), Vector2(size * 0.5, size * 0.18), Vector2(size * 0.34, size * 0.42), Vector2(0, size * 0.48)]), at, "trim_stone" if r.randf() < 0.5 else "stone", 6)


## Stone posts with a chain between, red ribbons on it, and the padlocks couples leave.
static func _chain(s, r, _look, p, pts: PackedVector3Array) -> void:
	for i in pts.size():
		var a := pts[i]; s.box(Vector3(0.20, 1.25, 0.20), a + Vector3(0, 0.38, 0), "trim_stone"); s.turned(PackedVector2Array([Vector2(0.10, 0), Vector2(0.14, 0.05), Vector2(0.11, 0.14), Vector2(0, 0.19)]), a + Vector3(0, 1.0, 0), "trim_stone", 8); s.solid(Vector3(0.24, 1.2, 0.24), a + Vector3(0, 0.5, 0))
		if p.snow > 0.15: s.cushion(Vector2(0.24, 0.24), a + Vector3(0, 1.15, 0), 0.05 + 0.08 * p.snow)
		if i == pts.size() - 1: break
		var b := pts[i + 1]
		for h in [0.50, 0.88]:
			var last := a + Vector3(0, h, 0); var links := 6 if not s.low else 2
			for k in range(1, links + 1):
				var u := float(k) / links; var q := a.lerp(b, u) + Vector3(0, h - 0.62 * u * (1.0 - u), 0); s.hang(last.y, 1.2 * u * (1.0 - u), 0.2); s.tube(PackedVector3Array([last, q]), 0.022, "dark", 4)
				if not s.low and k < links and h > 0.6:
					var luck: float = r.randf()
					if luck < 0.34: s.hang(q.y, 1.2 * u * (1.0 - u), 1.4); var side := (b - a).normalized() * 0.035; var long: float = r.randf_range(0.22, 0.42); s.quad(q - side, q + side, q + side * 1.2 - Vector3(0, long, 0.03), q - side * 0.8 - Vector3(0, long, 0.03), "red_paint"); s.quad(q + side, q - side, q - side * 0.8 - Vector3(0, long, 0.03), q + side * 1.2 - Vector3(0, long, 0.03), "red_paint")
					elif luck < 0.62: s.box(Vector3(0.055, 0.065, 0.028), q - Vector3(0, 0.06, 0), "gold")
				last = q
			s.unhang()
		var turn := Transform3D(Basis(Vector3.UP, atan2(b.x - a.x, b.z - a.z)), (a + b) * 0.5); var was: Transform3D = s.at; s.at = was * turn; s.solid(Vector3(0.10, 0.9 + absf(b.y - a.y), Vector2(b.x - a.x, b.z - a.z).length()), Vector3(0, 0.5, 0)); s.at = was


static func _treads(s, r, _look, p, treads: Array, half: float) -> void:
	var was: Transform3D = s.at
	for q in treads:
		s.at = was * Transform3D(Basis(Vector3.UP, q[1]), q[0]); var x := -half * 0.82
		while x < half * 0.7: var w: float = minf(r.randf_range(0.7, 1.4), half * 0.82 - x); s.box(Vector3(w - 0.03, 0.46, 0.62), Vector3(x + w * 0.5, -0.15 + r.randf_range(-0.015, 0.015), r.randf_range(-0.02, 0.02)), "trim_stone" if r.randf() < 0.6 else "stone"); x += w
		if p.snow > 0.3: for e in [-1.0, 1.0]: s.cushion(Vector2(half * 0.45, 0.6), Vector3(e * half * 0.62, 0.05, 0), 0.05 + 0.05 * r.randf())
	s.at = was
