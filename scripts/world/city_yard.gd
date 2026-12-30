extends RefCounted
## What stands about and hangs about in Three Lantern City (docs/three-lantern-city.md): lanterns, flags and washing over the streets, two bridges from house to house, Barrel Alley behind
## the shops, and a notice on a door. It goes up after the houses, because most of it's tied to them.

const LAND := preload("res://scripts/world/city_land.gd")
const TOWN := preload("res://scripts/world/city_town.gd")
const MAKER := preload("res://scripts/buildings/building_maker.gd")
const STALL := preload("res://scripts/buildings/stall.gd")
const JOINS := preload("res://scripts/buildings/joins.gd")
const PAVING := preload("res://scripts/buildings/paving.gd")
const PLACE := TOWN.PLACE

## Which houses have things strung between them, and what: [name, houses, how far apart at most, how many of the pairs, what]
const PURPLE := Color("8d5cf6")                   # (up the hill they hang purple ones in between: somebody's cousin dyes the paper)
const STRUNG := [
	["Market", ["HoneyBuns", "WeedShop", "GateHats", "FirstRound"], 13.0, 1.0, ["lanterns", "flags", "lanterns"]],
	["Square", ["Snowdrop", "WarmWool", "Grunt", "TipsyGoat", "BellShop"], 21.0, 0.75, ["lanterns", "lanterns", "flags"]],
	["Paper", ["PaperInk", "Pottery", "PaperHouse", "Silk", "BootsPants"], 11.0, 1.0, ["lanterns", "flags", "washing", "lanterns"]],
	["Brewers", ["Brewhouse", "Quality", "Cooper"], 12.0, 1.0, ["lanterns", "washing"]],
	["Cliff", ["Pies", "Cocoa", "CliffHouse", "CliffHouse2"], 10.0, 1.0, ["lanterns", "lanterns", "washing"]],
	["Lane", ["LaneHouse", "Inn", "KiteMaker", "Ginger", "LaneHouse3"], 9.0, 1.0, ["washing", "lanterns", "flags"]],
	["Upper", ["Opera", "UpperHouse"], 12.0, 1.0, ["flags"]],
	["Spring", ["Guild", "SpringHouse2", "SpringHouse3", "SpringHouse4"], 9.0, 0.8, ["prayer_flags", "lanterns"]],
]
## Upstairs, across the street: [house, house]
const ACROSS := [["WeedShop", "HoneyBuns"], ["PaperInk", "PaperHouse"]]
## Behind the south row, along the inside of the wall: barrels, washing, and the shops that lost their houses when the city moved. [what they sell, where, which way they face, name]
const STALLS := {
	"Mooncake": ["honey", Vector2(99.0, -315.9), 180.0, "MOONCAKE BAKERY"], "Finch": ["weed", Vector2(93.4, -315.6), 180.0, "SNOW FINCH APOTHECARY"], "Rice": ["noodles", Vector2(84.0, -315.4), 180.0, "HONEY RICE KITCHEN"],
	"Cedar": ["general", Vector2(72.6, -315.4), 180.0, "RED CEDAR GIFTS"], "Mugs": ["booze", Vector2(101.0, -321.3), 0.0, "MOUNTAIN MUGS"], "Wraps": ["tea", Vector2(88.0, -321.9), 0.0, "TEA & TRAIL WRAPS"], "Nuts": ["honey", Vector2(78.4, -325.4), 24.0, "HEAVENLY CANDIED NUTS"],
	"Warming": ["hats", Vector2(64.4, -329.0), 6.0, "LUCKY WARMING HOUSE"]}
## The way through it: in between HONEY BUNS and THE FIRST ROUND, out again at the quay.
const ALLEY := [Vector3(108.1, 48.66, -334.2), Vector3(108.5, 48.55, -328.0), Vector3(107.8, 48.42, -322.6), Vector3(103.2, 48.5, -318.9), Vector3(93.0, 48.68, -318.7), Vector3(84.0, 48.67, -319.0), Vector3(76.0, 48.78, -320.8), Vector3(69.4, 49.08, -324.4), Vector3(62.6, 49.85, -326.2), Vector3(60.2, 50.08, -331.6), Vector3(60.0, 50.04, -339.0), Vector3(61.4, 50.2, -343.0)]
## Over it, from hooks in the town wall to the backs of the houses: [how far along the wall (x), house, what]
const HOOKS := [[110.4, "FirstRound", "washing"], [105.0, "HoneyBuns", "lanterns"], [98.4, "HoneyBuns", "lanterns"], [92.0, "Snowdrop", "lanterns"], [85.6, "Snowdrop", "washing"], [80.0, "WarmWool", "lanterns"], [71.4, "Grunt", "lanterns"]]
## [kind, what, where, how it's turned, how big]
const THINGS := [
	["yard", "barrels", Vector2(105.6, -315.6), 180.0], ["yard", "barrels", Vector2(88.8, -314.6), 175.0], ["yard", "barrels", Vector2(79.0, -314.7), 186.0], ["yard", "crates", Vector2(95.8, -322.6), 0.0], ["yard", "bottle_crates", Vector2(105.0, -322.2), 8.0],
	["yard", "firewood", Vector2(83.4, -324.0), 20.0], ["yard", "barrels", Vector2(71.4, -328.6), 24.0], ["yard", "jars", Vector2(67.4, -331.4), 20.0], ["yard", "wash_tub", Vector2(74.4, -324.0), 40.0], ["street", "pull_cart", Vector2(67.6, -318.0), 72.0],
	["street", "mahjong", Vector2(70.0, -322.4), 30.0], ["street", "vending", Vector2(96.0, -331.6), 90.0], ["street", "bun_steamer", Vector2(112.6, -322.6), 0.0],
	["yard", "barrels", Vector2(31.2, -322.2), 90.0], ["yard", "barrels", Vector2(38.4, -321.4), 200.0], ["yard", "barrels", Vector2(22.2, -350.6), 12.0], ["yard", "crates", Vector2(24.6, -326.0), 60.0], ["yard", "bottle_crates", Vector2(36.3, -343.5), 200.0]]


static func steps(parent: Node3D, ground: Callable, made: Dictionary) -> Array:
	var on := func(p: Vector2, up := 0.0) -> Vector3: return Vector3(p.x, ground.call(p.x, p.y) + up, p.y)
	var all := Node3D.new(); all.name = "Yards"; parent.add_child(all); made["Yards"] = all; var out := []; var i := 0
	for q in ACROSS: i += 1; out.append(["Across%d" % i, _across.bind(all, made, q, i)])                          # (before the strings: it builds the two houses again, with a door upstairs)
	for q in STRUNG: i += 1; out.append(["Strings" + str(q[0]), func(): JOINS.join(all, q[1].filter(func(k): return made.has(k)).map(func(k): return made[k]), {"seed": hash(q[0]) % 97, "bridges": 0.0, "strings": q[3], "reach": q[2], "what": q[4], "order": {"place": PLACE}.merged({"colours": {"red_lantern": PURPLE}} if q[0] in ["Lane", "Spring", "Paper"] else {})})])
	out.append(["BarrelAlley", func(): made["BarrelAlley"] = PAVING.street(all, LAND._flat(ALLEY), 2.5, ground, {"name": "BarrelAlley", "seed": 41, "size": 0.62, "place": TOWN.SWEPT, "missing": 0.1, "kerb": false}); _lid(all, on.call(Vector2(106.9, -333.7))); _lid(all, on.call(Vector2(62.9, -342.0)), -70.0)])
	out.append(["AlleyStrings", func(): for h in HOOKS.size(): _hook(all, made, HOOKS[h], h, ground)])
	for k in STALLS: i += 1; out.append(["Stall_" + k, _stall.bind(all, made, k, i, on)])
	out.append(["YardThings", func():
		for h in THINGS.size():
			var t: Array = THINGS[h]; var n := MAKER.piece(t[0], t[1], Vector3(1.5, 1.4, 1.2), {"style": "shop", "seed": h % 6 + 1, "place": PLACE, "trade": "booze"}, 60.0); n.name = "%s%d" % [str(t[1]).to_pascal_case(), h]; n.position = on.call(t[2]); n.rotation.y = deg_to_rad(t[3]); all.add_child(n)])
	out.append(["MovedUp", func(): if made.has("BootsPants"): made["MovedUp"] = _moved(made.BootsPants)])
	return out


static func _stall(all: Node3D, made: Dictionary, k: String, i: int, on: Callable) -> void:
	var t: Array = STALLS[k]; made["Stall_" + k] = STALL.put(all, Transform3D(Basis(Vector3.UP, deg_to_rad(t[2])), on.call(t[1])), {"trade": t[0], "seed": i, "name": t[3], "place": PLACE})


## A string of something from a hook in the wall to the nearest place on that house to tie it to.
static func _hook(all: Node3D, made: Dictionary, q: Array, seed_: int, ground: Callable) -> void:
	if not made.has(q[1]): return
	var from := Vector3.INF; var house: Node3D = made[q[1]]; var best := Vector3.INF
	for i in TOWN.WALL.size() - 1:
		var a: Vector3 = TOWN.WALL[i]; var b: Vector3 = TOWN.WALL[i + 1]
		if i > 1 and q[0] <= a.x and q[0] >= b.x: var way := (b - a).slide(Vector3.UP).normalized(); from = a.lerp(b, (a.x - q[0]) / (a.x - b.x)) + Vector3(-way.z, 0, way.x) * 1.5
	if from == Vector3.INF: return
	from.y = ground.call(from.x, from.z + 1.0) + 5.1
	for tie: Vector3 in house.get_meta("ties", []):
		var at: Vector3 = house.transform * tie
		if absf(at.y - from.y) < 2.2 and at.distance_to(from) < best.distance_to(from): best = at
	if best != Vector3.INF: all.add_child(JOINS.string(MAKER, from, best, q[2], seed_ + 3, {"place": PLACE}))


## Where whoever keeps that stall stands, and which way they look.
static func seller(which: String) -> Array: var t: Array = STALLS[which]; var turn := deg_to_rad(t[2]); var p: Vector2 = t[1] - Vector2(sin(turn), cos(turn)) * 0.95; return [Vector3(p.x, LAND.ground_y(p.x, p.y) + 0.05, p.y), turn]


static func _across(all: Node3D, made: Dictionary, q: Array, seed_: int) -> void:
	if not (made.has(q[0]) and made.has(q[1])): return
	var two := [made[q[0]], made[q[1]]]; var got: Array = JOINS.join(all, two, {"seed": seed_, "bridges": 1.0, "strings": 0.0, "reach": 14.0, "bridge": ["covered", "arched"][seed_ % 2], "order": {"place": PLACE}})
	for i in 2: if two[i] != made[q[i]]: two[i].name = made[q[i]].name; made[q[i]] = two[i]
	if not got.is_empty(): made["Across%d" % seed_] = got[0]


## Which way in: the lid of a barrel, on a post.
static func _lid(all: Node3D, at: Vector3, turn := 180.0) -> void:
	var n := MAKER.own("barrel lid sign", {"style": "dock", "place": PLACE, "seed": 4}, _sign, 45.0); n.name = "AlleySign"; n.position = at; n.rotation.y = deg_to_rad(turn); all.add_child(n)
	for q in [["BARREL\nALLEY", 1.98, 0.0021, 0.075], ["mind your head\nand everybody else's", 1.33, 0.00105, 0.052]]:
		var l := Label3D.new(); l.text = q[0]; l.font_size = 64; l.pixel_size = q[2]; l.outline_size = 0; l.modulate = Color("f6e3b4"); l.position = Vector3(0, q[1], q[3]); l.visibility_range_end = 26.0; l.double_sided = false; n.add_child(l)


static func _sign(s, _r, _look, _p) -> void:
	s.floor_y = -60.0; s.storey = 100.0; s.post(Vector3(0, -0.5, -0.02), 2.7, 0.055, "bark", 10); s.box(Vector3(0.82, 0.26, 0.03), Vector3(0, 1.33, 0.035), "wood", Basis(Vector3.BACK, -0.05)); var was: Transform3D = s.at; s.at = was * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 1.98, 0.035))
	s.turned(PackedVector2Array([Vector2(0, -0.03), Vector2(0.45, -0.03), Vector2(0.46, 0.0), Vector2(0.45, 0.03), Vector2(0, 0.03)]), Vector3.ZERO, "wood", 24); s.turned(PackedVector2Array([Vector2(0.44, -0.045), Vector2(0.475, -0.045), Vector2(0.475, 0.045), Vector2(0.44, 0.045)]), Vector3.ZERO, "bronze", 24); s.at = was
	s.solid(Vector3(0.16, 2.4, 0.16), Vector3(0, 1.2, 0)); s.egg(Vector3(0, 2.46, 0.02), Vector3(0.24, 0.07, 0.08), "snow", Basis(), 12, 6)


## The Boots and Pants club moved up the mountain. Nobody's told the queue.
static func _moved(house: Node3D) -> Node3D:
	var s: Dictionary = house.get_meta("sockets"); var n := MAKER.own("moved up", {"style": "house", "place": PLACE, "seed": 2}, _paper, 40.0); n.name = "MovedUp"; n.position = s.door + Vector3(-1.02, 1.42, 0.16); house.add_child(n)
	var l := Label3D.new(); l.text = "MOVED UP\n(up. further up.)\nNO ENTRY HERE\nNOT EVEN YOU"; l.font_size = 64; l.pixel_size = 0.00125; l.outline_size = 0; l.modulate = Color("3a2418"); l.position = Vector3(0, 0.0, 0.034); l.rotation.z = 0.06; l.visibility_range_end = 22.0; l.double_sided = false; n.add_child(l); return n


static func _paper(s, _r, _look, _p) -> void:
	s.box(Vector3(0.62, 0.52, 0.016), Vector3(0, 0, 0.018), "cream", Basis(Vector3.BACK, 0.06))
	for x: float in [-0.26, 0.26]: s.egg(Vector3(x, 0.22 + x * 0.06, 0.03), Vector3(0.022, 0.022, 0.016), "red_paint", Basis(), 8, 6)
