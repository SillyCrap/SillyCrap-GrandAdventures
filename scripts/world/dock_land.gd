extends RefCounted
## Cloud Dock's own ground (docs/cloud-dock.md; assets/concept_atlas/cloud_dock.jpg): a shelf of the mountain over a gorge full of cloud. The cliff path from the farm
## comes in on the south side. From the yard steps go up to the hall's terrace, with a spring falling down the rock beside it. The stream runs from its pool round
## the terrace and over the edge, under the plank bridge; a stone bridge goes over it to the headland, where the lookout stands. East of the yard the cliff has
## a ledge cut in it, lower down: the rats' freight side, with the boardwalk overhead. The boardwalk goes on along the cliff, under the old shrine, to the rope bridge.
## The shrine's hidden path (props/medusa_shrine.gd, TRAIL) keeps its place and its heights. Set into the old land like the towns (terrain.gd, SET_IN).

const BOX := Rect2(18, -104, 136, 70)
## The outline. On the south it goes in under the farm's edge.
const EDGE := [Vector2(23.0, -50.0), Vector2(30.0, -46.4), Vector2(40.0, -44.2), Vector2(66.5, -44.2), Vector2(78.8, -41.0), Vector2(90.3, -38.6), Vector2(101.0, -38.6), Vector2(112.0, -39.4), Vector2(121.0, -35.8), Vector2(124.6, -44.0), Vector2(126.0, -56.0), Vector2(136.0, -60.0),
	Vector2(152.6, -60.0), Vector2(152.6, -98.0), Vector2(126.0, -102.0), Vector2(96.0, -101.0), Vector2(72.0, -98.0), Vector2(52.0, -96.0), Vector2(34.0, -95.0), Vector2(22.0, -90.0), Vector2(19.6, -74.0), Vector2(20.4, -58.0)]
## All that isn't gorge: beyond this line it drops.
const TOP := [Vector2(10.0, -30.0), Vector2(10.0, -80.0), Vector2(26.0, -84.4), Vector2(32.0, -85.4), Vector2(38.2, -83.8), Vector2(41.2, -80.2), Vector2(43.0, -76.0), Vector2(46.0, -73.6), Vector2(60.0, -73.2), Vector2(73.6, -73.4), Vector2(75.0, -78.6), Vector2(92.0, -78.6), Vector2(97.4, -79.8), Vector2(104.0, -82.4),
	Vector2(113.0, -82.0), Vector2(120.0, -78.8), Vector2(127.0, -75.8), Vector2(134.0, -74.4), Vector2(148.4, -75.0), Vector2(149.4, -67.0), Vector2(151.0, -58.0), Vector2(153.0, -30.0)]
const YARD := [Vector2(55.4, -61.4), Vector2(21.0, 20.4), 32.0]                # where, how big, how high
const HALL := [Vector2(33.0, -57.6), Vector2(14.4, 14.0), 37.0]
const LOOKOUT := [Vector2(33.4, -79.8), Vector2(8.6, 7.4), 35.6]
const LEDGE := [Vector2(83.6, -75.6), Vector2(17.0, 4.0), 28.4]                # the rats' side
const LANDING := [Vector2(143.4, -71.4), Vector2(8.4, 6.0), 33.3]              # where the rope bridge starts
const YARDS := [YARD, HALL, LOOKOUT, LEDGE, LANDING]
const SPRING := Vector3(21.7, 42.75, -71.2)                                    # it comes out of the rock here,
const POOL := Vector2(27.4, -71.4)                                             # and lands here
const WATER := 35.8
## What the wharves stand over (dock_place.gd): no rock comes up through their boards.
const UP := [Vector3(41.0, 32.0, -82.2), Vector3(36.4, 35.62, -80.4)]      # the lookout's steps (dock_place.gd puts them there)
const DECKS := [[Rect2(47.0, -96.8, 26.0, 23.6), 32.0], [Rect2(78.4, -88.0, 14.0, 10.2), 28.4], [Rect2(73.0, -83.2, 5.8, 3.8), 28.6], [Rect2(108.7, -88.1, 9.0, 4.6), 32.56]]
const STREAM := [Vector2(28.6, -71.8), Vector2(32.0, -72.2), Vector2(36.4, -72.4), Vector2(40.0, -73.8), Vector2(42.4, -76.6), Vector2(43.6, -79.6), Vector2(45.4, -84.6), Vector2(48.6, -90.0), Vector2(52.0, -96.4)]
const STEPS := [Vector2(45.6, -57.8), Vector2(42.4, -57.8), Vector2(39.4, -57.8)]
const OVER := [Vector2(36.8, -65.0), Vector2(36.4, -72.2), Vector2(35.2, -76.8)]                 # the way to the lookout, over the stream
const IN := [Vector2(52.5, -45.8), Vector2(52.6, -49.0), Vector2(53.2, -52.6)]                   # the end of the cliff path
## The boardwalk along the cliff: x, how high, z.
const WALK := [Vector3(73.0, 32.0, -75.2), Vector3(92.0, 32.0, -75.6), Vector3(97.6, 32.1, -79.2), Vector3(104.0, 32.3, -82.0), Vector3(113.0, 32.6, -81.6), Vector3(120.0, 32.9, -78.4), Vector3(127.0, 33.1, -75.4), Vector3(134.0, 33.25, -73.4), Vector3(140.0, 33.3, -72.4)]

static var _land
static var old: Callable


static func order() -> Dictionary:
	var flats := []
	for i in YARDS.size(): var y: Array = YARDS[i]; flats.append({"add": "flat", "at": y[0], "size": y[1], "level": y[2], "trodden": 0.45, "cut": 2.4, "fill": 4.0, "turn_at": 31 + i})
	return {"form": _form, "high": 1.0, "at": BOX.get_center(), "size": BOX.size, "seed": 97, "step": 1.0, "wear": 0.0, "blocky": 0.5, "meets": _meets,
		"climate": true, "place": {"snow": 0.52, "cold": 0.6, "green": 0.45, "wet": 0.1, "mud": 0.0, "water": 0.3}, "snow_line": 0.0, "mist": 0.0,
		"scatter": {"pine": {"per": 0.020}, "tall pine": {"per": 0.006}, "crag": false, "spire": false, "willow": false, "blossom": false, "bamboo": {"per": 0.010}, "cornice": false},
		"floors": bare(), "with": flats + [
			{"add": "lake", "at": POOL, "radius": 2.7, "level": WATER, "deep": 1.2, "ragged": 0.5, "lip": 4.0},
			{"add": "river", "through": STREAM, "wander": 0.0, "wide": 2.5, "deep": 0.7, "source": 0.8, "frozen": 0.25, "step": 0.5, "levels": [[STREAM[0], WATER - 0.05], [STREAM[1], 35.2], [STREAM[2], 33.4], [STREAM[3], 32.0], [STREAM[4], 30.6], [STREAM[5], -0.6], [STREAM[6], -1.4], [STREAM[7], -2.6], [STREAM[8], -2.75]], "lip": 5.0},
			{"add": "road", "kind": "track", "through": IN, "find": false, "wide": 3.6, "edge": "", "beside": false, "ends": [32.0, 32.0]},
			{"add": "road", "kind": "stairs", "through": STEPS, "find": false, "wide": 4.4, "edge": "", "beside": false, "ends": [YARD[2], HALL[2]], "steep": 0.95, "fills": 2.0},
			{"add": "road", "kind": "track", "through": OVER, "find": false, "wide": 2.6, "edge": "", "beside": false, "bridge": "stone", "steep": 0.4, "fills": 4.0, "ends": [HALL[2], LOOKOUT[2]]},
		]}


## Where nothing should grow: [[where, how far round it], ...]
static func bare() -> Array:
	var out := []
	for y in YARDS: for i in 5: for j in 5: out.append([y[0] + y[1] * Vector2(i - 2, j - 2) * 0.22, maxf(y[1].x, y[1].y) / 8.0 + 0.5])
	for i in 10: for j in 6: out.append([Vector2(42.0 + 4.0 * i, -76.0 - 4.4 * j), 3.0])             # (nor where a dolphin has to get in)
	for i in WALK.size() - 1: for k in 5: var p: Vector3 = WALK[i].lerp(WALK[i + 1], k / 5.0); out.append([Vector2(p.x, p.z), 2.4])
	for d in DECKS: var r: Rect2 = (d[0] as Rect2).grow(0.6); for i in ceili(r.size.x / 2.4) + 1: for j in ceili(r.size.y / 2.4) + 1: out.append([r.position + Vector2(minf(i * 2.4, r.size.x), minf(j * 2.4, r.size.y)), 1.8])      # (or up through somebody's planks)
	for q in load("res://scripts/props/medusa_shrine.gd").TRAIL: out.append([Vector2(q.x, q.z), 2.6])
	for i in 7: for j in 7: out.append([Vector2(92.0 + 4.0 * i, -72.0 + 5.0 * j), 3.4])         # (the shrine's own rock)
	return out


static func land():
	if _land == null: _land = load("res://scripts/land/land_maker.gd").plan(order())
	return _land


static func ground_y(x: float, z: float) -> float: return land().height(x, z)
static func covers(x: float, z: float) -> bool: return BOX.has_point(Vector2(x, z)) and rim(Vector2(x, z)) > 1.6
static func rim(p: Vector2) -> float: return _farm()._in(EDGE, p)
static func _farm(): return load("res://scripts/world/farm_land.gd")
static func crag(far: float, p: Vector2, tall: float, deep: float) -> float: return load("res://scripts/world/jade_land.gd").crag(far, p, tall, deep)
static func lumps(p: Vector2) -> float: return load("res://scripts/world/bog_land.gd").lumps(p + Vector2(900, 200))


static func _of(line: Array, x: float) -> float:
	for i in line.size() - 1: if x < line[i + 1][0] or i == line.size() - 2: return lerpf(line[i][1], line[i + 1][1], clampf((x - line[i][0]) / (line[i + 1][0] - line[i][0]), 0.0, 1.0))
	return 0.0


## How deep the gorge is here (tools/land/sculpt_lower.py goes on from this).
static func bed(x: float) -> float: return _of([[22, 5], [36, 2], [52, -4], [76, -12], [106, -21], [150, -31]], x)


## [how far south of the boardwalk's middle, how high it is there]
static func by_walk(p: Vector2) -> Vector2:
	var near := INF; var out := Vector2(INF, 32.0)
	for i in WALK.size() - 1:
		var a := Vector2(WALK[i].x, WALK[i].z); var b := Vector2(WALK[i + 1].x, WALK[i + 1].z); var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0); var q := a.lerp(b, t); var d := p.distance_squared_to(q)
		if d < near: near = d; out = Vector2(sqrt(d) * (1.0 if p.y > q.y else -1.0), lerpf(WALK[i].y, WALK[i + 1].y, t))
	return out


static func _form(q: Vector2, _half: Vector2, _n) -> float:
	var p := q + BOX.get_center(); var far: float = _farm()._in(TOP, p); var top := _top(p); var down := bed(p.x) + 2.0 * lumps(p * 0.07)
	var deep := (top - down) / lerpf(2.9, 4.6, smoothstep(38.0, 42.0, p.x) * smoothstep(80.0, 74.0, p.x))      # (sheerer under the wharf)
	var y := top if far > 3.5 else down + crag(far + deep, p, top - down, deep)
	if p.x > 72.0 and p.x < 141.0: var on := by_walk(p); y = minf(y, on.y - 0.7 + 3.0 * maxf(on.x - 2.5, 0.0) + 9.0 * maxf(-on.x - 3.0, 0.0))      # (nothing of it ever comes up through the boardwalk)
	if p.x > 146.6: var along := Vector2(0.948, 0.318); var off := p - Vector2(147.1, -72.1); var past := off.dot(along); y = minf(y, 32.7 - 1.6 * maxf(past, 0.0) + 4.0 * maxf(absf(off.dot(along.orthogonal())) - 3.2, 0.0))      # (nor under the planks of the rope bridge, which go up and down)
	for d in DECKS: var r: Rect2 = d[0]; y = minf(y, d[1] - 0.9 + 4.5 * maxf(maxf(maxf(r.position.x - p.x, p.x - r.end.x), maxf(r.position.y - p.y, p.y - r.end.y)), 0.0))
	return y


## The upper land.
static func _top(p: Vector2) -> float:
	var x := p.x; var z := p.y; var soft := lumps(p * 0.06) * 0.7 + lumps(p * 0.17) * 0.3; var y := 32.1 + 0.35 * soft
	# west: the hall's terrace, the stream's little valley, the headland; and the mountain behind them
	if x < 50.0:
		var foot := 43.0 + 0.7 * lumps(Vector2(z * 0.11, 4.0)); var valley := lerpf(36.2, 32.6, smoothstep(28.0, 42.0, x)) + 0.5 * soft; var high := lerpf(HALL[2] + 0.3 * soft, valley, smoothstep(-66.4, -69.4, z)); high = lerpf(high, LOOKOUT[2] + 0.4 * soft, smoothstep(-74.2, -76.8, z))
		y = lerpf(y, high, clampf(crag(foot - x, p, 1.0, 2.4), 0.0, 1.0)) if z > -68.0 else lerpf(y, high, smoothstep(44.6, 41.6, x))
		y += wall(p)
	# between the yard and the shrine: two rocky knolls, with the old path between them
	if x > 62.0:
		var rise := smoothstep(66.0, 74.0, x); var north := crag(6.4 - ((p - Vector2(81.5, -67.4)) / Vector2(1.6, 0.86)).length(), p, 7.0, 5.0); var south := crag(6.0 - ((p - Vector2(80.0, -44.4)) / Vector2(1.9, 0.7)).length(), p + Vector2(40, 0), 5.0, 5.0)
		y += rise * (1.4 + 1.2 * soft) * (1.0 - smoothstep(-70.0, -73.6, z)) + (north + south) * rise
		var pad := ((p - Vector2(104.0, -57.0)) / Vector2(17.3, 20.0)).length(); y = lerpf(y, 32.06, 1.0 - smoothstep(0.94, 1.36, pad))
		var way: Vector2 = load("res://scripts/props/medusa_shrine.gd").trail_at(p); y = lerpf(y, way.y, (1.0 - smoothstep(2.4, 5.6, way.x)) * (1.0 - smoothstep(102.52, 105.5, x)))
		# the rock over the boardwalk: a crest north of the shrine, and then the mountain
		if x > 90.0:
			var by := by_walk(p); var over := by.x - 1.9; var crest := smoothstep(91.0, 95.0, x) * (1.0 - smoothstep(117.0, 121.0, x)); var tall := 5.6 + 2.4 * lumps(Vector2(x * 0.10, 40.0)); var behind := smoothstep(0.90, 1.06, pad)
			if by.x < 1.9: y = lerpf(y, minf(y, by.y - 0.55), smoothstep(91.0, 93.0, x))
			else: y = lerpf(y, maxf(y, by.y - 0.5 + crag(over, p, tall, 2.6)), crest * behind)
			var hill := smoothstep(116.0, 121.0, x); var away := minf(over, 40.0) if x < 139.0 else over - 3.6 * smoothstep(139.0, 141.0, x) * (1.0 - smoothstep(146.6, 149.0, x))
			if z > -80.0 and hill > 0.0: var side := maxf(x - 119.6 - 1.4 * lumps(Vector2(z * 0.1, 60.0)), 0.0) if z > -72.0 else 99.0; y += hill * crag(minf(away, side), p, 30.0, 12.0)
	# the rats' ledge
	if x > 72.0 and x < 96.0: y = lerpf(y, LEDGE[2], smoothstep(73.2, 74.8, x) * (1.0 - smoothstep(92.0, 93.6, x)) * (1.0 - smoothstep(-74.0, -73.0, z)))
	return y


## The mountain behind the hall and the pool (how much higher than their floor).
static func wall(p: Vector2) -> float:
	var z := p.y; var back := 25.6 + 0.9 * lumps(Vector2(z * 0.09, 9.0)) - 2.0 * smoothstep(-66.0, -68.6, z) * smoothstep(-77.0, -74.0, z) - 2.2 * smoothstep(-77.0, -80.0, z) - p.x
	var by := smoothstep(8.0, 3.0, absf(z - SPRING.z)); return minf(crag(back, p, lerpf(12.0, 21.0, by), lerpf(5.4, 5.0, by)), lerpf(13.0, 15.5, by) + 2.5 * lumps(Vector2(z * 0.13, 31.0))) if back > -5.0 else 0.0


## Level with the land all round, and in underneath it at the very edge.
static func _meets(p: Vector2) -> Vector2:
	# The rear of the main wharf (z=-73) meets the public yard. The old
	# cliff shaping left a narrow, deep trench here. Fit two final grid
	# rows to the walking level, after land features/weathering, just as
	# the existing stair meets do. Do not raise land under the outer deck.
	var shore := (1.0 - smoothstep(13.0, 14.0, absf(p.x - 60.0))) * smoothstep(-73.35, -73.0, p.y) * (1.0 - smoothstep(-72.0, -71.6, p.y))
	if shore > 0.0: return Vector2(31.94, shore)
	var to := _edge(p); var up_ := UP[1] - UP[0]; var flat := Vector2(up_.x, up_.z); var t := (p - Vector2(UP[0].x, UP[0].z)).dot(flat) / flat.length_squared()
	if t > 0.5 and t < 1.04:                                                    # (the lookout's steps are cut into its shelf)
		var off := absf((p - Vector2(UP[0].x, UP[0].z)).dot(flat.orthogonal().normalized())); if off < 2.2: return Vector2(lerpf(UP[0].y, UP[1].y, minf(t, 1.0)) - 0.14, 1.0 - smoothstep(1.4, 2.2, off))
	if p.x < 25.0 and p.y > -78.0 and p.y < -62.0:                              # (the pool has lowered what's round it: the rock its water comes out of stays)
		var up := wall(p); if up > 0.6: return Vector2(lerpf(35.4 + up, to.x, to.y), 1.0)
	return to


static func _edge(p: Vector2) -> Vector2:
	var far := rim(p); var farm = _farm(); var in_farm: float = farm.rim(p); var sink := lerpf(-0.7, 0.04, smoothstep(0.0, 1.8, far)); var beside := 0.0; var theirs := 0.0
	if in_farm > -2.6 and farm.BOX.has_point(p): beside = smoothstep(-2.6, -0.3, in_farm); theirs = farm.ground_y(p.x, p.y) - lerpf(-0.7, 0.04, smoothstep(0.0, 1.8, in_farm)) + sink      # (the farm's ground, crest and all: a little of it before its edge, all of it from there on)
	if far > 6.4 or not old.is_valid(): return Vector2(theirs, beside)
	var ours := (1.0 - smoothstep(3.1, 6.4, far)) * (1.0 - beside); if ours + beside < 0.001: return Vector2.ZERO
	return Vector2((theirs * beside + (old.call(p.x, p.y) + sink) * ours) / (beside + ours), beside + ours)