extends RefCounted
## The monks' forest: what they've built. Three steps up the hill (yard, hall, pagoda), a gallery out to the bell, and the round bridge. monk_land.gd is the ground, monk_grove.gd what stands about.

const LAND := preload("res://scripts/world/monk_land.gd")
const MAKER := preload("res://scripts/buildings/building_maker.gd")
const PAVING := preload("res://scripts/buildings/paving.gd")
const RETAIN := preload("res://scripts/buildings/terrace_wall.gd")
const MOON := preload("res://scripts/buildings/moon_bridge.gd")
const COVERED := preload("res://scripts/buildings/covered_bridge.gd")
const PLACE := {"snow": 0.62, "cold": 0.85, "green": 0.45, "wet": 0.1, "mud": 0.0, "water": 0.0, "rock": 0.3}
const WARM := {"snow": 0.0, "cold": 0.2, "green": 0.9, "wet": 0.5, "mud": 0.1, "water": 0.0, "rock": 0.5}        # (by the hot water)
const SWEPT := {"snow": 0.22, "cold": 0.8, "green": 0.35, "wet": 0.2, "mud": 0.0}                                  # (somebody sweeps. All day. It blows back)

## name, where the middle is, which way it faces (degrees: 0 looks south, 90 east, 180 north), what it is, how high its ground floor is
const HOUSES := [
	["Hall", Vector2(-54.6, -466.2), 0.0, {"style": "temple", "shape": "plain", "seed": 7, "bays": 5, "deep": 3, "bay": 2.7, "high": 3.8, "storeys": 2, "roof": "hip_gable", "tiles": "red", "base": 1.2, "rich": 1.0, "lit": 0.9, "garden": 0.0, "honey_eaves": 0.35, "name": "HALL OF SITTING STILL"}, 79.0],
	["Pagoda", Vector2(-54.0, -486.6), 0.0, {"style": "pagoda", "seed": 8, "sides": 8, "storeys": 5, "tiles": "red", "bays": 2, "deep": 2, "bay": 2.5, "high": 3.0, "shrink": 0.10, "base": 0.7, "lit": 1.0, "rich": 1.0, "balcony": 1.0, "age": 0.5, "walk_in": false}, 84.5],
	["Library", Vector2(-39.6, -487.0), 0.0, {"style": "teahouse", "shape": "plain", "seed": 21, "trade": "", "bays": 3, "deep": 2, "bay": 2.4, "storeys": 2, "tiles": "grey", "lit": 1.0, "garden": 0.0, "stairs": false, "name": "BOOKS (MOSTLY RECIPES)"}, 84.5],
	["Cells", Vector2(-69.0, -487.4), 0.0, {"style": "house", "shape": "plain", "seed": 62, "bays": 3, "deep": 2, "bay": 2.3, "storeys": 1, "tiles": "grey", "garden": 0.0, "name": "NAPS (ADVANCED)"}, 84.5],
	["Gate", Vector2(-63.8, -408.6), 56.4, {"style": "gatehouse", "shape": "plain", "seed": 11, "bays": 3, "bay": 2.4, "deep": 1, "storeys": 1, "roof": "hip_gable", "tiles": "red", "base": 0.14, "lit": 0.8, "rich": 0.8, "name": "QUIET, PLEASE"}, 68.15],
	["BellHouse", Vector2(-18.8, -459.6), 90.0, {"style": "pavilion", "seed": 5, "sides": 0, "bays": 1, "deep": 1, "bay": 4.0, "storeys": 1, "high": 3.4, "roof": "pyramid", "tiles": "red", "base": 0.28, "ways": [2, 3, 0], "rich": 0.8, "has": {"bank": false}}, 78.2],
	["LanternHouse", Vector2(-110.6, -445.4), 100.0, {"style": "pavilion", "seed": 9, "sides": 6, "bays": 1, "deep": 1, "bay": 2.2, "storeys": 1, "high": 2.9, "roof": "pyramid", "tiles": "red", "base": 0.35, "rich": 0.9, "lit": 1.0, "has": {"bank": false}}, 72.2],
]
## What holds the hill up (terrace_wall.gd: the top edge, with the drop on the right).
const WALLS := [
	["HallWest", [Vector3(-79.4, 79.0, -461.0), Vector3(-78.9, 79.0, -452.0), Vector3(-70.2, 79.0, -449.0), Vector3(-56.0, 79.0, -448.4), Vector3(-49.9, 79.0, -448.7)]],
	["HallEast", [Vector3(-45.0, 79.0, -449.1), Vector3(-41.6, 79.0, -449.2), Vector3(-31.9, 79.0, -452.6), Vector3(-29.9, 79.0, -458.6)]],
	["UpperMiddle", [Vector3(-70.6, 84.5, -478.2), Vector3(-58.0, 84.5, -477.2), Vector3(-42.0, 84.5, -477.2), Vector3(-36.2, 84.5, -478.0)]],
]


## The level bits that aren't one of the big floors. (monk_land.gd puts them in the ground.)
static func yards() -> Array: return [{"add": "flat", "at": Vector2(-110.6, -445.4), "size": Vector2(6.4, 6.4), "turn": 0.0, "level": 72.2, "trodden": 0.5, "cut": 3.5, "fill": 3.0, "turn_at": 44}]


## Where nothing should grow: under the houses and along the walls. [[where, how far round it], ...]
static func plots() -> Array:
	var out := []
	for h in HOUSES:
		var box := MAKER.plot(MAKER.roll(h[3])); var turn := deg_to_rad(h[2])
		for i in 3: for j in 3: out.append([h[1] + (box.position + box.size * Vector2((i + 0.5) / 3.0, (j + 0.5) / 3.0)).rotated(-turn), maxf(box.size.x, box.size.y) / 6.0 + 1.4])
	for w in WALLS:
		var line: Array = w[1]
		for i in line.size() - 1: for k in 5: out.append([Vector2(line[i].x, line[i].z).lerp(Vector2(line[i + 1].x, line[i + 1].z), k / 5.0), 2.6])
	return out


static func house(h: Array, ground: Callable, authored_assembly:Callable=Callable()) -> Node3D:
	var o: Dictionary = h[3].duplicate(true); o["place"] = WARM if h[0] == "LanternHouse" else PLACE; o["pieces"] = {"path": "none"}.merged(o.get("pieces", {}), true); var at: Vector2 = h[1]; var turn := deg_to_rad(h[2]); var p := MAKER.roll(o); var span: Vector2 = load("res://scripts/world/jade_town.gd")._span(MAKER.plot(p), at, turn, ground)
	var y: float = h[4] + 0.05
	if y - span.x > 0.1: o["legs"] = maxf(p.get("legs", 0.0), p.base + y - span.x + 0.4)
	var b: Node3D = authored_assembly.call(o,h[0]) if authored_assembly.is_valid() else MAKER.make(o); b.name = h[0]; b.position = Vector3(at.x, y, at.y); b.rotation.y = turn; return b


## All there is to put up, a bit at a time: [[what it's called, func()], ...].
static func steps(parent: Node3D, ground: Callable, made: Dictionary, authored_assembly:Callable=Callable()) -> Array:
	var out := []
	for h in HOUSES: out.append([h[0], func(): var b := house(h, ground, authored_assembly); parent.add_child(b); made[h[0]] = b])
	var walks := Node3D.new(); walks.name = "Walks"; parent.add_child(walks); made["Walks"] = walks
	for q in [["Road", LAND.ROAD, 3.4, 2, 0.16], ["RoadOn", LAND.ROAD_ON, 3.0, 3, 0.24], ["ToBath", LAND.TO_BATH, 1.7, 4, 0.30], ["BathWest", LAND.BATH_WEST, 1.6, 5, 0.34]]:
		out.append([q[0], func(): PAVING.street(walks, LAND._flat(q[1]), q[2], ground, {"name": q[0], "seed": q[3], "size": 0.95, "gap": 0.05, "place": SWEPT, "missing": q[4], "kerb": false})])
	out.append(["Court", func(): PAVING.square(walks, PackedVector2Array([Vector2(-75.4, -454.0), Vector2(-68.0, -452.4), Vector2(-56.0, -451.8), Vector2(-43.0, -452.6), Vector2(-34.4, -455.0), Vector2(-33.4, -462.4), Vector2(-44.0, -459.6), Vector2(-65.0, -459.6), Vector2(-76.0, -463.0)]), ground, {"name": "Court", "seed": 4, "stones": "slabs", "size": 1.1, "rings": [2.4], "ring": Vector2(-54.6, -455.6), "place": SWEPT, "missing": 0.06})])
	for w in WALLS: out.append([w[0], func(): made[w[0]] = RETAIN.put(parent, w[1], ground, {"name": w[0], "seed": hash(w[0]) % 90, "lamps": 6.0, "place": PLACE})])
	out.append(["MoonBridge", func(): made["MoonBridge"] = MOON.put(parent, LAND.BRIDGE[0], LAND.BRIDGE[1], {"arch": 6.1, "spring": 64.6, "rise": 1.25, "wide": 4.8, "foot": [59.4, 60.8], "seed": 5, "place": WARM})])
	out.append(["Gallery", func(): made["Gallery"] = COVERED.put(parent, Vector3(-32.4, 79.02, -460.6), Vector3(-24.4, 78.3, -459.8), {"wide": 3.4, "seed": 6, "tower": false, "place": PLACE, "tiles": "grey", "name": "Gallery", "names": ["RING IT ONCE", "PLEASE"]})])
	return out
