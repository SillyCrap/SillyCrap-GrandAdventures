extends RefCounted
## Two Falls Camp's ground (docs/two-falls-camp.md; assets/concept_atlas has only the idea of it): from the Ice Canyon's back door over the gorge to the trail up to
## Three Lantern City. The river from High Lake goes in under the city and comes out of the mountain on a shelf (SHELF), and falls forty metres into the gorge.
## That one runs all winter, for it's been underground. The other one's only what the snow up on the block lets go: it hangs in the shade, frozen from top to
## bottom. A pillar's left standing in the middle. The way goes from the camp (CAMP) up the meadow (MAIN) to the brink, over to the pillar, half round it
## (LEDGE) and over to the far bank (BANK). Behind the meadow lies a nook, NOOK: there the ground's just as it always was, for somebody's door stands on it.
##
## Behind the running fall there's a cave: the river came out of there before it found the shelf. A ledge goes to it along the wall of the gorge (HUSH), round the corner
## of the far bank, where nobody's put up a sign. The floor in there (HOLLOW) is ordinary ground, twenty metres under the shelf; what's over it, shelf and all, is sculpted
## (tools/land/sculpt_two_falls.py, hollow). Who lives in it: medusa_hollow.gd.
##
## Half of it lies on the high mountain's side of z -240: tools/land/open_mountain.gd leaves that open for us. Set into the rest like the towns (terrain.gd, SET_IN).

const BOX := Rect2(-28, -306, 138, 142)
## The outline. In the south it goes in under the canyon's back door.
const EDGE := [Vector2(-27.0, -169.4), Vector2(25.0, -169.4), Vector2(30.0, -166.4), Vector2(38.0, -165.4), Vector2(64.0, -165.4), Vector2(70.0, -172.0), Vector2(76.0, -190.0), Vector2(82.0, -206.0), Vector2(92.0, -222.0), Vector2(99.0, -238.0), Vector2(104.0, -252.0), Vector2(108.4, -266.0), Vector2(108.4, -286.0),
	Vector2(98.0, -290.0), Vector2(86.0, -288.0), Vector2(76.0, -294.0), Vector2(66.0, -303.0), Vector2(40.0, -304.4), Vector2(28.0, -299.0), Vector2(17.0, -289.0), Vector2(7.0, -277.0), Vector2(-5.0, -263.0), Vector2(-14.0, -248.0), Vector2(-18.0, -232.0), Vector2(-20.0, -214.0), Vector2(-24.0, -198.0), Vector2(-26.6, -184.0)]
const CAMP := 13.0                    # the camp,
const DOORSTEP := 22.0                # the near end of the first bridge (as high as the old ground is there: DOOR),
const BRINK := 21.6                   # its far end,
const BANK := 27.0                    # the far end of the second,
const TOP := 33.6                     # and the top of the pillar between them
const SNOW := 0.36                    # (as deep as it lies on the level: works.gd puts it on top afterwards)
## The way everybody goes on this side, how high it is, and the same on the other. Where it's level round it it's as high as the way.
const MAIN := [Vector3(-0.6, 13.0, -168.0), Vector3(3.8, 13.0, -174.4), Vector3(8.2, 13.0, -181.4), Vector3(9.4, 13.0, -190.6), Vector3(13.0, 13.2, -200.4), Vector3(20.0, 14.8, -210.6), Vector3(26.0, 17.2, -222.0), Vector3(28.4, 19.6, -233.0), Vector3(32.8, 21.3, -241.4), Vector3(37.0, 22.0, -245.4)]
const ONWARD := [Vector3(82.4, 27.0, -256.6), Vector3(86.4, 27.6, -262.0), Vector3(92.0, 29.0, -269.0), Vector3(99.0, 30.9, -275.6), Vector3(109.0, 32.4, -280.4)]
const LOOK := [Vector2(20.6, -211.6), Vector2(25.4, -211.4), Vector2(29.6, -209.0), Vector2(33.8, -207.4)]      # (and off it to the lookout)
## What's level: [the way it's as high as, the outline, how high the rock round it stands, how far back that takes it]
const FLOORS := [
	[MAIN, [Vector2(-12.4, -164.0), Vector2(12.4, -164.0), Vector2(15.6, -175.0), Vector2(18.0, -183.0), Vector2(26.0, -187.0), Vector2(44.0, -186.0), Vector2(44.0, -216.0), Vector2(42.0, -232.0), Vector2(40.0, -251.0), Vector2(29.0, -243.6), Vector2(20.0, -243.0), Vector2(13.0, -235.0), Vector2(9.4, -223.0), Vector2(3.0, -211.0),
		Vector2(-5.0, -203.0), Vector2(-8.0, -194.0), Vector2(-13.6, -189.6), Vector2(-15.4, -177.0)], 24.0, 9.0],
	[ONWARD, [Vector2(78.0, -249.6), Vector2(86.0, -249.6), Vector2(92.0, -253.6), Vector2(96.0, -261.0), Vector2(101.0, -267.6), Vector2(112.0, -272.6), Vector2(112.0, -286.0), Vector2(101.0, -283.4), Vector2(91.0, -277.6), Vector2(82.0, -274.0), Vector2(74.0, -272.0)], 40.0, 11.0]]
const HOW := {"snow": 0.86, "cold": 0.95, "green": 0.12, "wet": 0.0, "mud": 0.0, "water": 0.0}      # what it's like here
const NOOK := [Vector2(19.0, -240.0), Vector2(36.0, -240.0), Vector2(39.6, -251.0), Vector2(36.6, -258.0), Vector2(29.0, -259.6), Vector2(20.4, -258.6), Vector2(17.4, -252.0)]
const DOOR := Rect2(19.4, -260.0, 16.6, 17.0)            # what's inside this is the old mountain's to the centimetre: weaver_summit_recess.gd was fitted to it
const SHELF := [Vector2(43.0, -285.0), Vector2(43.4, -297.0), Vector2(46.0, -303.0), Vector2(54.0, -303.0), Vector2(56.6, -297.0), Vector2(57.0, -285.0)]
const SHELF_Y := 43.6
const GORGE := [Vector2(36.6, -250.0), Vector2(36.4, -262.0), Vector2(37.6, -274.0), Vector2(42.0, -283.4), Vector2(48.0, -286.8), Vector2(54.0, -286.8), Vector2(61.0, -284.6), Vector2(68.0, -279.0), Vector2(75.4, -272.0), Vector2(80.0, -263.0), Vector2(82.4, -254.6), Vector2(81.6, -245.0), Vector2(77.0, -235.0),
	Vector2(71.4, -224.0), Vector2(67.0, -210.0), Vector2(64.8, -196.0), Vector2(64.4, -180.0), Vector2(67.0, -150.0), Vector2(34.0, -150.0), Vector2(38.0, -162.0), Vector2(41.4, -174.0), Vector2(42.0, -187.0), Vector2(41.4, -201.0), Vector2(40.0, -215.0), Vector2(38.4, -229.0), Vector2(37.2, -241.0)]
## The river: how high its bed is. chasm_river.gd takes it on from the last of these.
const RUN := [Vector3(50.6, 0.2, -281.0), Vector3(47.0, -0.6, -271.0), Vector3(43.6, -1.6, -260.0), Vector3(43.0, -2.6, -248.0), Vector3(47.4, -4.0, -235.0), Vector3(52.4, -6.0, -221.0), Vector3(53.0, -8.6, -205.0), Vector3(52.6, -11.6, -189.0), Vector3(52.0, -15.0, -173.0), Vector3(52.0, -17.4, -162.0)]
const LIP := Vector3(50.6, 42.6, -286.4)
## And how high the water stands along it: from under the city's wall over the shelf, down in one go, and from pool to pool.
const COURSE := [[Vector2(50.2, -305.4), 43.9], [Vector2(49.6, -302.0), 43.5], [Vector2(50.4, -294.0), 43.1], [Vector2(50.6, -285.6), 1.2], [Vector2(48.6, -275.0), 0.7], [Vector2(45.6, -266.0), -0.3], [Vector2(43.4, -256.6), -1.2], [Vector2(43.2, -247.0), -2.2], [Vector2(46.4, -237.4), -3.5], [Vector2(50.0, -228.4), -4.7], [Vector2(52.6, -219.0), -5.9],
	[Vector2(53.2, -210.0), -7.3], [Vector2(53.0, -200.0), -9.0], [Vector2(52.8, -191.0), -10.9], [Vector2(52.4, -182.0), -12.9], [Vector2(52.0, -173.0), -14.9], [Vector2(52.0, -164.6), -16.8]]
## The pillar: where, how far round its top is, and how far out the ledge goes that takes the way round it on the south.
const PILLAR := Vector2(60.0, -250.0)
const CROWN := 4.9
const LEDGE := 10.4
## The way round behind the fall, off the corner of the far bank; and the cave: its floor, how high that is, the pond in it and where the pond runs out.
const HUSH := [Vector3(82.8, 27.0, -259.0), Vector3(79.6, 27.0, -263.0), Vector3(76.8, 27.0, -267.6), Vector3(73.4, 26.7, -272.0), Vector3(69.2, 26.1, -276.4), Vector3(65.0, 25.4, -280.2), Vector3(61.2, 24.7, -283.6), Vector3(57.4, 24.1, -285.3), Vector3(53.0, 23.75, -285.7), Vector3(48.6, 23.65, -285.7), Vector3(45.8, 23.6, -285.2)]
const HOLLOW := [Vector2(49.0, -286.0), Vector2(55.2, -286.0), Vector2(55.6, -288.8), Vector2(60.0, -288.6), Vector2(64.4, -289.8), Vector2(67.0, -293.6), Vector2(65.8, -297.6), Vector2(61.6, -300.0), Vector2(55.0, -301.0), Vector2(48.0, -301.6), Vector2(41.0, -301.8), Vector2(37.2, -300.0), Vector2(36.0, -295.4), Vector2(37.2, -290.4), Vector2(41.0, -289.2), Vector2(48.8, -289.0)]
const DEEP_IN := 23.6
const POND := Vector3(53.8, 2.5, -297.8)               # (x, how far round, z)
const RILL := [Vector2(52.9, -295.6), Vector2(51.6, -292.8), Vector2(51.2, -289.8), Vector2(50.4, -286.6), Vector2(50.1, -283.8)]
const SPRING := Vector3(54.0, 29.3, -300.1)            # (what's left of the river in there: it comes out of the back wall, and falls into the pond)
## Rock that sticks out of the meadow, so there's something to go round and not everything's in sight at once: [where, how far round, how high]
const KNOLLS := [[Vector2(33.6, -220.0), 4.2, 6.4], [Vector2(9.6, -207.6), 2.6, 3.0], [Vector2(15.4, -229.4), 3.2, 4.2], [Vector2(31.6, -190.4), 2.2, 2.4], [Vector2(-13.6, -193.4), 1.8, 2.2], [Vector2(91.0, -276.4), 2.0, 2.4]]
## The mountain it's all cut out of, every 8 m from (-30, -308): as it was, with the old trench filled in and the block in the east brought down in steps towards the gorge.
const MASSIF := [
	[36, 35, 38, 40, 46, 48, 49, 50, 47, 47, 48, 48, 48, 46, 42, 39, 40, 45, 47], [33, 37, 39, 40, 45, 47, 48, 49, 47, 47, 45, 43, 41, 39, 38, 39, 41, 45, 48], [31, 37, 39, 40, 43, 44, 45, 45, 46, 45, 42, 41, 38, 38, 39, 40, 42, 46, 46], [31, 37, 40, 40, 41, 41, 41, 40, 41, 42, 41, 40, 38, 38, 39, 39, 38, 36, 34], [39, 40, 41, 41, 41, 40, 38, 37, 36, 38, 41, 42, 40, 39, 38, 34, 32, 34, 40], [47, 46, 45, 45, 42, 39, 36, 36, 35, 40, 44, 44, 43, 42, 40, 38, 44, 53, 57], [52, 51, 50, 46, 41, 37, 34, 34, 34, 39, 42, 43, 45, 46, 51, 60, 66, 67, 66],
	[56, 55, 52, 46, 41, 37, 34, 34, 34, 38, 41, 43, 47, 54, 63, 71, 75, 74, 74], [57, 56, 52, 46, 41, 37, 34, 34, 34, 38, 41, 43, 47, 55, 64, 72, 77, 78, 77], [54, 51, 47, 45, 40, 37, 34, 34, 34, 38, 41, 43, 47, 55, 64, 72, 77, 77, 76], [48, 43, 40, 38, 36, 34, 34, 34, 34, 38, 41, 43, 47, 55, 64, 72, 77, 78, 77], [42, 38, 36, 33, 31, 30, 30, 31, 34, 38, 41, 43, 47, 55, 64, 72, 76, 77, 76], [35, 32, 31, 29, 29, 29, 29, 30, 31, 33, 37, 42, 46, 53, 59, 63, 63, 63, 63],
	[30, 29, 28, 27, 27, 28, 29, 29, 29, 30, 31, 36, 41, 43, 43, 40, 37, 38, 34], [27, 26, 26, 26, 26, 26, 27, 27, 27, 28, 29, 31, 37, 40, 38, 35, 31, 32, 23], [23, 24, 23, 25, 26, 26, 26, 27, 27, 27, 26, 27, 33, 36, 34, 32, 29, 26, 16], [21, 23, 20, 22, 22, 22, 25, 27, 26, 21, 18, 18, 22, 26, 24, 22, 21, 20, 12], [21, 23, 18, 15, 15, 16, 23, 26, 22, 13, 4, 2, 9, 15, 11, 7, 9, 9, 7], [20, 24, 23, 19, 13, 17, 25, 24, 16, 13, 4, -2, 0, 3, 0, -3, -3, -6, -9]]

## What stands on it wants it level: [where, how big (the same twice: round), which way it's turned, how high the ground is under it, how far round that nothing should grow]
const SITES := [
	[Vector2(2.28, -181.5), Vector2(8.8, 8.8), 0.0, CAMP, 5.0],                    # the fire
	[Vector2(-5.8, -173.4), Vector2(5.6, 4.2), 62.0, CAMP, 3.4],                   # the shelter
	[Vector2(14.0, -176.0), Vector2(4.6, 3.8), -72.0, CAMP, 3.0],                  # something hot
	[Vector2(-11.4, -181.2), Vector2(4.6, 3.4), 78.0, CAMP, 2.8], [Vector2(-12.6, -188.0), Vector2(4.6, 3.4), 100.0, CAMP, 2.8], [Vector2(-7.0, -194.0), Vector2(4.6, 3.4), 146.0, CAMP, 2.8],      # the tents,
	[Vector2(-5.4, -188.6), Vector2(5.4, 5.4), 0.0, CAMP, 3.4], [Vector2(-8.0, -184.0), Vector2(1.6, 1.6), 0.0, CAMP + 0.3, 1.6],                   # and everything they've packed
	[Vector2(17.6, -188.4), Vector2(5.0, 5.0), 0.0, CAMP + 0.05, 3.2], [Vector2(25.6, -194.2), Vector2(5.0, 5.0), 0.0, CAMP + 0.35, 3.2], [Vector2(29.4, -201.2), Vector2(8.8, 7.2), 0.0, 14.8, 4.2],                          # the two forts, and the clearing the berries grow in (jui_regions.gd)
	[Vector2(37.6, -207.0), Vector2(6.6, 7.6), 0.0, 15.7, 5.4],                    # the lookout
	[Vector2(37.5, -245.4), Vector2(2.8, 5.0), 0.0, DOORSTEP, 3.6], [Vector2(51.6, -249.9), Vector2(3.6, 4.0), 17.0, BRINK, 0.0], [Vector2(68.6, -248.9), Vector2(4.0, 4.4), 29.0, BANK, 0.0], [Vector2(83.6, -257.1), Vector2(4.4, 4.6), 29.0, BANK, 3.2],      # both ends of both bridges
	[PILLAR, Vector2(7.4, 7.4), 0.0, TOP, 0.0]]                                    # the top

static var _land
static var _boxes := []
static var old: Callable
static var whole := false                       # (true: as it'd be without the cave. For whoever sculpts what's over it.)
static var _peak := PackedFloat32Array()
const LOWER := preload("res://scripts/world/lower_slopes.gd")
const HIGH := "res://assets/land/high_mountain.res"
const FROM := Vector2(-460.0, -1120.0)          # (the first of its points; every 2 m from there, 401 of them across)


static func order() -> Dictionary:
	return {"form": _form, "high": 1.0, "at": BOX.get_center(), "size": BOX.size, "seed": 83, "step": 1.0, "wear": 0.0, "blocky": 0.5, "meets": _meets,
		"place": HOW, "climate": true, "snow_line": 0.0, "mist": 0.0,
		"scatter": {"pine": {"per": 0.016}, "tall pine": {"per": 0.006}, "crag": false, "spire": false, "willow": false, "blossom": false, "bamboo": false, "fern": false, "reeds": false},
		"floors": bare(), "roof": roofed, "gloom": 0.45, "clear": [[Vector2(31.0, -244.0), 3.0], [Vector2(29.0, -247.0), 3.0], [Vector2(-0.4, -173.6), 3.0]],      # (the way to the door, and to see the signpost as you come in)
		"with": [
			{"add": "river", "through": COURSE.map(func(q): return q[0]), "levels": COURSE, "wander": 0.0, "wide": 6.0, "deep": 0.9, "source": 0.95, "frozen": 0.30, "sheets": 0, "step": 0.5, "lip": 4.0, "walls": 11.0, "pool": 2.1},
			{"add": "road", "kind": "track", "through": _flat(MAIN), "find": false, "wide": 3.6, "edge": "", "beside": {"lamps": 9.0, "rail": false, "flags": 1, "shrines": 0, "cairns": 2, "banks": 1}, "ends": [CAMP, DOORSTEP], "steep": 0.30, "fills": 3.0},
			{"add": "road", "kind": "track", "through": LOOK, "find": false, "wide": 2.2, "edge": "", "beside": false, "ends": [15.05, 15.7], "steep": 0.2, "fills": 2.0},
			{"add": "road", "kind": "track", "through": round_line(), "find": false, "most_fill": 40.0, "wide": 3.2, "edge": "", "beside": false, "levels": round_line().map(func(q): return [q, round_y(_angle(q))]), "steep": 0.34, "fills": 14.0, "walls": 9.0},
			{"add": "road", "kind": "track", "through": _flat(ONWARD), "find": false, "wide": 3.6, "edge": "", "beside": {"lamps": 9.0, "rail": false, "flags": 1, "shrines": 0, "cairns": 0, "banks": 1}, "ends": [BANK, 32.4], "steep": 0.24, "fills": 2.0},
			{"add": "falls hollow"},
		]}


static func _flat(line: Array) -> Array: return line.map(func(p): return Vector2(p.x, p.z))


## Where nothing should grow: [[where, how far round it], ...]
static func bare() -> Array:
	var out := []
	for line in [_flat(MAIN), _flat(ONWARD), LOOK]: for i in line.size() - 1: for k in 4: out.append([(line[i] as Vector2).lerp(line[i + 1], k / 4.0), 2.8])
	for q in [[Vector2(0, -178), 9.0], [Vector2(6, -190), 8.0], [Vector2(-5, -186), 7.0], [Vector2(33, -197), 9.5], [Vector2(22, -202), 6.0], [Vector2(38, -210), 4.0], [Vector2(33, -240), 7.0], [Vector2(38, -231), 3.0], [Vector2(80, -260), 7.0], [Vector2(90, -268), 6.0], [Vector2(98.8, -269.0), 3.2], [Vector2(50.4, -294), 8.0]]: out.append(q)      # (the camp, and wherever you'd stand to look at the falls)
	for i in 4: for j in 4: out.append([DOOR.position + DOOR.size * Vector2(i + 0.5, j + 0.5) * 0.25, 3.0])
	for q in SITES: if q[4] > 0.0: out.append([q[0], q[4]])
	for q in [[Vector2(40, -295.4), 6.6], [Vector2(46.4, -295.2), 6.8], [Vector2(53.6, -295.0), 6.6], [Vector2(60, -294.4), 6.4], [Vector2(64.6, -294.4), 4.4], [Vector2(52, -288), 3.6]]: out.append(q)      # (in the cave: medusa_hollow.gd puts there what grows without sun)
	for i in HUSH.size() - 1: for k in 3: var q: Vector3 = (HUSH[i] as Vector3).lerp(HUSH[i + 1], k / 3.0); out.append([Vector2(q.x, q.z), 2.4])
	for i in 8: out.append([PILLAR + Vector2.from_angle(i * TAU / 8.0) * 6.6, 3.4])
	out.append([PILLAR, 5.0])
	for i in RUN.size() - 1: for k in 4: var q: Vector3 = (RUN[i] as Vector3).lerp(RUN[i + 1], k / 4.0); out.append([Vector2(q.x, q.z), 4.4])
	return out


static func land():
	if _land == null: var maker = load("res://scripts/land/land_maker.gd"); maker.register("falls hollow", _hollow, 55); _land = maker.plan(order())
	return _land
## The same land without the cave: how high the shelf is over it.
static func shelf_land():
	var had = _land; _land = null; whole = true; var it = land(); whole = false; _land = had; return it


## How far in under the rock it is: 0 in the open, 1 inside.
static func roofed(p: Vector2) -> float: return 0.0 if whole or p.y > -285.0 or p.y < -303.0 or p.x < 34.0 or p.x > 69.0 else smoothstep(-0.5, 0.6, _farm()._in(HOLLOW, p)) * smoothstep(-285.4, -288.0, p.y)


## The ledge and the floor of the cave, cut into the wall of the gorge once the river's got its bed.
static func _hollow(land_, _f: Dictionary) -> void:
	if whole: return
	var g = land_.g; var farm = _farm(); var kept: PackedFloat32Array = g.layer("kept"); var road: PackedFloat32Array = g.layer("road"); var wet: PackedFloat32Array = g.layer("wet"); var green: PackedFloat32Array = g.layer("green"); var mud: PackedFloat32Array = g.layer("mud")
	for k in g.h.size():
		var p: Vector2 = g.spot(k); if p.x < 34.0 or p.x > 88.0 or p.y > -256.0 or p.y < -303.0: continue
		var into: float = farm._in(HOLLOW, p)
		if into > 0.0: g.h[k] = floor_y(p); kept[k] = 1.0; road[k] = 0.62 * smoothstep(3.2, 1.2, _trodden(p)); wet[k] = maxf(0.30 * smoothstep(-296.0, -287.0, p.y), smoothstep(1.9, 0.0, minf(p.distance_to(Vector2(POND.x, POND.z)) - POND.y, farm._along(RILL, p) + 0.3)) * 0.8); green[k] = 0.0; mud[k] = 0.0; continue
		var by := beside(HUSH, p); var off := maxf(by.x - (1.35 if by.z < 0.0 else 2.9), 0.0); if by.x > 6.4: continue      # (on the wall's side it goes on in under the wall)
		var was: float = g.h[k]; var sheer := smoothstep(-270.0, -276.0, p.y); g.h[k] = clampf(was, by.y - 9.0 * off, by.y + lerpf(3.5, 12.0, sheer) * maxf(by.x - lerpf(1.35, 3.3, sheer), 0.0));      # (the wall beside it's sculpted, and stands in front of this)
		if by.z > 0.0 and by.x < 4.6 and sheer > 0.0: kept[k] = maxf(kept[k], sheer)
		if by.x < 2.0: kept[k] = 1.0; road[k] = maxf(road[k], 0.5 * smoothstep(1.7, 0.6, by.x)); green[k] = 0.0; wet[k] = maxf(wet[k], 0.42 * smoothstep(-276.0, -285.0, p.y))


## The floor in there: it goes up a little towards the walls, and down for the pond and what runs out of it.
static func floor_y(p: Vector2) -> float:
	var farm = _farm(); var y := DEEP_IN + 0.10 * lumps(p * 0.5) * smoothstep(1.0, 3.0, _trodden(p)); var pond := p.distance_to(Vector2(POND.x, POND.z)) - POND.y; y -= 0.55 * smoothstep(0.35, -0.9, pond); var rill: float = farm._along(RILL, p); return y - 0.20 * smoothstep(0.85, 0.25, rill)
## How far it is to where everybody walks in there: in at the mouth, to the fire and to her door.
static func _trodden(p: Vector2) -> float:      # (in at the mouth and on to the fire; over the little bridge to the yard, up her steps and to her counter)
	var farm = _farm(); return minf(minf(farm._along([Vector2(53.4, -286.0), Vector2(53.6, -290.4), Vector2(57.0, -292.6), Vector2(60.4, -293.6)], p), farm._along([Vector2(53.6, -290.4), Vector2(49.4, -291.5), Vector2(47.4, -293.2), Vector2(46.2, -295.3)], p)), farm._along([Vector2(47.4, -293.2), Vector2(47.0, -296.4)], p))


static func ground_y(x: float, z: float) -> float: return land().height(x, z)
static func covers(x: float, z: float) -> bool: return BOX.has_point(Vector2(x, z)) and rim(Vector2(x, z)) > 1.6
static func rim(p: Vector2) -> float: return _farm()._in(EDGE, p)
static func _farm(): return load("res://scripts/world/farm_land.gd")
static func _canyon(): return load("res://scripts/world/canyon_land.gd")
static func crag(far: float, p: Vector2, tall: float, deep: float) -> float: return load("res://scripts/world/jade_land.gd").crag(far, p, tall, deep)
static func lumps(p: Vector2) -> float: return load("res://scripts/world/bog_land.gd").lumps(p + Vector2(2100, 900))
static func beside(line: Array, p: Vector2) -> Vector3: return _canyon().beside(line, p)


## Down there a player's lost: where the fall ends (valley.gd, fall_limit).
static func lost(at: Vector3) -> bool: return at.y < 9.0 and BOX.has_point(Vector2(at.x, at.z)) and _farm()._in(GORGE, Vector2(at.x, at.z)) > -1.0
static func fall_limit(at: Vector3) -> float: return beside(RUN, Vector2(at.x, at.z)).y + 7.0


## The high mountain's own ground, as it was sculpted, whatever's been opened in it since.
static func mountain(x: float, z: float) -> float:
	if _peak.is_empty():
		var it: Resource = load(HIGH); _peak = it.h; var before: Dictionary = it.notes.get("before", {})
		if not before.is_empty(): _peak = _peak.duplicate()
		for was: Dictionary in before.values():
			for k in was.h.size(): _peak[(was.at.y + k / was.w) * 401 + was.at.x + k % was.w] = was.h[k]
	var fx := (x - FROM.x) * 0.5; var fz := (z - FROM.y) * 0.5; var i := int(fx); var j := int(fz); var s := fx - i; var t := fz - j; var o := j * 401 + i
	return _peak[o] + (_peak[o + 1] - _peak[o]) * s + (_peak[o + 401] - _peak[o]) * t if s + t <= 1.0 else _peak[o + 402] + (_peak[o + 401] - _peak[o + 402]) * (1.0 - s) + (_peak[o + 1] - _peak[o + 402]) * (1.0 - t)


## How high the mountain is that all this is cut out of.
static func massif(p: Vector2) -> float:
	var q := ((p - Vector2(-30.0, -308.0)) / 8.0).clamp(Vector2.ZERO, Vector2(17.999, 17.999)); var i := int(q.x); var j := int(q.y); var s := smoothstep(0.0, 1.0, q.x - i) * 0.5 + (q.x - i) * 0.5; var t := smoothstep(0.0, 1.0, q.y - j) * 0.5 + (q.y - j) * 0.5
	return lerpf(lerpf(MASSIF[j][i], MASSIF[j][i + 1], s), lerpf(MASSIF[j + 1][i], MASSIF[j + 1][i + 1], s), t) + 4.6 * lumps(p * 0.045) + 1.8 * lumps(p * 0.12)


static func _form(q: Vector2, _half: Vector2, _n) -> float:
	var p := q + BOX.get_center(); var farm = _farm(); var y := massif(p); var soft := lumps(p * 0.055) * 0.6 + lumps(p * 0.15) * 0.3
	if _boxes.is_empty(): for f in FLOORS: _boxes.append(_canyon()._box(f[1]).grow(f[3] + 6.0))
	for i in FLOORS.size():
		if not _boxes[i].has_point(p): continue
		var f: Array = FLOORS[i]; var far: float = -farm._in(f[1], p); if far > f[3] + 6.0: continue
		var by := beside(f[0], p); var bed := by.y - SNOW + soft * (0.42 if far < -1.0 else 0.42 * smoothstep(1.0, -1.0, far)) + 0.05 * maxf(by.x - 4.0, 0.0); y = minf(y, bed + crag(far, p, f[2], f[3]))
	for k in KNOLLS: var off := p.distance_to(k[0]) * (1.0 + 0.30 * lumps(p * 0.16 + k[0])); if off < k[1] * 2.0: y = maxf(y, y + k[2] * (1.0 + 0.4 * lumps(p * 0.3)) * smoothstep(k[1] * 1.25, k[1] * 0.45, off))
	var nook: float = -farm._in(NOOK, p); if nook < 14.0: y = minf(y, 21.0 + 0.4 * soft + crag(nook, p, 24.0, 8.0))
	var shelf: float = -farm._in(SHELF, p); if shelf < 8.0: y = lerpf(y, SHELF_Y + 0.3 * soft + 1.6 * maxf(shelf, 0.0), smoothstep(5.0, 1.0, shelf))
	var into: float = farm._in(GORGE, p)
	if into > -1.0:
		var line := beside(RUN, p); var down := line.y + 1.5 * lumps(p * 0.09) + 0.10 * maxf(line.x - 5.0, 0.0); var deep := lerpf(6.0, 9.5, smoothstep(-0.3, 0.5, lumps(p * 0.035 + Vector2(17, 3))))
		if p.y < -276.0: deep = lerpf(deep, 4.6, smoothstep(9.0, 5.0, absf(p.x - LIP.x)))      # (where the water comes over it it's sheer)
		y = minf(y, down + crag(deep - into, p, maxf(y - down, 1.0), deep)); y = maxf(y, pillar(p, down))
		var off := line.x + 0.5 * lumps(p * 0.3); if off < 7.0: y = minf(y, line.y - 0.9 + 0.35 * maxf(off - 1.6, 0.0) + (5.5 + 2.6 * lumps(p * 0.16 + Vector2(5, 9))) * maxf(off - 3.0, 0.0))
	return y


## How high the ledge round the pillar is: a is the angle from its middle, 0 in the east, half a turn in the west, by the south.
static func round_y(a: float) -> float: return lerpf(BANK, BRINK, clampf((a - 0.30) / 2.55, 0.0, 1.0))      # (level where the bridges come in)
## And the middle of the way on it, from the first bridge to the second.
static func round_line() -> Array: return range(13).map(func(i): var a: float = PI * 1.01 - PI * 1.02 * i / 12.0; return PILLAR + Vector2(cos(a), sin(a)) * (LEDGE - 1.75))
static func _angle(p: Vector2) -> float: var a := (p - PILLAR).angle(); return a if a > -PI * 0.5 else a + TAU


## What the river's left standing: a flat top, the ledge half round it, and down from there on all sides.
static func pillar(p: Vector2, down: float) -> float:
	var far := p.distance_to(PILLAR); if far > 26.0: return -INF
	var a := _angle(p); var rough := lumps(p * 0.17) * 0.9 + lumps(p * 0.06 + Vector2(31, 4)) * 1.0; var edge := CROWN - 0.7 + 0.2 * rough; var from := TOP - SNOW + 0.1 * rough
	var south := smoothstep(-0.30, -0.12, a) * smoothstep(PI + 0.30, PI + 0.12, a); var out := maxf(far - edge, 0.0)
	var wall := func(top: float, off: float) -> float: return top - 14.0 * off      # (what's to be seen of its sides is sculpted, and stands out past this: tools/land/sculpt_two_falls.py)
	var y: float = wall.call(from, out)
	if south > 0.01: var on := round_y(a) - SNOW; var ledge: float = on if far < LEDGE else wall.call(on, far - LEDGE); y = lerpf(y, maxf(from - 13.0 * out, ledge), south) if far > edge else y
	return y if y > down else -INF


## Level with the canyon's back door in the south, the high mountain in the north and the slopes everywhere else (they were made to come to us: tools/land/survey_lower.gd).
## In underneath all of them at the very edge.
static func _meets(p: Vector2) -> Vector2:
	if not whole and p.y < -285.5 and p.y > -302.6 and p.x > 35.0 and p.x < 68.0 and _farm()._in(HOLLOW, p) > 0.0: return Vector2(floor_y(p), 1.0)
	var far := rim(p); var tucked := lerpf(-0.7, 0.04, smoothstep(0.0, 1.8, far)); var sink := tucked if old.is_valid() else 0.0; var next := 0.0; var share := 0.0
	var them = _canyon(); var in_: float = them.rim(p)
	if in_ > -0.9: var much := smoothstep(-0.9, 1.2, in_); next += much * (them.ground_y(p.x, p.y) - lerpf(-0.7, 0.04, smoothstep(0.0, 1.8, in_)) + sink - 0.05 * smoothstep(1.3, 1.9, in_) - 0.8 * smoothstep(2.4, 3.4, in_)); share += much
	if far < 7.0 and share < 0.999:
		var up := (1.0 - smoothstep(3.1, 7.0, far)) * (1.0 - share); var north := smoothstep(-234.0, -240.0, p.y)
		if p.y < -297.0: up *= smoothstep(4.4, 8.4, absf(p.x - 50.0))                    # (the river comes in there: city_land.gd's side of it comes to meet us)
		if north > 0.0: next += (mountain(p.x, minf(p.y, -240.0)) + tucked) * up * north; share += up * north
		if old.is_valid() and north < 1.0: next += (LOWER.beside(p.x, maxf(p.y, -240.0), covers) + sink) * up * (1.0 - north); share += up * (1.0 - north)
	if share > 0.001: return Vector2(next / share, minf(share, 1.0))
	var off := (p - DOOR.get_center()).abs() - DOOR.size * 0.5; var past := maxf(off.x, off.y); if past <= 0.0: return Vector2(mountain(p.x, p.y), 1.0)
	var level := Vector2.ZERO
	for q in SITES:
		var size: Vector2 = q[1]; var gap := 0.0
		if size.x == size.y: gap = p.distance_to(q[0]) - size.x * 0.5
		else: var by := (p - q[0] as Vector2).rotated(-deg_to_rad(q[2])).abs() - size * 0.5; gap = maxf(by.x, by.y)
		if gap < 1.5 and smoothstep(1.5, 0.35, gap) > level.y: level = Vector2(q[3], smoothstep(1.5, 0.35, gap)); break
	if level.y > 0.0: return level
	if past < 3.0: return Vector2(mountain(p.x, p.y), smoothstep(3.0, 0.0, past))
	return Vector2(INF, lerpf(0.7, -0.04, smoothstep(0.0, 1.8, far))) if far < 1.8 and old.is_valid() else Vector2.ZERO
