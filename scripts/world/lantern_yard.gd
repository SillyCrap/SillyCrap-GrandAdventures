extends RefCounted
## What stands about in Lantern Town: the market by the bridge, the pagoda's court, the lookout, lanterns strung from house to house, and whatever people
## have left out in the snow. (lantern_town.gd builds the houses and the streets, lantern_tavern.gd Casey's corner.)

const LAND := preload("res://scripts/world/lantern_land.gd")
const MAKER := preload("res://scripts/buildings/building_maker.gd")
const STALL := preload("res://scripts/buildings/stall.gd")
const JOINS := preload("res://scripts/buildings/joins.gd")
const PLACE := {"snow": 0.55, "cold": 0.6, "green": 0.30, "wet": 0.12, "mud": 0.10}

## trade, where, which way whoever's buying stands (degrees), the board. Folk with a stall of their own (folk.gd) find it by its name: seller("honey").
const STALLS := {
	"honey": ["honey", Vector2(-9.4, 5.6), 92.0, "HONEY, HOT"], "noodles": ["noodles", Vector2(10.4, -5.5), 306.0, "NOODLES"], "insult": ["general", Vector2(8.9, 9.2), 232.0, "INSULTS, FRESH DAILY"],
	"milk": ["tea", Vector2(6.9, 33.4), 268.0, "WARM MILK"], "song": ["general", Vector2(7.0, 43.0), 274.0, "SONGS, SOME GOOD"], "gloves": ["cloth", Vector2(-5.7, 31.0), 88.0, "GLOVES"],
	"greens": ["greens", Vector2(-6.6, 10.4), 152.0, "COLD GREENS"], "cloth": ["cloth", Vector2(4.8, 12.0), 172.0, "WARM THINGS"], "tea": ["tea", Vector2(6.6, 24.4), 268.0, "ONE FOR THE ROAD"], "bits": ["general", Vector2(6.9, 51.4), 262.0, "BITS"],
	"round": ["greens", Vector2(-5.5, 40.2), 88.0, "ROUND THINGS"], "soup": ["noodles", Vector2(-5.5, 49.2), 91.0, "SOUP. MOVE ALONG"],
}
## slot, which, where, which way, how big
const THINGS := [
	["yard", "pull_cart", Vector2(10.6, 6.0), 40.0], ["street", "pull_cart", Vector2(-7.2, 9.6), 210.0], ["street", "umbrella_hats", Vector2(-5.0, -9.6), 30.0], ["street", "bun_steamer", Vector2(2.6, -10.0), 0.0], ["street", "vending", Vector2(10.3, 29.5), 270.0],
	["street", "mahjong", Vector2(7.2, 37.8), 20.0], ["street", "vending", Vector2(8.2, 47.6 - 8.6), 270.0], ["street", "koi_jar", Vector2(-13.0, 31.2), 0.0],
	["yard", "barrels", Vector2(-10.6, 13.0), 0.0], ["yard", "crates", Vector2(9.8, 30.0), 12.0], ["yard", "firewood", Vector2(-13.4, 48.9), 90.0], ["yard", "bottle_crates", Vector2(-12.4, 14.6), 30.0], ["yard", "jars", Vector2(8.4, 55.6), 0.0], ["yard", "barrels", Vector2(-13.4, 40.0), 0.0],
	["street", "incense", Vector2(16.9, -21.8), 90.0], ["street", "drum", Vector2(17.6, -26.2), 40.0], ["backyard", "beehives", Vector2(-24.0, 37.0), 270.0], ["backyard", "hot_tub", Vector2(-24.2, 47.6), 0.0], ["backyard", "scratching_post", Vector2(-24.0, 25.6), 0.0],
	["yard", "barrels", Vector2(20.9, -8.6), 20.0], ["yard", "bottle_crates", Vector2(19.6, -9.0), 80.0], ["street", "trough", Vector2(-4.6, 11.0), 0.0], ["yard", "firewood", Vector2(37.9, 7.9), 40.0],
	["street", "pull_cart", Vector2(-5.2, 57.0), 118.0], ["yard", "jars", Vector2(-5.6, 37.4), 80.0], ["yard", "crates", Vector2(-5.7, 42.2), 14.0], ["yard", "barrels", Vector2(-5.9, 26.0), 60.0], ["yard", "bottle_crates", Vector2(-5.8, 51.3), 95.0],
]
const LANTERNS := [Vector2(-3.4, 13.9), Vector2(3.5, 14.0), Vector2(-3.5, 23.0), Vector2(3.8, 23.0), Vector2(16.6, -17.4), Vector2(21.6, -16.8), Vector2(-5.2, 59.6), Vector2(6.6, 59.4)]
## Post and rail along the water, with ways through to the little bridges.
const RAILS := [[Vector2(-6.5, 22.6), Vector2(-7.0, 26.4)], [Vector2(-7.5, 29.8), Vector2(-7.4, 33.2)], [Vector2(-7.5, 36.8), Vector2(-7.4, 42.6)], [Vector2(-7.4, 46.2), Vector2(-7.5, 51.7)], [Vector2(-7.6, 55.2), Vector2(-7.4, 58.0)]]
const EDGE := [Vector2(-7.4, 58.6), Vector2(-5.0, 60.6), Vector2(-1.6, 61.6), Vector2(2.4, 61.6), Vector2(5.8, 60.8), Vector2(8.6, 58.8)]


static func bare() -> Array:
	var out := []; for k in STALLS: out.append([STALLS[k][1], 2.4])
	for t in THINGS: out.append([t[2], 1.7])
	for l in LANTERNS: out.append([l, 1.2])
	for e in EDGE: out.append([e, 2.0])
	for q in RAILS: for i in 6: out.append([q[0].lerp(q[1], i / 5.0), 0.55])
	return out


static func build(parent: Node3D, ground: Callable, made: Dictionary) -> void:
	var on := func(p: Vector2, up := 0.0) -> Vector3: return Vector3(p.x, ground.call(p.x, p.y) + up, p.y)
	var all := Node3D.new(); all.name = "Yards"; parent.add_child(all); made.Yards = all
	var i := 2
	for k in STALLS: var t: Array = STALLS[k]; i += 1; made["Stall_" + k] = STALL.put(all, Transform3D(Basis(Vector3.UP, deg_to_rad(t[2])), on.call(t[1])), {"trade": t[0], "seed": i, "name": t[3], "place": PLACE})
	for j in LANTERNS.size():
		var n := MAKER.own("lantern lantern", {"style": "temple", "seed": 1 + j % 3, "place": PLACE}, load("res://scripts/world/bog_banks.gd")._pagoda, 90.0); n.name = "StoneLantern%d" % j; n.position = on.call(LANTERNS[j], -0.05); n.rotation = Vector3(0.015 * sin(j * 2.3), j * 1.1, 0.015 * cos(j * 1.7)); all.add_child(n)
	for h in THINGS.size():
		var t: Array = THINGS[h]; var n := MAKER.piece(t[0] if t[1] != "pull_cart" else "street", t[1], t[4] if t.size() > 4 else Vector3(1.4, 1.4, 1.2), {"style": "shop", "seed": h % 6 + 1, "place": PLACE, "trade": "general"}, 60.0); n.name = "%s%d" % [str(t[1]).to_pascal_case(), h]; n.position = on.call(t[2]); n.rotation.y = deg_to_rad(t[3]); all.add_child(n)
	_canal_rails(all,on)
	_court(all, on); _lookout(all, on)
	var row: Array[Node3D] = []; for k in ["LanternInn", "NoodleHouse", "BoozeShop", "DumplingShop", "MilkBar", "MusicShop", "HatShop", "WeedShop", "GloveShop", "CanalHouse", "LanternMaker", "WestGate"]: if made.has(k): row.append(made[k])
	JOINS.join(all, row, {"seed": 5, "bridges": 0.0, "strings": 1.0, "reach": 21.0, "what": ["lanterns", "lanterns", "lanterns", "flags"]})
	row = []; for k in ["HillHouse1", "HillTeahouse", "HillHouse2", "HillHouse3"]: if made.has(k): row.append(made[k])
	JOINS.join(all, row, {"seed": 8, "bridges": 0.0, "strings": 1.0, "reach": 16.0, "what": ["washing", "prayer_flags", "washing"]})


## Where whoever keeps that stall stands, and which way they look.
static func seller(which: String) -> Array: var t: Array = STALLS[which]; var turn := deg_to_rad(t[2]); var p: Vector2 = t[1] - Vector2(sin(turn), cos(turn)) * 0.95; return [Vector3(p.x, LAND.ground_y(p.x, p.y) + 0.05, p.y), turn]


## The pagoda's court: a wall along the drop, a round gate at the top of the stairs.
static func _court(all: Node3D, on: Callable) -> void:
	var o := {"style": "temple", "place": PLACE, "seed": 4}
	MAKER.fence(all, PackedVector3Array([on.call(Vector2(15.1, -16.2)), on.call(Vector2(15.1, -22.6))]), "tiled_wall", "moon_gate", 1.5, o)
	MAKER.fence(all, PackedVector3Array([on.call(Vector2(15.1, -22.8)), on.call(Vector2(15.3, -27.2))]), "tiled_wall", "", 1.2, o)
	MAKER.fence(all, PackedVector3Array([on.call(Vector2(15.3, -15.9)), on.call(Vector2(22.6, -15.5))]), "tiled_wall", "", 1.0, o)


static func _canal_rails(all:Node3D,on:Callable) -> void:
	for i in RAILS.size():
		var q:Array = RAILS[i]
		var before := all.get_child_count()
		MAKER.fence(all, PackedVector3Array([on.call(q[0],-0.06),on.call(q[1],-0.06)]),"rails","",0.95,{"style":"workshop","place":PLACE,"seed":6})
		# At the lookout end only, avoid the authored far mesh's abrupt
		# disappearance of cap/rail detail. All earlier segments keep LOD.
		if i == RAILS.size()-1:
			for j in range(before,all.get_child_count()):
				load("res://scripts/world/lantern_town.gd")._keep_end_silhouette(all.get_child(j))


## The edge of the town: a stone balustrade to lean on, and nothing after that but air.
static func _lookout(all: Node3D, on: Callable) -> void:
	var pts := []; for e in EDGE: pts.append(on.call(e))
	var n := MAKER.own("lookout", {"style": "temple", "seed": 2, "place": PLACE}, _balustrade.bind(pts), 130.0); n.name = "Lookout"; all.add_child(n)


static func _balustrade(s, _r: RandomNumberGenerator, _look, _p, pts: Array) -> void:
	for i in pts.size():
		var p: Vector3 = pts[i]; s.stand(Vector3(0.42, 1.5, 0.42), p - Vector3.UP * 0.4, "quoin"); s.stand(Vector3(0.54, 0.10, 0.54), p + Vector3.UP * 1.08, "quoin"); s.egg(p + Vector3.UP * 1.30, Vector3(0.17, 0.16, 0.17), "quoin")
		if i == pts.size() - 1: break
		var q: Vector3 = pts[i + 1]; var way := (q - p).normalized(); var long := p.distance_to(q); var k := maxi(1, roundi(long / 1.5)); s.another()
		s.beam(p + Vector3.UP * 0.05, q + Vector3.UP * 0.05, 0.34, 0.50, "quoin"); s.beam(p + Vector3.UP * 0.96, q + Vector3.UP * 0.96, 0.26, 0.16, "quoin")
		for j in k: s.another(); var a := p + way * (long * j / k + 0.2); var b := p + way * (long * (j + 1) / k - 0.2); s.beam(a + Vector3.UP * 0.58, b + Vector3.UP * 0.58, 0.11, 0.44, "quoin"); if j > 0: s.stand(Vector3(0.2, 0.72, 0.2), p + way * (long * j / k) + Vector3.UP * 0.2, "quoin")
		var turn := Basis(Vector3.UP, atan2(-way.z, way.x)); var was: Transform3D = s.at; s.at = Transform3D(turn, (p + q) * 0.5); s.solid(Vector3(long + 0.3, 3.0, 0.4), Vector3(0, 0.6, 0)); s.at = was
