extends RefCounted
## What's about in the Queen's cave: honey-jar lamps along the ways, the floor on the west shore where the honey weed's hung, cured and rolled, the
## royal pantry on the east ledge (the bear's been), mushrooms and ferns. Comb's rare: what there is of it is at her back, on the turtle.

const MAKER := preload("res://scripts/buildings/building_maker.gd")
const GOODS := preload("res://scripts/buildings/goods.gd")
const FROG := preload("res://scripts/buildings/frog_hut.gd")
const FINE := preload("res://scripts/visual/how_fine.gd")
const COURT := preload("res://scripts/world/queen_court.gd")
const INK := Color("2a170c")
const LOOK := {"wood": Color("60452e"), "bark": Color("574131"), "door": Color("7a4a2c"), "floor": Color("775338"), "jar": Color("8a5630")}
const LAMPS := [Vector3(-1.6, 9.0, 19.3), Vector3(4.0, 9.0, 19.3), Vector3(-15.0, 8.6, 25.4), Vector3(-30.2, 3.6, 18.4), Vector3(-39.6, 0.5, 5.6), Vector3(-39.4, 0.5, -14.6), Vector3(-30.6, 5.4, -28.6), Vector3(-20.6, 7.6, -26.2), Vector3(17.0, 9.0, 24.6), Vector3(31.8, 9.0, 16.0), Vector3(39.2, 8.8, 1.8), Vector3(37.2, 8.6, -14.2)]
## What hangs from the roof on ropes, to see by: where the lowest one is. (Next to the ways, not over them.)
const HUNG := [Vector3(5.0, 12.4, 13.6), Vector3(-2.6, 13.6, 5.4), Vector3(-9.6, 12.2, -8.4), Vector3(3.6, 12.0, -7.6), Vector3(-5.4, 11.8, -28.4), Vector3(-20.6, 13.6, -24.4), Vector3(-27.4, 4.9, -7.4), Vector3(-35.4, 5.6, -0.6), Vector3(-34.6, 6.0, 12.4), Vector3(-26.6, 6.8, 9.6), Vector3(-34.0, 6.2, -17.0), Vector3(-24.4, 9.0, -23.6),
	Vector3(12.6, 6.4, 5.6), Vector3(17.4, 4.4, -11.4), Vector3(8.0, 5.6, -21.0), Vector3(-13.4, 5.0, 11.4), Vector3(29.4, 12.6, 6.4), Vector3(32.6, 12.2, -7.4), Vector3(25.4, 13.0, 15.0), Vector3(-7.4, 12.8, 23.4), Vector3(10.6, 13.0, 21.6), Vector3(-19.0, 19.0, -9.0), Vector3(17.0, 18.0, 4.0), Vector3(3.0, 21.0, -24.0)]
## And the old ropes slung from one side of the roof to the other: from, to (up at the roof), how low they hang.
const SLUNG := [[Vector2(-14.0, 12.0), Vector2(16.0, 14.0), 15.6], [Vector2(-34.0, -10.0), Vector2(-20.0, 8.0), 9.4], [Vector2(-20.0, -26.0), Vector2(8.0, -16.0), 15.0], [Vector2(24.0, -14.0), Vector2(30.0, 12.0), 15.4]]
const FLOOR_AT := Vector2(-31.5, -3.0)             # the rolling floor
const FIRE := Vector3(-24.0, 0.52, 5.0)            # the checkpoint (upper_route_checkpoints.gd)
const KILN := Vector2(-38.6, 9.6)
const PANTRY := [[15.0, 1, "honey"], [4.0, 0, "honey"], [-7.0, 0, "honey"], [-18.0, 2, "honey"]]      # shelves: where round the wall, how many jars the bear left (2: it's down)


static func build(hall: Node3D, way: Node3D, spots: Resource, ground: Callable, decorate := true) -> Dictionary:
	var made := {}; var order := {"style": "stilt", "seed": 7, "snow": 0.0, "age": 0.8, "place": {"wet": 0.4}, "finishes": LOOK}
	for i in LAMPS.size():
		var at: Vector3 = LAMPS[i]; at.y = ground.call(at.x, at.z, at.y + 2.5) - 0.05; var l := MAKER.own("honey jar lamp", order.merged({"seed": 1 + i % 3}, true), _lamp, 80.0); l.name = "HoneyJarLamp%d" % i; l.position = at; l.rotation.y = i * 2.3; hall.add_child(l)
	for i in 5:
		var line: PackedVector3Array = spots.get_meta("ways").down; var p: Vector3 = line[1 + i].lerp(line[2 + i], 0.5); var side := -1.0 if i % 2 else 1.0; var at := Vector3(p.x + 2.75 * side, ground.call(p.x + 2.4 * side, p.z, p.y + 3.0), p.z)
		var l := MAKER.own("honey jar lamp", order.merged({"seed": 1 + i % 3}, true), _lamp, 80.0); l.name = "WayLamp%d" % i; l.position = at; l.rotation.y = PI * (0.5 - 0.5 * side); way.add_child(l)
	_hang(hall, order)
	var treads := MAKER.own("hive treads", order, _treads.bind(spots.get_meta("ways").down, ground), 60.0); treads.name = "LogTreads"; way.add_child(treads)
	var sign_ := MAKER.own("hive sign", order, _sign, 70.0); sign_.name = "CourtSign"; sign_.position = Vector3(4.9, ground.call(4.9, 21.4, 12.0) - 0.05, 21.4); sign_.rotation.y = -0.25; hall.add_child(sign_)
	for q in [["THE QUEEN", Vector3(0.05, 2.38, 0.142), 84, 0.0, 1.12], ["wipe your hooves", Vector3(0.05, 2.14, 0.142), 44, 0.0, 0.84], ["PANTRY", Vector3(0.10, 1.66, 0.142), 62, 0.05, 0.68], ["ROLLING FLOOR", Vector3(-0.08, 1.18, 0.142), 50, -0.04, 0.92]]: _word(sign_, q[0], q[1], q[2], q[3], q[4])
	var y: float = ground.call(FLOOR_AT.x, FLOOR_AT.y, 5.0); var floor_ := MAKER.own("rolling floor", order, _rolling, 90.0); floor_.name = "RollingFloor"; floor_.position = Vector3(FLOOR_AT.x, y, FLOOR_AT.y); floor_.rotation.y = 0.35; hall.add_child(floor_); made.floor = floor_; COURT.run_over(floor_, Transform3D(Basis(Vector3.UP, 0.5), Vector3(-6.2, 0, -3.5)), 0.62); COURT.run_over(floor_, Transform3D(Basis(Vector3.UP, 2.5), Vector3(-6.4, 0, -2.2)), 0.44)
	var kiln := MAKER.own("curing kiln", order, _kiln, 90.0); kiln.name = "CuringKiln"; kiln.position = Vector3(KILN.x, ground.call(KILN.x, KILN.y, 6.0) - 0.08, KILN.y); kiln.rotation.y = 1.95; hall.add_child(kiln); made.kiln = kiln
	var left := Node3D.new(); left.name = "WhatTheBearLeft"; hall.add_child(left); var back := Node3D.new(); back.name = "StoresPutBack"; back.visible = false; hall.add_child(back); made.raided = left; made.restocked = back
	for i in PANTRY.size():
		var a := deg_to_rad(PANTRY[i][0]); var far := 40.3 if i < 3 else 39.0; var at := Vector3(cos(a) * far, 0, -6.0 + sin(a) * far); at.y = ground.call(at.x, at.z, 13.0) - 0.03; var turn := -a - PI * 0.5
		for full in [false, true]: var n := MAKER.own("royal shelves %d %s" % [i, full], order.merged({"seed": 11 + i}, true), _shelves.bind(3 if full else PANTRY[i][1]), 80.0); n.name = "Shelves%d" % i; n.position = at; n.rotation.y = turn; (back if full else left).add_child(n)
	var mess := MAKER.own("pantry mess", order, _mess.bind(ground), 80.0); mess.name = "Mess"; left.add_child(mess)
	var board := MAKER.own("pantry board", order, _board, 60.0); board.name = "PantryBoard"; board.position = Vector3(30.4, ground.call(30.4, 14.2, 13.0) - 0.05, 14.2); board.rotation.y = 0.55; hall.add_child(board)
	for q in [["ROYAL PANTRY", Vector3(0, 1.62, 0.05), 66, 0.0, 1.22], ["don't tell the bear", Vector3(0, 1.39, 0.05), 40, 0.0, 0.86]]: _word(board, q[0], q[1], q[2], q[3], q[4])
	_word(board, "HE KNOWS", Vector3(0.10, 1.06, 0.06), 74, -0.12, 9.0, Color("a02a1c"))
	if decorate: _mushrooms(hall, spots); _grow(hall, spots)
	return made


## [wide]: how much room there is for it on the board; it's written smaller if it has to be.
static func _word(on: Node3D, text: String, at: Vector3, size: int, lean := 0.0, wide := 9.0, ink := INK) -> void:
	var l := Label3D.new(); l.text = text; l.font_size = size; l.outline_size = 0; l.modulate = ink; l.pixel_size = minf(0.0034, wide / maxf(ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x, 1.0)); l.position = at; l.rotation.z = lean; l.shaded = true; l.double_sided = false; l.visibility_range_end = 45.0; on.add_child(l)


## A big jar of honey with a flame behind it, in a net, on a crooked stick.
static func _lamp(s, r: RandomNumberGenerator, _look, _p) -> void:
	var line: Array = FROG._smooth(PackedVector3Array([Vector3(0, -0.4, 0), Vector3(0.05, 0.8, 0.03), Vector3(-0.04, 1.8, 0.0), Vector3(0.10, 2.5, 0.0), Vector3(0.45, 2.72, 0.0), Vector3(0.74, 2.62, 0.0)]), PackedFloat32Array([0.095, 0.075, 0.065, 0.055, 0.042, 0.022]), 5); s.tube(line[0], line[1], "bark", 8)
	for k in 4: var a := k * 1.7 + r.randf(); s.egg(Vector3(sin(a) * 0.17, 0.02, cos(a) * 0.17), Vector3(0.15, 0.11, 0.13), "rubble", Basis(Vector3.UP, a), 8, 6)
	s.solid(Vector3(0.24, 2.4, 0.24), Vector3(0, 1.2, 0)); s.hang(2.60, 0.0, 0.35); s.lamp(_jar(s, Vector3(0.70, 2.62, 0), 1.0)); s.unhang()


## One jar on its bit of rope, tied on at [top], [big] times the size. Says where the light's coming from.
static func _jar(s, top: Vector3, big: float) -> Vector3:
	s.tube(PackedVector3Array([top, top - Vector3(0, 0.30, 0) * big]), 0.010 * big, "rope", 4); var foot := top - Vector3(0, 0.86, 0) * big; var side := [Vector2(0.0, 0.01), Vector2(0.10, 0.0), Vector2(0.155, 0.05), Vector2(0.175, 0.14), Vector2(0.170, 0.24), Vector2(0.135, 0.33), Vector2(0.095, 0.37), Vector2(0.092, 0.42), Vector2(0.105, 0.44)]
	s.turned(PackedVector2Array(side.map(func(q): return q * big)), foot, "honey_lit", 8 if s.low else 18); s.turned(PackedVector2Array([Vector2(0.115, 0.43) * big, Vector2(0.12, 0.47) * big, Vector2(0.07, 0.50) * big, Vector2(0.0, 0.505) * big]), foot, "door", 12)
	if s.low: return foot + Vector3(0, 0.2, 0) * big
	for k in 6:
		var a := TAU * k / 6.0; var b := a + TAU / 12.0; var c := a - TAU / 12.0; var q := PackedVector3Array([top - Vector3(0, 0.30, 0) * big, foot + Vector3(sin(a) * 0.112, 0.40, cos(a) * 0.112) * big, foot + Vector3(sin(b) * 0.176, 0.22, cos(b) * 0.176) * big, foot + Vector3(sin(a) * 0.165, 0.06, cos(a) * 0.165) * big, foot + Vector3(0, -0.02, 0) * big]); s.tube(q, 0.007 * big, "rope", 4)
		s.tube(PackedVector3Array([q[1], foot + Vector3(sin(c) * 0.176, 0.22, cos(c) * 0.176) * big, q[3]]), 0.007 * big, "rope", 4)
	s.tube(PackedVector3Array([foot + Vector3(0, -0.02, 0) * big, foot + Vector3(0, -0.20, 0) * big]), PackedFloat32Array([0.012 * big, 0.028 * big]), "knit_gold", 6); return foot + Vector3(0, 0.2, 0) * big


## The ropes from the roof, with their lanterns.
static func _hang(hall: Node3D, order: Dictionary) -> void:
	var CAVE = load("res://scripts/world/queen_cave.gd")
	for i in HUNG.size():
		var at: Vector3 = HUNG[i]; var long: float = CAVE.roof(at.x, at.z) - at.y; var it := MAKER.own("roof lantern %.1f" % long, order.merged({"seed": 1 + i}, true), _hanging.bind(long, i % 3), 90.0); it.name = "RoofLantern%d" % i; it.position = at + Vector3(0, long, 0); it.rotation.y = i * 1.9; hall.add_child(it)
		for l in it.find_children("*", "OmniLight3D", true, false): l.distance_fade_begin = 70.0; if FINE.lite and i > 11 and i % 2: l.queue_free()
	for i in SLUNG.size():
		var q: Array = SLUNG[i]; var a := Vector3(q[0].x, CAVE.roof(q[0].x, q[0].y), q[0].y); var b := Vector3(q[1].x, CAVE.roof(q[1].x, q[1].y), q[1].y)
		var it := MAKER.own("slung rope %d" % i, order, _slung.bind(b - a, a.y - q[2]), 90.0); it.name = "SlungRope%d" % i; it.position = a; hall.add_child(it)


## [long] metres of old rope from a spike in the roof; [sort]: 0 one big jar, 1 a bunch of three, 2 a paper lantern as big as you are and a jar under it. (From the roof down: y 0 is the roof.)
static func _hanging(s, r: RandomNumberGenerator, look: Dictionary, _p, long: float, sort: int) -> void:
	s.beam(Vector3(-0.05, 0.55, 0), Vector3(0.03, -0.16, 0), 0.07, 0.07, "bronze"); s.hang(0.0, 0.0, 0.030); var line := PackedVector3Array(); var many := 5 if s.low else 14
	for k in many + 1: var t := float(k) / many; line.append(Vector3(sin(t * 9.0 + long) * 0.05 * sin(t * PI), -t * long, cos(t * 7.0) * 0.05 * sin(t * PI)))
	s.tube(line, 0.026, "rope", 3 if s.low else 6); var foot := Vector3(0, -long, 0)
	if not s.low:
		for k in 5: var at: Vector3 = line[2 + k * 2]; s.egg(at, Vector3(0.055, 0.065, 0.055), "rope", Basis.IDENTITY, 7, 5)
		for k in 2: s.tube(PackedVector3Array([line[1 + k * 4], line[1 + k * 4] + Vector3(0.10, -0.25, 0.04), line[1 + k * 4] + Vector3(0.12, -0.9 - 0.5 * k, 0.02)]), 0.013, "rope", 4)      # (loose ends)
	if sort == 2:
		var side := PackedVector2Array(); for k in 23: var t := k / 22.0; side.append(Vector2(0.13 + 0.30 * pow(sin(PI * clampf(t, 0.02, 0.98)), 0.55) - (0.012 if k % 2 else 0.0), t * 0.92))
		s.turned(side, foot + Vector3(0, 0.75, 0), "lantern", 10 if s.low else 22)
		for y in [0.71, 1.66]: s.turned(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.155, 0.0), Vector2(0.165, 0.03), Vector2(0.155, 0.06), Vector2(0.0, 0.06)]), foot + Vector3(0, y, 0), "bark", 14)
		_jar(s, foot + Vector3(0, 0.72, 0), 1.1); s.lamps.append([s.at * (foot + Vector3(0, 0.9, 0)), 2.6, 15.0])
	elif sort == 1:
		for k in 3: var a := TAU * k / 3.0 + r.randf(); var out := Vector3(sin(a), 0, cos(a)) * 0.30; var knot := foot + Vector3(0, 1.5, 0); var tip := foot + out + Vector3(0, 0.95 - 0.42 * k, 0); s.tube(PackedVector3Array([knot, knot.lerp(tip, 0.5) + out * 0.25, tip]), 0.014, "rope", 4); _jar(s, tip, 1.15)
		s.lamps.append([s.at * foot, 2.4, 14.0])
	else: s.lamps.append([s.at * _jar(s, foot + Vector3(0, 0.86 * 1.7, 0), 1.7), 2.2, 13.0])
	s.unhang()


## A rope from here to [to], [low] metres down in the middle, with jars along it and rags where it's been mended.
static func _slung(s, r: RandomNumberGenerator, _look, _p, to: Vector3, low: float) -> void:
	for q in [Vector3.ZERO, to]: s.beam(q + Vector3(-0.05, 0.55, 0), q + Vector3(0.03, -0.16, 0), 0.08, 0.08, "bronze")
	var line := PackedVector3Array(); var many := 14 if s.low else 34; for k in many + 1: var t := float(k) / many; line.append(to * t - Vector3(0, low * 4.0 * t * (1.0 - t), 0))
	s.hang(0.0, 0.0, 0.022); s.tube(line, 0.034, "rope", 4 if s.low else 6)
	for k in 5:
		var t := (k + 1.5) / 7.0; var at := to * t - Vector3(0, low * 4.0 * t * (1.0 - t), 0); s.egg(at, Vector3(0.07, 0.07, 0.07), "rope", Basis.IDENTITY, 7, 5); _jar(s, at, 1.05 + 0.3 * r.randf())
	s.unhang()


## Logs across the way down, trodden into it, and a rope on pegs along the wall.
static func _treads(s, r: RandomNumberGenerator, _look, _p, line: PackedVector3Array, ground: Callable) -> void:
	if s.low: return
	var c := Curve3D.new(); for i in line.size(): var way: Vector3 = (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]) / 6.0; c.add_point(line[i], -way, way)
	var long := c.get_baked_length(); var d := 5.0; var pegs := []
	while d < long - 2.5:
		var p := c.sample_baked(d); var way := (c.sample_baked(d + 0.3) - c.sample_baked(d - 0.3)).normalized(); var side := Vector3(-way.z, 0, way.x).normalized(); var half: float = r.randf_range(1.25, 1.6)
		if absf(way.y) > 0.16:
			var a := p - side * half + way * r.randf_range(-0.12, 0.12); var b := p + side * half + way * r.randf_range(-0.12, 0.12); a.y = ground.call(a.x, a.z, p.y + 2.5); b.y = ground.call(b.x, b.z, p.y + 2.5); s.another(); s.tube(PackedVector3Array([a, a.lerp(b, 0.5) + Vector3(0, 0.01, 0), b]), PackedFloat32Array([0.075, 0.085, 0.07]), "bark", 8)
			for e in [a, b]: s.tube(PackedVector3Array([e + way * 0.09 - Vector3(0, 0.2, 0), e + way * 0.10 + Vector3(0, 0.14, 0)]), 0.026, "wood", 6)
		d += r.randf_range(1.15, 1.45)
	d = 5.0
	while d < long - 1.0:
		var p := c.sample_baked(d); var way := (c.sample_baked(d + 0.3) - c.sample_baked(d - 0.3)).normalized(); var side := Vector3(-way.z, 0, way.x).normalized(); var at := p + side * 2.3; at.y = ground.call(at.x, at.z, p.y + 2.8); pegs.append(at + Vector3(0, 0.95, 0)); s.post(at - Vector3(0, 0.3, 0), 1.35, 0.055, "bark", 7); d += 3.1
	for i in pegs.size() - 1: s.tube(PackedVector3Array(range(9).map(func(k): return pegs[i].lerp(pegs[i + 1], k / 8.0) - Vector3(0, 0.22 * sin(PI * k / 8.0), 0))), 0.022, "rope", 5)


static func _plank(s, mid: Vector3, size: Vector2, lean: float, point: float) -> void:
	var was: Transform3D = s.at; s.at = was * Transform3D(Basis(Vector3.BACK, lean), mid); var h := size * 0.5; s.box(Vector3(size.x, size.y, 0.045), Vector3.ZERO, "floor")
	if point != 0.0: s.box(Vector3(size.y * 0.70, size.y * 0.70, 0.042), Vector3(h.x * point, 0, 0), "floor", Basis(Vector3.BACK, PI * 0.25))
	for x in [-0.4, 0.4]: s.egg(Vector3(size.x * x, 0, 0.026), Vector3(0.016, 0.016, 0.008), "bronze", Basis.IDENTITY, 6, 4)
	s.at = was


static func _sign(s, _r: RandomNumberGenerator, _look, _p) -> void:
	s.tube(PackedVector3Array([Vector3(0, -0.4, 0), Vector3(0.04, 1.2, 0), Vector3(-0.02, 2.85, 0)]), PackedFloat32Array([0.10, 0.085, 0.07]), "bark", 9); s.solid(Vector3(0.26, 2.8, 0.26), Vector3(0, 1.4, 0))
	_plank(s, Vector3(0.05, 2.32, 0.115), Vector2(1.45, 0.56), 0.0, 0.0); _plank(s, Vector3(0.18, 1.66, 0.115), Vector2(1.05, 0.30), 0.05, 1.0); _plank(s, Vector3(-0.14, 1.18, 0.115), Vector2(1.25, 0.28), -0.04, -1.0)
	_arm(s, Vector3(-0.02, 2.80, 0), Vector3(-0.42, 3.10, 0.85), 0.72)
	for k in 5: var x := -0.55 + 0.27 * k; s.tube(PackedVector3Array([Vector3(x, 2.61, 0.13), Vector3(x, 2.59 - 0.02 * (k % 3), 0.148), Vector3(x + 0.01, 2.56 - 0.045 * (k % 3), 0.150)]), PackedFloat32Array([0.045, 0.028, 0.018]), "syrup", 7)


## A stick leaning out from a sign, with a jar on it to read by.
static func _arm(s, from: Vector3, to: Vector3, big: float) -> void:
	s.tube(PackedVector3Array([from, from.lerp(to, 0.55) + Vector3(0, 0.12, 0), to]), PackedFloat32Array([0.055, 0.042, 0.026]), "bark", 7); s.hang(to.y, 0.0, 0.35); s.lamps.append([s.at * _jar(s, to, big), 1.7, 6.5]); s.unhang()


static func _board(s, r: RandomNumberGenerator, _look, _p) -> void:
	for x in [-0.72, 0.72]: s.tube(PackedVector3Array([Vector3(x, -0.4, 0), Vector3(x * 1.04, 0.8, 0), Vector3(x, 1.95, 0)]), PackedFloat32Array([0.085, 0.07, 0.06]), "bark", 8); s.solid(Vector3(0.2, 1.9, 0.2), Vector3(x, 0.95, 0))
	for k in 4: s.another(); s.box(Vector3(1.62 + r.randf_range(-0.08, 0.08), 0.215, 0.035), Vector3(0, 0.98 + 0.225 * k, 0.02 + 0.004 * (k % 2)), "floor", Basis(Vector3.BACK, r.randf_range(-0.012, 0.012)))
	_arm(s, Vector3(-0.72, 1.90, 0), Vector3(-0.55, 2.38, 0.80), 0.72)
	if not s.low: for k in 4: var x := 0.36 + 0.085 * k; s.tube(PackedVector3Array([Vector3(x, 1.86 - 0.03 * k, 0.047), Vector3(x + 0.05, 1.5, 0.050), Vector3(x + 0.16, 1.16, 0.045)]), PackedFloat32Array([0.004, 0.014, 0.003]), "dark", 5)      # (he's got claws)


## Where it's all made. Local +z's towards the lake.
static func _rolling(s, r: RandomNumberGenerator, look, _p) -> void:
	# the lines it hangs on
	var posts := [Vector3(-5.4, 0, -4.6), Vector3(0.0, 0, -5.0), Vector3(4.8, 0, -4.4), Vector3(-4.8, 0, -2.6), Vector3(0.3, 0, -3.0)]
	for p in posts: s.tube(PackedVector3Array([p - Vector3(0, 0.4, 0), p + Vector3(0.05, 1.3, 0.03), p + Vector3(0, 2.75, 0)]), PackedFloat32Array([0.09, 0.07, 0.055]), "bark", 8); s.solid(Vector3(0.2, 2.7, 0.2), p + Vector3(0, 1.35, 0))
	for q in [[0, 1], [1, 2], [3, 4], [0, 3], [1, 4]]: FROG._washing_line(s, r, posts[q[0]] + Vector3(0, 2.62, 0), posts[q[1]] + Vector3(0, 2.62, 0), "weed", look); s.at = Transform3D.IDENTITY
	for q in [[Vector3(2.4, 2.50, -4.75), 1.0], [Vector3(-2.3, 2.42, -2.85), 1.0]]: s.hang(q[0].y, 0.05, 0.35); s.lamps.append([s.at * _jar(s, q[0], q[1]), 2.4, 9.0]); s.unhang()
	# the long table: low, so everybody's knees go under. Leaves at one end, honey in the middle, done ones at the other
	s.at = Transform3D(Basis(Vector3.UP, 0.06), Vector3(0.4, 0, 0.6)); s.shade(Vector2(4.6, 1.5), Vector3.ZERO, 0.3)
	for k in 4: s.another(); s.box(Vector3(4.5 + r.randf_range(-0.1, 0.1), 0.075, 0.285), Vector3(0, 0.60 + r.randf_range(-0.006, 0.006), -0.44 + 0.293 * k), "door")
	for x in [-1.9, 0.0, 1.9]: s.box(Vector3(0.16, 0.56, 1.0), Vector3(x, 0.28, 0), "wood")
	s.solid(Vector3(4.5, 0.64, 1.18), Vector3(0, 0.32, 0))
	if not s.low:
		for k in 6: s.box(Vector3(0.24, 0.004, 0.34), Vector3(-1.95 + 0.10 * k, 0.645 + 0.004 * k, 0.12 + 0.03 * sin(k * 2.0)), "cream", Basis(Vector3.UP, 0.25 * k - 0.4))
		for k in 5: GOODS._weed_jar(s, Vector3(-1.9 + 0.32 * k, 0.64, -0.34), r)
		for k in 3: GOODS._honey_jar(s, Vector3(0.0 + 0.26 * k, 0.64, -0.36), r)
		for k in 13: var x := 0.72 + 0.10 * k; s.tube(PackedVector3Array([Vector3(x, 0.665, -0.05), Vector3(x + 0.012, 0.668, 0.16), Vector3(x + 0.02, 0.665, 0.34)]), PackedFloat32Array([0.016, 0.024, 0.026]), "honey", 7); s.egg(Vector3(x + 0.021, 0.665, 0.35), Vector3(0.022, 0.022, 0.02), "bud", Basis.IDENTITY, 6, 4)
		for k in 5: s.egg(Vector3(-0.45 + 0.07 * k, 0.665, 0.22 + 0.05 * sin(k * 2.6)), Vector3(0.045, 0.030, 0.040), "bud", Basis(Vector3.UP, k), 7, 5)
		GOODS._blunts(s, Vector3(2.05, 0.64, -0.30), r)
	# the big one: it's for the turtle. It takes two of them to carry it
	s.at = Transform3D(Basis(Vector3.UP, -0.12), Vector3(2.9, 0, -1.55)); _big_one(s, 2.7)
	for x in [-0.8, 0.8]: s.tube(PackedVector3Array([Vector3(x, -0.1, -0.32), Vector3(x, 0.34, 0.0), Vector3(x, 0.62, 0.30)]), 0.045, "bark", 7); s.tube(PackedVector3Array([Vector3(x + 0.05, -0.1, 0.32), Vector3(x + 0.05, 0.34, 0.0), Vector3(x + 0.05, 0.62, -0.30)]), 0.045, "bark", 7)
	s.solid(Vector3(2.7, 0.7, 0.6), Vector3(0, 0.35, 0)); s.at = Transform3D.IDENTITY
	# somewhere to sit, and somewhere to fall over
	var n := 0
	for q in [[Vector3(-1.4, 0, 2.0), 0.55, "a"], [Vector3(0.5, 0, 2.15), 0.60, "c"], [Vector3(2.3, 0, 1.9), 0.55, "b"], [Vector3(-4.0, 0, 3.6), 0.72, "pad2"], [Vector3(-2.6, 0, 3.1), 0.62, "d"]]:
		s.at = Transform3D(Basis(Vector3.UP, PI + r.randf_range(-0.4, 0.4)), q[0]); FROG._bean(s, q[1], q[2]); s.socket("seat_%d" % n, Vector3(0, 0.3, 0)); n += 1
	s.at = Transform3D(Basis(Vector3.UP, 0.4), Vector3(-3.0, 0, 2.2)); FROG._stool(s, r)
	s.at = Transform3D(Basis(Vector3.UP, 0.5), Vector3(-6.2, 0, -3.5)); FROG._honey(s, 0.62, false); s.at = Transform3D(Basis(Vector3.UP, 2.5), Vector3(-6.4, 0, -2.2)); FROG._honey(s, 0.44, false); s.at = Transform3D.IDENTITY


## Rolled honey weed, [long] metres of it, lying along x.
static func _big_one(s, long: float) -> void:
	var n := 12 if s.low else 30; var m := 7 if s.low else 16; var rows := []
	for i in n + 1:
		var t := float(i) / n; var line := PackedVector3Array(); var fat := lerpf(0.105, 0.21, pow(t, 0.8)) * (1.0 + 0.02 * sin(t * 31.0))
		for j in m + 1: var a := TAU * j / m; var seam := 1.0 + 0.05 * exp(-pow(wrapf(a - 1.0 - t * 5.0, -PI, PI) / 0.12, 2.0)); line.append(Vector3((t - 0.5) * long, 0.46 + cos(a) * fat * seam, sin(a) * fat * seam))
		rows.append(line)
	s.sheet(rows, "honey", false); for k in 9: var a := k * 2.4; s.egg(Vector3(long * 0.5 - 0.02, 0.46 + sin(a) * 0.042 * sqrt(k) * 1.4, cos(a) * 0.042 * sqrt(k) * 1.4), Vector3(0.06, 0.05, 0.05), "bud", Basis.IDENTITY, 6, 4)
	for t in [0.32, 0.36]:
		var line := PackedVector3Array(); for j in 13: var a := TAU * j / 12.0; line.append(Vector3((t - 0.5) * long, 0.46 + cos(a) * 0.162, sin(a) * 0.162))
		s.tube(line, 0.012, "rope", 4)


## A fat clay oven it's cured in, with its door open and the warm showing.
static func _kiln(s, r: RandomNumberGenerator, _look, _p) -> void:
	var rows := []; var n := 14 if s.low else 48; var m := 6 if s.low else 18
	for j in m + 1:
		var t := float(j) / m; var line := PackedVector3Array(); var out := 1.65 * pow(cos(t * PI * 0.46), 0.62)
		for i in n + 1: var a := TAU * i / n; line.append(Vector3(sin(a) * out * (1.0 + 0.03 * sin(a * 3.0 + t * 4.0)), -0.2 + 2.75 * sin(t * PI * 0.5), cos(a) * out))
		rows.append(line)
	s.sheet(rows, "earth", false); s.solid(Vector3(2.7, 2.3, 2.7), Vector3(0, 1.1, 0)); s.turned(PackedVector2Array([Vector2(0.38, 0), Vector2(0.34, 0.4), Vector2(0.28, 1.0), Vector2(0.33, 1.06), Vector2(0.33, 1.16), Vector2(0.22, 1.16), Vector2(0.20, 0.9)]), Vector3(0, 2.35, 0), "earth", 14)
	for k in 11: var a := PI * k / 10.0; s.another(); s.box(Vector3(0.20, 0.27, 0.36), Vector3(cos(a) * 0.62, 0.55 + sin(a) * 0.66, 1.52), "brick", Basis(Vector3.BACK, a - PI * 0.5))
	for x in [-0.62, 0.62]: s.stand(Vector3(0.25, 0.55, 0.36), Vector3(x, 0, 1.52), "brick")
	s.box(Vector3(1.05, 1.05, 0.04), Vector3(0, 0.56, 1.58), "dark"); s.box(Vector3(1.45, 0.10, 0.50), Vector3(0, 0.02, 1.68), "flag"); s.socket("smoke", Vector3(0, 3.55, 0)); s.socket("mouth", Vector3(0, 0.45, 1.85))
	for k in 8: s.egg(Vector3(r.randf_range(-0.42, 0.42), 0.12 + r.randf() * 0.08, 1.60), Vector3(0.09, 0.07, 0.05), "honey_lit" if k % 2 else "red_lantern", Basis.IDENTITY, 7, 5)
	if s.low: return
	for k in 5: var a := -0.9 - k * 0.42; s.tube(PackedVector3Array([Vector3(sin(a) * 1.72, 0.0, cos(a) * 1.72), Vector3(sin(a) * 1.66, 0.8, cos(a) * 1.66), Vector3(sin(a + 0.05) * 1.46, 1.55, cos(a + 0.05) * 1.46)]), PackedFloat32Array([0.012, 0.018, 0.006]), "dark", 4)      # (it's cracked)
	for k in 7: s.another(); s.tube(PackedVector3Array([Vector3(1.75 + 0.02 * (k % 2), 0.11 + 0.20 * (k / 3), -0.55 + 0.24 * (k % 3) + 0.12 * (k / 3 % 2)), Vector3(2.75, 0.11 + 0.20 * (k / 3), -0.55 + 0.24 * (k % 3) + 0.12 * (k / 3 % 2))]), 0.10, "bark", 8)


## Her shelves, against the wall behind (local -z). [state] 0: a jar or two. 1: a few. 2: it's on its face. 3: as they should be.
static func _shelves(s, r: RandomNumberGenerator, _look, _p, state: int) -> void:
	const W := 3.4; const H := 2.7
	if state == 2: s.at = Transform3D(Basis(Vector3.UP, 0.35) * Basis(Vector3.RIGHT, 1.38), Vector3(0.2, 0.10, 0.9))
	for x in [-W * 0.5, 0.0, W * 0.5]: s.box(Vector3(0.12, H, 0.56), Vector3(x, H * 0.5 - 0.05, 0), "wood")
	for k in 4: s.another(); s.box(Vector3(W + 0.2, 0.07, 0.62), Vector3(0, 0.22 + 0.72 * k, 0), "door", Basis(Vector3.BACK, 0.0 if state == 3 or k != 2 else 0.055))
	s.box(Vector3(W + 0.34, 0.10, 0.72), Vector3(0, H, 0), "wood"); s.solid(Vector3(W + 0.2, H, 0.6), Vector3(0, H * 0.5, 0))
	if s.low:
		if state == 3: for k in 3: s.box(Vector3(W * 0.9, 0.34, 0.3), Vector3(0, 0.45 + 0.72 * k, 0), "honey")
		return
	for k in 3:
		for i in 9:
			var x := -W * 0.5 + 0.28 + i * 0.355; var at := Vector3(x, 0.26 + 0.72 * k, r.randf_range(-0.08, 0.10)); var there: bool = state == 3 or (state != 2 and r.randf() < (0.24 if state == 1 else 0.07)); if absf(x) < 0.10: continue
			if there:
				s.at = Transform3D(Basis.from_scale(Vector3.ONE * 1.75), at)
				if (i + k) % 3 == 0: GOODS._honey_crock(s, Vector3.ZERO, r)
				else: GOODS._honey_jar(s, Vector3.ZERO, r)
				s.at = Transform3D.IDENTITY
			elif state != 2 and r.randf() < 0.30: s.turned(PackedVector2Array([Vector2(0.0, 0.004), Vector2(0.13, 0.003), Vector2(0.15, 0.0)]), at - Vector3(0, 0.003, 0), "syrup", 12)      # (a ring where one stood)
	s.at = Transform3D.IDENTITY


## Smashed jars, lids, and somebody's great big sticky footprints going off to the way out.
static func _mess(s, r: RandomNumberGenerator, _look, _p, ground: Callable) -> void:
	if s.low: return
	for k in 17:
		var a := deg_to_rad(r.randf_range(-24.0, 20.0)); var far := r.randf_range(35.5, 38.6); var at := Vector3(cos(a) * far, 0, -6.0 + sin(a) * far); at.y = ground.call(at.x, at.z, 13.0); s.at = Transform3D(Basis(Vector3.UP, r.randf() * TAU), at)
		var big := r.randf_range(0.18, 0.55); var rim := PackedVector2Array(); for i in 15: var b := TAU * i / 14.0; rim.append(Vector2(sin(b), cos(b)) * big * (1.0 + 0.25 * sin(b * 3.0 + k) + 0.12 * sin(b * 5.0 + k * 2.0)))
		var rows := [PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]; for p in rim: rows[0].append(Vector3(p.x, -0.01, p.y)); rows[1].append(Vector3(p.x * 0.93, 0.022, p.y * 0.93)); rows[2].append(Vector3(0, 0.028, 0))
		s.sheet(rows, "syrup", false)
		for i in 3 + k % 4: var b := r.randf() * TAU; var o := r.randf_range(0.1, big + 0.3); var c := Vector3(sin(b) * o, 0.05, cos(b) * o); s.tri(c + Vector3(-0.07, 0, 0.02), c + Vector3(0.05, 0.02, 0.06), c + Vector3(0.02, r.randf_range(0.04, 0.13), -0.03), "brown_glass"); s.tri(c + Vector3(0.02, 0.10, -0.03), c + Vector3(0.05, 0.02, 0.06), c + Vector3(-0.07, 0, 0.02), "brown_glass")
	for k in 13:                                                                 # he went that way
		var a := deg_to_rad(20.0 + k * 4.6); var far := lerpf(36.5, 29.0, k / 12.0) + (0.42 if k % 2 else -0.42); var at := Vector3(cos(a) * far, 0, -6.0 + sin(a) * far); at.y = ground.call(at.x, at.z, 13.0) + 0.012; s.at = Transform3D(Basis(Vector3.UP, -a + 0.15), at)
		s.turned(PackedVector2Array([Vector2(0, 0.014), Vector2(0.20, 0.010), Vector2(0.235, 0.0)]), Vector3.ZERO, "syrup", 14); for i in 5: var b := PI + (i - 2) * 0.42; s.egg(Vector3(sin(b) * 0.32, 0.0, cos(b) * 0.34), Vector3(0.065, 0.014, 0.075), "syrup", Basis.IDENTITY, 8, 4)
	s.at = Transform3D.IDENTITY


# ------------------------------------------------------------------ what grows

static func _caps(s, r: RandomNumberGenerator, _look, _p) -> void:
	for k in (4 if s.low else 9):
		var a := k * 2.4 + r.randf(); var out := 0.17 * sqrt(k) * 1.35; var foot := Vector3(sin(a) * out, -0.12, cos(a) * out); var tall := r.randf_range(0.28, 1.05) * (1.0 - 0.05 * k); var wide := tall * r.randf_range(0.30, 0.44); var lean := Vector3(sin(a), 0, cos(a)) * tall * 0.20
		s.tube(PackedVector3Array([foot, foot + lean * 0.4 + Vector3(0, tall * 0.55, 0), foot + lean + Vector3(0, tall, 0)]), PackedFloat32Array([wide * 0.24, wide * 0.15, wide * 0.17]), "cream", 7)
		s.at = Transform3D(Basis(Vector3(cos(a), 0, -sin(a)), 0.22), foot + lean + Vector3(0, tall, 0)); s.turned(PackedVector2Array([Vector2(wide * 0.15, 0.02), Vector2(wide * 0.90, -0.05 * wide), Vector2(wide, 0.02 * wide)]), Vector3.ZERO, "honey_lit", 14)
		s.turned(PackedVector2Array([Vector2(wide, 0.02 * wide), Vector2(wide * 0.97, 0.20 * wide), Vector2(wide * 0.80, 0.42 * wide), Vector2(wide * 0.45, 0.60 * wide), Vector2(0, 0.66 * wide)]), Vector3.ZERO, "honey", 14); s.at = Transform3D.IDENTITY


## Where [take](spot) likes it, not nearer than [apart] to one another.
static func _pick(spots: Resource, many: int, apart: float, take: Callable) -> Array:
	var got := []; const WAY := preload("res://scripts/bee_latis_path.gd"); var gate := Transform3D(Basis(Vector3.UP, WAY.YAW), WAY.ORIGIN - load("res://scripts/world/queen_cave.gd").HOME).affine_inverse()
	for s in spots.get_meta("spots"):
		if got.size() >= many: break
		var by: Vector3 = gate * s[0]; if absf(by.x) < 8.4 and by.z < 7.5 and by.z > -9.0: continue      # (the front of Bee-lantis is kept swept)
		if take.call(s) and not got.any(func(g): return g[0].distance_to(s[0]) < apart): got.append(s)
	return got


static func _mushrooms(hall: Node3D, spots: Resource) -> void:
	var all := _pick(spots, 26, 5.0, func(s): return s[2] > 2.6 and s[1] < 0.75 and s[0].y < 10.5 and s[0].distance_to(Vector3(-2, s[0].y, -6)) > 15.0 and Vector2(s[0].x, s[0].z).distance_to(FLOOR_AT) > 7.5 and Vector2(s[0].x, s[0].z).distance_to(KILN) > 3.6)
	for i in all.size():
		var n := MAKER.own("honey caps", {"style": "frog", "seed": 1 + i % 4, "snow": 0.0, "place": {"wet": 0.6}, "finishes": {"honey": Color("b5662a")}}, _caps, 75.0); n.name = "HoneyCaps%d" % i; n.position = all[i][0]; n.rotation.y = i * 1.9; n.scale = Vector3.ONE * (0.8 + 0.7 * fposmod(i * 0.37, 1.0)); hall.add_child(n)
		if i % 4 == 0 and not FINE.lite: var o := OmniLight3D.new(); o.light_color = Color(1.0, 0.62, 0.22); o.light_energy = 0.9; o.omni_range = 5.0; o.position = all[i][0] + Vector3(0, 0.9, 0); o.distance_fade_enabled = true; o.distance_fade_begin = 40.0; o.distance_fade_length = 10.0; hall.add_child(o)


## Under the hole in the roof there's enough light for ferns and grass.
static func _grow(hall: Node3D, spots: Resource) -> void:
	var P = load("res://scripts/land/plants.gd"); var paint: Material = P.paint_one(Vector4(0.4, 0.0, 0.1, 1.0)); var r := RandomNumberGenerator.new(); r.seed = 5
	for q in [["fern", func(k): return P.fern(k), 46, 0.9, 0.42, Vector2(0.8, 1.6), 60.0, 1.5], ["tuft", func(k): return P.tuft(k), 260, 0.35, 0.36, Vector2(0.7, 1.5), 38.0, 1.1], ["bush", func(k): return P.bush(k), 7, 3.5, 0.55, Vector2(0.6, 1.0), 80.0, 2.6]]:
		var got := _pick(spots, FINE.swap(q[2], q[2] * 0.4), q[3], func(s): return s[1] > q[4] and s[2] > q[7])
		for v in 2:
			var mine := got.filter(func(g): return got.find(g) % 2 == v); if mine.is_empty(): continue
			var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = q[1].call(v + 1); mm.instance_count = mine.size()
			for i in mine.size(): mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(q[5].x, q[5].y)), mine[i][0] - Vector3(0, 0.05, 0)))
			var m := MultiMeshInstance3D.new(); m.name = "Grown_%s%d" % [q[0], v]; m.multimesh = mm; m.material_override = paint; m.visibility_range_end = q[6]; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; hall.add_child(m)
