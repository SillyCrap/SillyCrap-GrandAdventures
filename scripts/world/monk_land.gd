extends RefCounted
## The monks' forest (docs/WORLD_ROUTE.md, stop 8; docs/monk-forest.md): the ground between Three Lantern City's West Gate and the ridge the road goes over to Lantern Pass.
##
## What goes into the ground up at Lantern Pass as ice comes out again here, hot, at the foot of the crag (BATH). Nobody can say what it met on the way; the monks say they can, but they
## giggle. It has cut itself a gorge down through the shelf (STREAM), and it's the reason there's a forest at all this high up: along the water there's never any snow, only moss and fern, and the
## old broad trees stand where the ground's still warm. Farther off they turn yellow, then it's pines. At the bottom it goes over the edge (LIP) and into the rock again.
##
## East of the gorge the monks have built up the hill in three steps (YARD, HALL, UPPER); a bridge as round as a moon goes over it, and the road goes on along the west bank.
##
## It's cut out of the high mountain (tools/land/open_mountain.gd leaves it open for us) and comes to meet it, the city's ground and the saddle's at its edges.

const BOX := Rect2(-142, -504, 150, 134)
const EDGE := [Vector2(-124.0, -494.6), Vector2(-132.0, -487.0), Vector2(-137.0, -474.0), Vector2(-137.6, -460.0), Vector2(-139.0, -450.0), Vector2(-139.0, -441.0), Vector2(-135.0, -430.0), Vector2(-131.0, -418.0), Vector2(-135.0, -407.0), Vector2(-137.0, -396.0), Vector2(-132.0, -383.0), Vector2(-120.0, -376.0), Vector2(-108.0, -381.0), Vector2(-101.0, -391.0),
	Vector2(-92.0, -397.0), Vector2(-78.0, -398.4), Vector2(-64.0, -397.6), Vector2(-53.0, -396.6), Vector2(-52.4, -406.4), Vector2(-45.0, -407.8), Vector2(-40.0, -417.0), Vector2(-30.0, -418.2), Vector2(-26.4, -416.0), Vector2(-20.0, -416.0), Vector2(-16.0, -418.2), Vector2(-9.0, -417.2), Vector2(-3.0, -416.6), Vector2(5.0, -418.4), Vector2(6.0, -430.0),
	Vector2(3.6, -442.0), Vector2(4.4, -456.0), Vector2(3.0, -470.0), Vector2(0.0, -484.0), Vector2(-9.0, -493.0), Vector2(-24.0, -498.0), Vector2(-40.0, -500.4), Vector2(-56.0, -501.0), Vector2(-70.0, -500.6), Vector2(-81.0, -500.8), Vector2(-88.0, -491.2), Vector2(-97.0, -486.0), Vector2(-111.0, -487.4)]
const SNOW := 0.36                    # (as deep as it lies on the level: works.gd puts it on top afterwards)

## The road, from the city's West Gate over the bridge to the ridge.
const ROAD := [Vector3(-55.0, 67.2, -404.4), Vector3(-61.0, 67.8, -406.6), Vector3(-67.0, 68.6, -410.6), Vector3(-72.0, 69.4, -415.6), Vector3(-78.0, 70.0, -420.6), Vector3(-84.6, 70.4, -425.4), Vector3(-90.0, 70.8, -429.0), Vector3(-94.6, 71.2, -431.4)]
const ROAD_ON := [Vector3(-110.8, 71.5, -436.45), Vector3(-117.0, 72.2, -439.6), Vector3(-122.6, 73.0, -443.0), Vector3(-129.0, 74.5, -445.4), Vector3(-134.0, 75.6, -446.0), Vector3(-138.0, 76.6, -447.6)]
## Up to the monks: first round the yard's back, then along under their wall, then through it.
const STAIRS := [Vector3(-73.6, 70.3, -430.6), Vector3(-72.4, 70.5, -433.6), Vector3(-68.0, 72.6, -438.6), Vector3(-63.0, 74.4, -441.8), Vector3(-60.0, 74.5, -442.8)]
const STAIRS_2 := [Vector3(-60.0, 74.5, -442.8), Vector3(-56.6, 74.7, -443.6), Vector3(-51.6, 76.7, -444.4), Vector3(-48.0, 76.8, -445.0), Vector3(-47.0, 77.0, -447.0), Vector3(-47.4, 79.0, -451.8), Vector3(-47.6, 79.0, -455.0)]
const UP_WEST := [Vector3(-73.0, 79.0, -466.0), Vector3(-73.0, 79.1, -469.0), Vector3(-73.0, 84.4, -479.0), Vector3(-72.0, 84.5, -482.0)]
const UP_EAST := [Vector3(-35.0, 79.0, -466.4), Vector3(-34.6, 79.1, -469.4), Vector3(-33.0, 84.4, -479.4), Vector3(-34.0, 84.5, -482.4)]
## What's level, and how high.
const HALL_WAY := [Vector3(-76.0, 79.0, -458.0), Vector3(-36.0, 79.0, -460.0)]
const UPPER_WAY := [Vector3(-73.0, 84.5, -484.6), Vector3(-54.0, 84.5, -486.4), Vector3(-34.0, 84.5, -484.6)]
const YARD := [Vector2(-70.0, -414.6), Vector2(-69.0, -424.0), Vector2(-70.4, -432.0), Vector2(-76.0, -435.6), Vector2(-83.0, -436.2), Vector2(-89.0, -433.4), Vector2(-91.0, -427.0), Vector2(-88.0, -419.6), Vector2(-82.0, -414.6), Vector2(-76.0, -412.6)]
const HALL := [Vector2(-77.4, -452.6), Vector2(-78.0, -466.0), Vector2(-75.6, -472.0), Vector2(-71.0, -474.0), Vector2(-70.2, -477.4), Vector2(-58.0, -476.6), Vector2(-42.0, -476.6), Vector2(-35.6, -478.0), Vector2(-35.4, -474.0), Vector2(-33.0, -471.0), Vector2(-31.4, -462.0), Vector2(-33.0, -453.6), Vector2(-42.0, -450.6), Vector2(-56.0, -449.8), Vector2(-70.0, -450.4)]
const UPPER := [Vector2(-76.0, -480.0), Vector2(-76.6, -490.0), Vector2(-66.0, -493.4), Vector2(-50.0, -494.4), Vector2(-36.0, -492.8), Vector2(-29.6, -488.0), Vector2(-30.0, -480.4), Vector2(-42.0, -478.6), Vector2(-58.0, -478.6)]
## Where the big Stiffles sits and has always sat: a hollow in the trees.
const QUIET_WAY := [Vector3(-26.0, 73.0, -427.0), Vector3(-14.0, 73.0, -428.6)]
const QUIET := [Vector2(-28.0, -423.0), Vector2(-29.0, -431.0), Vector2(-23.0, -434.6), Vector2(-14.0, -434.6), Vector2(-10.0, -430.0), Vector2(-11.0, -424.6), Vector2(-18.0, -422.4)]
## The bell stands out on a nose of rock at the end of the gallery.
const BELL_WAY := [Vector3(-24.0, 78.2, -459.0), Vector3(-17.0, 78.2, -460.0)]
const BELL := [Vector2(-25.0, -454.6), Vector2(-26.0, -463.0), Vector2(-20.0, -466.0), Vector2(-14.0, -464.0), Vector2(-12.6, -457.6), Vector2(-17.0, -453.6)]
const FLOORS := [[ROAD, YARD, "rock"], [HALL_WAY, HALL, "wall"], [UPPER_WAY, UPPER, "wall"], [QUIET_WAY, QUIET, "rock"], [BELL_WAY, BELL, "rock"]]

## The paths through the trees: [[line, half as wide], ...]
const FROM_CITY := [Vector3(-46.6, 67.5, -410.0), Vector3(-50.0, 68.6, -416.0), Vector3(-49.6, 69.4, -420.4), Vector3(-47.2, 70.0, -423.2), Vector3(-40.0, 71.4, -428.0), Vector3(-33.0, 72.6, -429.4), Vector3(-26.0, 73.0, -428.4)]
const FROM_PARK := [Vector3(-9.0, 68.3, -412.0), Vector3(-7.6, 70.0, -416.0), Vector3(-5.6, 71.4, -421.0), Vector3(-8.0, 72.6, -426.0), Vector3(-13.0, 73.0, -429.0)]
const THROUGH_BAMBOO := [Vector3(-15.0, 73.0, -432.6), Vector3(-10.0, 74.0, -438.0), Vector3(-6.4, 75.4, -444.6), Vector3(-9.6, 76.6, -450.6), Vector3(-15.6, 77.8, -454.4), Vector3(-19.0, 78.2, -457.4)]
const TO_YARD := [Vector3(-50.0, 68.6, -416.0), Vector3(-56.0, 69.4, -421.0), Vector3(-62.6, 70.0, -424.0), Vector3(-70.0, 70.2, -425.4)]
const GALLERY := [Vector3(-33.0, 79.0, -461.0), Vector3(-28.0, 78.7, -459.8), Vector3(-24.0, 78.2, -459.4)]
const UNDER_GALLERY := [Vector3(-33.4, 79.0, -460.8), Vector3(-32.2, 78.80, -460.6), Vector3(-30.8, 78.52, -460.44), Vector3(-26.0, 78.08, -459.96), Vector3(-24.6, 78.10, -459.82), Vector3(-23.6, 78.2, -459.6)]        # (its boards lie clear of the ground)
const TO_BATH := [Vector3(-76.6, 79.0, -462.0), Vector3(-82.0, 78.8, -465.6), Vector3(-88.0, 78.2, -469.6), Vector3(-92.0, 77.9, -473.6), Vector3(-94.4, 77.9, -476.4)]
const BATH_WEST := [Vector3(-105.4, 77.9, -475.4), Vector3(-109.6, 77.6, -469.0), Vector3(-113.0, 76.4, -461.0), Vector3(-115.6, 74.8, -453.0), Vector3(-116.4, 73.2, -446.0), Vector3(-116.4, 72.2, -440.4)]
static func small_ways() -> Array: return [[FROM_CITY, 1.8], [FROM_PARK, 1.7], [THROUGH_BAMBOO, 1.6], [TO_YARD, 2.0], [UNDER_GALLERY, 2.3], [TO_BATH, 1.7], [BATH_WEST, 1.6]]
## Down into the gorge: from the yard, by the little fall, along the water under the bridge and out to the very end, where you see how high up you are; and up again on the other side.
const DOWN := [Vector3(-85.6, 70.4, -434.0), Vector3(-86.6, 70.2, -436.8), Vector3(-88.0, 66.4, -443.4), Vector3(-89.6, 65.4, -446.4), Vector3(-91.6, 65.2, -447.4)]
const DOWN_2 := [Vector3(-91.6, 65.2, -447.4), Vector3(-93.0, 64.9, -446.2), Vector3(-95.0, 61.4, -440.2), Vector3(-96.0, 60.7, -437.6)]
const BESIDE := [Vector3(-96.0, 60.7, -437.6), Vector3(-97.4, 60.55, -435.8), Vector3(-98.9, 60.4, -433.5), Vector3(-99.6, 60.2, -431.0), Vector3(-102.0, 59.6, -424.4), Vector3(-106.0, 58.9, -418.0), Vector3(-110.0, 58.4, -412.6), Vector3(-111.6, 58.3, -409.6)]

## The water: how high it stands along it.
const BATH := [Vector2(-104.6, -477.4), Vector2(-103.4, -471.6), Vector2(-99.6, -468.6), Vector2(-95.0, -470.6), Vector2(-94.2, -475.6), Vector2(-96.6, -480.0), Vector2(-101.4, -481.0)]
const BATH_Y := 77.5
const STREAM := [Vector3(-99.4, 77.4, -471.0), Vector3(-98.8, 77.3, -466.8), Vector3(-98.0, 70.6, -463.4), Vector3(-96.4, 70.2, -458.0), Vector3(-95.8, 69.9, -453.6), Vector3(-96.4, 61.4, -449.6), Vector3(-98.4, 60.6, -444.0), Vector3(-100.4, 59.7, -437.0), Vector3(-103.0, 59.1, -430.0), Vector3(-106.4, 58.4, -423.0), Vector3(-111.0, 57.7, -416.4), Vector3(-115.8, 57.2, -410.8)]
const LIP := Vector3(-117.0, 57.0, -409.4)
const FOOT := Vector3(-123.0, 39.0, -402.6)
const GORGE := [Vector3(-98.4, 74.0, -466.0), Vector3(-96.4, 69.2, -458.0), Vector3(-95.6, 68.6, -453.0), Vector3(-96.0, 60.6, -448.0), Vector3(-97.6, 59.8, -443.0), Vector3(-99.4, 59.0, -437.0), Vector3(-101.6, 58.4, -430.0), Vector3(-105.0, 57.8, -423.0), Vector3(-109.4, 57.2, -416.0), Vector3(-114.0, 56.8, -410.6), Vector3(-117.0, 56.6, -408.6)]
## How far out from GORGE its floor goes.
const WIDE := [2.4, 3.0, 3.6, 5.2, 5.2, 5.0, 5.0, 5.0, 5.0, 4.6, 4.0]
const BRIDGE := [Vector3(-94.6, 71.2, -431.4), Vector3(-110.8, 71.5, -436.45)]

## The old trees (scripts/land/old_trees.gd), each on its own rise: which, where, how far round it's turned (degrees; the hollow looks that way), its leaves, how big.
const OLD := [
	["grandfather", Vector2(-88.0, -413.6), 144.0, "gold", 1.05], ["grandfather", Vector2(-60.4, -431.0), 8.0, "green", 1.0], ["gate", Vector2(-43.4, -425.6), 125.6, "red", 1.0], ["elder", Vector2(-70.6, -399.4), 165.0, "red", 1.0],
	["leaner", Vector2(-117.4, -431.8), 100.0, "green", 1.0], ["leaner", Vector2(-97.2, -407.6), -108.0, "green", 0.95], ["elder", Vector2(-123.4, -431.6), 176.0, "gold", 0.95], ["elder", Vector2(-85.4, -455.6), 200.0, "green", 1.05],
	["grandfather", Vector2(-112.4, -485.0), 62.0, "green", 0.95], ["elder", Vector2(-29.0, -438.0), 140.0, "green", 0.95], ["elder", Vector2(-70.4, -457.6), 60.0, "gold", 0.8], ["leaner", Vector2(-4.0, -432.0), -80.0, "red", 0.9]]
## The place in the gorge's west side they cut out for the big one to sit in: its middle, how far round, how high its floor is.
const NICHE := [Vector2(-112.6, -421.6), 4.7, 58.3]
const HOW := {"snow": 0.86, "cold": 0.9, "green": 0.12, "wet": 0.0, "mud": 0.0, "water": 0.0}
const FILE := "res://assets/land/monk_forest.res"
static var _land
static var _peak := PackedFloat32Array()
const CITY := preload("res://scripts/world/city_land.gd")


static func order() -> Dictionary:
	return {"form": _form, "high": 1.0, "at": BOX.get_center(), "size": BOX.size, "seed": 113, "step": 1.0, "frozen": 0.0, "wear": 0.0, "blocky": 0.6, "meets": _meets,
		"place": HOW, "climate": true, "spring": true, "snow_line": 0.0, "mist": 0.0,
		"scatter": {"pine": {"per": 0.016}, "tall pine": {"per": 0.007}, "leaning pine": {"per": 0.03}, "late leaf": {"per": 0.030, "holds": 0.2}, "thaw pine": {"per": 0.006}, "crag": false, "spire": false, "willow": false, "blossom": false, "bamboo": {"per": 0.03}, "fern": {"per": 0.5}, "bank stone": {"per": 0.10}, "cobbles": {"per": 0.35}, "flowers": {"per": 0.35}},
		"put": {"bamboo": thickets()}.merged(middling()),
		"floors": bare(), "clear": [],
		"with": [
			{"add": "lake", "shore": BATH, "level": BATH_Y, "deep": 0.95, "ragged": 0.3, "shelf": 1.2, "lip": 1.0},
			{"add": "river", "through": _flat(STREAM), "levels": STREAM.map(func(q): return [Vector2(q.x, q.z), q.y]), "wander": 0.0, "wide": 2.8, "deep": 0.55, "source": 0.9, "frozen": 0.0, "sheets": 0, "step": 0.5, "lip": 1.0, "walls": 9.0, "pool": 0.7},
			_road(STAIRS, 3.0, CUT, "stairs"), _road(STAIRS_2, 3.0, CUT, "stairs"), _road(UP_WEST, 2.6, CUT, "stairs"), _road(UP_EAST, 2.6, CUT, "stairs"), _road(DOWN, 2.2, CUT, "stairs"), _road(DOWN_2, 2.2, CUT, "stairs"),
			{"add": "streets", "ways": [[ROAD, 2.4], [ROAD_ON, 2.2]], "lanes": small_ways() + [[BESIDE, 1.2, 0.35]]},
		] + load("res://scripts/world/monk_halls.gd").yards()}


const CUT := {"lamps": 0.0, "rail": true, "flags": 0, "shrines": 0, "cairns": 0, "banks": 0, "kerb": 0.0}      # (stairs: real steps, and a rope where there's a drop)


static func _road(line: Array, wide: float, beside_: Variant, kind := "track", sheer := 4.0) -> Dictionary:
	return {"add": "road", "kind": kind, "through": _flat(line), "find": false, "wide": wide, "edge": "", "beside": beside_, "levels": line.map(func(q): return [Vector2(q.x, q.z), q.y]), "ends": [line[0].y, line[-1].y], "steep": 0.72 if kind == "stairs" else 0.32, "fills": sheer, "walls": sheer, "most_fill": 30.0, "most_cut": 30.0}
static func _flat(line: Array) -> Array: return line.map(func(p): return Vector2(p.x, p.z))


## The bamboo on the east side, with a path through it: [{"at", "size", "turn"}, ...]
static func thickets() -> Array:
	var out := []; var r := RandomNumberGenerator.new(); r.seed = 311
	for q in [[Vector2(-2.6, -440.0), 5.0, 26], [Vector2(-13.6, -443.4), 4.4, 22], [Vector2(-3.4, -451.4), 4.4, 20], [Vector2(-16.0, -448.4), 2.6, 10], [Vector2(-25.4, -440.6), 4.0, 14], [Vector2(-5.0, -433.0), 3.0, 10]]:
		for k in q[2]:
			var p: Vector2 = q[0] + Vector2(sqrt(r.randf()) * q[1], 0.0).rotated(r.randf() * TAU); var size := r.randf_range(0.85, 1.35); var turn := r.randf() * TAU
			if beside(THROUGH_BAMBOO, p).x > 1.75 + size: out.append({"at": p, "size": size, "turn": turn})
	return out


## Broad trees of the usual size, between the old ones and the pines: green where the hot water warms the ground, and in their autumn colours where it doesn't.
static func middling() -> Dictionary:
	var out := {"leafy": [], "late leaf": []}; var r := RandomNumberGenerator.new(); r.seed = 77; var stand := PackedVector2Array(); var near := bare(); var canes := thickets(); var climate = load("res://scripts/land/climate.gd"); var mid := BOX.get_center()
	for k in 900:
		var p := BOX.position + Vector2(r.randf() * BOX.size.x, r.randf() * BOX.size.y); var size := r.randf_range(0.9, 1.45); var turn := r.randf() * TAU
		if stand.size() >= 46: break
		if rim(p) < 5.0 or gorge(p).x < 2.6 or p.distance_to(NICHE[0]) < 8.0: continue
		if stand.size() and Array(stand).any(func(q): return p.distance_to(q) < 6.0): continue
		if OLD.any(func(o): return p.distance_to(o[1]) < 7.5 * float(o[4])) or near.any(func(b): return p.distance_to(b[0]) < b[1] + 1.4) or canes.any(func(b): return p.distance_to(b.at) < 2.5): continue
		var q := p - mid; if absf(_form(q + Vector2(1.5, 0), Vector2.ZERO, null) - _form(q - Vector2(1.5, 0), Vector2.ZERO, null)) + absf(_form(q + Vector2(0, 1.5), Vector2.ZERO, null) - _form(q - Vector2(0, 1.5), Vector2.ZERO, null)) > 2.6: continue
		stand.append(p); var warm: bool = climate.hot(p.x, p.y) > 0.22; out["leafy" if warm else "late leaf"].append({"at": p, "size": size, "turn": turn, "snow": 1.0 if warm else 0.22})      # (a maple still red when it's white all round it: the snow slides off)
	return out


## Where nothing should grow: [[where, how far round it], ...]
static func bare() -> Array:
	var out := []
	for q in [[ROAD, 3.6], [ROAD_ON, 3.2], [STAIRS, 2.6], [STAIRS_2, 2.6], [UP_WEST, 2.4], [UP_EAST, 2.4], [DOWN, 1.9], [DOWN_2, 1.9], [BESIDE, 1.7], [BRIDGE, 3.4]] + small_ways():
		for i in q[0].size() - 1:
			for k in 4: out.append([Vector2(q[0][i].x, q[0][i].z).lerp(Vector2(q[0][i + 1].x, q[0][i + 1].z), k / 4.0), q[1] + (0.7 if q[1] < 2.0 else 0.0)])
	for k in 7: out.append([(NICHE[0] as Vector2) + Vector2(3.0 if k else 0.0, 0.0).rotated(k * TAU / 6.0), 2.6])
	for o in OLD: out.append([o[1], 3.4 * float(o[4])]); for k in 8: out.append([(o[1] as Vector2) + Vector2(4.6 * float(o[4]), 0.0).rotated(k * TAU / 8.0), 1.7])
	for k in 6: out.append([Vector2(-7.4, -460.4).lerp(Vector2(4.0, -470.0), k / 5.0), 1.9])        # (a gap in the trees behind the bell. Something with a big tail uses it)
	for f in [YARD, HALL, UPPER, QUIET, BELL]:
		var box := Rect2(f[0], Vector2.ZERO); for p in f: box = box.expand(p)
		for i in ceili(box.size.x / 3.2): for j in ceili(box.size.y / 3.2): var p := box.position + Vector2(i + 0.5, j + 0.5) * 3.2; if _farm()._in(f, p) > 0.0: out.append([p, 2.4])
	return out + load("res://scripts/world/monk_halls.gd").plots()


static func land():
	if _land == null: _land = load(FILE).land() if ResourceLoader.exists(FILE) else planned()
	return _land


## The same, worked out from scratch (tools/land/bake_monk.gd does it, and keeps it in FILE).
static func planned(): return load("res://scripts/land/land_maker.gd").plan(order())


## The rock, the water, the moss, the snow and the trees, ready to be put up.
static func put_up() -> Node3D:
	var root: Node3D = load(FILE).build() if ResourceLoader.exists(FILE) else land().build(); root.name = "MonkLand"; return root


## What the file was made from: if this has changed since, it's out of date.
static func made_of() -> String: return (FileAccess.get_file_as_string("res://scripts/world/monk_land.gd") + str(bare()) + str(load("res://scripts/world/monk_halls.gd").yards())).md5_text()


static func ground_y(x: float, z: float) -> float: return land().height(x, z)
static func covers(x: float, z: float) -> bool: return BOX.has_point(Vector2(x, z)) and rim(Vector2(x, z)) > 1.6
static func rim(p: Vector2) -> float: return _farm()._in(EDGE, p)
static func mountain(x: float, z: float) -> float:
	if CITY._peak.is_empty() and not _peak.is_empty(): CITY._peak = _peak
	return CITY.mountain(x, z)
static func _saddle(): return load("res://scripts/world/saddle_land.gd")
static func _farm(): return load("res://scripts/world/farm_land.gd")
static func crag(far: float, p: Vector2, tall: float, deep: float) -> float: return load("res://scripts/world/jade_land.gd").crag(far, p, tall, deep)
static func lumps(p: Vector2) -> float: return load("res://scripts/world/bog_land.gd").lumps(p + Vector2(2300, 3100))
static func beside(line: Array, p: Vector2) -> Vector3: return load("res://scripts/world/canyon_land.gd").beside(line, p)


## The mountain without its small bumps: what it was before anybody lived here.
static func massif(p: Vector2) -> float:
	var sum := mountain(p.x, p.y) * 2.0; for k in 8: var a := p + Vector2(5.0, 0).rotated(k * PI / 4.0); sum += mountain(a.x, a.y)
	return sum / 10.0 + 1.3 * lumps(p * 0.07) + 0.8 * lumps(p * 0.16)


## In front of the hall's terrace wall (monk_halls.gd) the hill's as it was before they built it up: nothing of the fill shows past the stones.
static func _before_walls(p: Vector2, y: float) -> float:
	for w in load("res://scripts/world/monk_halls.gd").WALLS.slice(0, 2):
		var line: Array = w[1]
		for i in line.size() - 1:
			var a := Vector2(line[i].x, line[i].z); var b := Vector2(line[i + 1].x, line[i + 1].z); var d := (b - a).normalized(); var along := (p - a).dot(d); var out := (p - a).dot(Vector2(-d.y, d.x))
			if along < (0.0 if i == 0 else -2.0) or along > a.distance_to(b) + (0.0 if i == line.size() - 2 else 2.0) or out < -1.9 or out > 6.0: continue
			y = minf(y, lerpf(line[i].y, massif(p) + 0.2, smoothstep(-1.9, -0.7, out)) + 9.0 * smoothstep(2.4, 6.0, out))
	return y


## How far in the gorge a spot is: (how far outside its floor, how high the floor is there).
static func gorge(p: Vector2) -> Vector2:
	var best := Vector2(1e9, 0.0)
	for i in GORGE.size() - 1:
		var a := Vector2(GORGE[i].x, GORGE[i].z); var b := Vector2(GORGE[i + 1].x, GORGE[i + 1].z); var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0); var far := p.distance_to(a.lerp(b, t)) - lerpf(WIDE[i], WIDE[i + 1], t)
		if far < best.x: best = Vector2(far, lerpf(GORGE[i].y, GORGE[i + 1].y, t))
	return best


static func _form(q: Vector2, _half: Vector2, _n) -> float:
	var p := q + BOX.get_center(); var farm = _farm(); var y := massif(p); var soft := lumps(p * 0.055) * 0.6 + lumps(p * 0.15) * 0.3; var on := []
	for i in FLOORS.size():                                                 # first everything's filled up to where it has to be, and drops off round that,
		var far: float = -farm._in(FLOORS[i][1], p) + (0.0 if FLOORS[i][2] == "wall" else 1.1 * lumps(p * 0.11 + Vector2(i * 9.0, 4.0)) + 0.5 * lumps(p * 0.31)); if far > 20.0: continue
		var top: float = beside(FLOORS[i][0], p).y - SNOW + 0.10 * soft; on.append([far, top, FLOORS[i][2]]); y = maxf(y, top - (0.0 if far <= 0.0 else crag(far + 0.4, p, 24.0, 8.0) + 0.4 * far))
	for o in on:                                                            # and then it's cut down to it, and goes up behind
		y = minf(y, o[1] + (12.0 * smoothstep(0.1, 1.3, o[0]) + 26.0 * smoothstep(3.0, 12.0, o[0]) if o[2] == "wall" else 0.55 * maxf(o[0], 0.0) + crag(maxf(o[0] - 2.4, 0.0), p, 20.0, 9.0)) if o[0] > 0.0 else o[1])
	y = _before_walls(p, y)
	# what's left is woods, and those go up and down: low hills, rock coming through in steps, and each of the old ones on its own rise
	var wild := 1.0
	for o in on: wild = minf(wild, smoothstep(0.5, 9.0, o[0]))
	for w in [ROAD, ROAD_ON, STAIRS, STAIRS_2, FROM_CITY, FROM_PARK, THROUGH_BAMBOO, TO_YARD, GALLERY, TO_BATH, BATH_WEST]: wild = minf(wild, smoothstep(1.6, 7.0, beside(w, p).x))
	if wild > 0.0:
		var hill := lumps(p * 0.047 + Vector2(5.0, 11.0)); var step_ := lumps(p * 0.062 + Vector2(21.0, 3.0)) - 0.10
		y += wild * (2.6 * hill + 0.7 * lumps(p * 0.19)); if step_ > 0.0: y += wild * minf(crag(step_ * 13.0, p, 5.0, 3.0), 4.6)
	for w in [[FROM_CITY, 1.8], [FROM_PARK, 1.7], [THROUGH_BAMBOO, 1.6], [TO_YARD, 2.0], [TO_BATH, 1.7], [BATH_WEST, 1.6]]:      # no path of theirs is a ditch: the hill leans back from it
		var by := beside(w[0], p); var off: float = by.x - float(w[1]) - 0.3 + 0.5 * lumps(p * 0.21); if by.x < 9.0: y = minf(y, by.y - SNOW + (0.34 * off + 0.10 * off * off if off > 0.0 else 0.0))
	for o in OLD:
		var r := p.distance_to(o[1]) / float(o[4]); if r < 12.0: y = lerpf(y, risen(o), 1.0 - smoothstep(6.0, 12.0, r + 1.1 * lumps(p * 0.23)))
	# the gorge: down through all of it, in steps, with ledges for the ferns
	var in_ := gorge(p); var rough := 0.9 * lumps(p * 0.13) + 0.45 * lumps(p * 0.37); var far: float = in_.x + rough
	if in_.x < 16.0: y = minf(y, in_.y + (0.12 * soft if far <= 0.0 else _rise(far, p)))
	var cut := p.distance_to(NICHE[0]) - float(NICHE[1]) + 0.25 * rough; if cut < 5.0 and in_.x > -0.5: y = minf(y, float(NICHE[2]) + 9.0 * maxf(cut, 0.0))
	# past the lip it all falls away, and what falls lands in a hollow in the rock
	var out := p.distance_to(Vector2(FOOT.x, FOOT.z)) - 4.6 + 0.8 * lumps(p * 0.2); if out < 14.0: y = minf(y, FOOT.y - 0.9 + (0.0 if out <= 0.0 else _rise(out, p) * 1.25))
	for w in [[ROAD, 3.4], [ROAD_ON, 3.2]]: var by := beside(w[0], p); if by.x < w[1] + 3.0 and in_.x > 1.0: y = lerpf(by.y - SNOW, y, smoothstep(w[1], w[1] + 3.0, by.x))
	return y


## How high the rise is that one of the old trees stands on (on the level before the snow).
static func risen(o: Array) -> float:
	var p: Vector2 = o[1]
	for f in FLOORS: if _farm()._in(f[1], p) > 0.0: return beside(f[0], p).y - SNOW
	if o[0] == "gate": return beside(FROM_CITY, p).y - SNOW
	return massif(p) + 1.1 * (1.0 + 0.5 * lumps(p * 0.3))


## How far up a gorge's side it is, this far out from its floor: sheer, a ledge, sheer again.
static func _rise(far: float, p: Vector2) -> float:
	var up := 0.0; var at := 0.0; var k := 0
	while k < 5:
		var high := 3.8 + 1.8 * lumps(p * 0.05 + Vector2(k * 13.0, 7.0)); var steep := high / 4.6; var ledge := 0.25 + 1.2 * maxf(lumps(p * 0.08 + Vector2(3.0, k * 19.0)) + 0.2, 0.0)
		up += high * clampf((far - at) / steep, 0.0, 1.0) + 0.3 * clampf(far - at - steep, 0.0, ledge); at += steep + ledge; k += 1
	return up + 0.6 * far


## Level with the ground all round, and in underneath it at the very edge.
static func _meets(p: Vector2) -> Vector2:
	var far := rim(p); if far > 6.0: return Vector2.ZERO
	var y := mountain(p.x, p.y) + lerpf(-0.7, 0.04, smoothstep(0.0, 1.8, far))
	if far < -1.0:                                                                                 # (where the city or the pass has dug itself in there's no mountain left to hide under)
		if CITY.covers(p.x, p.y): y = minf(y, CITY.ground_y(p.x, p.y) - 1.2)
		elif _saddle().covers(p.x, p.y): y = minf(y, _saddle().ground_y(p.x, p.y) - 1.2)
	return Vector2(y, 1.0 - smoothstep(2.6, 6.0, far))
