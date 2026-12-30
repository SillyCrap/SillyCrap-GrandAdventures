extends RefCounted
## What Lantern Pass is called after (docs/lantern-pass.md). "Every lantern is a wish. And every wish, it turned out, was for more lanterns."
## The sky over the town, full of them; the strings over the street and the square; the posts you send your own up from (scripts/props/wish_post.gd); the wish ferry, up to the fort; the tea house
## that went up; and the ones made of ice, because somebody ran out of paper.

const LAND := preload("res://scripts/world/saddle_land.gd")
const TOWN := preload("res://scripts/world/lantern_pass.gd")
const FORT := preload("res://scripts/world/wind_bell.gd")
const MAKER := preload("res://scripts/buildings/building_maker.gd")
const JOINS := preload("res://scripts/buildings/joins.gd")
const PIECES := preload("res://scripts/buildings/pieces.gd")
const FLOAT := "res://scripts/props/wish_float.gd"
const PLACE := TOWN.PLACE
## Red poles round the square: where, and how high.
const POLES := [Vector3(-104.6, 6.4, -546.9), Vector3(-94.8, 6.8, -545.6), Vector3(-89.7, 6.2, -553.6)]
## From where to where the strings go: a house's front (its name, how far along it, how high), or a pole.
const STRINGS := [[["Mei", -1.6, 5.1], 0], [["Mei", 2.4, 5.1], 1], [["Wishes", 0.6, 5.0], 0], [["Wishes", 1.6, 5.2], 1], [["WarmMug", -2.6, 5.0], 2], [["Wishes", -1.8, 5.0], 2], [0, 1], [["Boots", 1.8, 5.0], ["Mei", -3.2, 5.4]], [["WarmMug", 3.4, 5.0], ["EastGate", -2.4, 4.4]]]
const POSTS := [Vector3(-104.8, 60.0, -550.2), Vector3(-102.0, 200.0, -552.0), Vector3(-93.2, -20.0, -547.2), Vector3(-91.9, -70.0, -549.2), Vector3(-93.0, 190.0, -553.3)]      # x, which way, z
## The ferry: from the square to the gap in the fort's wall (wind_bell.gd's LANDING). The first is the middle of its floor when it's down.
const FERRY := [Vector3(-101.8, 0.0, -547.0), Vector3(-101.8, 104.6, -547.2), Vector3(-102.8, 111.8, -544.8), Vector3(-104.2, 115.7, -541.8)]
## The tea house that went up: where its floor is now; and the plank they've put across from the lane.
const TEA := Vector3(-116.6, 103.06, -566.4)
const PLANK := [Vector3(-117.2, 103.02, -573.2), Vector3(-117.2, 103.12, -567.9)]
const ICE := [Vector2(-117.2, -556.0), Vector2(-109.9, -558.6), Vector2(-116.4, -562.6), Vector2(-109.4, -563.8), Vector2(-115.0, -582.2), Vector2(-109.6, -583.4), Vector2(-117.8, -594.8), Vector2(-109.2, -592.4), Vector2(-119.6, -602.6), Vector2(-108.2, -600.6), Vector2(-105.4, -545.6)]


static func steps(parent: Node3D, ground: Callable, made: Dictionary) -> Array:
	return [
		["Poles", func(): for i in POLES.size(): var q: Vector3 = POLES[i]; made["Pole%d" % i] = _own(parent, "lantern pole %.1f" % q.y, _pole.bind(q.y), Vector3(q.x, ground.call(q.x, q.z), q.z), [0.3, 2.9, -1.2][i], "LanternPole%d" % i, 110.0)],
		["Strings", func():
			var all := Node3D.new(); all.name = "LanternStrings"; parent.add_child(all); made["Strings"] = all
			for i in STRINGS.size(): all.add_child(JOINS.string(MAKER, _end(STRINGS[i][0], ground, made), _end(STRINGS[i][1], ground, made), "lanterns", 3 + i % 4, {"place": PLACE, "lit": 1.0}))],
		["Sky", func(): _sky(parent, ground, made)],
		["WishPosts", func(): for i in POSTS.size(): var q: Vector3 = POSTS[i]; var w: Node3D = load("res://scripts/props/wish_post.gd").new().build(Vector3(q.x, ground.call(q.x, q.z), q.z), deg_to_rad(q.y), PLACE, i); parent.add_child(w); made["WishPost%d" % i] = w],
		["Ferry", func(): _ferry(parent, ground, made)],
		["TeaHouse", func(): _tea(parent, ground, made)],
		["IceLanterns", func(): for i in ICE.size(): _own(parent, "ice lantern %d" % (i % 3), _ice.bind(i % 3), Vector3(ICE[i].x, ground.call(ICE[i].x, ICE[i].y), ICE[i].y), i * 1.7, "IceLantern%d" % i, 60.0)],
	]


static func _own(parent: Node3D, key: String, draw: Callable, at: Vector3, turn: float, called: String, far := 90.0, order := {}) -> Node3D:
	var o := {"style": "teahouse", "place": PLACE, "seed": 6, "age": 0.4, "lit": 1.0, "colours": {"dark": Color("0a0a0c")}}; o.merge(order, true); var n := MAKER.own(key, o, draw, far); n.name = called; n.position = at; n.rotation.y = turn; parent.add_child(n); return n

static func _says(on: Node3D, text: String, at: Vector3, size: float, tint := Color("f3dfb2"), far := 34.0) -> void:
	var l := Label3D.new(); l.text = text; l.font_size = 64; l.pixel_size = size; l.outline_size = 0; l.modulate = tint; l.position = at; l.visibility_range_end = far; l.double_sided = false; on.add_child(l)


# ------------------------------------------------------------------ poles and strings

static func _end(q, ground: Callable, made: Dictionary) -> Vector3:
	if q is int: var p: Vector3 = POLES[q]; return Vector3(p.x, ground.call(p.x, p.z) + p.y - 0.35, p.z)
	var b: Node3D = made[q[0]]; return b.transform * Vector3(q[1], q[2], b.get_meta("size").z * 0.5 + 0.12)


static func _pole(s, _r, _look, _p, high: float) -> void:
	s.stand(Vector3(0.62, 0.34, 0.62), Vector3(0, -0.06, 0), "quoin"); s.post(Vector3(0, 0.2, 0), high - 0.2, 0.105, "red_paint", 10); s.solid(Vector3(0.34, high, 0.34), Vector3(0, high * 0.5, 0)); for y in [0.5, high - 0.62]: s.post(Vector3(0, y, 0), 0.12, 0.13, "gold", 10)
	s.turned(PackedVector2Array([Vector2(0.15, 0), Vector2(0.17, 0.06), Vector2(0.09, 0.14), Vector2(0.12, 0.24), Vector2(0.0, 0.42)]), Vector3(0, high, 0), "gold", 10)
	for e: float in [-1.0, 1.0]:
		s.beam(Vector3(e * 0.08, high - 1.35, 0), Vector3(e * 1.02, high - 1.12, 0), 0.10, 0.12, "red_paint"); s.beam(Vector3(e * 0.08, high - 1.95, 0), Vector3(e * 0.66, high - 1.22, 0), 0.07, 0.08, "red_paint"); s.box(Vector3(0.09, 0.16, 0.14), Vector3(e * 1.05, high - 1.12, 0), "gold")
		for k in 3: s.egg(Vector3(e * (0.3 + 0.26 * k), high - 1.12 + 0.055 * k + 0.02, 0), Vector3(0.16, 0.05, 0.07), "snow", Basis(), 8, 5)
		var at: Transform3D = s.at; s.at = at * Transform3D(Basis.IDENTITY, Vector3(e * 0.98, high - 1.16, 0)); s.hang(0.0, 0.8, 0.5); _lamp(s, 0.27); s.unhang(); s.at = at


## A round paper lantern hanging from here.
static func _lamp(s, r: float) -> void:
	s.beam(Vector3(0, 0, 0), Vector3(0, -0.22, 0), 0.018, 0.018, "dark"); var mid := Vector3(0, -0.24 - r, 0); s.post(mid + Vector3(0, r * 0.86, 0), 0.07, r * 0.42, "gold", 10); s.egg(mid, Vector3(r, r * 0.92, r), "lantern", Basis(), 7 if s.low else 14, 5 if s.low else 9); s.post(mid + Vector3(0, -r * 0.94, 0), 0.06, r * 0.40, "gold", 10); s.beam(mid + Vector3(0, -r, 0), mid + Vector3(0, -r - 0.34, 0), 0.03, 0.03, "red_paint")


# ------------------------------------------------------------------ the sky

## Where nothing's in the way: over the roofs, or between them, and not in the rock. Always the same places, on every machine.
static func homes(ground: Callable, made: Dictionary, many: int) -> Array:
	var solid := []; for h in TOWN.HOUSES + TOWN.BIG: var b: Node3D = made.get(h[0]); if b: var z: Vector3 = b.get_meta("size"); solid.append([Vector2(b.position.x, b.position.z), maxf(z.x, z.z) * 0.5 + 2.2, b.position.y + z.y + 1.8])
	solid.append([Vector2(TEA.x, TEA.z), 5.0, TEA.y + 11.0]); for q: Vector3 in FERRY: solid.append([Vector2(q.x, q.z), 4.4, 126.0])
	var r := RandomNumberGenerator.new(); r.seed = 71; var out := []; var tries := 0
	while out.size() < many and tries < many * 40:
		tries += 1; var p := Vector2(r.randf_range(-130, -70), r.randf_range(-610, -544)); if not Geometry2D.is_point_in_polygon(p, PackedVector2Array(LAND.EDGE)) and r.randf() < 0.6: continue
		var low := minf(ground.call(p.x, p.y), 116.0); var y := low + 4.6 + 26.0 * pow(r.randf(), 1.5)
		if solid.any(func(q): return p.distance_to(q[0]) < q[1] and y < q[2]) or (p.y > -546.0 and y < 121.0): continue
		var at := Vector3(p.x, y, p.y); if out.any(func(q): return q.distance_squared_to(at) < 7.5): continue
		out.append(at)
	return out


static func _sky(parent: Node3D, ground: Callable, made: Dictionary) -> void:
	var going := []; for i in 34: var q: Vector3 = POSTS[i % POSTS.size()]; var a := i * 2.4; going.append(Vector3(q.x + sin(a) * 1.6, ground.call(q.x, q.z) + 2.2, q.z + cos(a) * 1.6))
	var sky: Node3D = load("res://scripts/props/lantern_sky.gd").new().build(homes(ground, made, 330).slice(0, 220 if load("res://scripts/visual/how_fine.gd").lite else 330), going, Vector3(9, 0, -16)); parent.add_child(sky); made["Sky"] = sky
	# the few you can walk under: they light the ground
	var mid := Vector3(-97.6, ground.call(-97.6, -550.6), -550.6); var near := PackedVector3Array([Vector3(-5.6, 3.6, -1.4), Vector3(4.9, 3.5, -0.6), Vector3(-2.9, 4.3, 3.0), Vector3(2.4, 3.8, 3.5), Vector3(0.6, 5.0, -3.6), Vector3(7.4, 4.1, 1.8), Vector3(-7.2, 4.6, 2.0)])
	var low = load("res://scripts/props/sky_lanterns.gd").new().build_at(mid, near); low.name = "LowLanterns"; parent.add_child(low); low.with_near_spill(); made["LowLanterns"] = low


# ------------------------------------------------------------------ the ferry

static func ferry(ground: Callable) -> Array:
	var way := FERRY.duplicate(); way[0].y = ground.call(way[0].x, way[0].z) + 0.24; way.append(FORT.landing(1.43)); return way


## So many lanterns, one over the other in a heap: [how many], how wide the heap, from how high.
static func _heap(many: int, wide: float, low: float, up: float) -> PackedVector3Array:
	var out := PackedVector3Array(); for i in many: var u := (i + 0.5) / many; var a := i * 2.39996; var d := wide * sqrt(fposmod(i * 0.618034 + 0.31, 1.0)); out.append(Vector3(cos(a) * d, low + up * u - 0.10 * d * d, sin(a) * d))
	return out


static func _ferry(parent: Node3D, ground: Callable, made: Dictionary) -> void:
	var f: Node3D = load(FLOAT).new(); parent.add_child(f); var way := ferry(ground); var ties := []; for x in [-1.12, 1.12]: for z in [-1.12, 1.12]: ties.append(Vector3(x, 2.42, z))
	f.build(way, {"name": "WishFerry", "turn": FORT.landing_turn(), "secs": 13.0, "half": Vector2(1.25, 1.25), "place": PLACE, "seed": 3, "draw": ["wish ferry", _basket], "lanterns": _heap(26, 1.75, 4.0, 4.2), "big": 1.75, "ties": ties,
		"solids": [[Vector3(2.5, 0.24, 2.5), Vector3(0, -0.12, 0)], [Vector3(0.12, 1.15, 2.5), Vector3(-1.21, 0.55, 0)], [Vector3(0.12, 1.15, 2.5), Vector3(1.21, 0.55, 0)]] + [-1.0, 1.0].reduce(func(all, z): return all + [[Vector3(0.40, 1.15, 0.12), Vector3(-1.02, 0.55, z * 1.21)], [Vector3(0.40, 1.15, 0.12), Vector3(1.02, 0.55, z * 1.21)]], []),
		"gates": [[Vector3(1.7, 1.3, 0.12), Vector3(0, 0.6, -1.21)], [Vector3(1.7, 1.3, 0.12), Vector3(0, 0.6, 1.21)]],
		"ends": [[], [Transform3D(Basis(Vector3.UP, FORT.landing_turn()), FORT.landing(0.0)), 2.3]]}); made["Ferry"] = f
	var sign := _own(parent, "ferry sign", _board.bind(1.7, 1.0, 1.55), Vector3(-99.9, ground.call(-99.9, -545.6), -545.6), PI + 0.15, "FerrySign", 60.0); _says(sign, "WISH FERRY\nto the fort, if you wish.\nnobody is steering.", Vector3(0, 1.55, 0.05), 0.0021)


static func _board(s, _r, _look, _p, wide: float, tall: float, mid: float) -> void:
	for e in [-1.0, 1.0]: s.post(Vector3(e * (wide * 0.5 - 0.12), -0.4, -0.04), mid + tall * 0.5 + 0.55, 0.055, "red_paint", 8)
	s.box(Vector3(wide, tall, 0.06), Vector3(0, mid, 0), "wood", Basis(Vector3.BACK, 0.02)); s.box(Vector3(wide + 0.2, 0.07, 0.22), Vector3(0, mid + tall * 0.5 + 0.06, 0), "trim"); s.egg(Vector3(0.05, mid + tall * 0.5 + 0.12, 0), Vector3(wide * 0.48, 0.06, 0.12), "snow", Basis(), 12, 6); s.solid(Vector3(wide, mid + tall * 0.5, 0.18), Vector3(0, (mid + tall * 0.5) * 0.5, 0))


## A wicker basket, big enough for everybody, open at both ends.
static func _basket(s, r: RandomNumberGenerator, _look, _p) -> void:
	s.floor_y = -60.0; s.storey = 100.0; for k in 9: s.box(Vector3(0.265, 0.07, 2.46), Vector3((k - 4) * 0.274, -0.035 + r.randf_range(-0.004, 0.004), 0), "floor")
	for z in [-0.8, 0.8]: s.beam(Vector3(-1.2, -0.13, z), Vector3(1.2, -0.13, z), 0.12, 0.12, "bark")
	var runs := [[Vector3(-1.21, 0, 1.21), Vector3(-1.21, 0, -1.21)], [Vector3(1.21, 0, -1.21), Vector3(1.21, 0, 1.21)]]; for z in [-1.21, 1.21]: runs.append([Vector3(-1.21, 0, z), Vector3(-0.84, 0, z)]); runs.append([Vector3(0.84, 0, z), Vector3(1.21, 0, z)])
	for q in runs:
		var a: Vector3 = q[0]; var b: Vector3 = q[1]; var long := a.distance_to(b); var way := (b - a) / long; var out := way.cross(Vector3.UP); var canes := maxi(2, roundi(long / 0.2)); var rows := 5 if s.low else 11
		for i in canes + 1: s.beam(a.lerp(b, float(i) / canes) + Vector3(0, -0.08, 0), a.lerp(b, float(i) / canes) + Vector3(0, 1.02, 0), 0.026, 0.026, "bark")
		for j in rows:
			var y := 0.04 + 0.92 * (j + 0.5) / rows; var line := PackedVector3Array()
			for i in canes * 2 + 1: line.append(a.lerp(b, i / (canes * 2.0)) + out * (0.024 * sin(PI * 0.5 * i + PI * (j % 2) + PI * 0.25)) + Vector3.UP * y)
			s.tube(line, 0.40 / rows + 0.004, "straw", 4 if s.low else 5)
		s.tube(PackedVector3Array([a + Vector3.UP * 1.02, b + Vector3.UP * 1.02]), 0.058, "rope", 6)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			s.beam(Vector3(x * 1.21, -0.1, z * 1.21), Vector3(x * 1.14, 2.42, z * 1.14), 0.085, 0.085, "bamboo"); for y in [0.98, 2.30]: s.post(Vector3(x * lerpf(1.21, 1.14, y / 2.42), y, z * lerpf(1.21, 1.14, y / 2.42)), 0.11, 0.075, "rope", 8)
			if not s.low: s.egg(Vector3(x * 1.42, 0.42, z * 0.72), Vector3(0.15, 0.22, 0.15), "straw", Basis(), 9, 7); s.beam(Vector3(x * 1.42, 0.62, z * 0.72), Vector3(x * 1.24, 1.02, z * 0.72), 0.025, 0.025, "rope")      # (sandbags. In case it works too well)
		s.beam(Vector3(x * 1.14, 2.40, -1.2), Vector3(x * 1.14, 2.40, 1.2), 0.07, 0.07, "bamboo"); s.beam(Vector3(-1.2, 2.44, x * 1.14), Vector3(1.2, 2.44, x * 1.14), 0.07, 0.07, "bamboo")
	var at: Transform3D = s.at; s.at = at * Transform3D(Basis.IDENTITY, Vector3(0, 2.44, 0)); s.beam(Vector3(-1.14, 0, 0), Vector3(1.14, 0, 0), 0.06, 0.06, "bamboo"); s.hang(0.0, 0.6, 0.5); _lamp(s, 0.17); s.unhang(); s.at = at


# ------------------------------------------------------------------ the tea house

static func _tea(parent: Node3D, ground: Callable, made: Dictionary) -> void:
	var y: float = ground.call(TEA.x, TEA.z); var stays := []; for q: Vector2 in [Vector2(-3.3, -1.0), Vector2(3.0, 2.6), Vector2(-2.6, 3.0), Vector2(2.7, -2.4)]: var to := Vector3(TEA.x + q.x, 0, TEA.z + q.y); to.y = ground.call(to.x, to.z) + 0.42; stays.append([Vector3(signf(q.x) * 1.95, -0.15, signf(q.y) * 1.65), to]); _own(parent, "tie stone", _tie, Vector3(to.x, to.y - 0.42, to.z), q.x, "TieStone%d" % stays.size(), 50.0)
	var ties := [Vector3(-2.1, 2.9, 1.9), Vector3(2.1, 2.9, 1.9), Vector3(-2.1, 2.9, -1.9), Vector3(2.1, 2.9, -1.9), Vector3(-1.0, 4.1, 0), Vector3(1.0, 4.1, 0)]
	var f: Node3D = load(FLOAT).new(); parent.add_child(f); f.build([TEA], {"name": "TeaHouse", "half": Vector2(2.1, 1.8), "place": PLACE, "seed": 5, "draw": ["tea house that went up", _teahouse], "lanterns": _heap(44, 3.2, 6.6, 5.4), "big": 2.0, "ties": ties, "stays": stays,
		"solids": [[Vector3(4.2, 0.24, 3.6), Vector3(0, -0.12, 0)], [Vector3(4.2, 1.1, 0.12), Vector3(0, 0.55, 1.74)], [Vector3(0.12, 1.1, 3.6), Vector3(2.04, 0.55, 0)], [Vector3(0.12, 1.1, 3.6), Vector3(-2.04, 0.55, 0)], [Vector3(2.0, 1.1, 0.12), Vector3(1.05, 0.55, -1.74)], [Vector3(0.5, 1.1, 0.12), Vector3(-1.85, 0.55, -1.74)], [Vector3(1.1, 0.42, 1.0), Vector3(0.9, 0.21, 0.55)], [Vector3(5.6, 0.3, 4.6), Vector3(0, 3.4, 0)]]}); made["TeaHouse"] = f
	_own(parent, "where the tea house was", _was, Vector3(TEA.x, y, TEA.z), 0.0, "WhereTheTeaHouseWas", 60.0); var sign := _own(parent, "tea sign", _board.bind(1.5, 0.92, 1.45), Vector3(-115.2, ground.call(-115.2, -561.4), -561.4), 0.35, "TeaSign", 60.0); _says(sign, "TEA HOUSE\n(up)\nwe asked for a nicer view.", Vector3(0, 1.45, 0.05), 0.0021)
	var plank := _own(parent, "tea plank", _plank.bind(PLANK[0].distance_to(PLANK[1])), PLANK[0], 0.0, "TeaPlank", 70.0); made["TeaPlank"] = plank


static func _tie(s, r: RandomNumberGenerator, _look, _p) -> void: s.egg(Vector3(0, 0.16, 0), Vector3(0.42, 0.30, 0.36), "hewn", Basis(Vector3.UP, r.randf()), 9, 6); s.egg(Vector3(0.02, 0.42, 0), Vector3(0.24, 0.06, 0.20), "snow", Basis(), 9, 5); s.post(Vector3(0, 0.0, 0), 0.56, 0.05, "bark", 7); s.solid(Vector3(0.6, 0.45, 0.5), Vector3(0, 0.2, 0))

static func _plank(s, r: RandomNumberGenerator, _look, _p, long: float) -> void:
	s.floor_y = -60.0; s.storey = 100.0; for e in [-0.62, 0.62]: s.beam(Vector3(e, -0.14, -0.1), Vector3(e, -0.12, long), 0.14, 0.16, "bark")
	var many := int(long / 0.27); for k in many: s.box(Vector3(1.7 + r.randf_range(-0.06, 0.06), 0.06, long / many - 0.02), Vector3(0, -0.03, (k + 0.5) * long / many), "floor", Basis(Vector3.UP, r.randf_range(-0.03, 0.03)))
	s.solid(Vector3(1.7, 0.2, long), Vector3(0, -0.10, long * 0.5))
	for e: float in [-0.82, 0.82]:
		for z in [0.25, long - 0.95]: s.post(Vector3(e, -0.2, z), 1.25, 0.05, "red_paint", 7)
		s.beam(Vector3(e, 0.98, 0.1), Vector3(e, 0.98, long - 0.85), 0.06, 0.06, "red_paint"); s.beam(Vector3(e, 0.52, 0.1), Vector3(e, 0.52, long - 0.85), 0.05, 0.05, "red_paint"); s.solid(Vector3(0.08, 1.05, long - 0.8), Vector3(e, 0.52, long * 0.5 - 0.35))


## What's left of where it stood: four footings, and three steps up to nothing.
static func _was(s, _r, _look, _p) -> void:
	for x: float in [-1.7, 1.7]: for z: float in [-1.4, 1.4]: s.stand(Vector3(0.56, 0.36, 0.56), Vector3(x, -0.08, z), "quoin"); s.post(Vector3(x, 0.26, z), 0.10 + 0.06 * absf(x + z), 0.10, "bark", 7)
	for k in 3: s.box(Vector3(1.5, 0.17, 0.34), Vector3(0, 0.085 + 0.17 * k, 2.55 - 0.34 * k), "flag"); s.solid(Vector3(1.5, 0.17 * (k + 1), 0.34), Vector3(0, 0.085 * (k + 1), 2.55 - 0.34 * k))


static func _teahouse(s, r: RandomNumberGenerator, _look, _p) -> void:
	s.floor_y = -60.0; s.storey = 100.0; const X := 2.1; const Z := 1.8
	for k in 15: s.box(Vector3(0.27, 0.07, Z * 2.0), Vector3((k - 7) * 0.28, -0.035 + r.randf_range(-0.005, 0.005), 0), "floor")
	for z in [-1.4, 0.0, 1.4]: s.beam(Vector3(-X, -0.16, z), Vector3(X, -0.16, z), 0.16, 0.18, "bark")
	# its legs, as they came out of the ground
	for x: float in [-1.7, 1.7]:
		for z: float in [-1.4, 1.4]:
			var long := r.randf_range(0.8, 1.5); s.post(Vector3(x, -0.2 - long, z), long, 0.10, "bark", 8); s.egg(Vector3(x, -0.25 - long, z), Vector3(0.26, 0.20, 0.24), "earth", Basis(Vector3.UP, r.randf() * 3.0), 8, 6)
			for k in (0 if s.low else 4): var a := TAU * k / 4.0 + r.randf(); s.tube(PackedVector3Array([Vector3(x, -0.35 - long, z), Vector3(x + sin(a) * 0.16, -0.52 - long, z + cos(a) * 0.16), Vector3(x + sin(a) * 0.20, -0.74 - long, z + cos(a) * 0.22)]), 0.016, "bark", 4)
			s.post(Vector3(x, 0, z), 2.95, 0.085, "red_paint", 9); s.stand(Vector3(0.24, 0.12, 0.24), Vector3(x, 0, z), "quoin")
	# the rail: all round, but for where the plank comes in
	for q in [[Vector3(-X, 0, Z), Vector3(X, 0, Z)], [Vector3(X, 0, Z), Vector3(X, 0, -Z)], [Vector3(-X, 0, -Z), Vector3(-X, 0, Z)], [Vector3(X, 0, -Z), Vector3(0.05, 0, -Z)], [Vector3(-1.6, 0, -Z), Vector3(-X, 0, -Z)]]:
		var a: Vector3 = q[0]; var b: Vector3 = q[1]; for y in [0.10, 0.55, 0.95]: s.beam(a + Vector3.UP * y, b + Vector3.UP * y, 0.07, 0.07, "red_paint")
		var n := maxi(1, roundi(a.distance_to(b) / 0.5)); for k in n + 1: s.beam(a.lerp(b, float(k) / n), a.lerp(b, float(k) / n) + Vector3.UP * 0.98, 0.045, 0.045, "red_paint")
	for q in [[Vector3(-1.7, 2.82, 1.4), Vector3(1.7, 2.82, 1.4)], [Vector3(-1.7, 2.82, -1.4), Vector3(1.7, 2.82, -1.4)], [Vector3(-1.7, 2.82, -1.4), Vector3(-1.7, 2.82, 1.4)], [Vector3(1.7, 2.82, -1.4), Vector3(1.7, 2.82, 1.4)]]: s.beam(q[0], q[1], 0.12, 0.18, "trim")
	PIECES._little_roof(s, 5.2, 4.2, 2.95)
	# tea: a low table, two cushions, the pot, and what he sells it in
	s.box(Vector3(1.1, 0.07, 1.0), Vector3(0.9, 0.40, 0.55), "wood"); for x in [0.45, 1.35]: for z in [0.15, 0.95]: s.beam(Vector3(x, 0, z), Vector3(x, 0.38, z), 0.07, 0.07, "bark")
	s.turned(PackedVector2Array([Vector2(0.06, 0), Vector2(0.15, 0.05), Vector2(0.17, 0.13), Vector2(0.10, 0.20), Vector2(0.03, 0.22), Vector2(0.03, 0.26), Vector2(0.0, 0.27)]), Vector3(0.85, 0.435, 0.55), "bronze", 12); for q in [Vector2(1.18, 0.35), Vector2(1.2, 0.8), Vector2(0.55, 0.85)]: s.turned(PackedVector2Array([Vector2(0.03, 0), Vector2(0.055, 0.03), Vector2(0.06, 0.08), Vector2(0.05, 0.08), Vector2(0.04, 0.02)]), Vector3(q.x, 0.435, q.y), "cream", 9)
	for q in [[Vector3(0.9, 0.06, -0.28), "cloth"], [Vector3(-0.05, 0.06, 0.6), "cloth_blue"]]: s.egg(q[0], Vector3(0.32, 0.10, 0.32), q[1], Basis(), 12, 6)
	s.box(Vector3(1.3, 0.05, 0.28), Vector3(-1.2, 1.55, 1.5), "wood"); for k in 5: s.turned(PackedVector2Array([Vector2(0.05, 0), Vector2(0.09, 0.05), Vector2(0.08, 0.16), Vector2(0.045, 0.19), Vector2(0.05, 0.22), Vector2(0.0, 0.23)]), Vector3(-1.72 + k * 0.26, 1.58, 1.5), ["bronze", "gold", "jade", "bronze", "gold"][k], 9)
	for x in [-1.2, 1.2]: var at: Transform3D = s.at; s.at = at * Transform3D(Basis.IDENTITY, Vector3(x, 2.74, -1.4)); s.hang(0.0, 0.6, 0.5); _lamp(s, 0.19); s.unhang(); s.at = at


# ------------------------------------------------------------------ and the ones made of ice

static func _ice(s, r: RandomNumberGenerator, _look, _p, kind: int) -> void:
	match kind:
		0:                                                                       # a bucket of water, left out, tipped out, and a candle in the hole
			s.turned(PackedVector2Array([Vector2(0.24, 0), Vector2(0.27, 0.12), Vector2(0.29, 0.44), Vector2(0.25, 0.50), Vector2(0.17, 0.50), Vector2(0.15, 0.20), Vector2(0.0, 0.18)]), Vector3(0, -0.04, 0), "ice", 12); s.egg(Vector3(0, 0.26, 0), Vector3(0.12, 0.17, 0.12), "amber", Basis(), 9, 7)
		1:                                                                       # blocks, one on the other, with a roof on
			for k in 3: s.box(Vector3(0.44 - 0.07 * k, 0.26, 0.44 - 0.07 * k), Vector3(0, 0.12 + 0.27 * k, 0), "ice", Basis(Vector3.UP, 0.12 * (k - 1) + r.randf_range(-0.1, 0.1)))
			s.egg(Vector3(0, 0.42, 0), Vector3(0.23, 0.13, 0.23), "amber", Basis(), 9, 6); s.prism(4, 0.38, 0.80, 1.02, "ice", 0.04); s.egg(Vector3(0, 0.90, 0), Vector3(0.30, 0.10, 0.30), "snow", Basis(), 10, 5)
		_:                                                                       # and one that was a snowball fight
			for i in 7: var a := TAU * i / 7.0; s.egg(Vector3(sin(a) * 0.30, 0.10, cos(a) * 0.30), Vector3(0.13, 0.12, 0.13), "snow", Basis(), 8, 6)
			for i in 5: var a := TAU * (i + 0.5) / 5.0; s.egg(Vector3(sin(a) * 0.20, 0.30, cos(a) * 0.20), Vector3(0.12, 0.11, 0.12), "snow", Basis(), 8, 6)
			s.egg(Vector3(0, 0.50, 0), Vector3(0.14, 0.13, 0.14), "snow", Basis(), 8, 6); s.egg(Vector3(0, 0.20, 0), Vector3(0.17, 0.20, 0.17), "amber", Basis(), 9, 7)
	s.solid(Vector3(0.5, 0.6, 0.5), Vector3(0, 0.3, 0))
