extends RefCounted
## Three Lantern City (docs/three-lantern-city.md): the houses, the streets, the walls and the bridges. city_land.gd is the ground, city_yard.gd what stands about in it, city_brewery.gd where
## it all comes from. In by the East Gate, along Main Street to the market, over the stone bridge to the brewers and up through the upper town; the temple stands over all of it.

const LAND := preload("res://scripts/world/city_land.gd")
const MAKER := preload("res://scripts/buildings/building_maker.gd")
const PAVING := preload("res://scripts/buildings/paving.gd")
const RAMPART := preload("res://scripts/buildings/rampart.gd")
const RETAIN := preload("res://scripts/buildings/terrace_wall.gd")
const PLACE := {"snow": 0.80, "cold": 0.9, "green": 0.14, "wet": 0.05, "mud": 0.0, "water": 0.0}
const SWEPT := {"snow": 0.26, "cold": 0.8, "green": 0.1, "wet": 0.35, "mud": 0.0}          # (somebody sweeps the streets, and there's always something being spilled on them)
const FAR := "res://assets/land/three_lantern_city_far.res"      # (all of it, plainly, from far off: tools/land/bake_city_far.gd)
const KERB := 0.15                                 # how high a sidewalk is

## name, where the middle is, which way it faces (degrees: 0 looks south, 90 east, 180 north), what it is
const HOUSES := [
	# Main Street
	["FirstRound", Vector2(115.66, -328.16), 191.7, {"balcony_wide": 2.0, "style": "teahouse", "honey_eaves": 0.45, "seed": 12, "trade": "booze", "bays": 4, "deep": 2, "bay": 2.4, "storeys": 3, "tiles": "grey", "name": "THE FIRST ROUND", "shape": "plain", "garden": 0.0}],
	["HoneyBuns", Vector2(102.52, -326.67), 179.9, {"balcony_wide": 1.8, "style": "shop", "honey_eaves": 0.9, "seed": 4, "trade": "honey", "bays": 3, "deep": 2, "bay": 2.4, "storeys": 2, "name": "GOLDEN HONEY BUNS", "shape": "plain", "garden": 0.0}],
	["Snowdrop", Vector2(89.28, -328.98), 159.3, {"balcony_wide": 2.0, "style": "teahouse", "seed": 21, "trade": "noodles", "bays": 3, "deep": 2, "bay": 2.5, "storeys": 3, "tiles": "green", "name": "SNOWDROP NOODLES", "shape": "plain", "garden": 0.0}],
	["WarmWool", Vector2(79.04, -333.61), 154.8, {"balcony_wide": 2.05, "style": "shop", "seed": 23, "trade": "boots", "bays": 3, "deep": 2, "bay": 2.4, "storeys": 2, "name": "WARM WOOL & BOOTS", "shape": "plain", "garden": 0.0}],
	["Grunt", Vector2(71.69, -336.64), 159.7, {"style": "shop", "seed": 9, "trade": "magazines", "bays": 2, "deep": 2, "bay": 2.5, "storeys": 3, "tiles": "red", "name": "THE DAILY GRUNT", "shape": "plain", "garden": 0.0}],
	["Clover", Vector2(66.51, -337.79), 176.3, {"hand": 1, "style": "shop", "seed": 7, "trade": "general", "bays": 2, "deep": 2, "bay": 2.5, "storeys": 2, "name": "CLOVER DUMPLINGS", "shape": "plain", "garden": 0.0}],
	["GateHats", Vector2(116.60, -344.76), 11.4, {"balcony_wide": 1.95, "style": "shop", "seed": 14, "trade": "hats", "bays": 3, "deep": 2, "bay": 2.4, "storeys": 2, "tiles": "red", "name": "HATS FOR ANY HEAD", "shape": "plain", "garden": 0.0}],
	["WeedShop", Vector2(104.25, -342.81), 2.7, {"style": "shop", "seed": 17, "trade": "weed", "bays": 4, "deep": 2, "bay": 2.4, "storeys": 3, "tiles": "green", "name": "HIGH STREET", "shape": "plain", "garden": 0.0}],
	# the market square
	["TipsyGoat", Vector2(87.23, -355.93), 2.5, {"balcony_wide": 1.8, "style": "teahouse", "honey_eaves": 0.6, "seed": 5, "trade": "booze", "bays": 4, "deep": 2, "bay": 2.4, "storeys": 3, "tiles": "red", "name": "THE TIPSY GOAT", "shape": "plain", "garden": 0.0}],
	["BellShop", Vector2(76.08, -355.45), 2.5, {"style": "shop", "seed": 26, "trade": "general", "bays": 3, "deep": 2, "bay": 2.4, "storeys": 2, "name": "BELL CHIME TRADERS", "shape": "plain", "garden": 0.0}],
	# Paper Street
	["BootsPants", Vector2(110.95, -376.47), 304.8, {"style": "teahouse", "seed": 37, "trade": "", "bays": 4, "deep": 2, "bay": 2.5, "storeys": 2, "tiles": "red", "name": "BOOTS & PANTS", "shape": "plain", "garden": 0.0}],
	["PaperInk", Vector2(90.30, -383.33), 4.8, {"style": "shop", "seed": 31, "trade": "magazines", "bays": 3, "deep": 2, "bay": 2.5, "storeys": 2, "tiles": "green", "name": "MOUNTAIN PAPER & INK", "shape": "plain", "garden": 0.0}],
	["Pottery", Vector2(79.93, -381.57), 14.4, {"style": "workshop", "seed": 33, "bays": 3, "deep": 2, "bay": 2.4, "storeys": 1, "name": "LITTLE PAW POTTERY", "shape": "plain", "garden": 0.0}],
	["Lanterns", Vector2(68.44, -376.04), 39.6, {"hand": 1, "style": "shop", "seed": 36, "trade": "general", "bays": 3, "deep": 2, "bay": 2.4, "storeys": 3, "name": "LANTERN MAKER", "shape": "plain", "garden": 0.0}],
	["Silk", Vector2(95.91, -370.59), 168.4, {"style": "shop", "seed": 41, "trade": "general", "bays": 3, "deep": 2, "bay": 2.3, "storeys": 1, "name": "JADE THREAD & SILK", "shape": "plain", "garden": 0.0}],
	["PaperHouse", Vector2(89.00, -370.42), 187.4, {"style": "house", "seed": 42, "bays": 3, "deep": 2, "bay": 2.3, "storeys": 1, "shape": "plain", "garden": 0.0}],
	# the brewers' yard
	["Brewhouse", Vector2(20.07, -338.05), 79.9, {"style": "workshop", "honey_eaves": 0.8, "seed": 50, "bays": 6, "deep": 3, "bay": 2.5, "storeys": 2, "high": 3.4, "roof": "hip_gable", "tiles": "slate", "name": "THE GREAT BREWHOUSE", "shape": "plain", "garden": 0.0}],
	["Quality", Vector2(34.82, -337.18), 258.7, {"style": "teahouse", "seed": 51, "trade": "booze", "bays": 3, "deep": 2, "bay": 2.4, "storeys": 2, "tiles": "red", "name": "QUALITY CONTROL", "shape": "plain", "garden": 0.0}],
	["Cooper", Vector2(33.84, -329.39), 275.7, {"style": "workshop", "seed": 52, "bays": 3, "deep": 2, "bay": 2.4, "storeys": 1, "name": "ROUND THINGS, WOOD", "shape": "plain", "garden": 0.0}],
	# the lane along the cliff
	["Pies", Vector2(12.96, -384.61), 343.8, {"style": "shop", "seed": 60, "trade": "noodles", "bays": 3, "deep": 2, "bay": 2.4, "storeys": 2, "name": "LUCKY PIE CART (NO CART)", "hand": 1, "shape": "plain", "garden": 0.0}],
	["Cocoa", Vector2(22.73, -382.10), 344.6, {"style": "teahouse", "seed": 61, "trade": "tea", "bays": 3, "deep": 2, "bay": 2.4, "storeys": 2, "tiles": "green", "name": "AMBER HOT CHOCOLATE", "hand": 1, "stair_foot": -0.3, "shape": "plain", "garden": 0.0}],
	["CliffHouse", Vector2(12.36, -373.20), 166.0, {"style": "house", "seed": 62, "bays": 3, "deep": 2, "bay": 2.3, "storeys": 2, "shape": "plain", "garden": 0.0}],
	["CliffHouse2", Vector2(19.95, -371.04), 164.6, {"style": "house", "seed": 63, "bays": 2, "deep": 2, "bay": 2.5, "storeys": 3, "tiles": "red", "shape": "plain", "garden": 0.0}],
	# the lane to the lookout
	["LaneHouse", Vector2(0.28, -360.85), 264.2, {"style": "house", "seed": 70, "bays": 3, "deep": 2, "bay": 2.3, "storeys": 2, "shape": "plain", "garden": 0.0}],
	["Inn", Vector2(0.03, -350.69), 271.9, {"stair_foot": -0.5, "style": "teahouse", "seed": 71, "trade": "tea", "bays": 4, "deep": 2, "bay": 2.4, "storeys": 3, "tiles": "grey", "name": "THE SOUND SLEEPER", "shape": "plain", "garden": 0.0}],
	["KiteMaker", Vector2(1.34, -341.39), 286.5, {"style": "workshop", "seed": 72, "bays": 3, "deep": 2, "bay": 2.3, "storeys": 1, "name": "KITES, MOSTLY RETURNED", "shape": "plain", "garden": 0.0}],
	["Ginger", Vector2(-12.0, -361.20), 85.0, {"style": "teahouse", "seed": 74, "trade": "tea", "bays": 3, "deep": 2, "bay": 2.4, "storeys": 2, "tiles": "red", "name": "GINGER STEAM TEA", "shape": "plain", "garden": 0.0}],
	["LaneHouse3", Vector2(-11.11, -352.31), 90.5, {"style": "house", "seed": 75, "bays": 2, "deep": 1, "bay": 2.4, "storeys": 2, "shape": "plain", "garden": 0.0}],
	["LaneHouse4", Vector2(-6.79, -330.80), 108.1, {"style": "house", "seed": 76, "bays": 3, "deep": 1, "bay": 2.4, "storeys": 1, "shape": "plain", "garden": 0.0}],
	# up behind the temple
	["UpperHouse", Vector2(-21.93, -364.18), 166.4, {"style": "house", "seed": 80, "bays": 3, "deep": 2, "bay": 2.3, "storeys": 2, "tiles": "green", "shape": "plain", "garden": 0.0}],
	["Opera", Vector2(-22.31, -377.16), 340.6, {"style": "temple", "seed": 81, "trade": "", "bays": 5, "deep": 2, "bay": 2.6, "storeys": 1, "tiles": "red", "name": "THE OPERA (LOUD)", "shape": "plain", "garden": 0.0}],
	["Bath", Vector2(-18.58, -391.03), 164.4, {"style": "teahouse", "seed": 84, "trade": "", "bays": 3, "deep": 2, "bay": 2.5, "storeys": 2, "tiles": "green", "name": "HOT WATER, COLD TOWELS", "shape": "plain", "garden": 0.0}],
	["WestShop", Vector2(-16.78, -407.30), 346.0, {"style": "shop", "seed": 85, "trade": "hay", "bays": 3, "deep": 2, "bay": 2.4, "storeys": 2, "name": "LAST HAY BEFORE THE PASS", "shape": "plain", "garden": 0.0}],
	["WestHouse", Vector2(-26.61, -409.06), 352.3, {"style": "house", "seed": 86, "bays": 3, "deep": 2, "bay": 2.3, "storeys": 1, "shape": "plain", "garden": 0.0}],
	# round the spring
	["Guild", Vector2(111.10, -402.20), 210.5, {"style": "teahouse", "seed": 90, "trade": "tea", "bays": 4, "deep": 2, "bay": 2.4, "storeys": 2, "tiles": "gold", "name": "GUILD OF LANTERN COUNTERS", "shape": "plain", "garden": 0.0}],
	["SpringHouse2", Vector2(100.23, -397.47), 198.7, {"style": "house", "seed": 91, "bays": 3, "deep": 2, "bay": 2.3, "storeys": 1, "shape": "plain", "garden": 0.0}],
	["SpringHouse3", Vector2(106.31, -413.32), 31.8, {"style": "house", "seed": 92, "bays": 3, "deep": 2, "bay": 2.3, "storeys": 2, "shape": "plain", "garden": 0.0}],
	["SpringHouse4", Vector2(99.18, -409.78), 22.2, {"style": "house", "seed": 93, "bays": 3, "deep": 2, "bay": 2.3, "storeys": 1, "shape": "plain", "garden": 0.0}],
	["DrySpring", Vector2(43.86, -405.46), 3.9, {"style": "teahouse", "seed": 94, "trade": "tea", "bays": 3, "deep": 2, "bay": 2.4, "storeys": 2, "tiles": "green", "name": "THE DRY SPRING", "shape": "plain", "garden": 0.0}],
	["SpringHouse5", Vector2(32.79, -390.29), 195.0, {"style": "house", "seed": 95, "bays": 3, "deep": 2, "bay": 2.3, "storeys": 1, "shape": "plain", "garden": 0.0}],
]
## Upstairs, from balcony to balcony (city_over.gd): [name, house, floor, which side of it (0 front 1 right 2 back 3 left), how far along, the other house, floor, side, how far along, kind, how much it sags or which one]
const OVER := [
	["DancingBridge", "TipsyGoat", 2, 0, 2.4, "Snowdrop", 2, 0, 0.2, "rope", 1.45],
	["GateBridge", "FirstRound", 1, 0, 0.0, "GateHats", 1, 0, 0.0, "covered", 4],
	["AlleyBridge", "FirstRound", 1, 1, 0.0, "HoneyBuns", 1, 3, 0.0, "arched", 7],
	["BunBridge", "HoneyBuns", 1, 1, 0.0, "Snowdrop", 1, 3, 0.0, "arched", 8],
	["WoolBridge", "Snowdrop", 1, 1, 0.0, "WarmWool", 1, 3, 0.0, "boards", 9],
]
const BACK_DOOR := 4.0      # out the back of THE TIPSY GOAT, one floor up: how far along
const BACK_WAY := [Vector3(83.0, 53.34, -363.9), Vector3(82.7, 53.55, -368.0), Vector3(82.5, 53.6, -372.0), Vector3(82.7, 53.65, -375.0)]      # and from there to Paper Street
## What isn't on a street: the same, and how high its ground floor is.
const BIG := [
	["TempleHall", Vector2(-38.4, -340.4), 90.0, {"style": "temple", "shape": "plain", "seed": 7, "bays": 7, "deep": 3, "bay": 2.5, "high": 3.7, "storeys": 2, "roof": "hip_gable", "tiles": "gold", "base": 1.3, "rich": 1.0, "lit": 0.9, "garden": 0.0, "name": "HALL OF THE FIRST SIP"}, LAND.TEMPLE],
	["TemplePagoda", Vector2(-38.6, -325.2), 90.0, {"style": "pagoda", "seed": 8, "sides": 8, "storeys": 7, "tiles": "gold", "bays": 2, "deep": 2, "bay": 2.5, "high": 2.9, "shrink": 0.09, "base": 0.7, "lit": 1.0, "rich": 1.0, "balcony": 1.0, "age": 0.3, "walk_in": false}, LAND.TEMPLE],
	["TempleGate", Vector2(-21.6, -341.4), 90.0, {"style": "gatehouse", "shape": "plain", "seed": 11, "bays": 3, "bay": 2.4, "deep": 1, "storeys": 1, "roof": "hip_gable", "tiles": "gold", "base": 0.14, "rich": 0.9, "name": "MIND THE STAIRS"}, LAND.TEMPLE],
	["BellTower", Vector2(-27.0, -353.2), 0.0, {"style": "pavilion", "seed": 5, "sides": 0, "bays": 1, "deep": 1, "bay": 3.6, "storeys": 2, "roof": "pyramid", "tiles": "gold", "base": 0.5, "rich": 0.8}, LAND.TEMPLE],
	["DrumTower", Vector2(-26.6, -326.4), 0.0, {"style": "pavilion", "seed": 9, "sides": 0, "bays": 1, "deep": 1, "bay": 3.6, "storeys": 2, "roof": "pyramid", "tiles": "gold", "base": 0.5, "rich": 0.8}, LAND.TEMPLE],
	["WestGate", Vector2(-48.4, -403.4), 278.0, {"style": "gatehouse", "shape": "plain", "seed": 14, "bays": 3, "bay": 2.5, "deep": 1, "storeys": 1, "roof": "hip_gable", "tiles": "grey", "base": 0.14, "name": "COME BACK SOBER"}, 67.1],
]
## The houses hung on the cliff over the river, one on top of the other: from the lane along the top you walk straight
## out on to their fourth floor, all the way round and from one to the next (that's what the gaps in the rails are for). How far their legs go down is up to the river.
const HUNG := [
	["Hung1", Vector2(43.4, -382.6), 72.0, {"style": "teahouse", "shape": "plain", "seed": 44, "trade": "", "bays": 3, "deep": 2, "bay": 2.4, "high": 2.8, "storeys": 5, "stairs": false, "shrink": 0.0, "roof": "hip_gable", "tiles": "red", "lit": 1.0, "balcony": 1.0, "walk_in": false, "garden": 0.0, "base": 0.4, "balcony_wide": 1.7, "bare_decks": [3], "gaps": {"0:3": [[3, -9.0, 9.0], [0, -9.0, -2.2], [2, 2.6, 9.0], [2, -1.1, 1.1]]}}, 51.16],
	["Hung2", Vector2(41.4, -372.8), 80.0, {"style": "teahouse", "shape": "plain", "seed": 45, "trade": "", "bays": 3, "deep": 2, "bay": 2.6, "high": 2.8, "storeys": 6, "shrink": 0.0, "roof": "hip_gable", "tiles": "grey", "lit": 1.0, "balcony": 1.0, "walk_in": false, "garden": 0.0, "base": 0.4, "balcony_wide": 1.7, "bare_decks": [3], "gaps": {"0:3": [[1, -9.0, 9.0], [0, 3.4, 9.0], [2, -9.0, -3.2], [2, -1.1, 1.1], [3, -9.0, 9.0]]}}, 51.18],
	["Hung3", Vector2(40.0, -363.0), 84.0, {"style": "teahouse", "shape": "plain", "seed": 47, "trade": "", "bays": 3, "deep": 2, "bay": 2.3, "high": 2.52, "storeys": 5, "stairs": false, "shrink": 0.0, "roof": "hip_gable", "tiles": "green", "lit": 1.0, "balcony": 1.0, "walk_in": false, "garden": 0.0, "base": 0.4, "balcony_wide": 1.7, "bare_decks": [3], "gaps": {"0:3": [[1, -9.0, 9.0], [2, -1.1, 1.1]]}}, 50.97],
]
## The wall: from the rocks under Paper Street round by the East Gate and along the south side to the river. (Its middle, and how high the ground is inside it.)
const WALL := [Vector3(127.4, 46.7, -354.4), Vector3(127.4, 46.7, -322.0), Vector3(112.0, 48.4, -314.4), Vector3(90.0, 49.0, -311.6), Vector3(70.0, 49.8, -311.4), Vector3(59.6, 50.0, -311.6)]
const EAST_GATE := Vector2(127.4, -338.0)
## What holds the terraces up (terrace_wall.gd: the top edge, with the drop on the right).
const PAPER_WALL := [Vector3(72.0, 53.6, -358.0), Vector3(78.0, 53.6, -358.6), Vector3(90.0, 53.6, -359.4), Vector3(96.4, 53.6, -358.6)]
const QUAY := [Vector3(65.4, 50.4, -379.0), Vector3(61.0, 50.4, -372.0), Vector3(58.0, 50.3, -364.0), Vector3(56.2, 50.3, -355.0), Vector3(56.0, 50.2, -345.0), Vector3(55.6, 50.1, -334.0), Vector3(55.6, 50.0, -323.0), Vector3(56.6, 50.0, -314.0)]
## The square: paved like a honeycomb, round the fountain.
const SQUARE := [Vector2(97.4, -351.6), Vector2(96.6, -346.0), Vector2(95.8, -337.8), Vector2(89.8, -340.0), Vector2(83.6, -342.8), Vector2(77.4, -345.6), Vector2(70.4, -348.0), Vector2(70.6, -351.0), Vector2(80.0, -351.8)]
const FOUNTAIN := Vector2(78.1, -346.4)
const FIRE := Vector3(87.4, 49.16, -346.9)


## The yards the houses stand in. (city_land.gd puts them in the ground.)
static func yards() -> Array:
	var out := []
	for h in HOUSES:
		var o: Dictionary = h[3].duplicate(true); o["place"] = PLACE; var plot := MAKER.plot(MAKER.roll(o)); var turn := deg_to_rad(h[2]); var front := Vector2(sin(turn), cos(turn)); var side := Vector2(cos(turn), -sin(turn)); var mid := plot.get_center()
		out.append({"add": "flat", "at": h[1] + side * mid.x + front * (mid.y + 0.3), "size": plot.size + Vector2(1.2, 1.6), "turn": turn, "level": level(h), "trodden": 0.35, "cut": 4.5, "fill": 4.5, "turn_at": 44})
	return out


## How high the street is that a house looks out on.
static func level(h: Array) -> float:
	var turn := deg_to_rad(h[2]); var front: Vector2 = h[1] + Vector2(sin(turn), cos(turn)) * 6.0; var best := INF; var y := 0.0
	for q in LAND.STREETS: var by: Vector3 = LAND.beside(q[0], front); if by.x < best: best = by.x; y = by.y
	return y + 0.04


## Where nothing should grow: under the houses, in the square and along the walls. [[where, how far round it], ...]
static func plots() -> Array:
	var out := []
	for h in HOUSES + BIG + HUNG:
		var box := MAKER.plot(MAKER.roll(h[3])); var turn := deg_to_rad(h[2])
		for i in 3: for j in 3: out.append([h[1] + (box.position + box.size * Vector2((i + 0.5) / 3.0, (j + 0.5) / 3.0)).rotated(-turn), maxf(box.size.x, box.size.y) / 6.0 + 1.4])
	for line in [WALL, PAPER_WALL, QUAY]:
		for i in line.size() - 1:
			var a := Vector2(line[i].x, line[i].z); var b := Vector2(line[i + 1].x, line[i + 1].z); var n := ceili(a.distance_to(b) / 3.0)
			for k in n + 1: out.append([a.lerp(b, float(k) / n), 5.2 if line == WALL else 3.0])
	for i in 6: for j in 3: out.append([Vector2(73.0 + i * 4.6, -350.0 + j * 3.4), 3.4])
	for i in 6: for j in 7: out.append([Vector2(-45.0 + i * 4.8, -355.0 + j * 5.2), 3.4])      # (the temple's court)
	return out


## Where a house leaves its rails open, for what goes over from there.
static func gaps(house_: String) -> Dictionary:
	var out := {}
	for q in OVER + [["", "TipsyGoat", 1, 2, BACK_DOOR, "", 0, 0, 0.0, "", 0]]:
		for e in [[q[1], q[2], q[3], q[4]], [q[5], q[6], q[7], q[8]]]: if e[0] == house_: out.get_or_add("0:%d" % e[1], []).append([e[2], e[3] - 1.0, e[3] + 1.0])
	return out


static func house(h: Array, ground: Callable) -> Node3D:
	var o: Dictionary = h[3].duplicate(true); o["place"] = PLACE; o["pieces"] = {"path": "none"}.merged(o.get("pieces", {}), true); var at: Vector2 = h[1]; var turn := deg_to_rad(h[2]); var p := MAKER.roll(o); var span: Vector2 = load("res://scripts/world/jade_town.gd")._span(MAKER.plot(p), at, turn, ground)
	var y: float = h[4] + 0.04 if h.size() > 4 else level(h) + 0.06
	var open := gaps(h[0]); if not open.is_empty(): o["gaps"] = open
	if y - span.x > 0.1: o["legs"] = maxf(p.get("legs", 0.0), p.base + y - span.x + 0.4)
	var b: Node3D = MAKER.make(o); b.name = h[0]; b.position = Vector3(at.x, y, at.y); b.rotation.y = turn; return b


## A line [off] metres to the right of another (to the left if it's less than nothing), as high as it is.
static func beside(line: Array, off: float) -> Array:
	var out := []
	for i in line.size():
		var a: Vector3 = line[maxi(i - 1, 0)]; var b: Vector3 = line[mini(i + 1, line.size() - 1)]; var way := Vector2(b.x - a.x, b.z - a.z).normalized(); out.append(line[i] + Vector3(-way.y, 0.05, way.x) * Vector3(off, 1.0, off))
	return out


## The slope of hewn stone between a stair and the wall beside it.
static func _cheek(parent: Node3D, line: Array) -> void:
	var at: Vector3 = line[0]; var pts := line.map(func(q): return q - at)
	var n := MAKER.own("stair cheek %d" % hash(pts), {"style": "gatehouse", "place": PLACE, "seed": 5, "colours": {"quoin": Color("94958f")}}, func(s, r, _look, _p):
		s.floor_y = -60.0; s.storey = 100.0
		for i in pts.size() - 1:
			var a: Vector3 = pts[i]; var b: Vector3 = pts[i + 1]; var m := maxi(1, roundi(a.distance_to(b) / 1.15)); s.ramp(a + Vector3.UP * 0.06, b + Vector3.UP * 0.06, 0.9)
			for k in m: var u := a.lerp(b, (k + 0.012) / m); var v := a.lerp(b, (k + 0.988) / m); s.beam(u + Vector3.UP * (r.randf_range(-0.03, 0.02) - 0.30), v + Vector3.UP * (r.randf_range(-0.03, 0.02) - 0.30), 0.86, 0.72, "quoin" if (k + i) % 3 else "flag"), 90.0)
	n.name = "Cheek"; n.position = at; parent.add_child(n)


## Is this in the city: near one of its streets, on that street's level (not under the bridge, not down by the wall)? The monks' walk in the forest over it counts too.
static func in_town(at: Vector3, margin := 0.0) -> bool:
	if not at.is_finite() or not LAND.BOX.grow(80.0).has_point(Vector2(at.x, at.z)): return false
	for line in [LAND.MAIN, LAND.PAPER, LAND.SPRING, LAND.CLIFF, LAND.LANE, LAND.UPPER, LAND.BREW, LAND.TEMPLE_STAIRS, [Vector3(-28.0, LAND.TEMPLE, -341.0), Vector3(-28.0, LAND.TEMPLE, -349.0)], load("res://scripts/snow_city_plan.gd").FOREST_ROUTE]:
		var q := on_the_way(line, at); if q.x <= 9.0 + margin and absf(at.y - q.y) <= 5.0 + margin: return true
	return false


## How far it is to this way, and how high the way is there.
static func on_the_way(line: Array, at: Vector3) -> Vector2:
	var best := Vector2(INF, 0.0); var p := Vector2(at.x, at.z)
	for i in line.size() - 1:
		var a := Vector2(line[i].x, line[i].z); var b := Vector2(line[i + 1].x, line[i + 1].z); var t := clampf((p - a).dot(b - a) / maxf(a.distance_squared_to(b), 0.001), 0.0, 1.0); var far := p.distance_to(a.lerp(b, t))
		if far < best.x: best = Vector2(far, lerpf(line[i].y, line[i + 1].y, t))
	return best


## What the far-off one was made from: if this has changed since, it's out of date.
static func made_of() -> String: return (FileAccess.get_file_as_string("res://scripts/world/city_town.gd") + LAND.made_of()).md5_text()


## All there is to put up, a bit at a time: [[what it's called, func()], ...]. city_place.gd goes through it.
static func steps(parent: Node3D, ground: Callable, made: Dictionary) -> Array:
	var out := []
	for h in HOUSES + BIG + HUNG: out.append([h[0], func(): var b := house(h, ground); parent.add_child(b); made[h[0]] = b])
	var streets := Node3D.new(); streets.name = "Streets"; parent.add_child(streets); made["Streets"] = streets
	for q in [["MainStreet", LAND.MAIN.slice(0, 9), 5.0, 2], ["HillStreet", LAND.MAIN.slice(9), 4.8, 3], ["PaperStreet", LAND.PAPER, 4.4, 4], ["SpringStreet", LAND.SPRING.slice(0, 6), 3.8, 5], ["SpringLane", LAND.SPRING.slice(6), 3.6, 6], ["CliffLane", LAND.CLIFF, 3.2, 7], ["Lane", LAND.LANE, 4.4, 8], ["UpperStreet", LAND.UPPER, 3.8, 9], ["BrewersYard", LAND.BREW, 4.4, 10]]:
		out.append([q[0], func(): PAVING.street(streets, LAND._flat(q[1]), q[2], ground, {"name": q[0], "seed": q[3], "size": 0.8, "place": SWEPT, "missing": 0.02, "kerb": q[0] not in ["MainStreet", "HillStreet"]})])
	for q in WALKS: out.append([q[0], func(): PAVING.walk(streets, LAND._flat(q[1]), q[2], q[3], ground, {"name": q[0], "seed": 5, "up": KERB, "place": SWEPT, "gaps": q[4]})])
	out.append(["Square", func(): PAVING.square(streets, PackedVector2Array(SQUARE), ground, {"name": "MarketSquare", "seed": 4, "stones": "comb", "size": 1.0, "rings": [3.3, 6.0], "ring": FOUNTAIN, "place": SWEPT, "missing": 0.01})])
	out.append(["TempleCourt", func(): PAVING.square(streets, PackedVector2Array([Vector2(-31.4, -349.6), Vector2(-24.4, -349.6), Vector2(-24.4, -331.6), Vector2(-31.4, -331.6)]), ground, {"name": "TempleCourt", "seed": 6, "stones": "slabs", "size": 0.9, "amber": 0.08, "place": SWEPT})])
	out.append(["Wall", func(): made["Wall"] = RAMPART.put(parent, WALL, {"high": 6.2, "wide": 3.2, "closed": false, "seed": 6, "bed": ground, "towers": [0, 1, 5], "gates": [{"at": EAST_GATE, "wide": 5.0, "rise": 1.4, "name": "THREE LANTERN CITY", "hall": {"style": "teahouse", "seed": 3, "bays": 5, "deep": 2, "storeys": 2, "tiles": "red", "rich": 0.8, "lit": 1.0}}], "stairs": [{"at": Vector2(100.0, -312.8), "way": 1}], "place": PLACE, "flags": 9.0})])
	out.append(["PaperWall", func(): made["PaperWall"] = RETAIN.put(parent, PAPER_WALL, ground, {"name": "PaperWall", "seed": 2, "lamps": 7.0, "place": PLACE, "gaps": [[8.4, 22.2]]})])                       # (the inn's balcony hangs over it there, with a rail of its own)
	# the stairs up to the park go between two walls of the same make
	out.append(["StairWalls", func():
		var both := Node3D.new(); both.name = "StairWalls"; parent.add_child(both); made["StairWalls"] = both; var up := beside(LAND.STEPS, 2.55); var down := beside(LAND.STEPS, -2.55); down.reverse()
		for k in 2: RETAIN.put(both, [up, down][k], ground, {"name": "StairWall%d" % k, "seed": 5 + k, "butts": 4.5, "drains": 0.0, "place": PLACE})
		for side in [-1.95, 1.95]: _cheek(both, beside(LAND.STEPS, side))])
	out.append(["Quay", func(): made["Quay"] = RETAIN.put(parent, QUAY, ground, {"name": "Quay", "seed": 3, "rings": 5.0, "drains": 11.0, "place": PLACE, "gaps": [[19.4, 22.4], [32.0, 40.4]]})])
	out.append(["StoneBridge", func(): made["StoneBridge"] = bridge(parent, STONE_BRIDGE, 6.4)])
	out.append(["SpringBridge", func(): made["SpringBridge"] = bridge(parent, SPRING_BRIDGE, 3.8)])
	return out


## Beside which street, from where to where off its middle, and where it's left out: [name, line, inner, outer, gaps]
const WALKS := [
	["MainWalkNorth", [LAND.MAIN[0], LAND.MAIN[1], LAND.MAIN[2], LAND.MAIN[3]], 2.55, 4.3, [[0.0, 7.6]]],
	["MainWalkSouth", [LAND.MAIN[0], LAND.MAIN[1], LAND.MAIN[2], LAND.MAIN[3], LAND.MAIN[4], LAND.MAIN[5], LAND.MAIN[6], LAND.MAIN[7]], -2.55, -4.3, [[0.0, 7.6]]],
]
## The bridges: what the road does over them. (They go up in the middle, so there's room for a boat under them. Nobody's ever seen a boat.)
const STONE_BRIDGE := [Vector3(59.0, 50.4, -346.0), Vector3(55.0, 51.9, -345.6), Vector3(50.0, 53.3, -345.2), Vector3(45.0, 53.6, -344.9), Vector3(41.0, 53.02, -344.9)]
const SPRING_BRIDGE := [Vector3(66.4, 62.0, -400.0), Vector3(63.6, 62.7, -399.8), Vector3(60.6, 63.0, -399.5), Vector3(57.6, 62.7, -399.2), Vector3(54.8, 62.1, -399.0)]


static func bridge(parent: Node3D, over: Array, wide: float) -> Node3D:
	var line = load("res://scripts/land/path.gd").through(over.map(func(q): return Vector2(q.x, q.z))); var n: int = line.at.size()
	for i in n:
		var p: Vector2 = line.at[i]; var best := INF
		for k in over.size() - 1:
			var a := Vector2(over[k].x, over[k].z); var b := Vector2(over[k + 1].x, over[k + 1].z); var t := clampf((p - a).dot(b - a) / a.distance_squared_to(b), 0.0, 1.0); var far := p.distance_to(a.lerp(b, t)); if far < best: best = far; line.y[i] = lerpf(over[k].y, over[k + 1].y, t)
	for turn in 3: var was: PackedFloat32Array = line.y.duplicate(); for i in range(1, n - 1): line.y[i] = was[i] * 0.5 + (was[i - 1] + was[i + 1]) * 0.25      # (no kinks)
	var root := Node3D.new(); root.name = "Bridge"; parent.add_child(root); load("res://scripts/land/bridge.gd").build(LAND.land(), {"road": {"line": line, "kind": "road"}, "from": 0, "to": n - 1, "wide": wide, "kind": "stone"}, root); return root
