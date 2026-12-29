extends RefCounted
## The Ice Canyon's ground, from the terrace over Lantern Town to Summit Camp (docs/ice-canyon.md; assets/concept_atlas/chasm_settlements.jpg). The terrace lies under
## a cliff, with a path up it for everybody; on top there's a hollow full of snow, with two little caves in its sides. From there a crooked slot goes through the
## mountain (its walls of ice are models: tools/land/sculpt_canyon.py), out onto a ledge over the chasm. The needle that stands in the chasm is a model too. Beyond
## it are the yurts' terraces, and the way winds on up to Summit Camp. Set into the old land like the towns (terrain.gd, SET_IN); the lower slopes come to meet it.

const BOX := Rect2(-47, -198, 95, 175)
## The outline. It goes in under the town's edge in the south and Cloud Dock's in the east.
const EDGE := [Vector2(-17.4, -23.4), Vector2(-10.2, -24.2), Vector2(15.8, -24.2), Vector2(16.0, -31.2), Vector2(23.4, -31.2), Vector2(24.4, -40.0), Vector2(26.6, -51.0), Vector2(23.9, -58.4), Vector2(23.1, -74.0), Vector2(25.2, -87.6), Vector2(35.0, -91.5), Vector2(46.0, -92.4), Vector2(46.0, -146.0),
	Vector2(36.0, -152.0), Vector2(27.0, -160.0), Vector2(25.0, -178.0), Vector2(23.0, -196.0), Vector2(-22.0, -196.0), Vector2(-25.0, -176.0), Vector2(-27.0, -160.0), Vector2(-44.6, -156.0), Vector2(-45.0, -104.0), Vector2(-30.0, -98.0), Vector2(-27.0, -76.0), Vector2(-27.6, -50.0), Vector2(-24.0, -44.0), Vector2(-24.0, -34.0)]
const LOW := 2.4                      # the terrace,
const HIGH := 8.4                     # the hollow, the canyon and both sides of the chasm,
const CAMP := 13.0                    # and Summit Camp
## What's level: [how high, the outline, how high the rock round it stands, how far back that takes it]
const FLOORS := [
	[LOW, [Vector2(-15.6, -18.0), Vector2(15.6, -18.0), Vector2(15.6, -39.6), Vector2(10.0, -43.6), Vector2(1.0, -44.4), Vector2(-8.0, -44.2), Vector2(-14.6, -43.0), Vector2(-15.8, -36.0)], 24.0, 7.0],
	[HIGH, [Vector2(-15.0, -41.6), Vector2(12.6, -41.6), Vector2(14.4, -47.0), Vector2(12.6, -53.0), Vector2(10.4, -57.0), Vector2(9.6, -63.0), Vector2(6.6, -69.0), Vector2(0.0, -71.0), Vector2(-6.4, -69.4), Vector2(-11.6, -65.4), Vector2(-14.6, -60.0), Vector2(-16.4, -52.0)], 24.0, 8.0],
	[HIGH, [Vector2(-16.6, -101.8), Vector2(-7.0, -100.4), Vector2(6.0, -100.4), Vector2(13.0, -101.4), Vector2(15.4, -106.0), Vector2(15.4, -118.0), Vector2(-24.0, -118.0), Vector2(-21.0, -108.0)], 24.0, 9.0],
	[10.0, [Vector2(14.6, -99.4), Vector2(18.0, -96.8), Vector2(29.4, -96.4), Vector2(33.0, -99.6), Vector2(33.0, -116.0), Vector2(14.6, -116.0)], 21.0, 9.0],
	[HIGH, [Vector2(-14.4, -128.0), Vector2(14.6, -120.0), Vector2(15.6, -134.0), Vector2(13.4, -144.0), Vector2(8.0, -150.4), Vector2(-4.0, -150.8), Vector2(-14.0, -148.0)], 22.0, 9.0],
	[10.2, [Vector2(-13.6, -128.0), Vector2(-13.6, -149.4), Vector2(-20.0, -152.6), Vector2(-28.0, -151.6), Vector2(-28.0, -128.0)], 17.0, 9.0],
	[12.6, [Vector2(-27.4, -128.0), Vector2(-27.4, -150.6), Vector2(-34.0, -151.6), Vector2(-39.6, -147.0), Vector2(-40.6, -128.0)], 12.0, 9.0],
	[CAMP, [Vector2(-12.4, -168.6), Vector2(-4.4, -166.8), Vector2(3.4, -167.0), Vector2(12.4, -167.4), Vector2(14.4, -176.0), Vector2(12.8, -185.8), Vector2(6.6, -190.6), Vector2(5.4, -204.0), Vector2(-3.6, -204.0), Vector2(-4.8, -191.0), Vector2(-12.4, -186.6), Vector2(-14.2, -177.0)], 17.0, 8.0]]
const SNOW := 0.36                    # (as deep as it lies on the level: works.gd puts it on top afterwards)
## The slot through the mountain. Its walls of ice stand inside this, about three metres off the line either way.
const SLOT := [Vector2(-0.6, -67.0), Vector2(1.6, -72.0), Vector2(4.2, -77.0), Vector2(4.0, -82.4), Vector2(0.6, -87.6), Vector2(-3.4, -92.4), Vector2(-3.8, -97.6), Vector2(-1.4, -103.0)]
const ROOMS := [[Vector2(14.2, -60.4), 2.9, Vector2(10.4, -57.0)], [Vector2(-19.4, -58.2), 2.9, Vector2(-14.6, -56.6)]]        # the two caves: middle, how far round, the way in
const CHASM := [Vector2(-60.0, -117.0), Vector2(-44.0, -114.6), Vector2(-32.0, -112.4), Vector2(-20.0, -111.2), Vector2(-11.0, -111.4), Vector2(-2.0, -111.8), Vector2(6.0, -112.0), Vector2(13.0, -112.0), Vector2(20.0, -112.6), Vector2(28.0, -111.6), Vector2(33.6, -107.4), Vector2(37.6, -99.0), Vector2(41.0, -90.0), Vector2(60.0, -86.0),
	Vector2(62.0, -146.0), Vector2(46.0, -139.6), Vector2(34.0, -134.6), Vector2(24.0, -131.4), Vector2(15.6, -127.0), Vector2(10.0, -125.0), Vector2(5.0, -125.4), Vector2(0.6, -129.4), Vector2(-3.0, -135.4), Vector2(-8.0, -137.6), Vector2(-16.0, -136.8), Vector2(-26.0, -135.6), Vector2(-36.0, -134.4), Vector2(-44.0, -132.4), Vector2(-60.0, -131.0)]
const PATH := [Vector3(14.0, 2.4, -39.0), Vector3(9.0, 3.4, -41.2), Vector3(2.0, 5.2, -42.0), Vector3(-6.0, 7.2, -42.2), Vector3(-10.8, 8.4, -43.4), Vector3(-12.0, 8.4, -46.4)]          # up the cliff
const PERCH := [Vector3(-13.6, 8.4, -46.6), Vector3(-17.6, 8.9, -43.6), Vector3(-19.4, 10.0, -38.0), Vector3(-18.4, 11.2, -33.0), Vector3(-17.4, 11.6, -30.6)]                    # and on round to the lookout over the town
const CLIMB := [Vector3(1.0, 8.4, -147.0), Vector3(5.6, 9.2, -152.6), Vector3(6.4, 10.4, -157.8), Vector3(2.2, 11.8, -162.4), Vector3(-0.6, 13.0, -168.0)]
const STREAM := [Vector2(6.8, -74.8), Vector2(5.2, -78.2), Vector2(4.8, -82.4), Vector2(1.2, -88.0), Vector2(-3.0, -92.4), Vector2(-3.4, -97.6), Vector2(-1.6, -103.0), Vector2(1.6, -107.6), Vector2(2.4, -113.0)]            # frozen right through
const GATE := Vector3(0.6, 8.4, -87.6)                       # where the ice bars the way,
const THROUGH := Vector2(-0.595, -0.804)                    # and which way that goes
const LIP := -111.9                                         # the chasm's edge, where the stream goes over

static var _land
static var old: Callable


static func order() -> Dictionary:
	return {"form": _form, "high": 1.0, "at": BOX.get_center(), "size": BOX.size, "seed": 61, "step": 1.0, "wear": 0.0, "blocky": 0.5, "meets": _meets,
		"place": {"snow": 0.86, "cold": 0.95, "green": 0.12, "wet": 0.0, "mud": 0.0, "water": 0.0}, "snow_line": 0.0, "mist": 0.0,
		"scatter": {"pine": {"per": 0.016}, "tall pine": {"per": 0.005}, "crag": false, "spire": false, "willow": false, "blossom": false, "bamboo": false, "fern": false, "reeds": false},
		"floors": bare(), "with": [
			{"add": "road", "kind": "track", "through": _flat(PATH), "find": false, "wide": 3.0, "edge": "", "beside": false, "ends": [LOW, HIGH], "steep": 0.4, "fills": 4.0},
			{"add": "road", "kind": "track", "through": _flat(PERCH), "find": false, "wide": 2.4, "edge": "", "beside": false, "ends": [HIGH, 11.6], "steep": 0.4, "fills": 4.0},
			{"add": "road", "kind": "track", "through": _flat(CLIMB), "find": false, "wide": 3.8, "edge": "", "beside": false, "ends": [HIGH, CAMP], "steep": 0.4, "fills": 3.0},
		]}


static func _flat(line: Array) -> Array: return line.map(func(p): return Vector2(p.x, p.z))


## Where nothing should grow: [[where, how far round it], ...]
static func bare() -> Array:
	var out := []
	for line in [_flat(PATH), _flat(PERCH), _flat(CLIMB), SLOT]:
		var far := 6.5 if line == SLOT else 2.6
		for i in line.size() - 1: for k in 4: out.append([(line[i] as Vector2).lerp(line[i + 1], k / 4.0), far])
	for q in ROOMS: out.append([q[0], q[1] + 1.6]); out.append([q[2], 2.6])
	return out


static func land():
	if _land == null: _land = load("res://scripts/land/land_maker.gd").plan(order())
	return _land


static func ground_y(x: float, z: float) -> float: return land().height(x, z)
static func covers(x: float, z: float) -> bool: return BOX.has_point(Vector2(x, z)) and rim(Vector2(x, z)) > 1.6
static func rim(p: Vector2) -> float: return _farm()._in(EDGE, p)
static func _farm(): return load("res://scripts/world/farm_land.gd")
static func crag(far: float, p: Vector2, tall: float, deep: float) -> float: return load("res://scripts/world/jade_land.gd").crag(far, p, tall, deep)
static func lumps(p: Vector2) -> float: return load("res://scripts/world/bog_land.gd").lumps(p + Vector2(1300, 500))


## Down there a player's lost: where the fall ends (valley.gd, fall_limit).
static func lost(at: Vector3) -> bool: return at.y < 1.0 and at.x > -46.0 and at.x < 46.0 and at.z < -100.0 and at.z > -146.0


## [how far off a line of points it is, how high the line is there, which side of it]
static func beside(line: Array, p: Vector2) -> Vector3:
	var near := INF; var out := Vector3(INF, 0, 0)
	for i in line.size() - 1:
		var a := Vector2(line[i].x, line[i].z); var b := Vector2(line[i + 1].x, line[i + 1].z); var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0); var d := p.distance_squared_to(a.lerp(b, t))
		if d < near: near = d; out = Vector3(sqrt(d), lerpf(line[i].y, line[i + 1].y, t), signf((b - a).cross(p - a)))
	return out


static func _box(line: Array) -> Rect2:
	var r := Rect2(line[0], Vector2.ZERO)
	for q: Vector2 in line: r = r.expand(q)
	return r


## How high the mountain is that all this is cut out of.
static func massif(p: Vector2) -> float:
	var y := 33.0 + 5.0 * lumps(p * 0.028) + 1.6 * lumps(p * 0.09); y -= 0.85 * maxf(-19.0 - p.x, 0.0) + 0.6 * maxf(p.x - 30.0, 0.0) * smoothstep(-96.0, -104.0, p.y)
	if p.y < -100.0: y -= 5.0 * smoothstep(-126.0, -140.0, p.y)
	return y


static var _boxes := []


static func _form(q: Vector2, _half: Vector2, _n) -> float:
	var p := q + BOX.get_center(); var farm = _farm(); var y := massif(p); var soft := lumps(p * 0.055) * 0.6 + lumps(p * 0.15) * 0.3
	if _boxes.is_empty(): for f in FLOORS: _boxes.append(_box(f[1]).grow(f[3] + 6.0))
	for i in FLOORS.size():
		if not _boxes[i].has_point(p): continue
		var f: Array = FLOORS[i]; var far: float = -farm._in(f[1], p); var bed: float = f[0] - SNOW + soft * (0.42 if far < -1.0 else 0.42 * smoothstep(1.0, -1.0, far))
		if i == 0 and p.y < -38.0 and absf(p.x) < 15.0: y = minf(y, bed + 13.0 * smoothstep(-0.35 + 0.25 * soft, 1.35 + 0.25 * soft, far))         # (the cliff: sheer)
		elif far < f[3] + 6.0: y = minf(y, bed + crag(far, p, f[2], f[3]))
	var slot: float = farm._along(SLOT, p); if slot < 18.0: y = minf(y, HIGH - SNOW + 0.10 * soft + crag(slot - 6.4, p, 25.0, 7.0))
	for m in ROOMS: var far := minf(p.distance_to(m[0]) - m[1], Geometry2D.get_closest_point_to_segment(p, m[0], m[2]).distance_to(p) - 1.9); if far < 6.0: y = minf(y, HIGH + 9.0 * smoothstep(-0.2, 1.4, far) + 3.0 * maxf(far - 1.4, 0.0))
	y = _paths(p, y)
	# the chasm
	var into: float = farm._in(CHASM, p)
	if into > -4.0:
		var down := bed(p.x) + 2.0 * lumps(p * 0.07); var deep := lerpf(7.6, 11.0, smoothstep(-0.3, 0.5, lumps(p * 0.03 + Vector2(17, 3)))); y = minf(y, down + crag(deep - into, p, maxf(y - down, 1.0), deep) + 0.25 * maxf(-into, 0.0)) if into > -1.0 else y
	return y


## The ways cut in the rock: level across, sheer over them, and falling away on the outside.
static func _paths(p: Vector2, y: float) -> float:
	for q in [[PATH, 1.9, true], [PERCH, 1.7, true], [CLIMB, 3.4, false]]:
		var by := beside(q[0], p); if by.x > 14.0: continue
		var off := maxf(by.x - q[1] - 0.25 * lumps(p * 0.2), 0.0)
		if q[2]: y = clampf(y, by.y - 5.5 * off, by.y + 6.5 * off)
		else: y = minf(y, by.y + crag(off, p, 17.0, 7.0))
	# the lookout's own rock
	var far := p.distance_to(Vector2(-17.6, -30.4)) - 2.9 - 0.4 * lumps(p * 0.2); return clampf(y, 11.6 - 5.5 * maxf(far, 0.0), 11.6 + 6.5 * maxf(far, 0.0)) if far < 3.0 else y


## How deep the chasm is here (tools/land/sculpt_lower.py goes on from this).
static func bed(x: float) -> float: return farm_of([[-46, -12], [-34, -22], [-20, -35], [0, -40], [22, -39], [44, -36]], x)
static func farm_of(line: Array, x: float) -> float: return load("res://scripts/world/dock_land.gd")._of(line, x)


## Level with the town in the south and Cloud Dock in the east, in underneath both at the very edge. Everywhere else the slopes come to us.
static func _meets(p: Vector2) -> Vector2:
	var far := rim(p); var sink := lerpf(-0.7, 0.04, smoothstep(0.0, 1.8, far)); var next := 0.0; var share := 0.0
	for path in ["res://scripts/world/lantern_land.gd", "res://scripts/world/dock_land.gd"]:
		var them = load(path); if not them.BOX.has_point(p): continue
		var in_: float = them.rim(p); if in_ <= -2.6: continue
		var much := smoothstep(-2.6, -0.3, in_); next += much * (them.ground_y(p.x, p.y) - lerpf(-0.7, 0.04, smoothstep(0.0, 1.8, in_)) + sink); share += much
	if share > 0.001: return Vector2(next / share, minf(share, 1.0))
	# what has to be exact, snow or no snow: the bed of the stream, for what's in it is ice, and that's a model; and the floors of the caves
	if p.y < -72.0 and p.y > LIP + 1.0: var off: float = _farm()._along(STREAM, p); if off < 3.6: return Vector2(HIGH + 0.05 - 0.42 * smoothstep(2.2, 1.4, off), smoothstep(3.6, 2.2, off))
	for m in ROOMS: var past := p.distance_to(m[0]); if past < m[1] + 0.2: return Vector2(HIGH + 0.03, smoothstep(m[1] + 0.2, m[1] - 1.0, past))
	return Vector2(INF, lerpf(0.7, -0.04, smoothstep(0.0, 1.8, far))) if far < 1.8 else Vector2.ZERO
