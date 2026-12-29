extends RefCounted
## The farm terraces' own ground (docs/WORLD_ROUTE.md; assets/concept_atlas/carl_terrace.jpg): the sunny side of the mountain, east over the river from Lantern
## Town, with water to spare. Up in the corner lies the glacier's lake. It runs over into a gorge, which takes the water west to the falls by Casey's tavern; and
## some of it's let out into a wooden flume, which brings it down to the top of the farm. From there the stream goes down the middle of the hill, from field to
## field, past the barn and the dairy, and into Lantern Town's river. The lane goes up beside it: the gate, the dairy, over the stream, the barn, the upper
## fields, the pavilion on its knoll. A rope bridge takes you over the gorge, and a path goes on up to Cloud Dock, with a turning to the lake.
##
## The hill (hill()) is a smooth one through the heights in HILL. Inside FIELDS it's cut into steps STEP high: farm_fields.gd stands a stone wall along each.
## Set into the old land like the towns (terrain.gd, SET_IN). All in the world's own metres.

const BOX := Rect2(36, -52, 88, 114)
## The outline. On the west it goes in under Lantern Town's edge.
const EDGE := [Vector2(43.0, -48.2), Vector2(66.0, -48.2), Vector2(78.0, -45.0), Vector2(90.0, -42.6), Vector2(101.0, -42.6), Vector2(112.0, -43.4), Vector2(122.4, -38.0), Vector2(122.4, -20.0), Vector2(118.0, -6.0), Vector2(112.6, 2.0), Vector2(110.4, 20.0), Vector2(109.0, 42.0), Vector2(103.0, 55.0), Vector2(84.0, 60.0),
	Vector2(64.0, 60.4), Vector2(51.0, 57.0), Vector2(43.2, 53.2), Vector2(38.9, 49.4), Vector2(38.9, 18.4), Vector2(40.4, 12.2), Vector2(43.2, 6.9), Vector2(47.1, 1.2), Vector2(47.1, -5.6), Vector2(41.6, -5.4), Vector2(37.8, -11.0), Vector2(37.5, -32.4), Vector2(42.0, -38.2)]
const STEP := 1.5                                 # from one field up to the next
const LAKE := 32.3                                # the glacier's lake
const DAIRY := [Vector2(54.0, 23.2), Vector2(15.0, 11.0), 6.0]                 # the yards: where, how big, how high
const BARN := [Vector2(72.5, 44.4), Vector2(17.0, 13.0), 10.5]
const TOP := [Vector2(78.0, 10.6), Vector2(11.0, 8.4), 21.0]
const LOW := [Vector2(51.4, 45.8), Vector2(10.0, 9.0), 6.0]                     # a house by the bottom fields,
const HIGH := [Vector2(94.8, 32.4), Vector2(9.6, 9.4), 15.0]                    # and one up by the lane
const STEADS := [DAIRY, BARN, TOP, LOW, HIGH]
const KNOLL := [Vector2(69.4, 4.2), Vector2(9.0, 7.6), 26.0]                   # the pavilion, and this end of the rope bridge
const LANDING := [Vector2(63.6, -18.4), Vector2(5.6, 5.0), 26.6]               # and the other end
const LOOKOUT := [Vector2(85.4, -26.0), Vector2(9.6, 8.6), 33.1]               # by the lake
const YARDS := [DAIRY, BARN, TOP, LOW, HIGH, KNOLL, LANDING, LOOKOUT]
const STREAM := [Vector2(88.4, 13.2), Vector2(83.0, 17.8), Vector2(76.4, 21.6), Vector2(71.0, 27.0), Vector2(65.0, 31.4), Vector2(58.0, 33.6), Vector2(50.0, 36.4), Vector2(43.0, 38.2), Vector2(39.4, 39.4)]
const GORGE := [Vector2(94.0, -17.6), Vector2(89.0, -14.6), Vector2(85.0, -11.4), Vector2(79.6, -7.2), Vector2(72.0, -6.6), Vector2(64.0, -7.6), Vector2(56.0, -7.6), Vector2(50.0, -6.8), Vector2(46.0, -6.2)]
const LANE := [Vector2(40.2, 26.6), Vector2(47.4, 27.4), Vector2(54.6, 30.0), Vector2(60.2, 30.2), Vector2(62.6, 34.0), Vector2(62.0, 39.0), Vector2(64.6, 42.0)]
## Cross below the upper cataract. The old diagonal put the upstream lip through
## the timber deck even though its centreline was above the downstream water.
## These waypoints retain the exact barn/top-yard endpoints and the same wood span.
const LANE_UP := [Vector2(80.6, 41.6), Vector2(85.4, 37.6), Vector2(88.6, 31.6), Vector2(87.8, 25.4), Vector2(84.0, 22.0), Vector2(80.0, 18.5), Vector2(80.5, 14.0), Vector2(82.8, 13.0)]
const LEAT := [Vector2(97.6, -13.8), Vector2(94.8, -8.6), Vector2(92.2, -3.6)]
const LOW_WAY := [Vector2(39.8, 47.0), Vector2(43.2, 46.6), Vector2(46.2, 45.9)]
const CLIFF_PATH := [Vector2(62.4, -20.8), Vector2(58.0, -25.0), Vector2(55.4, -31.0), Vector2(57.0, -37.2), Vector2(54.0, -43.0), Vector2(52.5, -47.6)]
const LAKE_PATH := [Vector2(57.0, -37.0), Vector2(64.0, -35.4), Vector2(72.0, -33.4), Vector2(78.4, -29.6), Vector2(81.4, -27.4)]
const SHORE := [Vector2(91.0, -23.4), Vector2(92.6, -29.6), Vector2(99.0, -33.0), Vector2(107.0, -32.4), Vector2(113.6, -28.6), Vector2(115.4, -20.4), Vector2(111.0, -12.6), Vector2(103.6, -10.0), Vector2(96.0, -11.0), Vector2(91.4, -15.4)]
## Where it's cut into steps.
const FIELDS := [Vector2(43.6, 30.0), Vector2(43.6, 50.6), Vector2(52.0, 54.4), Vector2(66.0, 57.0), Vector2(84.0, 56.4), Vector2(100.0, 51.6), Vector2(105.4, 41.0), Vector2(106.0, 22.0), Vector2(101.0, 12.0), Vector2(90.0, 9.4), Vector2(84.4, 9.0), Vector2(82.0, 17.0), Vector2(77.4, 21.4), Vector2(70.4, 25.6), Vector2(62.8, 27.4), Vector2(62.6, 16.2), Vector2(47.4, 14.8), Vector2(43.8, 19.6)]
## How the hill lies: [x, z, how high]. (The yards count too.)
const HILL := [[42, 20, 4.4], [42, 27, 3.1], [42, 34, 2.9], [42, 41, 3.1], [42, 47, 4.6], [45, 53, 6.4], [50, 13, 6.4], [60, 13, 9.0], [66, 16, 11.4], [72, 14.5, 16.4], [50, 36.4, 4.2], [58, 33.6, 6.6], [65, 31.4, 9.0], [71, 27, 12.0], [76.4, 21.6, 15.2], [83, 17.8, 18.8], [88.4, 13.2, 21.4],
	[52, 46, 6.0], [58, 52, 8.6], [68, 57, 11.6], [80, 56, 11.8], [92, 54, 13.6], [85.4, 37.6, 13.8], [88.6, 31.6, 15.6], [93, 44, 14.0], [104, 48, 17.4], [106, 36, 19.0], [98, 30, 17.8], [96, 20, 20.6], [106, 14, 24.0], [98, 8, 26.0], [110, 4, 31.0]]

static var _land
static var _bend := PackedFloat64Array()          # the hill's own numbers
static var _knots := PackedVector2Array()
static var old: Callable


static func order() -> Dictionary:
	var flats := []
	for i in YARDS.size(): var y: Array = YARDS[i]; flats.append({"add": "flat", "at": y[0], "size": y[1], "level": y[2], "trodden": 0.5, "cut": 3.0, "fill": 2.0, "turn_at": 31 + i})
	return {"form": _form, "high": 1.0, "at": BOX.get_center(), "size": BOX.size, "seed": 71, "step": 1.0, "wear": 0.0, "blocky": 0.5, "meets": _meets,
		"climate": true, "place": {"snow": 0.09, "cold": 0.35, "green": 0.85, "wet": 0.2, "mud": 0.22, "water": 0.4}, "stone": Color(0.98, 0.98, 0.97), "snow_line": 0.60, "mist": 0.0,
		"scatter": {"pine": {"per": 0.012}, "tall pine": {"per": 0.004}, "blossom": {"per": 0.010}, "crag": false, "spire": false, "willow": false, "bamboo": {"per": 0.01}},
		"floors": bare(), "with": flats + [
			{"add": "fields", "hill": hill, "share": field, "box": Rect2(43, 9, 64, 49), "step": STEP},
			{"add": "lake", "shore": SHORE, "level": LAKE, "deep": 3.4, "ragged": 1.0, "shelf": 6.0},
			{"add": "river", "through": GORGE, "wander": 0.5, "wide": 5.0, "deep": 1.1, "source": 0.8, "frozen": 0.35, "step": 0.6, "levels": [[Vector2(94.0, -17.6), LAKE - 0.12], [Vector2(85.6, -11.9), 20.7], [Vector2(72.0, -6.6), 20.0], [Vector2(58.0, -7.6), 19.3], [Vector2(46.0, -6.2), 18.6]]},
			{"add": "river", "through": STREAM, "wander": 0.3, "wide": 2.6, "deep": 0.7, "source": 0.8, "step": 0.5, "sheets": 0, "levels": [[Vector2(88.4, 13.2), 20.9], [Vector2(83.0, 17.8), 18.2], [Vector2(76.4, 21.6), 14.6], [Vector2(71.0, 27.0), 11.4], [Vector2(65.0, 31.4), 8.3], [Vector2(58.0, 33.6), 5.9], [Vector2(50.0, 36.4), 3.4], [Vector2(43.0, 38.2), 1.9]]},
			{"add": "river", "through": LEAT, "wander": 0.0, "wide": 1.5, "deep": 0.45, "source": 0.9, "step": 0.5, "sheets": 0, "levels": [[LEAT[0], LAKE - 0.02], [LEAT[1], LAKE - 0.12], [LEAT[2], LAKE - 0.40]]},      # (the ditch from the lake to the flume, through the rim)
			{"add": "road", "kind": "track", "through": LANE, "find": false, "wide": 3.4, "edge": "", "beside": {"lamps": 9.0, "rail": false, "flags": 0, "shrines": 0, "cairns": 0, "banks": 0}, "bridge": "wood", "steep": 0.36, "ends": [3.1, BARN[2]]},
			{"add": "road", "kind": "track", "through": LANE_UP, "find": false, "wide": 3.0, "edge": "", "beside": {"lamps": 10.0, "rail": false, "flags": 1, "shrines": 0, "cairns": 0, "banks": 0}, "bridge": "wood", "steep": 0.40, "fills": 1.6, "ends": [BARN[2], TOP[2]]},
			{"add": "road", "kind": "track", "through": LOW_WAY, "find": false, "wide": 2.6, "edge": "", "beside": false, "steep": 0.4, "ends": [4.6, LOW[2]]},
			{"add": "road", "kind": "stairs", "through": [Vector2(76.0, 9.0), Vector2(74.4, 7.0), Vector2(72.0, 5.4)], "find": false, "wide": 2.8, "edge": "", "beside": false, "ends": [TOP[2], KNOLL[2]], "steep": 0.9, "fills": 3.2},
			{"add": "road", "kind": "track", "through": CLIFF_PATH, "find": false, "wide": 3.4, "edge": "rope", "beside": {"lamps": 9.0, "rail": false, "flags": 2, "shrines": 1, "cairns": 1, "banks": 1}, "steep": 0.32, "fills": 2.4, "ends": [LANDING[2], 32.0]},
			{"add": "road", "kind": "track", "through": LAKE_PATH, "find": false, "wide": 2.6, "edge": "", "beside": {"lamps": 10.0, "rail": false, "flags": 1, "shrines": 0, "cairns": 1, "banks": 1}, "steep": 0.32, "fills": 1.8, "ends": [null, LOOKOUT[2]]},
		]}


## Where nothing should grow: on the yards and in the fields (they've their own). [[where, how far round it], ...]
static func bare() -> Array:
	var out := []
	for y in YARDS: for i in 4: for j in 4: out.append([y[0] + y[1] * Vector2(i - 1.5, j - 1.5) * 0.25, maxf(y[1].x, y[1].y) / 7.0 + 0.4])
	return out


static func land():
	if _land == null: _land = load("res://scripts/land/land_maker.gd").plan(order())
	return _land


static func ground_y(x: float, z: float) -> float: return land().height(x, z)
static func covers(x: float, z: float) -> bool: return BOX.has_point(Vector2(x, z)) and rim(Vector2(x, z)) > 1.6


## How far it is from the edge of our land, going in (under nought: outside it).
static func rim(p: Vector2) -> float: return _in(EDGE, p)


static func _in(line: Array, p: Vector2) -> float:
	var near := INF; var inside := false; var b: Vector2 = line[-1]
	for a: Vector2 in line:
		near = minf(near, p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p, a, b)))
		if (a.y > p.y) != (b.y > p.y) and p.x < (b.x - a.x) * (p.y - a.y) / (b.y - a.y) + a.x: inside = not inside
		b = a
	return sqrt(near) if inside else -sqrt(near)


static func _along(line: Array, p: Vector2) -> float:
	var near := INF
	for i in line.size() - 1: near = minf(near, p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1])))
	return sqrt(near)


static func _yard(y: Array, p: Vector2) -> float: return ((p - y[0]).abs() - y[1] * 0.5).max(Vector2.ZERO).length()


## The smooth hill through everything in HILL (a thin plate bent through its points).
static func hill(p: Vector2) -> float:
	if _knots.is_empty(): _fit()
	var n := _knots.size(); var y: float = _bend[n] + _bend[n + 1] * p.x + _bend[n + 2] * p.y
	for i in n: var q := p.distance_squared_to(_knots[i]); if q > 0.0001: y += _bend[i] * q * log(q)
	for yard in STEADS: var far := _yard(yard, p); if far < 9.0: y = clampf(y, yard[2] + 0.35 - far * 0.42, yard[2] + 0.35 + far * 0.42)      # (the yards are steps like the others, and the fields go round them)
	return y


static func _fit() -> void:
	var knots := PackedVector2Array(); var want := PackedFloat64Array()
	for q in HILL: knots.append(Vector2(q[0], q[1])); want.append(q[2])
	for y in [DAIRY, BARN, TOP]: for i in [-1.0, 1.0]: for j in [-1.0, 1.0]: knots.append(y[0] + y[1] * Vector2(i, j) * 0.42); want.append(y[2])
	var n := knots.size(); var m := n + 3; var a := []
	for i in m:
		var row := PackedFloat64Array(); row.resize(m + 1)
		if i < n:
			for j in n: var q := knots[i].distance_squared_to(knots[j]); row[j] = q * log(q) if q > 0.0001 else 0.0
			row[i] += 6.0; row[n] = 1.0; row[n + 1] = knots[i].x; row[n + 2] = knots[i].y; row[m] = want[i]      # (the 6: it needn't go through them to the centimetre)
		else: for j in n: row[j] = 1.0 if i == n else knots[j].x if i == n + 1 else knots[j].y
		a.append(row)
	for i in m:
		var best := i; for k in range(i + 1, m): if absf(a[k][i]) > absf(a[best][i]): best = k
		var t = a[i]; a[i] = a[best]; a[best] = t; var top: PackedFloat64Array = a[i]
		for k in m:
			if k == i: continue
			var row: PackedFloat64Array = a[k]; var by := row[i] / top[i]
			if by != 0.0: for j in range(i, m + 1): row[j] -= by * top[j]
			a[k] = row
	_bend.resize(m); for i in m: _bend[i] = a[i][m] / a[i][i]
	_knots = knots


## How much of a field it is here, 0..1: not on the lane, the yards or by the water.
static func field(p: Vector2) -> float:
	var far := _in(FIELDS, p)
	if far <= 0.0: return 0.0
	far = minf(far, minf(_along(STREAM, p) - 3.4, minf(minf(_along(LANE, p), _along(LANE_UP, p)), _along(LOW_WAY, p) + 0.5) - 2.7))
	for y in STEADS: far = minf(far, _yard(y, p) - 0.1)
	return clampf(far / 1.2, 0.0, 1.0)


## The bare land.
static func _form(q: Vector2, _half: Vector2, _n) -> float:
	var p := q + BOX.get_center(); var x := p.x; var z := p.y; var soft := lumps(p * 0.05) * 0.6 + lumps(p * 0.14) * 0.3; var y := hill(p) if z > -4.0 else 24.0; var f := field(p)
	y += soft * lerpf(smoothstep(0.0, 3.0, -_in(FIELDS, p)), 0.3, f)
	# north of it the mountain: up a sunny cliff to the edge of the gorge, and on the other side of that to the lake
	var high := _heights(p) + soft * 1.4; var foot := 10.6 + 1.6 * lumps(Vector2(x * 0.09, 3.0)) - 0.16 * maxf(x - 60.0, 0.0) + 0.9 * maxf(x - 84.0, 0.0) * smoothstep(84.0, 88.0, x) - 6.0 * smoothstep(52.0, 47.0, x)
	var wall := foot - z; var share := clampf(crag(wall, p, 1.0, 7.0), 0.0, 1.0) if x < 86.0 else smoothstep(-2.0, 20.0, wall + 4.0)
	if wall > -5.0: y = lerpf(y, maxf(high, y), share)
	return y


## The land round the gorge and the lake, without them in it.
static func _heights(p: Vector2) -> float:
	var x := p.x; var z := p.y
	var south: float = lerpf(20.4, 26.0, smoothstep(50.0, 65.0, x)) + 5.4 * smoothstep(82.0, 94.0, x) + 0.16 * maxf(x - 94.0, 0.0)
	var north: float = lerpf(27.0, 32.6, smoothstep(-20.0, -36.0, z)) + (32.9 - lerpf(27.0, 32.6, smoothstep(-20.0, -36.0, z))) * smoothstep(66.0, 80.0, x)
	var y := lerpf(south, north, smoothstep(-4.0, -12.0, z))
	y -= 6.0 * smoothstep(52.0, 43.0, x) * smoothstep(-24.0, -12.0, z)          # (it opens to the west: there's the town, down there)
	var back := maxf(-37.0 - z + 0.10 * (x - 90.0) + 2.0 * lumps(Vector2(x * 0.07, 21.0)), maxf(x - 116.0, 0.0) + 2.0 * lumps(Vector2(z * 0.07, 25.0)) - 1.0) if x > 86.0 else -9.0
	return y + (crag(back, p, 15.0, 7.0) if back > -5.0 else 0.0)


static func crag(far: float, p: Vector2, tall: float, deep: float) -> float: return load("res://scripts/world/jade_land.gd").crag(far, p, tall, deep)
static func lumps(p: Vector2) -> float: return load("res://scripts/world/bog_land.gd").lumps(p + Vector2(300, 700))


## Level with the land all round, and in underneath it at the very edge.
static func _meets(p: Vector2) -> Vector2:
	var far := rim(p)
	if far > 6.4: return Vector2.ZERO
	var town = load("res://scripts/world/lantern_land.gd"); var in_town: float = town.rim(p); var by_town := smoothstep(-6.0, -2.0, in_town); var next := 0.0; var share := 1.0 - smoothstep(lerpf(3.1, 1.9, by_town), lerpf(6.4, 4.2, by_town), far)
	if load("res://scripts/world/dock_land.gd").rim(p) > -2.0: return Vector2(INF, lerpf(0.7, -0.04, smoothstep(0.0, 1.8, far)) if far > 0.0 else 0.7)                # (Cloud Dock's ground comes to meet this one, crest and all: only one of two neighbours may give way)
	if in_town > -0.1 and town.BOX.has_point(p):                            # (as high as its edge is meant to be: it goes under a bit there itself)
		var q := Vector2(minf(p.x, 49.2), p.y); next = town.ground_y(q.x, q.y) - lerpf(-0.7, 0.04, smoothstep(0.0, 1.8, town.rim(q))) + 0.4 * smoothstep(48.4, 49.3, p.x)
		if p.x > 47.0: share = maxf(share, smoothstep(-0.1, 0.8, in_town))      # (its mesh stops short of its box there, so we've to be over it by the time it does)
	elif old.is_valid(): next = old.call(p.x, p.y)
	else: return Vector2.ZERO
	return Vector2(next + lerpf(-0.7, 0.04, smoothstep(0.0, 1.8, far)), share)
