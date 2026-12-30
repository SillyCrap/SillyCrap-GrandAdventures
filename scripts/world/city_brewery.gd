extends RefCounted
## What the brewers put up in Three Lantern City (docs/three-lantern-city.md): the vat at the top of the cliff, the flume that carries honey brew from there over the river to the market
## square, and the fountain it runs into, which is free. You can get in the flume. You end up in the fountain. The notice at the top says it isn't a slide.
##
## city_place.gd builds it, as city_town.gd's steps() does the houses.

const LAND := preload("res://scripts/world/city_land.gd")
const TOWN := preload("res://scripts/world/city_town.gd")
const MAKER := preload("res://scripts/buildings/building_maker.gd")
const FLUME := preload("res://scripts/props/play/flume.gd")
const PLACE := TOWN.PLACE
const SWEPT := {"snow": 0.12}

## The flume's floor, from the vat down to over the fountain: off the edge of the cliff, over the river north of the stone bridge, over the foot of Paper Street, past the bell shop.
const RUN := [Vector3(31.4, 62.92, -364.0), Vector3(31.8, 61.95, -359.8), Vector3(35.0, 60.7, -355.2), Vector3(41.4, 59.3, -352.2), Vector3(50.0, 57.7, -350.8), Vector3(59.0, 55.9, -350.0), Vector3(66.0, 54.3, -349.6), Vector3(72.4, 52.8, -348.5), Vector3(76.3, 51.75, -346.7)]
const DECK := Vector3(31.4, 62.84, -365.9)        # the middle of what you get in from
const CHAIN := Vector3(27.9, 55.95, -356.6)       # the barrel chain: how the barrels get up the cliff to the vat, and so do you; who stays in goes over the top and into the flume
const CHAIN_INTO := Vector3(33.45, 61.55, -357.45)
const TREAD := Vector3(23.4, 57.15, -357.75)      # the wheel the rat runs in
const POOL := 2.5                                 # the fountain: its corners, inside


## Where a leg of it may stand: not in the street, not in anybody's door, not in the tea fire.
static func _clear(at: Vector2) -> bool:
	for q in [[LAND.MAIN, 3.5], [LAND.PAPER, 2.7]]:
		for i in q[0].size() - 1: if at.distance_to(Geometry2D.get_closest_point_to_segment(at, Vector2(q[0][i].x, q[0][i].z), Vector2(q[0][i + 1].x, q[0][i + 1].z))) < q[1]: return false
	if at.distance_to(TOWN.FOUNTAIN) < 4.2 or at.distance_to(Vector2(TOWN.FIRE.x, TOWN.FIRE.z)) < 4.0 or at.distance_to(Vector2(DECK.x, DECK.z)) < 2.6: return false
	if at.x > 70.6 and at.x < 81.6 and at.y < -351.0: return false                       # (the bell shop's front)
	if absf(at.x - 56.6) < 1.2: return false                                             # (the quay's rail)
	return true


static func steps(parent: Node3D, ground: Callable, made: Dictionary) -> Array:
	return [
		["HoneyFlume", func(): made["HoneyFlume"] = FLUME.put(parent, RUN, ground, {"name": "HoneyFlume", "seed": 3, "last": 2.6, "pool": ground.call(TOWN.FOUNTAIN.x, TOWN.FOUNTAIN.y) + 0.41, "place": PLACE, "keep": _clear})],
		["HeadWorks", func(): made["HeadWorks"] = _head(parent, ground)],
		["BarrelChain", func(): var it: Node3D = load("res://scripts/props/barrel_chain.gd").new(); parent.add_child(it); it.build(CHAIN, 62.0 - CHAIN.y, CHAIN_INTO, {"tread": TREAD - CHAIN, "ground": ground, "place": PLACE}); _splash_board(parent); made["BarrelChain"] = it],
		["BrewFountain", func(): made["BrewFountain"] = _fountain(parent, ground)],
	]


static func _own(parent: Node3D, key: String, draw: Callable, at: Vector3, turn: float, called: String, place, far := 90.0) -> Node3D:
	var n := MAKER.own(key, {"style": "dock", "place": place, "seed": 7}, draw, far); n.name = called; n.position = at; n.rotation.y = turn; parent.add_child(n); return n


## Beside the flume, on the far side from the chain: a board for whoever's thrown a bit too well.
static func _splash_board(parent: Node3D) -> void:
	var n := _own(parent, "flume splash board", func(s, _r, _look, _p):
		s.floor_y = -60.0; s.storey = 100.0
		for k in 5: s.another(); s.beam(Vector3(0.10 + k * 0.05, 0.62 + k * 0.27, -1.25), Vector3(0.10 + k * 0.05, 0.62 + k * 0.27, 1.25), 0.06, 0.25, ["wood", "floor", "bark"][k % 3])
		for z: float in [-1.0, 0.0, 1.0]: s.beam(Vector3(0.10, 0.10, z), Vector3(0.42, 1.92, z), 0.10, 0.11, "bark")
		s.solid(Vector3(0.14, 1.5, 2.5), Vector3(0.26, 1.2, 0)), Vector3(34.02, 61.30, -357.74), 0.61, "SplashBoard", PLACE)
	_says(n, "GOOD THROW", Vector3(0.02, 1.32, 0), -PI * 0.5, 0.0040)


## The top end: a deck on the edge of the upper town, three steps up, with the vat on it. There's always honey running out of the vat, so there's always honey in the flume.
static func _head(parent: Node3D, ground: Callable) -> Node3D:
	var low: float = ground.call(DECK.x, DECK.z) - DECK.y; var n := _own(parent, "honey vat", _vat.bind(low), DECK, 0.0, "HeadWorks", PLACE); var L = load("res://scripts/liquid/liquid.gd")
	n.add_child(L.pour(Vector3(-0.16, 1.02, 1.52), 0.20, 0.13)); n.add_child(L.drips([Vector3(-1.42, 0.62, 0.85), Vector3(-0.9, 0.42, 1.05)], 0.0, "honey"))
	_says(n, "NOT A SLIDE", Vector3(1.53, 1.62, -1.412), PI, 0.0023); return n


static func _vat(s, r: RandomNumberGenerator, _look, _p, low: float) -> void:
	s.floor_y = -60.0; s.storey = 100.0
	for k in 11: var z := -1.72 + k * 0.33; s.another(); s.box(Vector3(3.7 + r.randf_range(-0.1, 0.1), 0.07, 0.31), Vector3(r.randf_range(-0.03, 0.03), -0.035, z), ["floor", "wood", "floor"][k % 3])
	for x: float in [-1.55, 0.0, 1.55]: s.beam(Vector3(x, -0.16, -1.8), Vector3(x, -0.16, 1.75), 0.17, 0.18, "bark")
	for x: float in [-1.55, 1.55]: for z: float in [-1.5, 1.5]: s.post(Vector3(x, low - 0.6, z), -low + 0.42, 0.12, "bark", 9); s.stand(Vector3(0.42, 0.4, 0.42), Vector3(x, low - 0.25, z), "rubble")
	s.solid(Vector3(3.7, 0.4, 3.6), Vector3(0, -0.2, -0.05))
	# up onto it, from the lane
	var steps := 3; s.ramp(Vector3(0.75, low, -3.15), Vector3(0.75, 0.0, -1.70), 1.9)
	for k in steps: s.another(); var t := (k + 0.5) / steps; s.box(Vector3(1.95, 0.09, 0.44), Vector3(0.75, lerpf(low, 0.0, t) + 0.02, lerpf(-3.10, -1.86, t)), "floor"); s.stand(Vector3(0.2, 0.5, 0.36), Vector3(0.0, lerpf(low, 0.0, t) - 0.5, lerpf(-3.10, -1.86, t)), "bark"); s.stand(Vector3(0.2, 0.5, 0.36), Vector3(1.5, lerpf(low, 0.0, t) - 0.5, lerpf(-3.10, -1.86, t)), "bark")
	# the vat, on two sleepers, bulging at the hoops
	var at := Vector3(-0.92, 0.0, 0.25); for z: float in [-0.5, 0.5]: s.box(Vector3(1.9, 0.34, 0.24), at + Vector3(0, 0.17, z), "bark")
	var n := 26; var tall := 1.95; var prof := func(t: float) -> float: return 0.98 + 0.13 * sin(PI * clampf(t * 0.9 + 0.05, 0.0, 1.0))
	for k in n:
		var a := TAU * k / n; s.another(); var rows := []
		for i in (7 if not s.low else 3):
			var t: float = i / (6.0 if not s.low else 2.0); var q: float = prof.call(t); var row := PackedVector3Array()
			for e: float in [-0.5, -0.36, 0.0, 0.36, 0.5]: var b := a + TAU * e / n; row.append(at + Vector3(sin(b), 0, cos(b)) * (q - (0.012 if absf(e) > 0.4 else 0.0)) + Vector3.UP * (0.34 + t * tall))
			rows.append(row)
		s.sheet(rows, ["wood", "floor", "wood", "under"][r.randi() % 4], false)
	for t: float in [0.10, 0.36, 0.66, 0.92]: var q: float = prof.call(t); s.turned(PackedVector2Array([Vector2(q - 0.02, -0.055), Vector2(q + 0.022, -0.05), Vector2(q + 0.022, 0.05), Vector2(q - 0.02, 0.055)]), at + Vector3.UP * (0.34 + t * tall), "copper", n)
	s.turned(PackedVector2Array([Vector2(1.02, 0.0), Vector2(0.92, 0.0), Vector2(0.90, -0.16), Vector2(0.0, -0.16)]), at + Vector3.UP * (0.34 + tall), "honey", n)
	s.solid(Vector3(1.75, 2.3, 1.75), at + Vector3.UP * 1.15); s.solid(Vector3(1.2, 2.3, 2.15), at + Vector3.UP * 1.15)
	# a roof over it: it's not the snow, it's the cats
	for x: float in [-1.12, 1.12]: for z: float in [-1.12, 1.12]: s.post(at + Vector3(x, 0.0, z), 3.35, 0.07, "red_paint", 8)
	for x: float in [-1.12, 1.12]: s.beam(at + Vector3(x, 3.33, -1.4), at + Vector3(x, 3.33, 1.4), 0.12, 0.13, "wood")
	for e: float in [-1.0, 1.0]:
		var a := at + Vector3(0, 4.20, 0); var rows := []
		for q in [[0.0, 0.0], [0.45, -0.42], [0.95, -0.74], [1.55, -0.92]]: rows.append(PackedVector3Array([a + Vector3(e * q[0], q[1], -1.62), a + Vector3(e * q[0], q[1], 0.0), a + Vector3(e * q[0], q[1], 1.62)]))
		s.sheet(rows, "roof", e < 0.0); s.sheet(rows.map(func(w): return PackedVector3Array([w[0] - Vector3.UP * 0.09, w[1] - Vector3.UP * 0.09, w[2] - Vector3.UP * 0.09])), "under", e > 0.0)
		s.beam(rows[3][0] - Vector3.UP * 0.04, rows[3][2] - Vector3.UP * 0.04, 0.07, 0.12, "red_paint")
		for z: float in [-1.60, 1.60]: for i in 3: s.beam(rows[i][0 if z < 0.0 else 2] - Vector3.UP * 0.045, rows[i + 1][0 if z < 0.0 else 2] - Vector3.UP * 0.045, 0.07, 0.13, "red_paint")
		s.hull(PackedVector3Array([a + Vector3(0, 0, -1.62), a + Vector3(0, 0, 1.62), a + Vector3(e * 1.55, -0.92, -1.62), a + Vector3(e * 1.55, -0.92, 1.62), a + Vector3(0, -0.12, -1.62), a + Vector3(0, -0.12, 1.62), a + Vector3(e * 1.55, -1.02, -1.62), a + Vector3(e * 1.55, -1.02, 1.62)]))
		if s.snow > 0.05: s.sheet(rows.slice(0, 3).map(func(w): return PackedVector3Array([w[0] + Vector3(0, 0.05, 0.1), w[1] + Vector3(0, 0.15, 0), w[2] + Vector3(0, 0.05, -0.1)])), "snow", e < 0.0)
	s.beam(at + Vector3(0, 4.24, -1.7), at + Vector3(0, 4.24, 1.7), 0.16, 0.15, "ridge")
	# the spout, and the pipe it comes up in
	s.tube(PackedVector3Array([at + Vector3(0.5, 0.92, 0.72), Vector3(-0.30, 0.99, 1.26), Vector3(-0.18, 1.03, 1.46)]), PackedFloat32Array([0.15, 0.14, 0.17]), "copper", 12); s.tube(PackedVector3Array([at + Vector3(0.5, 1.22, 0.66), at + Vector3(0.62, 1.22, 0.84)]), 0.035, "gold", 8); s.box(Vector3(0.32, 0.05, 0.06), at + Vector3(0.62, 1.22, 0.86), "gold", Basis(Vector3.UP, 0.6))
	s.tube(PackedVector3Array([Vector3(-2.3, low - 0.3, 0.2), Vector3(-2.3, 2.2, 0.2), Vector3(-2.2, 2.62, 0.2), Vector3(-1.9, 2.76, 0.2), Vector3(-1.15, 2.72, 0.2), Vector3(-0.98, 2.56, 0.2)]), 0.085, "copper", 10)
	for y: float in [0.5, 1.7]: s.tube(PackedVector3Array([Vector3(-2.3, y - 0.05, 0.2), Vector3(-2.3, y + 0.05, 0.2)]), 0.125, "gold", 10)
	# rails either side, and what it says
	for x: float in [-1.72, 1.72]:
		s.beam(Vector3(x, 0.86, -1.66), Vector3(x, 0.86, 1.62), 0.09, 0.09, "red_paint"); s.beam(Vector3(x, 0.45, -1.66), Vector3(x, 0.45, 1.62), 0.05, 0.08, "wood"); s.solid(Vector3(0.12, 1.0, 3.3), Vector3(x, 0.5, 0))
		for z: float in [-1.66, 0.0, 1.62]: s.post(Vector3(x, -0.1, z), 1.12, 0.055, "red_paint", 8); s.egg(Vector3(x, 1.05, z), Vector3(0.075, 0.06, 0.075), "gold")
	s.post(Vector3(1.53, 0.0, -1.34), 1.95, 0.05, "wood", 8); s.another(); s.box(Vector3(1.10, 0.42, 0.05), Vector3(1.53, 1.62, -1.38), "sign"); for e: float in [-1.0, 1.0]: s.box(Vector3(1.18, 0.05, 0.07), Vector3(1.53, 1.62 + e * 0.225, -1.38), "gold")
	s.beam(Vector3(-2.04, 3.20, 1.37), Vector3(0.20, 3.20, 1.37), 0.08, 0.09, "red_paint"); s.lamp(Vector3(-0.92, 2.72, 1.37)); s.hang(3.16, 0.3, 0.5); s.tube(PackedVector3Array([Vector3(-0.92, 3.18, 1.37), Vector3(-0.92, 2.90, 1.37)]), 0.012, "rope", 5)
	s.egg(Vector3(-0.92, 2.72, 1.37), Vector3(0.19, 0.20, 0.19), "red_lantern", Basis(), 14, 10); for y: float in [2.54, 2.90]: s.tube(PackedVector3Array([Vector3(-0.92, y - 0.025, 1.37), Vector3(-0.92, y + 0.025, 1.37)]), 0.085, "gold", 10)
	s.tube(PackedVector3Array([Vector3(-0.92, 2.52, 1.37), Vector3(-0.92, 2.28, 1.37)]), PackedFloat32Array([0.022, 0.035]), "red_paint", 6); s.unhang()


## The bottom end: six-sided, like everything honey's in, with a step round it, brass taps, a cup on a chain at each, and one of the old ones holding it up from behind. The turtle was here
## before the fountain, and the fountain before the square.
static func _fountain(parent: Node3D, ground: Callable) -> Node3D:
	var c := TOWN.FOUNTAIN; var y: float = ground.call(c.x, c.y); var n := _own(parent, "brew fountain", _basin, Vector3(c.x, y, c.y), 0.0, "BrewFountain", SWEPT, 110.0); var L = load("res://scripts/liquid/liquid.gd")
	n.add_child(L.pool({"kind": "honey", "outline": _six(POOL + 0.04), "at": Vector3(0, 0.40, 0), "filled": true, "seed": 3}))
	var behind := Vector3(sin(TAU / 3.0), 0, cos(TAU / 3.0))          # (to the bell shop's side)
	var foot := _own(n, "brew fountain's turtle's foot", _plinth, behind * 3.66, atan2(-behind.x, -behind.z), "OldTurtle", SWEPT); var t := (load("res://assets/models/props/turtle.glb") as PackedScene).instantiate() as Node3D; foot.add_child(t); t.rotation = Vector3(0, 0, PI)
	var box := AABB(); var first := true; for m: MeshInstance3D in t.find_children("*", "MeshInstance3D", true, false): var b: AABB = m.transform * m.get_aabb(); box = b if first else box.merge(b); first = false
	var k := 2.2 / maxf(box.size.x, box.size.z); t.scale = Vector3.ONE * k; t.position = Vector3(box.get_center().x * k, 0.72 + box.end.y * k, -box.get_center().z * k)
	load("res://scripts/world/old_stone.gd").carve(t, 0.18)
	n.add_child(L.pour(behind * 2.30 + Vector3.UP * 1.02, 0.41, 0.05))
	var taps := []; for i in 6: if i != 2: var a := TAU * i / 6.0; taps.append(Vector3(sin(a), 0, cos(a)) * 2.83 + Vector3.UP * 0.36)
	n.add_child(L.drips(taps, 0.24, "honey")); n.add_child(L.spill([[Vector3(-2.2, 0.03, 2.6), 0.42], [Vector3(-1.5, 0.03, 3.2), 0.22], [Vector3(-2.9, 0.03, 2.0), 0.18], [Vector3(1.1, 0.03, 3.3), 0.26]], 4))
	_says(n, "FREE HONEY BREW\nONE CUP EACH\n(WE ARE COUNTING)\n(WE HAVE LOST COUNT)", Vector3(4.3, 1.36, -2.6), 1.2, 0.00158); return n


## Six corners, one of them to the north: [r] metres out.
static func _six(r: float) -> PackedVector2Array:
	var out := PackedVector2Array(); for i in 6: var a := TAU * (i + 0.5) / 6.0; out.append(Vector2(sin(a), cos(a)) * r)
	return out


static func _basin(s, r: RandomNumberGenerator, _look, _p) -> void:
	s.ring(_six(3.62), _six(2.95), -0.45, 0.20, "quoin", true); s.ring(_six(3.70), _six(3.50), -0.45, 0.10, "stone")
	s.ring(_six(3.02), _six(2.62), 0.0, 0.40, "stone", true); s.ring(_six(3.10), _six(POOL), 0.40, 0.52, "quoin", true); s.slab(_six(2.7), -0.3, 0.21, "stone", PackedVector2Array(), true)
	for i in 6:
		var a := TAU * i / 6.0; var out := Vector3(sin(a), 0, cos(a)); var side := Vector3(cos(a), 0, -sin(a)); var c := TAU * (i + 0.5) / 6.0; var corner := Vector3(sin(c), 0, cos(c))
		s.another(); s.stand(Vector3(0.46, 0.74, 0.46), corner * 2.92 - Vector3.UP * 0.05, "quoin"); s.solid(Vector3(0.46, 0.74, 0.46), corner * 2.92 + Vector3.UP * 0.32); s.turned(PackedVector2Array([Vector2(0.16, 0.0), Vector2(0.20, 0.10), Vector2(0.15, 0.24), Vector2(0.05, 0.32), Vector2(0.0, 0.33)]), corner * 2.92 + Vector3.UP * 0.69, "stone", 12)
		if i == 2: continue
		s.at = Transform3D(Basis(side, Vector3.UP, out), out * 2.62)
		s.prism(6, 0.0, 0.0, 0.0, "gold"); s.tube(PackedVector3Array([Vector3(0, 0.30, -0.05), Vector3(0, 0.31, 0.12), Vector3(0, 0.29, 0.20), Vector3(0, 0.22, 0.215)]), PackedFloat32Array([0.045, 0.04, 0.04, 0.045]), "gold", 10); s.box(Vector3(0.17, 0.03, 0.035), Vector3(0, 0.385, 0.10), "gold"); s.tube(PackedVector3Array([Vector3(0, 0.30, 0.10), Vector3(0, 0.38, 0.10)]), 0.018, "gold", 6)
		var cup := Vector3(0.24 + r.randf() * 0.1, 0.20, 0.10); s.turned(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.062, 0.0), Vector2(0.075, 0.13), Vector2(0.066, 0.13), Vector2(0.055, 0.02), Vector2(0.0, 0.02)]), cup, ["wood", "copper", "wood"][i % 3], 10)
		s.tube(PackedVector3Array([Vector3(0.09, 0.42, 0.03), Vector3(0.15, 0.30, 0.05), cup + Vector3(-0.06, 0.08, 0)]), 0.010, "dark", 5)
		s.at = Transform3D.IDENTITY
	# the notice
	var at := Transform3D(Basis(Vector3.UP, 1.2), Vector3(4.3, 0.0, -2.6)); s.at = at; s.another()
	for x: float in [-0.62, 0.62]: s.post(Vector3(x, -0.3, -0.06), 2.12, 0.05, "wood", 8); s.solid(Vector3(0.14, 1.8, 0.14), Vector3(x, 0.9, -0.06))
	s.box(Vector3(1.42, 0.86, 0.05), Vector3(0, 1.36, -0.05), "sign"); for e: float in [-1.0, 1.0]: s.box(Vector3(1.52, 0.055, 0.08), Vector3(0, 1.36 + e * 0.45, -0.05), "gold")
	s.at = Transform3D.IDENTITY


static func _plinth(s, _r, _look, _p) -> void:
	s.stand(Vector3(1.9, 0.44, 2.5), Vector3(0, -0.12, 0), "stone"); s.another(); s.stand(Vector3(1.64, 0.40, 2.24), Vector3(0, 0.32, 0), "quoin"); s.solid(Vector3(1.8, 0.9, 2.4), Vector3(0, 0.27, 0)); s.solid(Vector3(1.4, 0.9, 1.9), Vector3(0, 1.1, 0))


static func _says(on: Node3D, text: String, at: Vector3, turn: float, size: float) -> void:
	var l := Label3D.new(); l.text = text; l.font_size = 64; l.pixel_size = size; l.outline_size = 0; l.modulate = Color("f0dfb8"); l.position = at; l.rotation.y = turn; l.visibility_range_end = 30.0; l.double_sided = false; on.add_child(l)
