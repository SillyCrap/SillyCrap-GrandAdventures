extends RefCounted
## What's in Jade Valley besides its houses and its walls (jade_town.gd): the playground, the market's stalls, what stands round the square, the garden
## behind the hall, the tea landing on the river, the goods yard, and what people have out at the back.

const MAKER := preload("res://scripts/buildings/building_maker.gd")
const PAVING := preload("res://scripts/buildings/paving.gd")
const STALL := preload("res://scripts/buildings/stall.gd")
const JOINS := preload("res://scripts/buildings/joins.gd")
const BANKS := preload("res://scripts/world/bog_banks.gd")
const PLACE := "valley"
const PLAY := "res://scripts/props/play/"
## The one checkpoint (the honey censer): in the middle of the honeycomb, with room for five round it.
const FIRE := Vector2(-119.6, -95.8)
const FIRE_AT := Vector3(-119.6, -31.5, -95.8)

## The playground: [what, where, which way (degrees)]
const TOYS := [["honey_slide", Vector2(-134.6, -82.4), 0.0], ["roundabout", Vector2(-127.0, -73.2), 0.0], ["seesaw", Vector2(-130.9, -76.6), 14.0], ["swings", Vector2(-126.6, -78.9), 4.0]]
## The market: [trade, where, which way it faces, what it's called]
const STALLS := [
	["greens", Vector2(-122.4, -61.9), 128.0, "TURNIP FOR WHAT"], ["cloth", Vector2(-116.3, -61.4), 232.0, ""], ["honey", Vector2(-107.6, -61.6), 180.0, "STICKY FINGERS"], ["tea", Vector2(-115.4, -88.2), 262.0, ""], ["greens", Vector2(-128.4, -61.0), 180.0, ""],
	["hay", Vector2(-107.2, -86.8), 270.0, "OATS & HOES"], ["magazines", Vector2(-123.9, -92.2), 90.0, ""]]
## Stone lanterns: the square's corners, the way up to the hall, the garden path, the bridges' ends.
const LANTERNS := [Vector2(-129.2, -90.4), Vector2(-110.0, -90.4), Vector2(-129.4, -101.5), Vector2(-109.9, -101.5), Vector2(-123.4, -103.6), Vector2(-115.8, -103.6), Vector2(-112.4, -118.0), Vector2(-119.4, -121.4), Vector2(-124.6, -124.2), Vector2(-86.6, -54.2), Vector2(-86.6, -60.8), Vector2(-108.6, -40.6), Vector2(-112.8, -40.6), Vector2(-82.4, -73.0)]
const FLAGPOLES := [Vector2(-127.6, -104.2), Vector2(-111.6, -104.2)]
const GARDEN := [Vector2(-117.0, -130.2), Vector2(-116.4, -124.0), Vector2(-118.0, -121.2), Vector2(-122.0, -120.8), Vector2(-125.2, -122.0)]
const GARDEN2 := [Vector2(-116.4, -123.6), Vector2(-111.4, -120.0), Vector2(-108.8, -113.0), Vector2(-108.6, -104.6)]
## Anything else, one of a kind of the building maker's: [kind, which, where, which way, how big]
const THINGS := [
	["street", "pull_cart", Vector2(-104.8, -54.6), 100.0], ["street", "bun_steamer", Vector2(-121.9, -62.4), 90.0], ["street", "umbrella_hats", Vector2(-116.7, -81.6), 270.0], ["street", "mahjong", Vector2(-128.3, -98.8), 90.0], ["street", "mahjong", Vector2(-110.6, -99.6), 270.0],
	["street", "vending", Vector2(-107.4, -55.0), 180.0], ["street", "trough", Vector2(-136.6, -61.6), 0.0], ["street", "scratching_post", Vector2(-131.2, -61.6), 0.0], ["street", "koi_jar", Vector2(-126.8, -90.3), 0.0], ["street", "koi_jar", Vector2(-112.6, -90.3), 0.0],
	["street", "incense", Vector2(-119.6, -104.8), 0.0], ["street", "drum", Vector2(-127.2, -107.2), 20.0],
	# round the back of the market
	["backyard", "washing_line", Vector2(-104.6, -67.6), 90.0, Vector3(4.2, 2.0, 1.2)], ["backyard", "beehives", Vector2(-104.8, -78.2), 270.0, Vector3(2.4, 1.4, 1.2)], ["backyard", "well", Vector2(-105.0, -73.0), 0.0], ["crop", "cabbages", Vector2(-104.9, -81.6), 90.0, Vector3(3.2, 0.5, 2.2)], ["yard", "firewood", Vector2(-107.2, -70.2), 90.0],
	["yard", "jars", Vector2(-107.4, -76.8), 90.0], ["yard", "bottle_crates", Vector2(-107.2, -62.6), 90.0],
	# out on the quay
	["yard", "crates", Vector2(-114.4, -40.0), 10.0], ["yard", "barrels", Vector2(-106.4, -39.8), 0.0], ["yard", "g3d_crab_trap", Vector2(-115.9, -39.4), 30.0, Vector3(1.0, 0.8, 1.0)], ["yard", "g3d_coiled_rope", Vector2(-108.0, -38.4), 0.0, Vector3(0.8, 0.4, 0.8)], ["street", "seaweed_rack", Vector2(-119.4, -39.8), 8.0], ["yard", "jars", Vector2(-104.4, -39.6), 0.0],
	# the goods yard, outside the North Gate
	["yard", "crates", Vector2(-124.0, -143.0), 20.0], ["yard", "crates", Vector2(-126.0, -141.8), 75.0], ["yard", "barrels", Vector2(-111.0, -143.4), 0.0], ["street", "pull_cart", Vector2(-113.8, -138.0), 200.0], ["yard", "firewood", Vector2(-108.4, -142.6), 0.0], ["backyard", "hay_bales", Vector2(-129.4, -142.8), 0.0, Vector3(2.4, 1.6, 1.6)],
	# up the hill
	["crop", "tea_bushes", Vector2(-82.6, -95.2), 80.0, Vector3(4.6, 0.8, 2.6)], ["crop", "pumpkins", Vector2(-73.6, -96.6), 85.0, Vector3(4.0, 0.5, 2.6)], ["backyard", "washing_line", Vector2(-75.4, -82.4), 90.0, Vector3(4.0, 2.0, 1.2)], ["backyard", "hot_tub", Vector2(-64.6, -96.2), 0.0], ["street", "hay_rack", Vector2(-74.6, -72.4), 180.0], ["backyard", "beehives", Vector2(-63.6, -75.6), 270.0, Vector3(2.4, 1.4, 1.2)],
]


## Where nothing should grow (jade_town.gd puts this with the streets).
static func bare() -> Array:
	var out := []
	for q in [[GARDEN, 1.6], [GARDEN2, 1.6]]: var line: PackedVector2Array = PAVING.bend(q[0]); for i in range(0, line.size(), 2): out.append([line[i], q[1]])
	for t in STALLS: out.append([t[1], 2.0])
	for t in THINGS: out.append([t[2], 1.6 if t.size() < 5 else 0.5 + maxf(t[4].x, t[4].z) * 0.55])
	for l in LANTERNS: out.append([l, 0.7])
	for t in TOYS: for k in 5: out.append([t[1] + Vector2(0, (k - 2) * 2.4 if t[0] == "honey_slide" else 0.0).rotated(-deg_to_rad(t[2])), 2.6])
	return out


static func build(parent: Node3D, ground: Callable, made: Dictionary, defer_market_strings:=false) -> void:
	var on := func(p: Vector2, up := 0.0) -> Vector3: return Vector3(p.x, ground.call(p.x, p.y) + up, p.y)
	var all := Node3D.new(); all.name = "Yards"; parent.add_child(all); made.Yards = all
	for t in TOYS: made[t[0]] = load(PLAY + t[0] + ".gd").put(all, Transform3D(Basis(Vector3.UP, deg_to_rad(t[2])), on.call(t[1])))
	for i in STALLS.size(): var t: Array = STALLS[i]; var n := STALL.put(all, Transform3D(Basis(Vector3.UP, deg_to_rad(t[2])), on.call(t[1])), {"trade": t[0], "seed": i + 1, "name": t[3], "place": PLACE}); made["Stall%d" % i] = n
	for i in LANTERNS.size():
		var n := MAKER.own("jade lantern", {"style": "temple", "seed": 1 + i % 3, "place": PLACE, "moss": 0.35, "snow": 0.0, "finishes": {"trim_stone": Color("8b8d86")}}, BANKS._pagoda, 90.0); n.name = "StoneLantern%d" % i; n.position = on.call(LANTERNS[i], -0.05); n.rotation = Vector3(0.015 * sin(i * 2.3), i * 1.1, 0.015 * cos(i * 1.7)); all.add_child(n)
	for i in FLAGPOLES.size(): var n := MAKER.own("jade flagpole", {"style": "temple", "seed": 1 + i, "place": PLACE, "snow": 0.0}, _flagpole, 120.0); n.name = "Flagpole%d" % i; n.position = on.call(FLAGPOLES[i], -0.05); all.add_child(n)
	garden_paths(all,ground)
	for i in THINGS.size():
		var t: Array = THINGS[i]; var n := MAKER.piece(t[0], t[1], t[4] if t.size() > 4 else Vector3(1.4, 1.4, 1.2), {"style": "shop", "seed": i % 6 + 1, "place": PLACE, "trade": "general"}, 60.0); n.name = "%s%d" % [str(t[1]).to_pascal_case(), i]; n.position = on.call(t[2]); n.rotation.y = deg_to_rad(t[3]); all.add_child(n)
	# the playground's fence, with the gap in it where everybody's always gone in anyway
	for f in [[Vector2(-123.0, -81.0), Vector2(-123.0, -77.8)], [Vector2(-123.0, -74.8), Vector2(-123.0, -70.4)], [Vector2(-123.0, -70.4), Vector2(-136.8, -70.2)]]: MAKER.fence(all, PackedVector3Array([on.call(f[0]), on.call(f[1])]), "rails", "", 0.85, {"style": "house", "place": PLACE})
	# Do not generate a partial row: the authored order seeds the entire string pattern.
	if not defer_market_strings:market_strings(made)
	# the tea landing: boats don't come here any more, but everybody who swims does
	var dock := load("res://scripts/buildings/swim_dock.gd").make({"up": 0.9, "seed": 5, "side": 0, "place": PLACE, "sticky": false, "wide": 3.2, "long": 3.0}) as Node3D; dock.name = "TeaLanding"; var land_ := Vector2(-110.6, -37.0); dock.position = Vector3(land_.x, ground.call(land_.x, land_.y) - 0.9 + 0.04, land_.y); all.add_child(dock); made.TeaLanding = dock


static func market_strings(made:Dictionary)->void:
	var all:Node3D=made.Yards
	var row:Array[Node3D]=[]
	for k in ["NoodleShop","HoneyShop","HatShop","Bakery","WeedShop","GateHouse","FixAHoof","Bookstall","BootShop","TravellersGuild","TownHall"]:
		if made.has(k):row.append(made[k])
	var added:=JOINS.join(all,row,{"seed":5,"bridges":0.0,"strings":1.0,"reach":15.0,"what":["lanterns","lanterns","lanterns","flags"]})
	if made.has("TeaLanding"):
		var index:int=made.TeaLanding.get_index()
		for i in added.size():all.move_child(added[i],index+i)


static func garden_paths(parent:Node3D,ground:Callable)->void:
	var square:=PackedVector2Array(load("res://scripts/world/jade_town.gd").SQUARE)
	PAVING.street(parent,GARDEN,1.7,ground,{"name":"GardenPath","seed":7,"size":.75,"place":PLACE,"missing":.12,"visual_clearance":.085})
	PAVING.street(parent,GARDEN2,1.5,ground,{"name":"GardenPath2","seed":8,"size":.7,"place":PLACE,"missing":.14,"visual_clearance":.065,"exclusive_to":[PAVING.street_outline(GARDEN,1.7),square]})


## A tall red pole with a long banner on it, and a honey pot on the top for luck.
static func _flagpole(s, _r, _look, _p) -> void:
	s.prism(8, 0.62, 0.0, 0.28, "trim_stone", 0.55); s.prism(8, 0.42, 0.28, 0.62, "trim_stone", 0.36); s.solid(Vector3(1.0, 1.2, 1.0), Vector3(0, 0.6, 0))
	s.tube(PackedVector3Array([Vector3(0, 0.5, 0), Vector3(0, 4.5, 0), Vector3(0, 9.2, 0)]), PackedFloat32Array([0.105, 0.09, 0.06]), "post", 12); for y in [0.7, 2.4, 9.0]: s.turned(PackedVector2Array([Vector2(0.10, 0), Vector2(0.135, 0.02), Vector2(0.135, 0.09), Vector2(0.10, 0.11)]), Vector3(0, y, 0), "gold", 12)
	s.turned(PackedVector2Array([Vector2(0.04, 0), Vector2(0.14, 0.03), Vector2(0.21, 0.13), Vector2(0.20, 0.23), Vector2(0.13, 0.31), Vector2(0.16, 0.36), Vector2(0.12, 0.37), Vector2(0, 0.36)]), Vector3(0, 9.15, 0), "gold", 16)
	s.tube(PackedVector3Array([Vector3(-0.1, 8.55, 0), Vector3(0.55, 8.62, 0), Vector3(1.05, 8.60, 0)]), 0.032, "post", 8); s.egg(Vector3(1.08, 8.60, 0), Vector3(0.06, 0.06, 0.06), "gold")
	s.curtain(0.86, 4.9, Vector3(0.56, 8.56, 0), "banner")
