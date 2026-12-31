extends Node3D
## Cloud Dock, on the mountain's side (docs/cloud-dock.md): the gate where the cliff path comes up, the cobbled yard, the harbourmaster's hall on its terrace with
## the spring beside it, the lookout on its headland, and the wharves off the edge, on two levels, with a dolphin at the big one. Under the boardwalk live the
## rats who do the freight. The boardwalk goes on along the cliff, past the Hanging Teapot, to the rope bridge and the floating harbour (sky_harbour.gd).
## dock_land.gd is the ground, dock_folk.gd who's about. Everything's in the world's metres.

const LAND := preload("res://scripts/world/dock_land.gd")
const SKYP := preload("res://scripts/world/harbour_place.gd")
const MAKER := preload("res://scripts/buildings/building_maker.gd")
const PIECES := preload("res://scripts/buildings/pieces.gd")
const DOCKS := preload("res://scripts/buildings/harbour.gd")
const BOARDWALK := preload("res://scripts/buildings/boardwalk.gd")
const PAVING := preload("res://scripts/buildings/paving.gd")
const STALL := preload("res://scripts/buildings/stall.gd")
const WAYFIND := preload("res://scripts/world/cloud_ferry_wayfinding.gd")
const PLACE := {"rock": 0.5, "snow": 0.45, "cold": 0.5, "wind": 0.6, "green": 0.3}
const RED := {"wall": Color("c9583c"), "post": Color("a82a1f"), "trim": Color("2f6f7c"), "door": Color("8a2018")}
const TAR := {"wall": Color("6b5644"), "post": Color("3c2c20"), "trim": Color("8a3b25"), "door": Color("5a3a26"), "wood": Color("6a523c")}

const MAIN := [Vector3(60.0, 32.0, -73.0), Vector2(26.0, 10.6), 2.0, 13.2]                 # the main wharf: middle of its back edge, how wide and how far out, where its gangway is (to its left), how long that is
const LOWER := [Vector3(85.4, 28.4, -77.6), Vector2(14.0, 10.4)]                          # the rats' wharf
const DOWN := [Vector3(73.0, 32.0, -81.4), Vector3(78.4, 28.4, -81.4)]                    # the stairs from one to the other
const PLANKS := [Vector3(47.0, 32.0, -81.2), Vector3(41.0, 32.0, -82.2)]                  # the bridge over the falling stream
const UP := LAND.UP                                                       # and the stairs up to the lookout
const TEA := Vector3(113.2, 32.56, -83.3)
const STEPS := [Vector3(38.8, 37.0, -57.8), Vector3(46.2, 32.0, -57.8)]                   # up to the hall
const SQUARES := {"yard": [Vector2(47.4, -71.6), Vector2(63.8, -71.6), Vector2(63.8, -53.4), Vector2(47.4, -53.4)], "terrace": [Vector2(35.6, -63.0), Vector2(39.0, -63.0), Vector2(39.0, -52.4), Vector2(35.6, -52.4)]}
const WAYS := [[[Vector2(52.5, -47.0), Vector2(52.7, -50.6), Vector2(53.4, -54.0)], 3.8], [[Vector2(140.0, -72.4), Vector2(143.6, -72.0), Vector2(147.6, -72.0)], 4.0]]
## name, where, which way it faces (0 south, 90 east, 180 north, 270 west), what it is, how high its ground is
const HOUSES := [
	["Hall", Vector2(31.2, -57.8), 90.0, {"style": "temple", "shape": "plain", "seed": 5, "bays": 3, "deep": 2, "bay": 2.6, "storeys": 2, "high": 3.4, "tiles": "gold", "roof": "hip", "porch": 1.5, "base": 0.5, "rich": 1.0, "lit": 0.95, "age": 0.25, "yard": 0.0, "colours": RED, "name": "HARBOUR MASTER · AT LUNCH"}, 37.0],
	["Lookout", Vector2(32.6, -80.4), 45.0, {"style": "pavilion", "seed": 12, "sides": 4, "storeys": 2, "tiles": "red", "rich": 0.9, "bay": 3.0, "lit": 0.95, "colours": RED}, 35.6],
	["Chandlery", Vector2(63.4, -57.4), 270.0, {"style": "shop", "shape": "plain", "seed": 33, "trade": "general", "bays": 3, "deep": 2, "bay": 2.4, "storeys": 2, "roof": "hip_gable", "tiles": "grey", "garden": 0.0, "base": 0.25, "porch": 0.0, "lit": 0.95, "colours": TAR, "name": "ROPE, HOPE & SOAP"}, 32.0],
	["RopeShed", Vector2(63.0, -67.2), 270.0, {"style": "workshop", "shape": "plain", "seed": 14, "trade": "general", "bays": 3, "deep": 2, "bay": 2.4, "storeys": 1, "high": 3.2, "roof": "gable", "tiles": "grey", "garden": 0.0, "base": 0.2, "porch": 0.0, "lit": 0.85, "colours": TAR, "name": "KNOT MY PROBLEM"}, 32.0]]
const THINGS := [
	["street", "pull_cart", null, Vector2(50.4, -66.8), 200.0], ["yard", "crates", null, Vector2(48.6, -69.8), 12.0], ["yard", "barrels", null, Vector2(62.4, -71.5), 0.0], ["yard", "crates", null, Vector2(60.2, -62.6), 80.0], ["yard", "bottle_crates", null, Vector2(59.6, -53.8), 0.0],
	["street", "mahjong", null, Vector2(49.4, -61.4), 24.0], ["street", "scratching_post", null, Vector2(48.2, -64.0), 0.0], ["street", "trough", null, Vector2(57.6, -51.8), 0.0], ["street", "incense", null, Vector2(38.6, -61.0), 0.0], ["street", "koi_jar", null, Vector2(36.6, -53.6), 0.0],
	["yard", "firewood", null, Vector2(28.2, -51.8), 90.0], ["yard", "jars", null, Vector2(27.8, -64.0), 0.0], ["street", "drum", null, Vector2(37.4, -78.0), 250.0],
	["yard", "g3d_crab_trap", Vector3(1.0, 0.8, 1.0), Vector2(48.6, -82.4), 30.0, 32.0], ["yard", "g3d_crab_trap", Vector3(1.0, 0.8, 1.0), Vector2(49.7, -82.6), 100.0, 32.0], ["yard", "g3d_coiled_rope", Vector3(0.9, 0.4, 0.9), Vector2(60.7, -71.3), 0.0], ["yard", "g3d_coiled_rope", Vector3(0.8, 0.4, 0.8), Vector2(91.2, -78.8), 70.0, 28.4], ["yard", "g3d_lobster_pot", Vector3(0.9, 0.6, 0.9), Vector2(90.0, -78.6), 200.0, 28.4],
	["yard", "ph_barrel_stove", Vector3(0.75, 1.05, 0.75), Vector2(87.3, -74.95), 180.0], ["yard", "firewood", null, Vector2(76.4, -74.7), 180.0]]
const STALLS := [["noodles", Vector2(48.8, -54.9), 90.0, "NOODLES FROM A HEIGHT"]]
const LANTERNS := [Vector2(50.4, -49.6), Vector2(54.9, -48.6), Vector2(38.4, -64.6), Vector2(33.3, -76.7), Vector2(142.4, -69.6), Vector2(145.8, -74.0)]
const FENCES := [
	[[Vector2(39.6, -51.4), Vector2(39.7, -54.6)], "rails"], [[Vector2(39.7, -61.0), Vector2(39.5, -64.6)], "rails"], [[Vector2(29.0, -82.8), Vector2(33.0, -83.9), Vector2(36.0, -83.2)], "rails"], [[Vector2(37.6, -77.6), Vector2(38.6, -79.6)], "rails"],
	[[Vector2(64.6, -71.6), Vector2(72.4, -72.2)], "rails"], [[Vector2(45.2, -70.8), Vector2(44.4, -68.2), Vector2(45.0, -64.6)], "rails"], [[Vector2(139.6, -69.4), Vector2(142.0, -68.8), Vector2(146.4, -69.0)], "rails"]]
const TURTLE := Vector2(29.0, -77.4)

var made := {}


static func on(p: Vector2, up := 0.0) -> Vector3: return Vector3(p.x, LAND.ground_y(p.x, p.y) + up, p.y)
static func ground(x: float, z: float) -> float: return LAND.ground_y(x, z) if LAND.BOX.has_point(Vector2(x, z)) else LAND.bed(x)


func build(level: Node, live := true) -> Node3D:
	name = "CloudDock"; var folk = level.folk if level and "folk" in level else null; var land = LAND.land(); var earth: Node3D = land.build() if live else null
	if earth: earth.name = "DockLand"; add_child(earth)
	for w in WAYS: PAVING.street(self, w[0], w[1], ground, {"seed": int(w[1] * 10.0), "size": 0.9})
	for k in SQUARES: PAVING.square(self, PackedVector2Array(SQUARES[k]), ground, {"seed": 3 if k == "yard" else 6, "size": 0.9})
	_wharves(); _walks(); _gate(); _burrow()
	for h in HOUSES:
		var o: Dictionary = h[3].duplicate(true); o.merge({"place": PLACE, "walk_in": h[0] != "Lookout", "has": {"path": false, "bank": false, "yard": false, "street": false, "guard": h[0] == "Hall", "sign": h[3].has("name")}}); var m: Node3D = MAKER.make(o); m.name = h[0]; m.position = Vector3(h[1].x, h[4] + 0.02, h[1].y); m.rotation.y = deg_to_rad(h[2]); add_child(m); made[h[0]] = m
	for t in THINGS: var n: Node3D = MAKER.piece(t[0], t[1], t[2] if t[2] != null else Vector3.ONE, {"seed": int(t[3].x * 7.0) % 9, "place": PLACE}); n.position = on(t[3]) if t.size() < 6 else Vector3(t[3].x, t[5], t[3].y); n.rotation.y = deg_to_rad(t[4]); add_child(n)
	for i in STALLS.size(): var t: Array = STALLS[i]; made["Stall%d" % i] = STALL.put(self, Transform3D(Basis(Vector3.UP, deg_to_rad(t[2])), on(t[1])), {"trade": t[0], "seed": i + 5, "name": t[3], "place": PLACE})
	for i in LANTERNS.size(): var l: Node3D = MAKER.piece("street", "stone_lantern", Vector3.ONE, {"seed": i % 3, "place": PLACE}); l.position = on(LANTERNS[i]); add_child(l)
	_fences(); _water(live); _turtle(); _freight()
	if live: _queue_live_sounds()
	made["Crane"] = load("res://scripts/world/tread_crane.gd").put(self, folk)
	return self


func _piece(key: String, draw: Callable, at: Vector3, turn: float, called: String, far := 60.0, more := {}) -> Node3D:
	var o := {"style": "dock", "seed": 5, "place": PLACE}; o.merge(more, true); var n := MAKER.own("cloud dock " + key, o, draw, far); n.name = called; n.position = at; n.rotation.y = deg_to_rad(turn); add_child(n); made[called] = n; return n


# ------------------------------------------------------------------------------------------- the wharves

func _wharves() -> void:
	for q in [["Main", MAIN, {"cranes": 1, "lamps": 4, "cargo": 0.8, "keep": [Rect2(-1.4, 0, 6.8, MAIN[1].y), Rect2(-12.6, 3.0, 8.4, 7.4), Rect2(-13.0, 0.0, 3.0, 10.6)], "gaps": [["front", MAIN[2], 6.4], ["left", 8.4, 3.2], ["right", 8.2, 3.0], ["left", 2.2, 3.6]]}],
			["Lower", LOWER, {"cranes": 0, "lamps": 3, "cargo": 0.95, "keep": [Rect2(-7.0, 2.4, 14.0, 3.2), Rect2(-0.8, 0.0, 7.8, 3.0)], "gaps": [["right", 3.8, 3.2]]}]]:
		var w: Array = q[1]; var at := Transform3D(Basis(Vector3.UP, PI), w[0]); var seed_ := hash(q[0]) % 97
		made[q[0]] = DOCKS.wharf(self, at, w[1], seed_, {"place": PLACE, "dock": {"stall": false, "rail": "poles", "open": []}.merged(q[2])}, ground)
		if w.size() > 2: made[q[0] + "Gangway"] = DOCKS.wharf(self, at * Transform3D(Basis.IDENTITY, Vector3(w[2], 0, w[1].y)), Vector2(DOCKS.GANGWAY, w[3]), seed_ + 1, {"place": PLACE, "dock": {"cranes": 0, "lamps": 2, "cargo": 0.0, "stall": false, "open": [], "rail": "rope", "gaps": [["front", 0.0, 4.3]], "front_of": true, "signal": 0}}, ground)
	WAYFIND.mainland(made["Main"], made["MainGangway"])
	made["Tea"] = DOCKS.wharf(self, Transform3D(Basis(Vector3.UP, PI), TEA), Vector2(9.0, 4.8), 11, {"place": PLACE, "dock": {"cranes": 0, "lamps": 2, "cargo": 0.0, "stall": false, "rail": "poles", "open": [], "gaps": [["back", 0.0, 9.0]]}}, ground)
	made["TeaStall"] = STALL.put(self, Transform3D(Basis.IDENTITY, TEA + Vector3(2.4, 0.0, -2.9)), {"trade": "tea", "seed": 4, "name": "THE HANGING TEAPOT", "place": PLACE})


## Where a dolphin's saddle is at one of the wharves.
static func saddle(w: Array) -> Vector3: return w[0] + Vector3(-w[2], 0, -(w[1].y + w[3] + 2.7))


func _walks() -> void:
	var o := {"place": PLACE}
	for w in DOCKS.walk(self, PackedVector3Array(DOWN), o.merged({"wide": 2.8, "rail": "poles"}), ground): w.name = "DownStairs"
	made["Planks"] = DOCKS.walk(self, PackedVector3Array(PLANKS), o.merged({"wide": 2.8, "rail": "poles"}), ground)[0]
	made["UpStairs"] = DOCKS.walk(self, PackedVector3Array(UP), o.merged({"wide": 2.6, "rail": "poles"}), ground)[0]
	made["Walk"] = BOARDWALK.lay(self, LAND.WALK, {"bed": ground, "cliff": true, "wide": 3.2, "seed": 4, "wander": 0.10, "lamps": 8.0, "place": PLACE, "age": 0.35, "open": [[6.4, 8.8], [37.6, 46.6]]})
	_piece("hall steps", SKYP._stairs.bind(5.2, STEPS[0].y - STEPS[1].y, STEPS[1].x - STEPS[0].x), Vector3(STEPS[0].x, STEPS[1].y, STEPS[0].z), 90.0, "HallSteps", 100.0)


# ------------------------------------------------------------------------------------------- the gate

## An old stone arch with a tiled roof on: it was here before the harbour.
func _gate() -> void:
	var g := _piece("gate", _arch, on(Vector2(52.7, -50.4), -0.04), 0.0, "OldGate", 90.0); var back := 1
	for turn in [0.0, PI]:
		var l := Label3D.new(); l.text = "CLOUD DOCK"; l.font_size = 72; l.pixel_size = 0.0050; l.outline_size = 0; l.modulate = Color("f2dca6"); l.position = Vector3(0, 3.98, 0.64 * back); l.rotation.y = turn; l.double_sided = false; l.visibility_range_end = 50.0; g.add_child(l); back = -1


static func _arch(s, r: RandomNumberGenerator, _look, p) -> void:
	const OPEN := 1.75; const SPRING := 2.0; const WIDE := 2.95; const HIGH := 4.55; const THICK := 1.10
	var was: Transform3D = s.at; s.at = was * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO)           # (drawn lying down and stood up)
	var line := PackedVector2Array([Vector2(-WIDE, 0.5), Vector2(-WIDE, -HIGH), Vector2(WIDE, -HIGH), Vector2(WIDE, 0.5), Vector2(OPEN, 0.5)])
	for i in 13: var a := PI * i / 12.0; line.append(Vector2(cos(a) * OPEN, -SPRING - sin(a) * OPEN))
	line.append(Vector2(-OPEN, 0.5)); s.slab(line, -THICK * 0.5, THICK * 0.5, "stone"); s.at = was
	for i in 13:                                                            # the ring of the arch
		var a := PI * (i + 0.5) / 13.0; var out := Vector3(cos(a), sin(a), 0); s.another(); s.box(Vector3(0.44, 0.40 + r.randf() * 0.03, THICK + 0.10 + r.randf() * 0.04), Vector3(0, SPRING, 0) + out * (OPEN + 0.20), "quoin", Basis(Vector3.BACK, a))
	for e in [-1.0, 1.0]:
		for k in 5: s.another(); var w := 0.52 if k % 2 == 0 else 0.72; s.box(Vector3(w, 0.39, THICK + 0.10), Vector3(e * (OPEN + w * 0.5 - 0.02), 0.2 + k * 0.40, 0), "quoin"); s.another(); s.box(Vector3(w, 0.86, THICK + 0.10), Vector3(e * (WIDE - w * 0.5 + 0.04), 0.43 + k * 0.88, 0), "quoin")
		s.box(Vector3(WIDE - OPEN + 0.34, 0.5, THICK + 0.44), Vector3(e * (WIDE + OPEN) * 0.5, 0.05, 0), "quoin"); s.solid(Vector3(WIDE - OPEN, HIGH + 0.5, THICK), Vector3(e * (WIDE + OPEN) * 0.5, HIGH * 0.5, 0))
		s.stand(Vector3(0.9, 0.5, 0.8), Vector3(e * (WIDE + 0.62), -0.2, 0.0), "cliff")
	s.solid(Vector3(OPEN * 2.0, 0.8, THICK), Vector3(0, HIGH - 0.4, 0))
	s.box(Vector3(WIDE * 2.0 + 0.3, 0.18, THICK + 0.34), Vector3(0, HIGH + 0.05, 0), "trim_stone")
	for z in [-1.0, 1.0]: s.box(Vector3(2.7, 0.66, 0.07), Vector3(0, 3.98, z * (THICK * 0.5 + 0.045)), "dark"); for y in [3.63, 4.33]: s.box(Vector3(2.82, 0.07, 0.11), Vector3(0, y, z * (THICK * 0.5 + 0.05)), "gold")
	PIECES._little_roof(s, WIDE * 2.0 + 1.3, THICK + 1.5, HIGH + 0.34)
	for e in [-1.0, 1.0]: s.beam(Vector3(e * 1.1, HIGH + 0.10, 0), Vector3(e * 1.1, HIGH + 0.40, 0), 0.3, THICK, "post")
	if p.snow > 0.05: for e in [-1.0, 1.0]: s.cushion(Vector2(0.95, 0.85), Vector3(e * (WIDE + 0.62), 0.29, 0), 0.10)


# ------------------------------------------------------------------------------------------- under the boardwalk

const FRONT := [Vector3(84.0, 28.4, -73.95), 15.4]                       # the burrow's front: middle of its foot, how long
func _burrow() -> void:
	var n := _piece("rats' burrow", _shanty.bind(FRONT[1]), FRONT[0], 180.0, "Burrow", 70.0, {"finishes": {"dark": Color(0.05, 0.04, 0.04)}})
	var l := Label3D.new(); l.text = "RATS & SONS & SONS & SONS"; l.font_size = 64; l.pixel_size = 0.0042; l.outline_size = 0; l.modulate = Color("f0dfb8"); l.position = Vector3(0.0, 2.62, 0.20); l.rotation.z = 0.02; l.visibility_range_end = 40.0; n.add_child(l)


## A front knocked together from everything that ever fell off a dolphin.
static func _shanty(s, r: RandomNumberGenerator, look: Dictionary, p, long: float) -> void:
	const HIGH := 3.05; var half := long * 0.5
	var holes := [[-6.1, 0.0, 1.05, 1.55, "door"], [-3.9, 1.35, 0.66, 0.66, "round"], [-1.9, 0.0, 1.30, 1.95, "door"], [0.4, 1.15, 0.9, 0.7, "square"], [2.2, 1.5, 0.56, 0.56, "round"], [3.7, 0.0, 0.92, 1.30, "door"], [5.7, 1.1, 1.0, 0.8, "square"]]
	var wood := ["wood", "wood", "bark", "under", "floor", "trim", "blue_paint", "cream", "red_paint"]; var x := -half
	s.box(Vector3(long, HIGH + 0.5, 0.08), Vector3(0, HIGH * 0.5 - 0.25, -0.16), "dark"); s.solid(Vector3(long, HIGH + 0.4, 0.24), Vector3(0, HIGH * 0.5 - 0.2, -0.06))
	while x < half - 0.05:                                                   # boards, no two alike, with room left for the holes
		var w := minf(r.randf_range(0.17, 0.34), half - x); var mid := x + w * 0.5; var top := HIGH - r.randf() * 0.22; var y := -0.3; var cuts := []
		for h in holes: if absf(mid - h[0]) < h[2] * 0.5 + w * 0.35: cuts.append(Vector2(h[1] - (0.4 if h[1] == 0.0 else 0.0), h[1] + h[3]))
		cuts.append(Vector2(top, top)); s.another(); var kind: String = wood[mini(r.randi() % 13, 8) if r.randf() < 0.55 else r.randi() % 5]
		for c in cuts:
			if c.x - y > 0.12: s.box(Vector3(w - 0.018, c.x - y, 0.055), Vector3(mid, (y + c.x) * 0.5, r.randf_range(-0.02, 0.02)), kind, Basis(Vector3.BACK, r.randf_range(-0.012, 0.012)))
			y = c.y
		x += w
	for y in [0.72, 2.25]: for k in 5: var a := lerpf(-half, half, k / 5.0); s.another(); if not holes.any(func(h): return absf(h[0] - a - long * 0.1) < 1.6 and y < h[1] + h[3] and y > h[1]): s.beam(Vector3(a + 0.05, y + r.randf_range(-0.06, 0.06), 0.06), Vector3(a + long * 0.2, y + r.randf_range(-0.06, 0.06), 0.06), 0.05, 0.14, "bark")
	for h in holes:
		var c := Vector3(h[0], h[1], 0); var w: float = h[2]; var high: float = h[3]
		if h[4] == "door":                                                    # round-topped, and none of them hangs straight
			var frame := PackedVector3Array(); for i in 13: var a := PI * i / 12.0; frame.append(c + Vector3(cos(a) * w * 0.5, high - w * 0.5 + sin(a) * w * 0.5, 0.07))
			frame.insert(0, c + Vector3(w * 0.5, -0.1, 0.07)); frame.append(c + Vector3(-w * 0.5, -0.1, 0.07)); s.tube(frame, 0.075, "bark", 8)
			var hue: String = ["door", "red_paint", "blue_paint"][r.randi() % 3]; var n := 5
			for k in n: var u := (k + 0.5) / n * 2.0 - 1.0; var tall := high - w * 0.5 + sqrt(maxf(1.0 - u * u, 0.0)) * w * 0.5; s.another(); s.box(Vector3(w / n - 0.012, tall, 0.05), c + Vector3(u * w * 0.5, tall * 0.5, 0.01), hue)
			for y in [0.25, 0.72]: s.box(Vector3(w * 0.86, 0.09, 0.03), c + Vector3(0, high * y, 0.05), "dark"); s.egg(c + Vector3(w * 0.30, high * 0.46, 0.09), Vector3(0.05, 0.05, 0.05), "bronze", Basis.IDENTITY, 8, 6)
			s.box(Vector3(w * 0.7, 0.05, 0.42), c + Vector3(0, 0.0, 0.32), "straw")
		else:
			if h[4] == "round":
				var ring := PackedVector3Array(); for i in 17: var a := TAU * i / 16.0; ring.append(c + Vector3(cos(a) * w * 0.5, high * 0.5 + sin(a) * w * 0.5, 0.05))
				s.tube(ring, 0.05, "bark", 7)
				s.turned(PackedVector2Array([Vector2(0, 0), Vector2(w * 0.5, 0), Vector2(w * 0.5, 0.01), Vector2(0, 0.01)]), c + Vector3(0, high * 0.5, -0.03), "paper", 16) if false else s.box(Vector3(w * 0.96, high * 0.96, 0.02), c + Vector3(0, high * 0.5, -0.05), "paper")
			else:
				s.box(Vector3(w, high, 0.02), c + Vector3(0, high * 0.5, -0.04), "paper"); for e in [-1.0, 1.0]: s.box(Vector3(0.09, high + 0.2, 0.10), c + Vector3(e * w * 0.5, high * 0.5, 0.04), "bark"); s.box(Vector3(w + 0.26, 0.09, 0.14), c + Vector3(0, high * (0.5 + e * 0.5), 0.05), "bark")
				var was: Transform3D = s.at; s.at = was * Transform3D(Basis.IDENTITY, c + Vector3(0, high + 0.12, 0.04)); PIECES.draw(PIECES.pick("awning", "shop", r, null, p.snow), s, Vector3(w + 0.5, 0.5, 0.7), r, look); s.at = was
			s.beam(c + Vector3(0, 0.02, 0.0), c + Vector3(0, high - 0.02, 0.0), 0.04, 0.04, "bark"); s.beam(c + Vector3(-w * 0.48, high * 0.5, 0.0), c + Vector3(w * 0.48, high * 0.5, 0.0), 0.04, 0.04, "bark"); s.lamp(c + Vector3(0, high * 0.5, 0.5))
	for q in [[-5.0, 1.9], [4.7, 2.1]]:                                       # stovepipes
		s.tube(PackedVector3Array([Vector3(q[0], q[1], -0.05), Vector3(q[0], q[1], 0.30), Vector3(q[0], q[1] + 0.10, 0.38), Vector3(q[0] + 0.04, HIGH - 0.10, 0.40)]), 0.085, "bronze", 9); s.turned(PackedVector2Array([Vector2(0, 0), Vector2(0.19, 0), Vector2(0.02, 0.15), Vector2(0, 0.15)]), Vector3(q[0] + 0.04, HIGH - 0.02, 0.40), "bronze", 10)
	s.box(Vector3(3.9, 0.46, 0.06), Vector3(0, 2.62, 0.13), "door", Basis(Vector3.BACK, 0.02))
	for k in 3:                                                              # the larder: cheeses, and it's cold enough outside
		var at := Vector3(-0.1 + k * 0.42, 0.0, 0.42); for j in 2 - k % 2: s.another(); s.turned(PackedVector2Array([Vector2(0, 0), Vector2(0.19, 0), Vector2(0.21, 0.04), Vector2(0.21, 0.13), Vector2(0.19, 0.17), Vector2(0, 0.17)]), at + Vector3(0, 0.02 + j * 0.175, 0), "honey" if (k + j) % 2 == 0 else "cream", 14)


# ------------------------------------------------------------------------------------------- the rest

func _fences() -> void:
	var walls := StaticBody3D.new(); walls.name = "Fences"; add_child(walls)
	for f in FENCES:
		var line := PackedVector3Array(); for i in f[0].size() - 1: for k in 2: line.append(on(f[0][i].lerp(f[0][i + 1], k / 2.0), -0.06))
		line.append(on(f[0][-1], -0.06)); var all := Node3D.new(); add_child(all); MAKER.fence(all, line, f[1], "", 1.15, {"place": PLACE, "style": "house"}); all.name = "Fence"
		for c: CollisionShape3D in all.find_children("*", "CollisionShape3D", true, false):
			var t := c.transform; var up: Node = c.get_parent()
			while up != self: t = (up as Node3D).transform * t; up = up.get_parent()
			c.owner = null; c.get_parent().remove_child(c); c.transform = t; walls.add_child(c)
		for b in all.find_children("*", "StaticBody3D", true, false): b.free()


## Older than the harbour, older than the gate. Nobody knows who put it there, and nobody's asked it to move.
func _turtle() -> void:
	var foot := _piece("turtle's plinth", SKYP._plinth, on(TURTLE, -0.06), 62.0, "OldTurtle", 80.0); var t := (load("res://assets/models/props/turtle.glb") as PackedScene).instantiate() as Node3D; foot.add_child(t); t.rotation.z = PI      # (the model lies on its back)
	var box := AABB(); var first := true
	for m: MeshInstance3D in t.find_children("*", "MeshInstance3D", true, false): var b: AABB = m.transform * m.get_aabb(); box = b if first else box.merge(b); first = false; m.visibility_range_end = 80.0
	var s := 2.5 / maxf(box.size.x, box.size.z); t.scale = Vector3.ONE * s; t.position = Vector3(box.get_center().x * s, 0.56 + box.end.y * s, -box.get_center().z * s)


## The freight dolphin at the main wharf: half asleep, with a morning's boxes on. (You can get on. She isn't going anywhere.)
func _freight() -> void:
	var at := saddle(MAIN); var d: Node3D = load("res://scripts/props/dolphin_ferry.gd").new().build(null, at, at, at, at); d.name = "CargoDolphin"; d.rotation.y = PI; d.set_physics_process(false); d.get_node("Saddle").sync_to_physics = false; add_child(d); d.position = at; made["Dolphin"] = d
	if d.anim: d.anim.speed_scale = 0.26; d.anim.seek(1.7, true)
	for q in [["cargo", Vector3(-0.9, 0, 0.7), 0.5], ["cargo", Vector3(1.2, 0, -1.0), 1.4]]: var c: Node3D = MAKER.piece("dock", q[0], Vector3.ONE, {"seed": 5 + int(q[2] * 2.0), "place": PLACE}, 70.0); c.position = q[1]; c.rotation.y = q[2]; d.add_child(c)
	if load("res://scripts/visual/how_fine.gd").lite: for m in d.find_children("*", "GeometryInstance3D", true, false): m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# The detached worker can outlive many main-thread deferred calls. Only
# schedule world audio after this actual node has joined the SceneTree.
func _queue_live_sounds() -> void:
	if is_inside_tree():
		_sounds.call_deferred()
	elif not tree_entered.is_connected(_sounds):
		tree_entered.connect(_sounds, CONNECT_ONE_SHOT | CONNECT_DEFERRED)


func _sounds() -> void:
	if not is_inside_tree() or has_meta("live_sounds_started"): return
	var sfx = get_node_or_null("/root/Sfx"); if sfx == null: return
	set_meta("live_sounds_started", true)
	for q in [["waterfall_loop", Vector3(25.0, 36.6, -71.2), -10.0, 5.0, 45.0], ["waterfall_loop", Vector3(43.6, 26.0, -80.0), -9.0, 7.0, 60.0], ["wind_loop", Vector3(60.0, 33.0, -92.0), -15.0, 9.0, 60.0]]:
		var p: AudioStreamPlayer3D = sfx.loop_at(q[0], self, q[2]); if p: p.position = q[1]; p.unit_size = q[3]; p.max_distance = q[4]
	var stove: Node3D = load("res://scripts/props/smoke_plume.gd").new().build(on(Vector2(87.3, -74.95), 1.15), "chimney"); add_child(stove)


## The spring comes out of the rock over the pool; the stream goes over the edge at the other end.
func _water(live: bool) -> void:
	var FALL = load("res://scripts/land/long_fall.gd"); var a: Node3D = FALL.make(LAND.SPRING, LAND.WATER, Vector2(1.0, 0.05).normalized(), 1.7, 3.0); a.name = "SpringFall"; add_child(a); made["Spring"] = a
	if live: a.add_to_group("waterfall")
