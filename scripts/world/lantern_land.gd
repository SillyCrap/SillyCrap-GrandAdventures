extends RefCounted
## Lantern Town's own ground (docs/WORLD_ROUTE.md, stop 4; assets/concept_atlas/lantern_town.jpg, casey_tavern.jpg): where the road up from Jade
## Valley meets the mountain and the snow begins. The river comes over the cliff in the corner by Casey's tavern, falls into a pool under it and runs
## off south between the town and the farm terraces. Some of it is let out at the tavern into the mill stream, which goes round the square, under the
## bridge and all the way down Canal Street past everybody's front door, and over the edge at the lookout. West of the street the town climbs a hill;
## north-east of the square the pagoda stands on a crag; steps go up to the terrace and the mountain.
##
## Set into the old land like the bog and Jade Valley (terrain.gd, SET_IN). All in the world's own metres; the square and the street are at 0.

const BOX := Rect2(-42, -35, 93, 144)
## The outline of it. Beyond this the old land goes on.
const EDGE := [Vector2(-13.8, -27.6), Vector2(12.4, -27.6), Vector2(12.4, -34.6), Vector2(41.0, -34.6), Vector2(41.4, -11.5), Vector2(43.5, -8.8), Vector2(50.6, -8.8), Vector2(50.6, 2.5), Vector2(46.8, 8.5), Vector2(44.0, 13.0), Vector2(42.4, 18.5), Vector2(42.4, 46.0), Vector2(42.6, 51.0), Vector2(42.6, 108.6),
	Vector2(-41.6, 108.6), Vector2(-41.6, 13.5), Vector2(-35.4, 11.8), Vector2(-31.2, 7.2), Vector2(-26.6, 3.2), Vector2(-22.8, 0.6), Vector2(-21.8, -14.0), Vector2(-20.4, -23.6), Vector2(-15.0, -24.6)]
const CRAG := Vector2(19.0, -20.9)                # the pagoda's rock
const CRAG_TOP := 9.6
const POOL := 2.55                                # the water in the pool under the falls
const YARD := 3.55                                # the tavern's yard, and the pool it stands by
const BENCH := 6.7                                # the tavern's upper house, on a ledge by the waterfall
const LEDGE := 7.3                                # and where the still is, on the other side of the river
const HILL := [1.15, 5.4, 8.6]                    # west of Canal Street: the bench along the stream, the lane above it, the top row
const DEEP := -21.4                               # the valley south of the lookout
const RIVER := [Vector2(45.2, -6.0), Vector2(42.0, -5.2), Vector2(38.6, -4.4), Vector2(35.6, -3.6), Vector2(32.4, -1.6), Vector2(31.0, 5.0), Vector2(32.6, 14.0), Vector2(34.2, 24.0), Vector2(33.4, 36.0), Vector2(32.4, 48.0), Vector2(29.6, 58.0), Vector2(27.0, 64.5), Vector2(23.0, 72.0), Vector2(16.5, 80.0), Vector2(8.6, 90.4), Vector2(2.6, 98.6), Vector2(-3.4, 106.8)]
const STREAM := [Vector2(28.4, 0.4), Vector2(25.8, 1.1), Vector2(22.4, 1.7), Vector2(18.6, 1.2), Vector2(15.4, 3.2), Vector2(14.4, 8.6), Vector2(12.6, 14.4), Vector2(7.6, 17.6), Vector2(0.0, 18.2), Vector2(-6.0, 18.6), Vector2(-9.7, 21.6), Vector2(-10.5, 30.0), Vector2(-10.0, 40.0), Vector2(-10.6, 50.0), Vector2(-10.2, 58.0), Vector2(-10.6, 63.6), Vector2(-10.2, 70.0), Vector2(-6.0, 77.0), Vector2(0.4, 82.6), Vector2(8.4, 87.4)]

static var _land
static var old: Callable


static func order() -> Dictionary:
	return {"form": _form, "high": 1.0, "at": BOX.get_center(), "size": BOX.size, "seed": 57, "step": 1.25, "wear": 0.10, "blocky": 0.6, "meets": _meets,
		"place": {"snow": 0.72, "cold": 0.6, "green": 0.30, "wet": 0.12, "mud": 0.10, "water": 0.4}, "climate": true, "stone": Color(0.90, 0.97, 1.06), "snow_line": -1.0, "mist": 0.0,
		"scatter": {"pine": {"per": 0.010}, "tall pine": {"per": 0.004}, "leaning pine": {"per": 0.03}, "blossom": {"per": 0.008}, "crag": {"share": 0.5}, "spire": false, "willow": false, "bamboo": {"per": 0.012},
			"winter grass": {"per": 2.6, "also": {"steep": [1.7, 1.0], "clump": [0.32, 0.54]}}, "dry bush": {"per": 0.045, "also": {"steep": [1.5, 0.9], "clump": [0.34, 0.56]}}, "boulder": {"per": 0.03, "also": {"steep": [1.35, 0.85]}}, "bank stone": {"per": 0.10, "also": {"steep": [1.2, 0.7]}}, "cobbles": {"per": 0.55}, "snow bank": {"also": {"steep": [1.2, 0.7]}}, "grass": {"also": {"green": [0.06, 0.34], "steep": [1.5, 0.9]}}},
		"floors": load("res://scripts/world/lantern_town.gd").plots() if ResourceLoader.exists("res://scripts/world/lantern_town.gd") else [],
		"with": (load("res://scripts/world/lantern_town.gd").yards() if ResourceLoader.exists("res://scripts/world/lantern_town.gd") else []) + [
			{"add": "river", "through": RIVER, "wander": 0.8, "wide": 5.6, "deep": 1.2, "source": 0.8, "frozen": 0.45, "step": 0.6, "levels": [[Vector2(45.2, -6.0), 18.6], [Vector2(44.0, -5.7), POOL], [Vector2(31.2, 1.4), -0.55], [Vector2(29.0, 60.2), -1.7], [Vector2(26.4, 65.4), -14.5], [Vector2(21.0, 74.6), -18.4], [Vector2(12.0, 86.0), -21.9]]},
			{"add": "river", "through": STREAM, "wander": 0.25, "wide": 2.5, "deep": 0.75, "source": 0.9, "frozen": 0.25, "step": 0.4, "sheets": 5, "levels": [[Vector2(28.4, 0.4), -0.30], [Vector2(15.0, 4.6), -0.95], [Vector2(-9.7, 21.6), -1.2], [Vector2(-10.6, 62.2), -2.6], [Vector2(-10.5, 64.8), -13.0], [Vector2(-9.0, 72.0), -18.8], [Vector2(0.4, 82.6), -21.9]]},
			# what's left of the water off the farm terraces (farm_land.gd STREAM), down into the river
			{"add": "river", "through": [Vector2(40.4, 39.0), Vector2(38.2, 39.7), Vector2(36.0, 40.4), Vector2(33.6, 41.8)], "wander": 0.0, "wide": 2.6, "deep": 0.7, "source": 0.9, "step": 0.5, "sheets": 0, "levels": [[Vector2(40.4, 39.0), 1.95], [Vector2(38.2, 39.7), 1.2], [Vector2(36.0, 40.4), -0.5], [Vector2(33.6, 41.8), -1.12]]},
			# the square, and Canal Street
			{"add": "flat", "at": Vector2(0.0, 1.0), "size": Vector2(23.0, 25.0), "turn": 0.0, "level": 0.0, "trodden": 0.5, "cut": 1.6, "fill": 0.9},
			{"add": "flat", "at": Vector2(0.8, 41.5), "size": Vector2(9.0, 41.0), "turn": 0.0, "level": 0.0, "trodden": 0.5, "cut": 1.6, "fill": 1.2},
			# the pagoda's court; and the tavern's yard, the ledge its upper house is on, and the one over the water
			{"add": "flat", "at": Vector2(19.6, -21.4), "size": Vector2(9.6, 12.4), "turn": 0.0, "level": CRAG_TOP, "trodden": 0.3, "cut": 5.0, "fill": 6.0, "turn_at": 31},
			{"add": "flat", "at": Vector2(27.2, -4.4), "size": Vector2(9.0, 4.4), "turn": -0.26, "level": YARD - 0.6, "trodden": 0.0, "cut": 5.0, "fill": 3.0, "turn_at": 31},
			{"add": "flat", "at": Vector2(25.4, -10.9), "size": Vector2(10.4, 6.4), "turn": -0.26, "level": YARD, "trodden": 0.6, "cut": 5.0, "fill": 3.0, "turn_at": 32},
			{"add": "flat", "at": Vector2(20.7, -7.3), "size": Vector2(4.4, 4.6), "turn": -0.26, "level": YARD, "trodden": 0.6, "cut": 5.0, "fill": 3.0, "turn_at": 32},
			{"add": "flat", "at": Vector2(33.4, -12.8), "size": Vector2(6.0, 6.6), "turn": -0.12, "level": BENCH, "trodden": 0.4, "cut": 5.0, "fill": 8.0, "turn_at": 33},
			{"add": "flat", "at": Vector2(39.0, 6.4), "size": Vector2(5.0, 4.4), "turn": 0.35, "level": LEDGE, "trodden": 0.4, "cut": 4.0, "fill": 6.0, "turn_at": 34},
			# the frozen pond, behind the top houses, and the track that finds it
			{"add": "flat", "at": Vector2(-31.4, 58.6), "size": Vector2(9.0, 7.6), "turn": 0.3, "level": 5.55, "trodden": 0.15, "cut": 2.0, "fill": 1.2},
			{"add": "road", "kind": "track", "through": [Vector2(-26.2, 45.4), Vector2(-29.6, 46.5), Vector2(-33.6, 49.6), Vector2(-33.0, 54.4)], "find": false, "wide": 2.2, "edge": "", "beside": false, "steep": 0.3},
			# in from the pass, by the West Gate
			{"add": "road", "through": [Vector2(-25.0, 0.6), Vector2(-20.6, 1.8), Vector2(-16.5, 1.4), Vector2(-11.5, 1.0)], "find": false, "wide": 4.6, "edge": "", "beside": false, "steep": 0.2, "ends": [-1.25, null]},
			# the big steps up to the terrace
			{"add": "road", "kind": "stairs", "through": [Vector2(0.0, -11.0), Vector2(0.6, -14.5), Vector2(-1.4, -18.6), Vector2(1.2, -22.4), Vector2(0.4, -26.4)], "find": false, "wide": 5.0, "edge": "", "beside": {"lamps": 7.0, "rail": false, "flags": 1, "shrines": 0, "cairns": 1, "banks": 1}, "ends": [0.0, 2.38], "steep": 0.4},
			# up to the tavern, and from there along the river
			{"add": "road", "through": [Vector2(11.5, -2.6), Vector2(15.2, -3.0), Vector2(18.4, -4.6), Vector2(20.4, -7.0)], "find": false, "wide": 3.6, "edge": "", "beside": {"lamps": 9.0, "rail": false, "flags": 0, "shrines": 0, "cairns": 0, "banks": 1}, "ends": [0.05, YARD], "steep": 0.42},
			{"add": "road", "kind": "track", "through": [Vector2(17.6, -3.9), Vector2(20.2, -2.2), Vector2(20.8, 1.4), Vector2(22.6, 7.0), Vector2(25.6, 15.0), Vector2(26.6, 22.0), Vector2(26.4, 26.4)], "find": false, "wide": 2.6, "edge": "", "beside": {"lamps": 0, "rail": false, "flags": 0, "shrines": 0, "cairns": 1, "banks": 1}, "bridge": "wood", "ends": [null, 2.34], "steep": 0.3},
			# the pagoda's stairs
			{"add": "road", "kind": "stairs", "through": [Vector2(16.8, -3.6), Vector2(14.6, -7.6), Vector2(12.6, -12.4), Vector2(12.8, -17.2), Vector2(15.4, -19.4)], "find": false, "wide": 2.6, "edge": "", "beside": {"lamps": 6.0, "rail": true, "flags": 1, "shrines": 0, "cairns": 0, "banks": 1}, "ends": [null, CRAG_TOP], "steep": 0.66},
			# east, over the river to the terraces; and a second way over lower down
			{"add": "road", "through": [Vector2(5.0, 27.0), Vector2(11.0, 26.8), Vector2(18.0, 27.2), Vector2(26.0, 26.6), Vector2(34.2, 26.4), Vector2(39.4, 26.6)], "find": false, "wide": 3.4, "edge": "", "beside": {"lamps": 11.0, "rail": false, "flags": 0, "shrines": 0, "cairns": 0, "banks": 1}, "bridge": "stone", "ends": [0.0, 2.98], "steep": 0.26},
			{"add": "road", "kind": "track", "through": [Vector2(7.0, 57.4), Vector2(15.0, 56.2), Vector2(22.0, 53.6), Vector2(31.6, 50.6), Vector2(37.6, 48.6), Vector2(39.6, 46.8)], "find": false, "wide": 2.8, "edge": "", "beside": {"lamps": 0, "rail": false, "flags": 1, "shrines": 0, "cairns": 1, "banks": 1}, "bridge": "wood", "ends": [0.0, 4.6], "steep": 0.36},
			# the hill: up by the stairs, along, and down again to the West Gate
			{"add": "road", "kind": "stairs", "through": [Vector2(-7.4, 28.0), Vector2(-12.4, 28.0), Vector2(-17.4, 28.2), Vector2(-21.4, 29.2), Vector2(-24.6, 28.6)], "find": false, "wide": 2.8, "edge": "", "beside": {"lamps": 7.0, "rail": false, "flags": 0, "shrines": 0, "cairns": 0, "banks": 1}, "bridge": "stone", "ends": [0.0, HILL[1]], "steep": 0.6},
			{"add": "road", "kind": "track", "through": [Vector2(-25.4, 46.0), Vector2(-26.0, 38.0), Vector2(-25.4, 29.0), Vector2(-26.4, 21.0), Vector2(-25.0, 14.0), Vector2(-21.6, 8.0), Vector2(-19.4, 3.0)], "find": false, "wide": 3.0, "edge": "", "beside": {"lamps": 10.0, "rail": false, "flags": 1, "shrines": 1, "cairns": 0, "banks": 1}, "ends": [HILL[1], -0.35], "steep": 0.34},
		]}


static func land():
	if _land == null: _land = load("res://scripts/land/land_maker.gd").plan(order())
	return _land


static func ground_y(x: float, z: float) -> float: return land().height(x, z)


## How high the water is, by the nearest bit of river or stream.
static func water_y(at: Vector2) -> float:
	var near := INF; var y := 0.0
	for r in land().rivers:
		for i in r.line.at.size(): var far: float = r.line.at[i].distance_squared_to(at); if far < near: near = far; y = r.line.y[i]
	return y


static func covers(x: float, z: float) -> bool: return BOX.has_point(Vector2(x, z)) and rim(Vector2(x, z)) > 1.6


## How far it is from the edge of our land, going in (under nought: outside it).
static func rim(p: Vector2) -> float:
	var near := INF; var inside := false; var b: Vector2 = EDGE[-1]
	for a: Vector2 in EDGE:
		near = minf(near, p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p, a, b)))
		if (a.y > p.y) != (b.y > p.y) and p.x < (b.x - a.x) * (p.y - a.y) / (b.y - a.y) + a.x: inside = not inside
		b = a
	return sqrt(near) if inside else -sqrt(near)


## The bare land.
static func _form(q: Vector2, _half: Vector2, _n) -> float:
	var p := q + BOX.get_center(); var x := p.x; var z := p.y; var soft := lumps(p * 0.05) * 0.5 + lumps(p * 0.14) * 0.25; var flat := smoothstep(17.0, 13.0, absf(x)) * smoothstep(-15.0, -12.0, z) * smoothstep(63.0, 60.0, z)
	var y := soft * lerpf(1.0, 0.12, flat)
	# west: a bench along the stream, a broken face, the lane, another face, the top row, and on up the hill
	var west := (-13.4 - x) + 1.6 * lumps(Vector2(z * 0.07, 3.0)) + 0.7 * lumps(p * 0.17); var hill := smoothstep(4.0, 13.0, z + 0.30 * (x + 22.0))
	var up: float = HILL[0] * smoothstep(0.0, 1.0, west) + (HILL[1] - HILL[0]) * _face(west - 8.8, 3.0) + (HILL[2] - HILL[1]) * _face(west - 21.4, 2.8) + 0.34 * maxf(west - 27.0, 0.0)
	y += up * hill - 0.7 * smoothstep(-15.0, -22.0, x) * (1.0 - hill)
	# north: up to the terrace between banks of rock
	var north := smoothstep(-11.0, -26.0, z); y += (2.4 * north + 2.6 * smoothstep(6.0, 12.0, absf(x + 0.5) + lumps(p * 0.13) * 1.6) * smoothstep(-11.5, -17.0, z) * smoothstep(-26.5, -23.0, z)) * smoothstep(17.0, 13.0, absf(x)) + 2.4 * north * smoothstep(-13.0, -17.0, x)
	# east: rising to the river, with the river's own hollow in it
	var east := smoothstep(16.5, 27.0, x); y += 2.5 * east * smoothstep(4.0, 12.0, z) * smoothstep(66.0, 44.0, z) + 1.1 * east * smoothstep(40.0, 60.0, z) + 2.2 * smoothstep(35.6, 41.0, x) * smoothstep(8.0, 20.0, z)
	# the tavern's corner: a yard under the cliff
	var yard := smoothstep(16.0, 23.5, x) * smoothstep(6.5, 0.5, z); y = lerpf(y, YARD + soft * 0.25, yard); y = lerpf(y, 0.85 + soft * 0.2, smoothstep(14.0, 16.5, x) * smoothstep(21.0, 17.5, x) * smoothstep(-8.0, -4.0, z) * smoothstep(6.0, 2.0, z))
	# the pagoda's crag, and behind it the mountain's own wall, round two sides of the yard
	var far := ((p - CRAG) * Vector2(1.18, 0.96)).length() + 1.0 * lumps(p * 0.11) + 0.5 * lumps(p * 0.27); y = maxf(y, lerpf(y, CRAG_TOP + 0.12 * soft, smoothstep(8.6, 6.9, far)))
	var wall := maxf(-27.4 - z + 1.7 * lumps(Vector2(x * 0.11, 7.0)), (x - 36.4) * smoothstep(4.6, -1.0, z - 0.4 * (x - 38.0)) - 40.0 * smoothstep(3.0, 7.0, z)); var tall := lerpf(33.0, 19.6, smoothstep(-24.0, -11.0, z)); y = maxf(y, y + crag(wall, p, tall - 2.0, 8.0) * smoothstep(14.6, 16.6, x)) if wall > -5.0 else y
	if z > -10.5 and x > 36.0: y = lerpf(y, 19.5, smoothstep(39.4, 41.0, x) * smoothstep(2.0, -1.0, z + 0.2 * (x - 44.0))) if z < 2.0 else y
	if x > 43.0 and z > -9.0 and z < 14.0: y = maxf(y, 17.5 * smoothstep(9.0, 1.0, z) + 4.0)
	# south: over the edge
	var edge := z - (64.2 + 1.8 * lumps(Vector2(x * 0.09, 40.0)) + 0.10 * absf(x)); y = lerpf(y, DEEP + soft * 2.2 + 0.05 * absf(x), _drop(edge, p)) if edge > -6.0 else y
	return y


## From 0 to 1 over a face about [wide] metres deep: steep at the bottom, a lip at the top.
static func _face(far: float, wide: float) -> float: return smoothstep(0.0, wide, far)


## The cliff below the lookout: walls with ledges between them.
static func _drop(far: float, p: Vector2) -> float:
	var f := far + 1.3 * lumps(p * 0.12) + 0.6 * lumps(p * 0.31); return clampf(0.42 * smoothstep(0.0, 3.4, f) + 0.10 * smoothstep(3.4, 7.0, f) + 0.34 * smoothstep(7.0, 10.6, f) + 0.14 * smoothstep(10.6, 24.0, f), 0.0, 1.0)


static func crag(far: float, p: Vector2, tall: float, deep: float) -> float: return load("res://scripts/world/jade_land.gd").crag(far, p, tall, deep)
static func lumps(p: Vector2) -> float: return load("res://scripts/world/bog_land.gd").lumps(p + Vector2(900, 200))


## Level with the old land all round, and in underneath it at the very edge.
static func _meets(p: Vector2) -> Vector2:
	if not old.is_valid(): return Vector2.ZERO
	var far := rim(p); var share := 1.0 - smoothstep(3.1, 6.2, far)
	if share <= 0.0: return Vector2.ZERO
	if p.x < -15.0 and far < 1.8 and load("res://scripts/world/pass_land.gd").rim(p) > -2.0: return Vector2(-75.0, 1.0) if far < -0.6 else Vector2(INF, lerpf(0.7, -0.04, smoothstep(0.0, 1.8, far)) + maxf(-far, 0.0) * 12.0)      # (the pass comes to meet us: in underneath it at the very edge, and past that right down out of its way)
	if p.y < -18.0 and p.x < 27.0:                                          # (north it's the canyon's land that comes to meet us)
		var theirs: float = load("res://scripts/world/canyon_land.gd").rim(p)
		if theirs > 2.0 and far < -0.4: return Vector2(1.3 - maxf(-far - 0.4, 0.0) * 6.0, smoothstep(-0.4, -1.5, far))      # (well inside theirs: under it, however high the hills are that we'd have there)
		if theirs > -2.0 and far < 1.8: return Vector2(-75.0, 1.0) if far < -5.0 else Vector2(INF, lerpf(0.7, -0.04, smoothstep(0.0, 1.8, far)) + maxf(-far - 2.6, 0.0) * 12.0)
		var past := smoothstep(17.0, 21.0, p.x); share *= 1.0 - smoothstep(lerpf(-5.0, 1.3, past), lerpf(-1.5, 1.9, past), theirs)      # (from x 21 on the canyon stops short of us, and it's the slopes we meet)
	var next: float = old.call(p.x, p.y)
	if p.y < -20.0 and absf(p.x) < 15.6: next = lerpf(next, 2.36, smoothstep(15.6, 14.3, absf(p.x)))          # (the terrace's paving, and the farm's: they're laid on top of the old ground)
	if p.x > 30.0:                                                          # (east it's the farm terraces, and they come to meet us)
		var level := smoothstep(21.3, 22.4, p.y) * smoothstep(44.4, 43.3, p.y) if p.x > 36.0 else 0.0; next = lerpf(next, 2.96, level)
		share *= 1.0 - (1.0 - level) * smoothstep(-5.0, -1.5, load("res://scripts/world/farm_land.gd").rim(p))
	elif p.x < -15.0: share *= 1.0 - smoothstep(-5.0, -1.5, load("res://scripts/world/pass_land.gd").rim(p))      # (and west the pass does)
	return Vector2(next + lerpf(-0.7, 0.04, smoothstep(0.0, 1.8, far)), share)
