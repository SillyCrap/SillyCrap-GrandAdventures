extends RefCounted
## What people put beside a road in the mountains: lantern posts, a rail of rope or chain along the drop with ribbons and lucky padlocks on
## it, prayer flags strung across where it tops a rise or comes to a bridge, a little shrine on a bend, piled stones, steps where it's steep.
## All of it's made of the building maker's stuff, so it swings, breaks and takes the snow like everything else.
##
## Where there's snow, it's been ploughed into banks you can wade through (scripts/snow).
##
## On a road: {"beside": {"lamps": 26.0, "rail": true, "flags": 2, "shrines": 1, "cairns": 3, "banks": 5}}, or false for a bare road.

const USUAL := {"lamps": 26.0, "rail": true, "flags": 2, "shrines": 1, "cairns": 3, "banks": 5, "kerb": 0.5, "steps": 0.21}      # (kerb: how much of its edge has stones along it; steps: how steep it is, metres up to a metre along, before there are steps in it)


static func build(land, root: Node3D) -> void:
	for road in land.roads:
		var want: Variant = road.order.get("beside", {})
		if want is bool and not want: continue
		_road(land, road, USUAL.merged(want if want is Dictionary else {}, true), root)


## How white things are at a spot: the land's own snow, or the weather's (climate.gd) where the land goes by that.
static func white_at(land, x: float, y: float, z: float) -> float: return 0.72 * load("res://scripts/land/climate.gd").cold(x, z, y) if land.order.get("climate", false) else float(land.place.get("snow", 0.0))


static func _place(land, at: Vector3) -> Dictionary:
	if not land.order.get("climate", false): return land.place
	var out: Dictionary = land.place.duplicate(); out["snow"] = snappedf(white_at(land, at.x, at.y, at.z), 0.24); return out


static func _put(land, root: Node3D, name: String, key: String, draw: Callable, at: Vector3, yaw: float, kinds := 3) -> void:
	var n: Node3D = load("res://scripts/buildings/building_maker.gd").own("wayside " + key, {"place": _place(land, at), "seed": land.seed_ % 7 + absi(hash(at)) % kinds}, draw, 90.0); n.name = name; n.add_to_group("wayside"); n.set_meta("what", name); n.position = at; n.rotation.y = yaw; root.add_child(n)


static func _road(land, road: Dictionary, want: Dictionary, root: Node3D) -> void:
	var line = road.line; var n: int = line.at.size(); var half: float = road.half; var how: PackedByteArray = road.how; var r := RandomNumberGenerator.new(); r.seed = land.seed_ * 31 + n; var used := []
	var clear := func(i: int, more: int) -> bool:                              # on the ground, with a bit either side
		for k in range(i - more, i + more + 1): if k < 0 or k >= n or how[k] != 0: return false
		return true
	var beside := func(i: int, side: float, off: float) -> Vector3: var p: Vector2 = line.at[i] + line.way(i).orthogonal() * side * (half + off); return Vector3(p.x, land.height(p.x, p.y), p.y)
	var free := func(p: Vector3, gap: float) -> bool:
		if not land.g.box().grow(-1.5).has_point(Vector2(p.x, p.z)): return false
		for q in land.order.get("clear", []): if q[0].distance_to(Vector2(p.x, p.z)) < q[1]: return false      # (somewhere you turn off, say)
		for q in used: if q.distance_to(p) < gap: return false
		for q in land.flats: if q.at.distance_to(Vector2(p.x, p.z)) < q.reach: return false
		for other in land.roads: if other != road and _on(other, p): return false      # (not in the middle of somebody else's road)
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
	if want.get("kerb", 0.5) > 0.0 and road.kind != "stairs": _kerb(land, root, road, want.kerb)
	# steps where it's steep
	var i := 0; var smooth: Array = want.get("no_steps", [])
	while i < n - 1:
		var j := i
		while j < n - 1 and how[j] == 0 and not smooth.any(func(r): return r.has_point(Vector2(line.at[j].x, line.at[j].y))) and absf(line.y[j + 1] - line.y[j]) > want.get("steps", 0.21) * (line.run[j + 1] - line.run[j]): j += 1
		if j - i >= 3: _steps(land, root, road, i, j)
		i = maxi(j, i + 1)


static func _on(road: Dictionary, p: Vector3) -> bool:
	var at := Vector2(p.x, p.z)
	for q in road.line.at: if at.distance_squared_to(Vector2(q.x, q.y)) < pow(road.half + 0.5, 2.0): return true
	return false


static func _rail(land, root: Node3D, run: Array) -> void:
	for from in range(0, run.size() - 1, 8):                                     # (in lengths, so that far ones can be dropped)
		var some := run.slice(from, from + 9); if some.size() < 2: return
		var at: Vector3 = some[0]; var pts := PackedVector3Array(); for p in some: pts.append(p - at)
		_put(land, root, "Rail", "rail " + str(hash(pts)), _chain.bind(pts), at, 0.0, 5)


## Real stairs: you climb the blocks, not a ramp underneath them.
static func _steps(land, root: Node3D, road: Dictionary, a: int, b: int) -> void:
	var line = road.line; var due := PackedFloat32Array([0.0])      # (how many steps it takes to get to each point: more to a metre where it's steep, so none's too high to step up)
	for k in range(a, b): var on: float = line.run[k + 1] - line.run[k]; due.append(due[-1] + maxf(on / 0.66, absf(line.y[k + 1] - line.y[k]) / 0.27))
	var n := maxi(1, ceili(due[-1])); var i := a; var r := RandomNumberGenerator.new(); r.seed = land.seed_ * 131 + a
	var body := StaticBody3D.new(); body.name = "Steps"; body.add_to_group("wayside"); body.add_to_group("land"); body.set_meta("what", "Steps"); var from := Vector3(line.at[a].x, line.y[a], line.at[a].y); body.position = from; root.add_child(body); var box := BoxShape3D.new(); var wide: float = float(road.order.beside.get("step", road.half * 1.76)) if road.order.get("beside") is Dictionary else road.half * 1.76; box.size = Vector3(wide, 0.5, 0.86); var lots := [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]; var last := -1
	for k in n + 1:
		var s: float = due[-1] * k / n
		while i < b and due[i + 1 - a] < s: i += 1
		var where: float = i + (s - due[i - a]) / maxf(due[mini(i + 1, b) - a] - due[i - a], 0.001) if i < b else float(b); var p: Vector2 = line.spot(where); var way: Vector2 = line.way(where); var up: float = line.level(minf(where + 0.4, b)) - line.level(maxf(where - 0.4, a))
		var at := Transform3D(Basis(Vector3.UP, atan2(way.x, way.y) + (PI if up > 0.0 else 0.0)), Vector3(p.x, line.level(where) + minf(absf(up) * 0.6, 0.27) * 0.5 + 0.10, p.y) - from); var hard := CollisionShape3D.new(); hard.shape = box; hard.transform = at * Transform3D(Basis.IDENTITY, Vector3(0, -0.25, 0)); body.add_child(hard)
		var sort := (last + r.randi_range(1, 2)) % 3; last = sort; if r.randf() < 0.5: at.basis = at.basis * Basis(Vector3.UP, PI)
		var q := at.basis; lots[sort].append_array(PackedFloat32Array([q.x.x, q.y.x, q.z.x, at.origin.x, q.x.y, q.y.y, q.z.y, at.origin.y, q.x.z, q.y.z, q.z.z, at.origin.z, 1.0, 1.0, 1.0, 1.0, r.randf(), white_at(land, p.x, line.level(where), p.y) * r.randf_range(0.22, 0.62), 0.25 * land.place.get("wet", 0.0), 0.5 * land.place.get("green", 0.0) - r.randf_range(0.50, 0.85)]))      # (trodden: moss only in patches)
	for q in 3: _stones(land, body, ["step", wide], lots[q], q, 26.0, 110.0)


## Stones along the edge of a road, in runs, with gaps where they've gone missing.
static func _kerb(land, root: Node3D, road: Dictionary, much: float) -> void:
	var line = road.line; var n: int = line.at.size(); var r := RandomNumberGenerator.new(); r.seed = land.seed_ * 77 + n; var lots := {}
	for side in [-1.0, 1.0]:
		var s := 0.6
		while s < line.long() - 0.6:
			var i := 0; i = clampi(line.run.bsearch(s) - 1, 0, n - 2); var where: float = i + clampf((s - line.run[i]) / maxf(line.run[i + 1] - line.run[i], 0.01), 0.0, 1.0); s += r.randf_range(0.75, 1.25)
			if road.how[i] != 0 or road.how[i + 1] != 0 or land.noise.get_noise_2d(s * 2.3 + side * 90.0, 7.0) * 0.9 + 0.5 > much: continue
			var way: Vector2 = line.way(where); var p: Vector2 = line.spot(where) + way.orthogonal() * side * (road.half + r.randf_range(0.0, 0.22)); var y: float = land.height(p.x, p.y)
			if not land.g.box().grow(-1.0).has_point(p) or absf(y - line.level(where)) > 0.5: continue
			var big := r.randf_range(0.7, 1.15); var q := Basis(Vector3.UP, atan2(-way.y, way.x) + r.randf_range(-0.25, 0.25)).scaled(Vector3.ONE * big); var key := Vector2i(i / 36, r.randi() % 4)
			if not lots.has(key): lots[key] = PackedFloat32Array()
			lots[key].append_array(PackedFloat32Array([q.x.x, q.y.x, q.z.x, p.x, q.x.y, q.y.y, q.z.y, y, q.x.z, q.y.z, q.z.z, p.y, 1.0, 1.0, 1.0, 1.0, r.randf(), white_at(land, p.x, y, p.y) * r.randf_range(0.5, 1.0), 0.2 * land.place.get("wet", 0.0), 0.6 * land.place.get("green", 0.0)]))
	for key in lots: _stones(land, root, ["kerb"], lots[key], key.y, 16.0, 70.0)


static func _stones(land, root: Node3D, what: Array, lot: PackedFloat32Array, sort: int, swap: float, far: float) -> void:
	if lot.is_empty(): return
	var R = load("res://scripts/land/rocks.gd"); var D = load("res://scripts/land/dress.gd"); var F = load("res://scripts/visual/how_fine.gd"); swap = F.swap(swap, 9.0); var near: MultiMeshInstance3D; var middle := Vector3.ZERO; var many := lot.size() / 20
	for k in many: middle += Vector3(lot[k * 20 + 3], lot[k * 20 + 7], lot[k * 20 + 11]) / many
	for k in many: lot[k * 20 + 3] -= middle.x; lot[k * 20 + 7] -= middle.y; lot[k * 20 + 11] -= middle.z      # (it's how far off its middle is that decides which one you see)
	for plain in [false, true]:
		var key := str(what, sort, plain)
		if not _made.has(key): _made[key] = R.step(sort, what[1], plain) if what[0] == "step" else R.call(what[0], sort, plain)
		var m := MultiMeshInstance3D.new(); m.multimesh = D.many(_made[key], lot); m.material_override = R.paint(land.place, land.order.get("stone", Color.WHITE), land.order.get("climate", false)); m.position = middle; m.name = what[0].capitalize(); m.set_meta(&"kind", m.name); root.add_child(m)
		if not plain: m.visibility_range_end = swap; near = m; continue
		m.visibility_range_begin = swap; m.visibility_range_end = far; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var shade = F.shade(near, m.multimesh)
		if shade: root.add_child(shade)
		var bounds:AABB=F.multimesh_lod_bounds([near.multimesh.mesh,m.multimesh.mesh],lot)
		F.align_lod_bounds([near,m] if shade==null else [near,m,shade],bounds)

static var _made := {}


# ---------------------------------------------------------------- drawing them (buildings/shape.gd). They face +z, the road.

static func _pieces() -> GDScript: return load("res://scripts/buildings/pieces.gd")


static func _lamp(s, r, look, p) -> void:
	var tall: float = r.randf_range(2.5, 2.9); var tilt: float = r.randf_range(-0.05, 0.05)
	s.box(Vector3(0.44, 1.10, 0.44), Vector3(0, -0.32, 0), "rubble"); s.box(Vector3(0.36, 0.12, 0.36), Vector3(0, 0.28, 0), "quoin")
	for k in 6: var a: float = TAU * (k + r.randf_range(-0.25, 0.25)) / 6.0; _stone(s, r, Vector3(cos(a) * 0.36, r.randf_range(-0.10, 0.02), sin(a) * 0.36), r.randf_range(0.30, 0.44))      # (field stones packed round its foot, so it's at home on a slope as well)
	var top := Vector3(tilt, tall, 0.0); s.tube(PackedVector3Array([Vector3(0, 0.3, 0), Vector3(tilt * 0.3, tall * 0.5, -0.02), top]), PackedFloat32Array([0.085, 0.075, 0.065]), "wood", 7)
	var tip := top + Vector3(0, 0.16, 0.82); s.tube(PackedVector3Array([top - Vector3(0, 0.32, 0), top + Vector3(0, -0.02, 0.35), tip - Vector3(0, 0.10, 0)]), 0.045, "wood", 6); s.box(Vector3(0.08, 0.08, 0.2), tip - Vector3(0, 0.08, 0.04), "red_paint")
	_lamp_roof(s, top)
	var was: Transform3D = s.at; s.at = was * Transform3D(Basis.IDENTITY, tip - Vector3(0, 0.14, 0)); s.hang(0.0, 0.0, 0.8); s.loosen("lantern"); _pieces()._hanging_round_lantern(s, Vector3.ONE, r, look.merged({"lantern": "red_lantern" if r.randf() < 0.4 else "lantern"}, true)); s.fixed(); s.unhang(); s.at = was
	s.lamp(tip - Vector3(0, 0.6, 0)); s.solid(Vector3(0.5, 0.45, 0.5), Vector3(0, 0.2, 0)); s.solid(Vector3(0.18, tall, 0.18), Vector3(0, tall * 0.5, 0))


## Its own little roof: a block on the post, two arms and a purlin each side to carry it, and real tiles with the ends boarded up.
static func _lamp_roof(s, top: Vector3) -> void:
	const LONG := 0.40; const DEEP := 0.30
	s.box(Vector3(0.17, 0.10, 0.17), top + Vector3(0, 0.02, 0), "wood")
	s.beam(top + Vector3(0, 0.09, -DEEP + 0.05), top + Vector3(0, 0.09, DEEP - 0.05), 0.07, 0.07, "wood")
	for q in [-1.0, 1.0]: s.beam(top + Vector3(-LONG + 0.05, 0.125, q * 0.19), top + Vector3(LONG - 0.05, 0.125, q * 0.19), 0.05, 0.05, "wood")
	for q in [-1.0, 1.0]:                                                       # the boards that close the ends
		var x: float = q * (LONG - 0.09); var a := top + Vector3(x, 0.14, -0.20); var b := top + Vector3(x, 0.14, 0.20); var c := top + Vector3(x, 0.33, 0.0)
		s.tri(a, b, c, "wood"); s.tri(b, a, c, "wood")
	var was: Transform3D = s.at; s.at = was * Transform3D(Basis.from_scale(Vector3(LONG / 0.9, 0.44, DEEP / 0.65)), top + Vector3(0, 0.12, 0)); _pieces()._little_roof(s, 1.8, 1.3, 0.0); s.at = was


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
	s.turned(PackedVector2Array([Vector2(size * 0.42, -0.12), Vector2(size * 0.5, size * 0.18), Vector2(size * 0.34, size * 0.42), Vector2(0, size * 0.48)]), at, "rubble" if r.randf() < 0.6 else "quoin", 7)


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
