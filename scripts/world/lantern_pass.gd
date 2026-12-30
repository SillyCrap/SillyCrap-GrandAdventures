extends RefCounted
## Lantern Pass (docs/WORLD_ROUTE.md, stop 9; docs/lantern-pass.md): the houses, the streets, the walls and the bridges. saddle_land.gd is the ground, pass_lights.gd the lanterns, pass_yard.gd what
## stands about, wind_bell.gd the fort over it. In by one gate, through a street as long as a sneeze, out by the other; and over it two more rows, up the stairs, with the last warm bed before the cold.
##
## "Every lantern is a wish. And every wish, it turned out, was for more lanterns."

const LAND := preload("res://scripts/world/saddle_land.gd")
const MAKER := preload("res://scripts/buildings/building_maker.gd")
const PAVING := preload("res://scripts/buildings/paving.gd")
const RETAIN := preload("res://scripts/buildings/terrace_wall.gd")
const PLACE := {"snow": 0.95, "cold": 1.0, "green": 0.05, "wet": 0.0, "mud": 0.0, "water": 0.0, "rock": 0.4}
const SWEPT := {"snow": 0.34, "cold": 0.9, "green": 0.05, "wet": 0.2, "mud": 0.0}          # (somebody sweeps the street. Not well)

## name, where the middle is, which way it faces (degrees: 0 looks south, 90 east, 180 north), what it is
const HOUSES := [
	# the street
	["Boots", Vector2(-121.0, -556.9), 28.5, {"style": "shop", "seed": 12, "trade": "boots", "bays": 3, "deep": 2, "bay": 2.4, "storeys": 2, "tiles": "grey", "name": "COLD FEET", "shape": "plain", "garden": 0.0}],
	["Mei", Vector2(-106.0, -561.6), 7.3, {"style": "shop", "seed": 36, "trade": "general", "bays": 3, "deep": 2, "bay": 2.4, "storeys": 3, "tiles": "red", "lit": 1.0, "name": "ONE MORE LANTERN", "shape": "plain", "garden": 0.0, "stairs": false}],
	["Wishes", Vector2(-97.7, -563.4), 16.0, {"style": "teahouse", "seed": 18, "trade": "", "bays": 2, "deep": 2, "bay": 2.5, "storeys": 2, "tiles": "gold", "lit": 1.0, "name": "WISH OFFICE", "shape": "plain", "garden": 0.0}],
	["WarmMug", Vector2(-84.67, -568.79), 23.3, {"style": "teahouse", "seed": 21, "trade": "noodles", "bays": 4, "deep": 2, "bay": 2.4, "storeys": 2, "tiles": "green", "lit": 1.0, "honey_eaves": 0.5, "name": "THE WARM MUG", "shape": "plain", "garden": 0.0}],
	["Ginger", Vector2(-87.6, -547.4), 214.0, {"style": "shop", "seed": 23, "trade": "hats", "bays": 3, "deep": 2, "bay": 2.3, "storeys": 1, "tiles": "red", "lit": 1.0, "name": "AUNTIE GINGER'S", "shape": "plain", "garden": 0.0}],
	# the lane over it
	["Lu", Vector2(-120.56, -583.99), 5.4, {"style": "house", "seed": 62, "bays": 3, "deep": 2, "bay": 2.3, "storeys": 2, "tiles": "grey", "shape": "plain", "garden": 0.0}],
	["Wen", Vector2(-99.5, -586.65), 5.2, {"style": "workshop", "seed": 72, "bays": 3, "deep": 2, "bay": 2.3, "storeys": 1, "name": "HATS LOST, HATS FOUND", "shape": "plain", "garden": 0.0}],
	["Tso", Vector2(-91.2, -587.6), 14.6, {"style": "house", "seed": 76, "bays": 3, "deep": 2, "bay": 2.3, "storeys": 2, "tiles": "red", "shape": "plain", "garden": 0.0}],
	# and at the top
	["Inn", Vector2(-97.55, -601.4), 2.1, {"style": "teahouse", "seed": 71, "trade": "tea", "bays": 4, "deep": 2, "bay": 2.5, "storeys": 3, "tiles": "red", "lit": 1.0, "rich": 0.6, "name": "THE LAST WARM BED", "shape": "plain", "garden": 0.0, "stairs": false}],
]
## What isn't on a street: the same, and how high its ground floor is.
const BIG := [
	["WestGate", Vector2(-121.4, -548.4), 304.0, {"style": "gatehouse", "shape": "plain", "seed": 14, "bays": 3, "bay": 2.4, "deep": 1, "storeys": 1, "roof": "hip_gable", "tiles": "grey", "base": 0.14, "lit": 1.0, "name": "LANTERN PASS"}, 94.15],
	["EastGate", Vector2(-75.6, -564.4), 292.0, {"style": "gatehouse", "shape": "plain", "seed": 11, "bays": 3, "bay": 2.4, "deep": 1, "storeys": 1, "roof": "hip_gable", "tiles": "red", "base": 0.14, "lit": 1.0, "name": "LAST WARM ANYTHING"}, 99.3],
	["Beacon", Vector2(-122.4, -598.6), 150.0, {"style": "pagoda", "seed": 8, "sides": 8, "storeys": 6, "tiles": "red", "bays": 2, "deep": 2, "bay": 2.2, "high": 2.6, "shrink": 0.09, "base": 0.7, "lit": 1.0, "rich": 1.0, "balcony": 1.0, "age": 0.4, "walk_in": false}, 109.0],
]
## What holds the lane up (terrace_wall.gd: the top edge, with the drop on the right).
const WALLS := [
	["WallWest", [Vector3(-126.8, 103.0, -571.6), Vector3(-121.0, 103.0, -570.6), Vector3(-116.0, 103.0, -571.4)], [[8.8, 10.6]]],      # (and where the rail's open: the plank to the tea house)
	["WallMiddle", [Vector3(-111.4, 103.3, -571.8), Vector3(-104.0, 103.4, -572.3), Vector3(-96.2, 103.6, -573.0)]],
	["WallEast", [Vector3(-90.4, 103.8, -574.6), Vector3(-85.0, 103.9, -575.4), Vector3(-79.0, 104.1, -577.6)]],
]
## The square: by the street, on the side of the wind. That's where they let them go from.
const SQUARE := [Vector2(-105.0, -552.2), Vector2(-101.0, -551.8), Vector2(-94.0, -553.6), Vector2(-90.6, -554.6), Vector2(-90.0, -551.6), Vector2(-93.4, -546.4), Vector2(-99.6, -545.4), Vector2(-103.0, -546.6)]
const FIRE := Vector3(-97.0, 96.9, -551.2)
## Gomez's warming stop (scripts/trail_markets.gd): outside the East Gate, a few steps behind "last warm anything".
const GOMEZ := Vector3(-71.4, 99.9, -571.4)
## The bridges over the brook: what the road does on them.
const BRIDGES := [
	["StreetBridge", [Vector3(-114.6, 95.33, -551.9), Vector3(-113.8, 95.66, -552.2), Vector3(-112.9, 95.96, -552.5), Vector3(-111.2, 96.08, -553.0), Vector3(-108.6, 96.02, -553.5), Vector3(-106.4, 95.98, -554.0)], 5.0],
	["LaneBridge", [Vector3(-116.6, 102.92, -577.7), Vector3(-114.8, 103.2, -578.0), Vector3(-112.8, 103.32, -578.4), Vector3(-110.8, 103.3, -578.8), Vector3(-109.0, 103.18, -579.2)], 3.4],
	["TopBridge", [Vector3(-116.4, 109.12, -594.3), Vector3(-114.9, 109.36, -594.4), Vector3(-113.0, 109.46, -594.5), Vector3(-111.1, 109.36, -594.6), Vector3(-109.6, 109.14, -594.7)], 2.6],
]


## The yards the houses stand in. (saddle_land.gd puts them in the ground.)
static func yards() -> Array:
	var out := []
	for h in HOUSES:
		var o: Dictionary = h[3].duplicate(true); o["place"] = PLACE; var plot := MAKER.plot(MAKER.roll(o)); var turn := deg_to_rad(h[2]); var front := Vector2(sin(turn), cos(turn)); var side := Vector2(cos(turn), -sin(turn)); var mid := plot.get_center()
		out.append({"add": "flat", "at": h[1] + side * mid.x + front * (mid.y + 0.3), "size": plot.size + Vector2(1.2, 1.6), "turn": turn, "level": level(h), "trodden": 0.35, "cut": 4.5, "fill": 4.5, "turn_at": 44})
	out.append({"add": "flat", "at": Vector2(GOMEZ.x, GOMEZ.z + 0.3), "size": Vector2(7.8, 6.4), "turn": 0.0, "level": GOMEZ.y, "trodden": 0.6, "cut": 4.5, "fill": 3.0, "turn_at": 44})
	out.append({"add": "flat", "at": Vector2(-118.6, -574.2), "size": Vector2(5.4, 3.2), "turn": 0.0, "level": 102.95, "trodden": 0.6, "cut": 2.0, "fill": 4.0, "turn_at": 44})      # (where you step onto the plank to the tea house)
	return out


## How high the street is that a house looks out on.
static func level(h: Array) -> float:
	var turn := deg_to_rad(h[2]); var front: Vector2 = h[1] + Vector2(sin(turn), cos(turn)) * 6.0; var best := INF; var y := 0.0
	for q in LAND.STREETS: var by: Vector3 = LAND.beside(q[0], front); if by.x < best: best = by.x; y = by.y
	return y + 0.04


## Where nothing should grow: under the houses and along the walls. [[where, how far round it], ...]
static func plots() -> Array:
	var out := []
	for h in HOUSES + BIG:
		var box := MAKER.plot(MAKER.roll(h[3])); var turn := deg_to_rad(h[2])
		for i in 3: for j in 3: out.append([h[1] + (box.position + box.size * Vector2((i + 0.5) / 3.0, (j + 0.5) / 3.0)).rotated(-turn), maxf(box.size.x, box.size.y) / 6.0 + 1.4])
	for w in WALLS:
		var line: Array = w[1]
		for i in line.size() - 1: for k in 4: out.append([Vector2(line[i].x, line[i].z).lerp(Vector2(line[i + 1].x, line[i + 1].z), k / 4.0), 2.6])
	return out


static func house(h: Array, ground: Callable) -> Node3D:
	var o: Dictionary = h[3].duplicate(true); o["place"] = PLACE; o["pieces"] = {"path": "none"}.merged(o.get("pieces", {}), true); var at: Vector2 = h[1]; var turn := deg_to_rad(h[2]); var p := MAKER.roll(o); var span: Vector2 = load("res://scripts/world/jade_town.gd")._span(MAKER.plot(p), at, turn, ground)
	var y: float = h[4] + 0.04 if h.size() > 4 else level(h) + 0.06
	if y - span.x > 0.1: o["legs"] = maxf(p.get("legs", 0.0), p.base + y - span.x + 0.4)
	var b: Node3D = MAKER.make(o); b.name = h[0]; b.position = Vector3(at.x, y, at.y); b.rotation.y = turn; return b


## All there is to put up, a bit at a time: [[what it's called, func()], ...].
static func steps(parent: Node3D, ground: Callable, made: Dictionary) -> Array:
	var out := []
	for h in HOUSES + BIG: out.append([h[0], func(): var b := house(h, ground); parent.add_child(b); made[h[0]] = b])
	var streets := Node3D.new(); streets.name = "Streets"; parent.add_child(streets); made["Streets"] = streets
	for q in [["Street", LAND.ROAD.slice(2, 10), 5.4, 2], ["Lane", LAND.UPPER, 3.8, 3], ["TopWalk", LAND.TOP, 3.8, 4]]:
		out.append([q[0], func(): PAVING.street(streets, LAND._flat(q[1]), q[2], ground, {"name": q[0], "seed": q[3], "size": 0.85, "place": SWEPT, "missing": 0.05, "kerb": false})])
	out.append(["Square", func(): PAVING.square(streets, PackedVector2Array(SQUARE), ground, {"name": "WishSquare", "seed": 4, "stones": "comb", "size": 1.0, "rings": [2.6], "ring": Vector2(FIRE.x, FIRE.z), "place": SWEPT, "missing": 0.02})])
	for w in WALLS: out.append([w[0], func(): made[w[0]] = RETAIN.put(parent, w[1], ground, {"name": w[0], "seed": hash(w[0]) % 90, "lamps": 5.0, "place": PLACE, "gaps": w[2] if w.size() > 2 else []})])
	for b in BRIDGES: out.append([b[0], func(): made[b[0]] = bridge(parent, b[1], b[2], b[0])])
	return out


static func bridge(parent: Node3D, over: Array, wide: float, called: String) -> Node3D:
	var line = load("res://scripts/land/path.gd").through(over.map(func(q): return Vector2(q.x, q.z))); var n: int = line.at.size()
	for i in n:
		var p: Vector2 = line.at[i]; var best := INF
		for k in over.size() - 1:
			var a := Vector2(over[k].x, over[k].z); var b := Vector2(over[k + 1].x, over[k + 1].z); var t := clampf((p - a).dot(b - a) / a.distance_squared_to(b), 0.0, 1.0); var far := p.distance_to(a.lerp(b, t)); if far < best: best = far; line.y[i] = lerpf(over[k].y, over[k + 1].y, t)
	for turn in 3: var was: PackedFloat32Array = line.y.duplicate(); for i in range(1, n - 1): line.y[i] = was[i] * 0.5 + (was[i - 1] + was[i + 1]) * 0.25      # (no kinks)
	var root := Node3D.new(); root.name = called; parent.add_child(root); load("res://scripts/land/bridge.gd").build(LAND.land(), {"road": {"line": line, "kind": "road"}, "from": 0, "to": n - 1, "wide": wide, "kind": "stone"}, root); return root
