extends Node3D
## What stands on Cloud Dock's floating harbour (docs/cloud-dock.md). The near island is where things get loaded: the freight pier, RATS & SONS' shed, the left-luggage office, and up
## on its terrace the penguins' flying club. The far one's for people: the passengers' pier, the great hall at the head of the stairs, the ticket office with its board of excuses,
## the shop, a spring that runs off the edge. sky_harbour.gd is the rock and what moves it; harbour_folk.gd is who's about, and what they get up to.
##
## Everything's in the world's metres, for when the islands are half way up.

const SKY := preload("res://scripts/world/sky_harbour.gd")
const MAKER := preload("res://scripts/buildings/building_maker.gd")
const PIECES := preload("res://scripts/buildings/pieces.gd")
const GOODS := preload("res://scripts/buildings/goods.gd")
const DOCKS := preload("res://scripts/buildings/harbour.gd")
const WAYFIND := preload("res://scripts/world/cloud_ferry_wayfinding.gd")
const PAVING := preload("res://scripts/buildings/paving.gd")
const STALL := preload("res://scripts/buildings/stall.gd")
const FINE := preload("res://scripts/visual/how_fine.gd")
const PLACE := {"rock": 0.5, "snow": 0.4, "cold": 0.4, "wind": 0.8, "green": 0.2}
const RED := {"wall": Color("c9583c"), "post": Color("a82a1f"), "trim": Color("2f6f7c"), "door": Color("8a2018")}

const YARD := {"a": 34.62, "b": 37.31}
## The paved ways: [island, the line, how wide]
const WAYS := [
	["a", [Vector2(181.2, -60.6), Vector2(191.0, -58.6), Vector2(206.0, -56.8), Vector2(220.0, -55.5), Vector2(231.2, -54.1)], 5.0],
	["a", [Vector2(216.6, -48.4), Vector2(216.2, -44.4), Vector2(215.2, -40.6)], 2.4],
	["b", [Vector2(269.2, -53.4), Vector2(277.0, -55.6), Vector2(286.4, -60.8)], 5.0],
	["b", [Vector2(304.0, -58.0), Vector2(308.6, -53.4), Vector2(312.4, -49.8)], 3.2],
	["b", [Vector2(319.4, -49.3), Vector2(327.2, -49.3)], 4.2]]
const SQUARES := {"a": [Vector2(198.6, -72.4), Vector2(213.4, -72.4), Vector2(213.4, -58.7), Vector2(198.6, -60.3)], "b": [Vector2(286.0, -76.0), Vector2(304.6, -76.0), Vector2(304.6, -57.2), Vector2(286.0, -57.2)]}
## name, where, which way it faces (0 south, 90 east, 180 north, 270 west), what it is, and how high its ground is
const HOUSES := [
	["Freight", Vector2(221.6, -66.4), 270.0, {"style": "workshop", "shape": "plain", "seed": 14, "trade": "general", "bays": 3, "deep": 2, "bay": 2.7, "storeys": 1, "high": 3.3, "roof": "gable", "tiles": "grey", "garden": 0.0, "base": 0.22, "porch": 0.0, "lit": 0.8, "name": "RATS & SONS FREIGHT"}, "a", 0.0],
	["Luggage", Vector2(190.6, -69.0), 0.0, {"style": "shop", "shape": "plain", "seed": 9, "trade": "general", "bays": 3, "deep": 2, "bay": 2.4, "storeys": 1, "roof": "hip_gable", "tiles": "green", "garden": 0.0, "base": 0.22, "porch": 0.0, "lit": 0.95, "name": "MIND MY LUGGAGE"}, "a", 0.0],
	["FlyingClub", Vector2(215.2, -36.4), 180.0, {"style": "teahouse", "shape": "plain", "seed": 21, "trade": "booze", "bays": 3, "deep": 2, "bay": 2.3, "storeys": 1, "roof": "hip_gable", "tiles": "grey", "garden": 0.0, "base": 0.3, "porch": 0.0, "lit": 0.95, "name": "THE FLIGHTLESS CLUB"}, "a", 2.9],
	["Hall", Vector2(296.0, -33.4), 180.0, {"style": "temple", "shape": "plain", "seed": 5, "bays": 5, "deep": 3, "bay": 2.6, "storeys": 2, "high": 3.7, "tiles": "gold", "roof": "hip", "porch": 1.7, "base": 0.9, "rich": 1.0, "lit": 0.95, "age": 0.2, "yard": 0.0, "colours": RED, "name": "HALL OF ALMOST ON TIME"}, "b", 4.2],
	["Lookout", Vector2(311.4, -33.4), 215.0, {"style": "pavilion", "seed": 12, "sides": 6, "storeys": 2, "tiles": "green", "rich": 0.9, "bay": 2.6, "lit": 0.95, "colours": RED}, "b", 10.8],
	["Tickets", Vector2(279.6, -66.6), 90.0, {"style": "shop", "shape": "plain", "seed": 17, "trade": "magazines", "bays": 3, "deep": 2, "bay": 2.3, "storeys": 2, "roof": "hip_gable", "tiles": "grey", "garden": 0.0, "base": 0.22, "porch": 0.0, "lit": 0.95, "name": "TICKETS · PROBABLY"}, "b", 0.0],
	["DutyFree", Vector2(308.6, -66.4), 270.0, {"style": "shop", "shape": "plain", "seed": 26, "trade": "weed", "bays": 3, "deep": 2, "bay": 2.4, "storeys": 1, "roof": "hip_gable", "tiles": "green", "garden": 0.0, "base": 0.22, "porch": 0.0, "lit": 0.95, "name": "DUTY FREE-ISH"}, "b", 0.0]]
## Piers: [where its back edge meets the land, which way it goes out, how wide and how far, how long the gangway is, the cranes]
const PIERS := {"Freight": [Vector3(206.0, 34.62, -72.0), 180.0, Vector2(14.0, 12.5), 12.2, 2], "Passengers": [Vector3(297.0, 37.31, -75.8), 180.0, Vector2(17.0, 14.2), 15.7, 0], "East": [Vector3(326.6, 37.31, -49.3), 90.0, Vector2(12.0, 10.9), 11.8, 1]}
const STAIRS := [Vector3(297.0, 41.51, -48.9), Vector3(297.0, 37.31, -57.3)]                                # the great stairs, up to the hall
const CLUB_STAIRS := [Vector3(216.6, 37.54, -48.9), Vector3(216.6, 34.62, -53.3)]
const LOOKOUT_WAY := [Vector3(301.7, 41.53, -43.5), Vector3(308.2, 45.9, -43.1), Vector3(309.9, 45.9, -42.0), Vector3(310.3, 48.08, -38.95)]                # two flights up the rock, and a landing between them
const BROOK := [Vector3(312.4, 37.33, -49.8), Vector3(319.5, 37.33, -49.1)]                                 # the little bridge over the spring's water
const RUNWAY := [Vector3(220.8, 37.52, -42.6), Vector3(236.4, 40.3, -46.6)]                                  # the flying club's ramp, up and out over the edge (and well clear of the bridge)
const PEBBLE := Vector3(229.8, 34.62, -41.6)                                                               # where the small rock's tied up
const TURTLE := Vector2(288.6, -73.2)
const JADE := Vector2(211.7, -75.2)                                                                        # (on the freight pier: the crate nobody will sign for)
## what stands about: [slot, piece, size, where, turned (degrees), how far off the ground]
const THINGS := [
	["yard", "crates", null, Vector2(214.9, -70.8), 12.0], ["yard", "crates", null, Vector2(215.2, -62.2), 80.0], ["yard", "barrels", null, Vector2(196.4, -72.6), 0.0], ["yard", "bottle_crates", null, Vector2(225.4, -60.6), 0.0], ["yard", "firewood", null, Vector2(184.6, -66.0), 90.0],
	["street", "pull_cart", null, Vector2(201.2, -69.6), 118.0], ["street", "trough", null, Vector2(212.6, -53.0), 0.0], ["street", "scratching_post", null, Vector2(209.8, -53.4), 0.0], ["street", "mahjong", null, Vector2(195.4, -50.4), 24.0], ["street", "incense", null, Vector2(288.6, -70.6), 0.0],
	["street", "vending", null, Vector2(276.4, -60.2), 200.0], ["street", "bun_steamer", null, Vector2(303.4, -72.8), 270.0], ["street", "koi_jar", null, Vector2(292.2, -56.2), 0.0], ["street", "koi_jar", null, Vector2(301.8, -56.2), 0.0], ["street", "drum", null, Vector2(302.6, -45.6), 200.0],
	["yard", "jars", null, Vector2(312.6, -61.4), 90.0], ["backyard", "hot_tub", null, Vector2(221.4, -36.4), 0.0], ["backyard", "washing_line", Vector3(3.6, 2.0, 0.8), Vector2(209.6, -44.0), 78.0], ["yard", "crates", null, Vector2(324.4, -56.4), 30.0], ["yard", "barrels", null, Vector2(322.4, -54.6), 0.0]]
const STALLS := [["honey", Vector2(287.6, -62.4), 90.0, "STICKY LANDINGS"], ["hats", Vector2(209.8, -61.4), 180.0, "HOLD YOUR HAT"]]
const LANTERNS := [Vector2(197.8, -61.8), Vector2(214.2, -60.0), Vector2(188.0, -62.2), Vector2(226.0, -51.4), Vector2(273.6, -51.2), Vector2(284.8, -57.0), Vector2(305.6, -57.6), Vector2(311.0, -47.2), Vector2(321.4, -46.4), Vector2(321.4, -52.4)]
## Fences: [island, points along the edge, what kind]. They follow the ground, a stride in from where it stops.
const FENCES := [
	["a", [Vector2(182.6, -63.8), Vector2(184.2, -69.4), Vector2(187.0, -73.6), Vector2(192.6, -76.0), Vector2(198.4, -74.0)], "rails"], ["a", [Vector2(213.6, -73.8), Vector2(219.2, -73.6), Vector2(225.4, -71.0), Vector2(229.6, -65.4), Vector2(231.0, -57.4)], "rails"],
	["a", [Vector2(182.2, -57.6), Vector2(181.4, -52.0), Vector2(182.4, -47.2)], "rails"], ["b", [Vector2(270.9, -56.6), Vector2(271.2, -64.6), Vector2(274.6, -70.8), Vector2(279.0, -74.2), Vector2(283.0, -75.4), Vector2(287.8, -76.0)], "rails"],
	["b", [Vector2(306.2, -75.4), Vector2(312.2, -75.0), Vector2(317.4, -72.8)], "rails"], ["b", [Vector2(270.2, -50.2), Vector2(271.6, -44.4), Vector2(274.4, -38.8)], "rails"], ["b", [Vector2(325.6, -56.0), Vector2(324.4, -61.8), Vector2(323.2, -65.6)], "rails"]]

var made := {}
var harbour: Node3D


# ------------------------------------------------------------------------------------------- what the ground has to know (sky_harbour.gd, ground())

static func paved(which: String) -> Array:
	var out := []; for w in WAYS: if w[0] == which: out.append([PAVING.bend(w[1]), w[2] * 0.5])
	var s: Array = SQUARES[which]; var z0: float = s[0].y; var z1: float = minf(s[2].y, s[3].y); var x0: float = s[0].x; var x1: float = s[1].x; var n := 6
	for i in n: var x := lerpf(x0 + (x1 - x0) / n * 0.5, x1 - (x1 - x0) / n * 0.5, float(i) / (n - 1)); out.append([[Vector2(x, z0 + 1.0), Vector2(x, z1 - 1.0)], (x1 - x0) / n * 0.55])
	return out


## Where nothing should grow: [where, how far round it].
static func floors(which: String) -> Array:
	var out := []; var mine := func(p: Vector2) -> bool: return (p.x < 245.0) == (which == "a")
	for h in HOUSES: if h[4] == which: out.append([h[1], 6.6 if h[0] == "Hall" else 4.6])
	for t in THINGS: if mine.call(t[3]): out.append([t[3], 1.5])
	for t in STALLS: if mine.call(t[1]): out.append([t[1], 2.0])
	for l in LANTERNS: if mine.call(l): out.append([l, 0.8])
	for q in [STAIRS, CLUB_STAIRS, LOOKOUT_WAY, BROOK, [RUNWAY[0], RUNWAY[0].lerp(RUNWAY[1], 0.8)]]:
		for i in q.size() - 1: for k in 5: var p: Vector3 = q[i].lerp(q[i + 1], k / 4.0); if mine.call(Vector2(p.x, p.z)): out.append([Vector2(p.x, p.z), 3.6 if q == STAIRS else 2.2])
	for k in PIERS: var p: Array = PIERS[k]; if mine.call(Vector2(p[0].x, p[0].z)): out.append([Vector2(p[0].x, p[0].z), p[2].x * 0.5 + 0.5])
	for f in FENCES: if f[0] == which: for i in f[1].size() - 1: for k in 6: out.append([f[1][i].lerp(f[1][i + 1], k / 5.0), 0.8])
	for q in ([TURTLE] if which == "b" else [Vector2(PEBBLE.x, PEBBLE.z)]): out.append([q, 2.0])
	return out


## The trees and rocks somebody chose the place for; the rest sow themselves.
static func planted(which: String) -> Dictionary:
	if which == "a": return {
		"pine": [{"at": Vector2(189.0, -47.4), "size": 0.95, "snow": 0.8}, {"at": Vector2(200.6, -44.6), "size": 0.72, "snow": 0.7}, {"at": Vector2(185.0, -53.4), "size": 0.62, "snow": 0.7}, {"at": Vector2(228.2, -69.6), "size": 0.58, "snow": 0.7}],
		"bamboo": [{"at": Vector2(192.6, -45.0), "size": 0.9}, {"at": Vector2(197.6, -46.4), "size": 0.75}, {"at": Vector2(203.2, -46.0), "size": 0.8}], "leaning pine": [{"at": Vector2(223.4, -31.6), "size": 0.9, "snow": 0.7}, {"at": Vector2(183.4, -72.4), "size": 0.8, "snow": 0.6}]}
	return {"pine": [{"at": Vector2(276.0, -48.0), "size": 0.9, "snow": 0.8}, {"at": Vector2(281.0, -44.0), "size": 0.75, "snow": 0.8}, {"at": Vector2(323.0, -58.4), "size": 0.7, "snow": 0.7}, {"at": Vector2(284.6, -26.0), "size": 0.85, "snow": 0.9}, {"at": Vector2(306.4, -47.4), "size": 0.6, "snow": 0.7}],
		"bamboo": [{"at": Vector2(322.6, -61.4), "size": 0.8}, {"at": Vector2(320.6, -57.2), "size": 0.85}, {"at": Vector2(285.0, -51.6), "size": 0.8}, {"at": Vector2(288.6, -52.4), "size": 0.7}], "leaning pine": [{"at": Vector2(311.6, -28.8), "size": 0.8, "snow": 0.8}, {"at": Vector2(321.8, -76.0), "size": 0.8, "snow": 0.5}]}


## The spring's water, as one of a land's rivers (scripts/land/features/water.gd): it comes out at the foot of the crag, runs under the little bridge, and goes over the edge.
static func stream(isle: Dictionary) -> Dictionary:
	var line = load("res://scripts/land/path.gd").through(isle.stream.map(func(p): return Vector2(p[0], p[1]))); var n: int = line.at.size(); var last := n - 1
	for i in n: if i > n / 2 and SKY.top(line.at[i].x, line.at[i].y) < isle.top - 1.9: last = i; break
	line.at = line.at.slice(0, last + 1); line.even(); n = line.at.size(); line.y.resize(n); var half := PackedFloat32Array()
	for i in n: var t := float(i) / (n - 1); line.y[i] = isle.top - 0.42 - 0.34 * t; half.append(0.95 + 0.75 * t)
	var end: Vector2 = line.at[n - 1]; return {"line": line, "half": half, "falls": [{"at": Vector3(end.x, line.y[n - 1], end.y), "to": isle.top - 62.0, "way": line.way(n - 1), "wide": 2.9}], "deep": 0.4, "order": {}}


static func on(p: Vector2, up := 0.0) -> Vector3: return Vector3(p.x, _high(p.x, p.y) + up, p.y)
static var _lands := {}
static func _high(x: float, z: float) -> float: return _lands["a" if x < 245.0 else "b"].height(x, z)


# ------------------------------------------------------------------------------------------- putting it up

func build(harbour_: Node3D, live := true) -> Node3D:
	name = "HarbourPlace"; harbour = harbour_; _lands = harbour.lands; var ground := func(x: float, z: float) -> float: return _high(x, z)
	for w in WAYS: PAVING.street(self, w[1], w[2], ground, {"seed": int(w[2] * 10.0), "size": 1.0})
	for k in SQUARES: PAVING.square(self, PackedVector2Array(SQUARES[k]), ground, {"seed": 5 if k == "a" else 8, "size": 0.95})
	for k in PIERS: _pier(k, PIERS[k], ground)
	for h in HOUSES:
		var o: Dictionary = h[3].duplicate(true); o.merge({"place": PLACE, "walk_in": h[0] != "Lookout", "has": {"path": false, "bank": false, "yard": false, "street": false, "guard": h[0] == "Hall", "sign": h[3].has("name")}}); var m: Node3D = MAKER.make(o); m.name = h[0]; m.position = Vector3(h[1].x, YARD[h[4]] + h[5] - 0.10, h[1].y); m.rotation.y = deg_to_rad(h[2]); add_child(m); made[h[0]] = m
	_piece("great stairs", _stairs.bind(6.4, STAIRS[0].y - STAIRS[1].y, STAIRS[1].distance_to(Vector3(STAIRS[0].x, STAIRS[1].y, STAIRS[0].z))), Vector3(STAIRS[0].x, STAIRS[1].y, STAIRS[0].z), 180.0, "GreatStairs", 100.0)
	_piece("club stairs", _stairs.bind(3.4, CLUB_STAIRS[0].y - CLUB_STAIRS[1].y, CLUB_STAIRS[1].distance_to(Vector3(CLUB_STAIRS[0].x, CLUB_STAIRS[1].y, CLUB_STAIRS[0].z))), Vector3(CLUB_STAIRS[0].x, CLUB_STAIRS[1].y, CLUB_STAIRS[0].z), 180.0, "ClubStairs", 80.0)
	for k in 2: DOCKS.walk(self, PackedVector3Array([LOOKOUT_WAY[k * 2], LOOKOUT_WAY[k * 2 + 1]]), {"wide": 2.6, "rail": "poles", "place": PLACE}, ground)
	DOCKS.walk(self, PackedVector3Array([LOOKOUT_WAY[1], LOOKOUT_WAY[1] + Vector3(3.1, 0, 0.1)]), {"wide": 2.6, "rail": "none", "place": PLACE}, ground); _brook()
	_piece("runway", _runway.bind(RUNWAY[0].distance_to(Vector3(RUNWAY[1].x, RUNWAY[0].y, RUNWAY[1].z)), RUNWAY[1].y - RUNWAY[0].y, [0.18, 0.44, 0.70].map(func(t): var q: Vector3 = RUNWAY[0].lerp(RUNWAY[1], t); return [t, snappedf(on(Vector2(q.x, q.z)).y - RUNWAY[0].y, 0.1)])), RUNWAY[0] - Vector3.UP * DOWN, rad_to_deg(atan2(RUNWAY[1].x - RUNWAY[0].x, RUNWAY[1].z - RUNWAY[0].z)), "Runway", 80.0)
	for t in THINGS: var n: Node3D = MAKER.piece(t[0], t[1], t[2] if t[2] != null else Vector3.ONE, {"seed": int(t[3].x * 7.0) % 9, "place": PLACE}); n.position = on(t[3]); n.rotation.y = deg_to_rad(t[4]); add_child(n)
	for i in STALLS.size(): var t: Array = STALLS[i]; made["Stall%d" % i] = STALL.put(self, Transform3D(Basis(Vector3.UP, deg_to_rad(t[2])), on(t[1])), {"trade": t[0], "seed": i + 3, "name": t[3], "place": PLACE})
	for i in LANTERNS.size(): var l: Node3D = MAKER.piece("street", "stone_lantern", Vector3.ONE, {"seed": i % 3, "place": PLACE}); l.position = on(LANTERNS[i]); add_child(l)
	_fences(); _turtle(); _curios(); _water(live)
	return self


func _piece(key: String, draw: Callable, at: Vector3, turn: float, called: String, far := 60.0, more := {}) -> Node3D:
	var o := {"style": "dock", "seed": 5, "place": PLACE}; o.merge(more, true); var n := MAKER.own("sky harbour " + key, o, draw, far); n.name = called; n.position = at; n.rotation.y = deg_to_rad(turn); add_child(n); made[called] = n; return n


## A wharf off the edge and a gangway to where the dolphin lies (as scripts/buildings/harbour.gd makes them, but with this one's sizes).
func _pier(k: String, q: Array, ground: Callable) -> void:
	var at := Transform3D(Basis(Vector3.UP, deg_to_rad(q[1])), q[0]); var size: Vector2 = q[2]; var long: float = q[3]; var seed_ := hash(k) % 97
	made[k + "Pier"] = DOCKS.wharf(self, at, size, seed_, {"place": PLACE, "dock": {"cranes": q[4], "lamps": 3, "cargo": 1.0 if q[4] else 0.25, "stall": false, "rail": "poles", "open": [], "gaps": [["front", 0.0, DOCKS.GANGWAY + 0.4]], "keep": [Rect2(-3.6, 0, 7.2, size.y)] + ([Rect2(-6.8, 2.0, 3.2, 2.6)] if k == "Freight" else [])}}, ground)
	made[k + "Gangway"] = DOCKS.wharf(self, at * Transform3D(Basis.IDENTITY, Vector3(0, 0, size.y)), Vector2(DOCKS.GANGWAY, long), seed_ + 1, {"place": PLACE, "dock": {"cranes": 0, "lamps": 2, "cargo": 0.0, "stall": false, "open": [], "rail": "rope", "gaps": [["front", 0.0, 4.3]], "front_of": true, "signal": 1 if k == "Passengers" else 0}}, ground)
	WAYFIND.island_pier(k, made[k + "Pier"], made[k + "Gangway"], DOCKS.GANGWAY, long)


## The little bridge: one stone arch over the spring's water.
func _brook() -> void:
	var SPAN = load("res://scripts/land/bridge.gd"); var line := PackedVector3Array(); var a: Vector3 = BROOK[0]; var b: Vector3 = BROOK[1]
	for i in 7: var t := i / 6.0; line.append(a.lerp(b, t) - a + Vector3.UP * 0.62 * 4.0 * t * (1.0 - t))
	var n := MAKER.own("sky harbour brook bridge", {"style": "dock", "seed": 3, "place": PLACE}, func(s, r, look, p): SPAN._stone(s, r, look, p, line, PackedInt32Array([0, 6]), PackedFloat32Array([-0.6, -0.6]), 3.0, []), 80.0); n.name = "BrookBridge"; n.position = a; add_child(n); made["Brook"] = n


func _water(live: bool) -> void:
	var W = load("res://scripts/land/features/water.gd"); var land = _lands.b
	for r in land.rivers:
		var m: MeshInstance3D = W._node(W._ribbon(r), "River", 0.3); add_child(m); made["Spring"] = m
		for f in r.falls: var fall: Node3D = load("res://scripts/land/long_fall.gd").make(f.at, f.to, f.way, f.wide); add_child(fall); made["Fall"] = fall
	if live and is_instance_valid(made.get("Fall")): made.Fall.add_to_group("waterfall")


## The fences' walls all go into one body: that's one thing to move, not sixty.
func _fences() -> void:
	var walls := StaticBody3D.new(); walls.name = "Fences"; add_child(walls)
	for f in FENCES:
		var line := PackedVector3Array(); for i in f[1].size() - 1: for k in 2: line.append(on(f[1][i].lerp(f[1][i + 1], k / 2.0), -0.06))
		line.append(on(f[1][-1], -0.06)); var all := Node3D.new(); add_child(all); MAKER.fence(all, line, f[2], "", 1.15, {"place": PLACE, "style": "house"}); all.name = "Fence"
		for c: CollisionShape3D in all.find_children("*", "CollisionShape3D", true, false):
			var t := c.transform; var up: Node = c.get_parent()
			while up != self: t = (up as Node3D).transform * t; up = up.get_parent()
			c.owner = null; c.get_parent().remove_child(c); c.transform = t; walls.add_child(c)
		for b in all.find_children("*", "StaticBody3D", true, false): b.free()
	var up_: Vector3 = LOOKOUT_WAY[1]; MAKER.fence(self, PackedVector3Array([up_ + Vector3(0.1, 0, -1.15), up_ + Vector3(3.05, 0, -1.1), up_ + Vector3(3.05, 0, 1.1)]), "rails", "", 1.15, {"place": PLACE, "style": "house"})          # (round the landing)


## The old ones were here first: a turtle in stone, as big as a cart, with the harbour's name on its back. Nobody knows who put it up. It was here when the island was found.
func _turtle() -> void:
	# (the only turtle there is lies on its back, laughing. This one's the right way up)
	var foot := _piece("turtle's plinth", _plinth, on(TURTLE), 0.0, "OldTurtle", 90.0); var t := (load("res://assets/models/props/turtle.glb") as PackedScene).instantiate() as Node3D; foot.add_child(t); t.rotation.z = PI
	var box := AABB(); var first := true
	for m: MeshInstance3D in t.find_children("*", "MeshInstance3D", true, false): var b: AABB = m.transform * m.get_aabb(); box = b if first else box.merge(b); first = false
	var s := 3.3 / maxf(box.size.x, box.size.z); t.scale = Vector3.ONE * s; t.position = Vector3(box.get_center().x * s, 0.56 + box.end.y * s, -box.get_center().z * s)
	var stone := StandardMaterial3D.new(); stone.roughness = 0.95; stone.uv1_triplanar = true; stone.uv1_scale = Vector3.ONE * 0.8; stone.albedo_color = Color(0.66, 0.70, 0.70); var grain := load("res://scripts/mats.gd").painted("rock") as Texture2D; if grain: stone.albedo_texture = grain
	for m: MeshInstance3D in t.find_children("*", "MeshInstance3D", true, false): m.material_override = stone; m.visibility_range_end = 160.0
	for ap in t.find_children("*", "AnimationPlayer", true, false): ap.stop()


static func _plinth(s, r: RandomNumberGenerator, _look, p) -> void:
	s.stand(Vector3(3.0, 0.5, 4.2), Vector3(0, -0.22, 0), "stone"); s.another(); s.stand(Vector3(2.7, 0.36, 3.9), Vector3(0, 0.28, 0), "quoin"); s.solid(Vector3(2.8, 0.86, 4.0), Vector3(0, 0.2, 0)); s.solid(Vector3(2.1, 1.3, 2.9), Vector3(0, 1.2, 0))
	s.another(); s.box(Vector3(1.24, 2.7, 0.34), Vector3(0, 3.00, -0.1), "quoin"); s.box(Vector3(1.00, 1.9, 0.38), Vector3(0, 2.95, -0.1), "trim_stone"); s.box(Vector3(1.44, 0.30, 0.46), Vector3(0, 4.42, -0.1), "quoin"); s.solid(Vector3(1.3, 3.0, 0.4), Vector3(0, 3.1, -0.1))
	for k in [-1.0, 1.0]: s.tube(PackedVector3Array([Vector3(k * 0.66, 4.50, -0.1), Vector3(k * 0.54, 4.84, -0.1), Vector3(k * 0.20, 5.00, -0.1), Vector3(0, 4.88, -0.1)]), PackedFloat32Array([0.15, 0.17, 0.14, 0.09]), "stone", 9)          # (two clouds, or two noses: it's very worn)
	for k in 3: for i in 5:                                                     # writing. Nobody can read it
		var at := Vector3(-0.28 + k * 0.28, 3.62 - i * 0.30 - r.randf() * 0.03, 0.10); if r.randf() < 0.18: continue
		for q in 4: var up: bool = r.randf() < 0.45; s.box(Vector3(0.022 if up else r.randf_range(0.08, 0.16), r.randf_range(0.09, 0.17) if up else 0.022, 0.03), at + Vector3(r.randf_range(-0.05, 0.05), r.randf_range(-0.07, 0.07), 0), "dark", Basis(Vector3.BACK, r.randf_range(-0.2, 0.2)))
	if p.snow > 0.05: s.cushion(Vector2(1.36, 0.42), Vector3(0, 4.57, -0.1), 0.10)
	for k in [-1.0, 1.0]: s.egg(Vector3(k * 1.05, 0.52, 1.72), Vector3(0.10, 0.09, 0.10), "honey", Basis.IDENTITY, 9, 7)                           # (what people leave it, passing)


# ------------------------------------------------------------------------------------------- one of a kind

## Stone stairs, [run] metres out and [rise] down to the ground: a cheek either side with a lantern at its foot, and a slope to walk on.
static func _stairs(s, r: RandomNumberGenerator, _look, p, wide: float, rise: float, run: float) -> void:
	s.at = s.at * Transform3D(Basis.IDENTITY, Vector3(0, rise, 0)); var n := maxi(3, roundi(rise / 0.175)); var half := wide * 0.5; var tread := run / n
	for i in n:
		var y := -rise / n * (i + 1); var many := maxi(2, roundi(wide / 1.5)); var x := -half; s.another()
		for k in many: var w := wide / many * (r.randf_range(0.86, 1.14) if k < many - 1 else 1.0); w = minf(w, half - x) if k < many - 1 else half - x; s.another(); s.box(Vector3(w - 0.014, rise / n + 0.16, tread + 0.10), Vector3(x + w * 0.5, y - 0.08 + rise / n * 0.5 - r.randf() * 0.012, tread * (i + 0.5)), "flag"); x += w
	s.box(Vector3(wide, 0.2, 0.8), Vector3(0, -0.085, -0.36), "flag"); s.ramp(Vector3(0, -rise - 0.03 - 0.6 * rise / run, run + 0.70), Vector3(0, -0.01, -0.12), wide); s.solid(Vector3(wide, 0.40, 1.0), Vector3(0, -0.21, -0.55))          # (the landing slab: over the ramp's end)
	for e in [-1.0, 1.0]:
		var x: float = e * (half + 0.30); var a := Vector3(x, 0.52, -0.3); var b := Vector3(x, 0.52 - rise, run + 0.2)
		s.sheet([[a, Vector3(x, 0.52, 0.2), b], [a - Vector3.UP * (rise + 1.7), Vector3(x, -rise - 1.2, 0.2), b - Vector3.UP * 1.5]], "stone", e > 0.0); s.sheet([[a - Vector3(e * 0.56, 0, 0), Vector3(x - e * 0.56, 0.52, 0.2), b - Vector3(e * 0.56, 0, 0)], [a - Vector3(e * 0.56, rise + 1.7, 0), Vector3(x - e * 0.56, -rise - 1.2, 0.2), b - Vector3(e * 0.56, 1.5, 0)]], "stone", e < 0.0)
		s.another(); s.beam(Vector3(x - e * 0.28, 0.56, 0.12), b + Vector3(-e * 0.28, 0.04, 0.0), 0.72, 0.18, "trim_stone"); s.beam(Vector3(x - e * 0.28, 0.56, -0.5), Vector3(x - e * 0.28, 0.56, 0.16), 0.72, 0.18, "trim_stone")
		s.hull(PackedVector3Array([a + Vector3(0, 0.14, 0), b + Vector3(0, 0.14, 0), a - Vector3(e * 0.56, -0.14, 0), b - Vector3(e * 0.56, -0.14, 0), a - Vector3.UP * (rise + 1.0), b - Vector3.UP * 1.0, a - Vector3(e * 0.56, rise + 1.0, 0), b - Vector3(e * 0.56, 1.0, 0)]))
		for q in [Vector3(x - e * 0.28, -rise, run + 0.55), Vector3(x - e * 0.28, 0, -0.75)]:
			s.another(); s.box(Vector3(0.84, 1.5, 0.84), q + Vector3(0, 0.15, 0), "quoin"); s.box(Vector3(0.98, 0.16, 0.98), q + Vector3(0, 0.96, 0), "trim_stone"); s.solid(Vector3(0.84, 1.6, 0.84), q + Vector3(0, 0.2, 0))
			s.box(Vector3(0.46, 0.44, 0.46), q + Vector3(0, 1.28, 0), "lantern"); for c in 4: s.box(Vector3(0.09, 0.50, 0.09), q + Vector3(0.23 * (1 if c % 2 else -1), 1.28, 0.23 * (1 if c > 1 else -1)), "stone")
			s.box(Vector3(0.74, 0.12, 0.74), q + Vector3(0, 1.58, 0), "trim_stone"); s.egg(q + Vector3(0, 1.72, 0), Vector3(0.24, 0.16, 0.24), "stone", Basis.IDENTITY, 9, 7); s.lamps.append([s.at * (q + Vector3(0, 1.4, 0.4 if q.z > 0.0 else -0.4)), 0.8, 6.0])
		if p.snow > 0.05: s.cushion(Vector2(0.62, 0.62), Vector3(x - e * 0.28, 0.66, 0.0), 0.10)


## The flying club's run-up: boards with chevrons on, going up and off the edge, on a trestle. No rail: that's the point.
const DOWN := 3.0
static func ramp_at(t: float) -> Vector3: var p: Vector3 = RUNWAY[0].lerp(RUNWAY[1], t); p.y = RUNWAY[0].y + (RUNWAY[1].y - RUNWAY[0].y) * t * t * (1.6 - 0.6 * t); return p
static func _runway(s, r: RandomNumberGenerator, _look, p, long: float, rise: float, feet: Array) -> void:
	s.at = s.at * Transform3D(Basis.IDENTITY, Vector3.UP * DOWN); const HALF := 1.6; var n := roundi(long / 0.34); var up := func(t: float) -> float: return rise * t * t * (1.6 - 0.6 * t)
	for i in n: var t := (i + 0.5) / n; s.another(); s.beam(Vector3(-HALF - r.randf() * 0.12, up.call(t) - 0.03, t * long), Vector3(HALF + r.randf() * 0.12, up.call(t) - 0.03, t * long), long / n - 0.02, 0.08, "red_paint" if i >= n - 2 else ("cream" if (i / 2) % 5 == 4 else "wood"))
	for e in [-1.0, 1.0]:
		var under := PackedVector3Array(); for i in 7: under.append(Vector3(e * (HALF - 0.35), up.call(i / 6.0) - 0.20, i / 6.0 * long))
		s.tube(under, 0.12, "bark", 9)
		for f in feet: s.beam(Vector3(e * (HALF - 0.35), up.call(f[0]) - 0.2, f[0] * long), Vector3(e * (HALF + 0.15), f[1] - 0.6, f[0] * long), 0.20, 0.20, "bark"); s.beam(Vector3(e * (HALF - 0.3), up.call(f[0]) - 0.3, f[0] * long), Vector3(-e * (HALF - 0.1), f[1] + 0.3, f[0] * long), 0.12, 0.14, "under")
		s.beam(Vector3(e * (HALF - 0.35), up.call(0.96) - 0.25, 0.96 * long), Vector3(e * (HALF + 0.05), feet[-1][1] + 0.9, feet[-1][0] * long), 0.20, 0.20, "bark")
		for k in 5: var t := 0.15 + 0.2 * k; s.post(Vector3(e * (HALF + 0.10), up.call(t) - 0.1, t * long), 0.62, 0.05, "red_paint", 7); s.egg(Vector3(e * (HALF + 0.10), up.call(t) + 0.56, t * long), Vector3(0.10, 0.10, 0.10), "lantern", Basis.IDENTITY, 9, 7)
	for i in 5: var a := i / 5.0; var b := (i + 1) / 5.0; s.ramp(Vector3(0, up.call(a), a * long - (0.4 if i == 0 else 0.0)), Vector3(0, up.call(b), b * long), HALF * 2.0)
	var pole := Vector3(HALF + 0.9, 0, 0.6); s.post(pole - Vector3.UP * 0.5, 6.0, 0.09, "post", 9); s.solid(Vector3(0.24, 5.0, 0.24), pole + Vector3.UP * 2.0); s.tube(PackedVector3Array([pole + Vector3(0, 5.4, 0), pole + Vector3(0, 5.42, 0.3)]), 0.05, "bronze", 7)          # the windsock: it says there's wind. There's always wind
	s.hang(5.4, 0.2, 0.7); var rows := []
	for i in 9:
		var t := i / 8.0; var row := PackedVector3Array(); for k in 11: var a := TAU * k / 10.0; row.append(pole + Vector3(cos(a) * lerpf(0.34, 0.16, t), 5.4 - 0.28 * t * t + sin(a) * lerpf(0.34, 0.16, t), 0.3 + t * 2.0))
		rows.append(row)
	for i in 8: s.sheet([rows[i], rows[i + 1]], "red_paint" if i % 2 == 0 else "cream"); s.sheet([rows[i], rows[i + 1]], "red_paint" if i % 2 == 0 else "cream", true)
	s.unhang()
	if p.snow > 0.05: s.cushion(Vector2(0.5, 0.5), pole + Vector3(0, -0.02, 0), 0.10)


func _curios() -> void:
	# the board of excuses, by the ticket office
	var b := _piece("departures", _board, on(Vector2(284.6, -71.6)), 90.0, "Departures", 60.0); var y := 3.02
	for row in [["DEPARTURES", "ffd98a", 34], ["GLOOM WHARF      LATE (GLOOMY)", "e8dcc0", 22], ["BEAR'S PEAK      LATE (BEAR)", "e8dcc0", 22], ["ALF'S FARM       ALF FORGOT", "e8dcc0", 22], ["YESTERDAY        ON TIME", "9fd6a0", 22], ["WALTER           DON'T ASK", "e89a86", 22]]:
		var l := Label3D.new(); l.text = row[0]; l.font_size = row[2] * 2; l.pixel_size = 0.0036; l.outline_size = 0; l.modulate = Color(row[1]); l.position = Vector3(-1.36, y, 0.10); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; l.visibility_range_end = 32.0; b.add_child(l); y -= 0.40 if row[2] > 30 else 0.30
	# the crate nobody will sign for
	var crate := _piece("jade crate", _crate, Vector3(JADE.x, YARD.a, JADE.y), 24.0, "UnsignedCrate", 50.0, {"finishes": {"glow": Color(0.25, 1.0, 0.55)}}); var lamp := OmniLight3D.new(); lamp.name = "UnderTheLid"; lamp.light_color = Color(0.3, 1.0, 0.6); lamp.light_energy = 0.9; lamp.omni_range = 3.2; lamp.position = Vector3(0, 1.05, 0.3); crate.add_child(lamp)
	for q in [["BEAR'S PEAK", 0.62, "2a1c12"], ["DO NOT LICK", 0.42, "8a1f16"]]: var l := Label3D.new(); l.text = q[0]; l.font_size = 48; l.pixel_size = 0.0030; l.outline_size = 0; l.modulate = Color(q[2]); l.position = Vector3(0, q[1], 0.522); l.visibility_range_end = 22.0; crate.add_child(l)
	# the small rock that's tied up, so it doesn't get away
	var peb: Array = SKY.plan().crumbs.pebble; var up := Vector3(peb[0] - 0.4, peb[1] - peb[4] * 0.62, peb[2]) - PEBBLE; var post := _piece("pebble's post %s" % up, _leash.bind(up), on(Vector2(PEBBLE.x, PEBBLE.z)), 0.0, "PebblePost", 90.0)
	var l := Label3D.new(); l.text = "FOUND: ROCK\nANSWERS TO 'PEBBLE'"; l.font_size = 40; l.pixel_size = 0.0026; l.outline_size = 0; l.modulate = Color("2a1c12"); l.position = Vector3(-0.10, 1.02, 0.17); l.visibility_range_end = 20.0; l.rotation.y = 0.0; post.add_child(l)


static func _board(s, _r, _look, _p) -> void:
	for k in [-1.0, 1.0]: s.stand(Vector3(0.20, 3.9, 0.20), Vector3(k * 1.72, -0.4, 0), "post"); s.stand(Vector3(0.44, 0.44, 0.44), Vector3(k * 1.72, -0.16, 0), "quoin"); s.solid(Vector3(0.24, 3.4, 0.24), Vector3(k * 1.72, 1.6, 0))
	s.box(Vector3(3.3, 2.15, 0.10), Vector3(0, 2.26, 0), "dark"); for y in [1.16, 3.36]: s.box(Vector3(3.46, 0.12, 0.20), Vector3(0, y, 0), "trim")
	s.solid(Vector3(3.4, 2.2, 0.2), Vector3(0, 2.26, 0)); s.quad(Vector3(-1.6, 1.24, 0.056), Vector3(1.6, 1.24, 0.056), Vector3(1.6, 3.28, 0.056), Vector3(-1.6, 3.28, 0.056), "dark"); PIECES._little_roof(s, 4.3, 1.1, 3.52)
	s.lamps.append([s.at * Vector3(0, 3.2, 1.2), 0.9, 5.0])


static func _crate(s, r: RandomNumberGenerator, _look, _p) -> void:
	for y in 5: for q in [[Vector3(1.26, 0.17, 0.05), Vector3(0, 0.10 + y * 0.185, 0.49)], [Vector3(1.26, 0.17, 0.05), Vector3(0, 0.10 + y * 0.185, -0.49)], [Vector3(0.05, 0.17, 0.94), Vector3(0.61, 0.10 + y * 0.185, 0)], [Vector3(0.05, 0.17, 0.94), Vector3(-0.61, 0.10 + y * 0.185, 0)]]: s.another(); s.box(q[0], q[1], "wood")
	for x in [-1.0, 1.0]: for z in [-1.0, 1.0]: s.box(Vector3(0.12, 0.98, 0.12), Vector3(x * 0.60, 0.48, z * 0.48), "bark")
	s.box(Vector3(1.14, 0.06, 0.86), Vector3(0, 0.74, 0), "glow"); for k in 11: s.another(); var a := r.randf() * TAU; s.box(Vector3(0.10, r.randf_range(0.16, 0.34), 0.10), Vector3(r.randf_range(-0.42, 0.42), 0.82, r.randf_range(-0.30, 0.30)), "jade", Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, r.randf_range(-0.6, 0.6)))
	var lid := Basis(Vector3.FORWARD, 0.05) * Basis(Vector3.RIGHT, -0.16); for k in 5: s.another(); s.box(Vector3(1.34, 0.05, 0.19), Vector3(0.05, 1.06, 0) + lid * Vector3(0, 0, -0.40 + k * 0.20), "wood", lid)
	for x in [-0.42, 0.42]: s.box(Vector3(0.10, 0.05, 1.06), Vector3(0.05, 1.10, 0) + lid * Vector3(x, 0, 0), "bark", lid)
	s.solid(Vector3(1.30, 1.1, 1.04), Vector3(0, 0.55, 0))
	for k in 2: s.tube(PackedVector3Array([Vector3(-0.3 + k * 0.6, 0.02, 0.53), Vector3(-0.3 + k * 0.6, 0.98, 0.55), Vector3(-0.3 + k * 0.6, 1.24, 0.30), Vector3(-0.3 + k * 0.6, 1.12, -0.35), Vector3(-0.3 + k * 0.6, 0.90, -0.55), Vector3(-0.3 + k * 0.6, 0.02, -0.53)]), 0.026, "rope", 7)


## A post, a rope up to the bottom of a small floating rock, and a notice.
static func _leash(s, _r, _look, _p, up: Vector3) -> void:
	s.post(Vector3(0, -0.6, 0), 2.0, 0.13, "bark", 10); s.solid(Vector3(0.3, 2.0, 0.3), Vector3(0, 0.5, 0)); for k in 4: s.tube(_loop(Vector3(0, 0.74 + k * 0.06, 0), 0.165), 0.034, "rope", 6)
	var line := PackedVector3Array(); for i in 15: var t := i / 14.0; line.append(Vector3(0.12, 0.84, 0).lerp(up, t) + Vector3(sin(t * 9.0) * 0.05, -sin(t * PI) * 0.45, cos(t * 7.0) * 0.05))
	s.tube(line, 0.042, "rope", 7); for k in 3: s.tube(_loop(up + Vector3(0, 0.25 + k * 0.5, 0), 0.55 + k * 0.35), 0.05, "rope", 7)
	s.another(); s.box(Vector3(0.84, 0.36, 0.05), Vector3(-0.10, 1.02, 0.14), "wood", Basis(Vector3.BACK, 0.04))


static func _loop(mid: Vector3, r: float) -> PackedVector3Array:
	var out := PackedVector3Array(); for i in 13: out.append(mid + Vector3(cos(TAU * i / 12.0) * r, 0.0, sin(TAU * i / 12.0) * r))
	return out


## A few pines and bushes on a rock that floats by itself.
static func wood(rock: Node3D, mid: Vector3, wide: float, n: int) -> void:
	var P = load("res://scripts/land/plants.gd"); var DRESS = load("res://scripts/land/dress.gd"); var faces: TriangleMesh = (rock.get_child(rock.get_child_count() - 1) as MeshInstance3D).mesh.generate_triangle_mesh(); var r := RandomNumberGenerator.new(); r.seed = n * 17 + 3
	for q in [["pine", 2 + int(wide / 2.6), 0.42, 0.66, 0.55], ["leaner", 1, 0.5, 0.8, 0.85], ["bush", 5, 0.7, 1.2, 0.8]]:
		var some := PackedFloat32Array()
		for k in q[1]:
			var a := r.randf() * TAU; var far: float = sqrt(r.randf()) * wide * q[4]; var x := mid.x + cos(a) * far; var z := mid.z + sin(a) * far; var hit := faces.intersect_ray(Vector3(x, mid.y + 20.0, z), Vector3.DOWN)
			if hit.is_empty() or hit.normal.y < 0.55: continue
			var s := r.randf_range(q[2], q[3]); var b := Basis(Vector3.UP, PI * 0.5 - a if q[0] == "leaner" else r.randf() * TAU).scaled(Vector3.ONE * s); var at: Vector3 = hit.position - Vector3.UP * 0.12
			some.append_array(PackedFloat32Array([b.x.x, b.y.x, b.z.x, at.x, b.x.y, b.y.y, b.z.y, at.y, b.x.z, b.y.z, b.z.z, at.z, 1, 1, 1, 1, r.randf(), 0.75, 0.0, 0.9]))
		if some.is_empty(): continue
		var i := MultiMeshInstance3D.new(); i.multimesh = DRESS.many(P.call(q[0], n) if q[0] == "bush" else P.call(q[0], n, true), some); i.material_override = P.paint(); i.name = q[0].capitalize(); i.set_meta(&"kind", "Pine"); i.visibility_range_end = 420.0; if FINE.lite: i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rock.add_child(i)
