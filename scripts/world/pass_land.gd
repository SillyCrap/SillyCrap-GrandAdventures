extends RefCounted
## The pass between Lantern Town and Jade Valley: where the snow stops (docs/west-pass.md). The road leaves the West Gate over open snow, goes by Dusty's camp,
## and from there it's down a ravine with a brook beside it: packed snow at the top, thaw and mud halfway, grass and ferns at the bottom, and Jade Valley's towers
## straight ahead all the way. A little path slips off it through the rock to the hollow with the old hut (medusa_hollow.gd). How much of what lies where isn't
## said here: that's the weather's (scripts/land/climate.gd). Set into the old land like the towns (terrain.gd, SET_IN); it comes to meet both its neighbours.

const BOX := Rect2(-84, -55, 68, 71)
## The outline. It goes in under Lantern Town's edge in the east and Jade Valley's in the west and the north.
const EDGE := [Vector2(-28.7, 9.5), Vector2(-24.4, 5.8), Vector2(-20.2, 3.0), Vector2(-19.3, 0.6), Vector2(-18.4, -13.8), Vector2(-18.2, -17.8), Vector2(-24.0, -20.5), Vector2(-33.0, -23.0), Vector2(-39.0, -27.0), Vector2(-40.5, -43.0), Vector2(-46.0, -45.2), Vector2(-54.0, -45.8), Vector2(-56.4, -54.4),
	Vector2(-83.4, -54.4), Vector2(-83.4, -13.4), Vector2(-79.9, -8.2), Vector2(-73.0, -2.0), Vector2(-66.0, 5.0), Vector2(-56.0, 11.0), Vector2(-45.0, 14.0), Vector2(-36.0, 15.4), Vector2(-32.9, 14.1)]
## The road: x, how high, z. (valley.gd has the same line for whoever asks where it goes: TRAIL, WEST_ENTRY.)
const ROAD := [Vector3(-20.6, -0.52, 1.8), Vector3(-25.0, -1.3, 0.6), Vector3(-30.0, -3.0, -1.8), Vector3(-36.0, -5.0, -3.1), Vector3(-42.0, -7.0, -3.5), Vector3(-47.8, -9.5, -5.4), Vector3(-53.0, -12.0, -8.0), Vector3(-57.4, -14.8, -12.6), Vector3(-61.0, -17.6, -18.0),
	Vector3(-63.6, -20.6, -24.0), Vector3(-66.2, -23.6, -30.4), Vector3(-69.2, -26.9, -37.6), Vector3(-74.0, -29.2, -43.7), Vector3(-78.6, -30.95, -45.8), Vector3(-81.4, -31.6, -46.6)]
## The brook: out of the snow opposite the camp, down the left of the road and away into Jade Valley's river (jade_land.gd, BROOK).
const BROOK := [Vector2(-46.6, 3.4), Vector2(-50.4, 0.4), Vector2(-56.0, -2.2), Vector2(-61.4, -7.6), Vector2(-66.4, -14.6), Vector2(-69.4, -21.8), Vector2(-72.4, -28.0), Vector2(-76.2, -32.8), Vector2(-80.4, -35.0), Vector2(-84.0, -36.6)]
const CAMP := Vector3(-44.0, -7.6, -13.5)            # Dusty the Wanderer's (valley.gd, CAMP)
const HOLLOW := Vector3(-50.0, -12.0, -33.0)         # and the old hut's (medusa_hollow.gd, CENTER, PATH)
const HOLLOW_PATH := [Vector3(-58.6, -17.5, -18.7), Vector3(-56.6, -16.1, -22.2), Vector3(-54.0, -14.2, -26.0), Vector3(-50.6, -12.0, -29.4)]           # (it begins at the edge of the road, not in it)
const CREATURES := [Rect2(-59.4, -15.2, 18.6, 13.4)]                # no steps on the road here: the snow creatures come up out of the ground (lowland_snow_road.gd)
const TURNOUT := Vector3(-78.75, -30.22, -41.4)       # the tea fire beside the road at the bottom (upper_route_checkpoints.gd)

static var _land
static var old: Callable


static func order() -> Dictionary:
	var falls := []; for i in BROOK.size(): falls.append([BROOK[i], [beside(ROAD, BROOK[i]).y - 0.95, -30.6, -32.0, -32.1][maxi(i - BROOK.size() + 4, 0)]])      # (a step down from the road, all the way)
	return {"form": _form, "high": 1.0, "at": BOX.get_center(), "size": BOX.size, "seed": 73, "step": 1.0, "wear": 0.08, "blocky": 0.6, "meets": _meets,
		"place": {"snow": 0.35, "cold": 0.3, "green": 0.7, "wet": 0.10, "mud": 0.06, "water": 0.4}, "climate": true, "frozen": 0.12, "sheets": 0, "mist": 0.0, "stone": Color(0.96, 0.99, 1.02),
		"put": {"crag": [{"at": Vector2(-50.6, -13.6), "size": 0.85, "turn": 0.6, "up": -0.9}, {"at": Vector2(-47.4, -11.2), "size": 0.6, "turn": 2.4, "up": -0.5}, {"at": Vector2(-54.6, -17.4), "size": 0.75, "turn": 4.0, "up": -0.8}],
			"boulder": [{"at": Vector2(-49.0, -9.6), "size": 1.3, "turn": 1.0}, {"at": Vector2(-51.9, -11.7), "size": 1.0, "turn": 2.2}, {"at": Vector2(-45.2, -9.4), "size": 0.8, "turn": 0.3}],
			"leaning pine": [{"at": Vector2(-49.4, -14.6), "size": 1.0, "turn": 0.9}],      # (rock through the bank below the camp)
			# (and halfway down, where the snow gives out: the walls are too steep for much to come up by itself, and white woods would meet green ones with nothing in between)
			"thaw pine": [{"at": Vector2(-59.2, -23.6), "size": 0.62, "up": -0.3}, {"at": Vector2(-59.4, -20.9), "size": 0.42, "up": -0.25}, {"at": Vector2(-53.0, -21.4), "size": 0.80, "up": -0.2}, {"at": Vector2(-51.2, -24.0), "size": 0.55}, {"at": Vector2(-68.8, -13.6), "size": 0.74, "up": -0.4}, {"at": Vector2(-71.2, -16.2), "size": 0.50, "up": -0.35}, {"at": Vector2(-66.8, -9.0), "size": 0.58, "up": -0.3}, {"at": Vector2(-73.2, -9.8), "size": 0.88, "up": -0.3}, {"at": Vector2(-59.0, -2.2), "size": 0.68, "up": -0.2}, {"at": Vector2(-61.2, -29.6), "size": 0.46, "up": -0.4}, {"at": Vector2(-57.0, -29.0), "size": 0.78, "up": -0.2}],
			"late leaf": [{"at": Vector2(-63.4, -13.6), "size": 0.72, "up": -0.3}, {"at": Vector2(-65.0, -7.2), "size": 0.85, "up": -0.25}, {"at": Vector2(-52.9, -18.9), "size": 0.66, "up": -0.25}, {"at": Vector2(-57.2, -5.8), "size": 0.78, "up": -0.1}]},
		"scatter": {"pine": {"per": 0.014}, "tall pine": {"per": 0.004}, "leaning pine": {"per": 0.05}, "crag": {"share": 0.5}, "spire": false, "willow": false, "blossom": {"per": 0.003}, "bamboo": {"per": 0.006}, "fern": {"per": 0.30}, "flowers": {"per": 0.20}, "cobbles": {"per": 0.45}, "reeds": {"per": 0.5, "also": {"road": [0.10, 0.0]}}, "boulder": {"per": 0.02},
			"winter grass": {"per": 2.4, "also": {"steep": [1.6, 0.9], "clump": [0.32, 0.54]}}, "dry bush": {"per": 0.05, "also": {"steep": [1.4, 0.8]}}, "thaw bush": {"per": 0.16, "also": {"steep": [1.5, 0.9], "clump": [0.20, 0.46]}}, "last snow": {"per": 0.10}},
		"floors": bare(), "with": [
			{"add": "river", "through": BROOK, "wander": 0.35, "wide": 1.9, "deep": 0.7, "source": 0.5, "step": 0.45, "sheets": 0, "lip": 1.2, "levels": falls},
			{"add": "flat", "at": Vector2(CAMP.x, CAMP.z), "size": Vector2(10.4, 9.0), "turn": 0.2, "level": CAMP.y, "trodden": 0.45, "cut": 3.0, "fill": 1.2},
			{"add": "flat", "at": Vector2(HOLLOW.x, HOLLOW.z - 0.4), "size": Vector2(14.0, 13.6), "turn": 0.0, "level": HOLLOW.y, "trodden": 0.2, "cut": 4.0, "fill": 2.0},
			{"add": "flat", "at": Vector2(TURNOUT.x + 0.8, TURNOUT.z + 0.9), "size": Vector2(8.6, 7.4), "turn": 0.0, "level": TURNOUT.y, "trodden": 0.6, "cut": 2.4, "fill": 1.4},
			{"add": "road", "through": ROAD.map(func(p): return Vector2(p.x, p.z)), "find": false, "wide": 4.8, "edge": "", "beside": {"lamps": 0, "rail": false, "flags": 1, "shrines": 1, "cairns": 2, "banks": 1, "steps": 0.36, "no_steps": CREATURES}, "ends": [ROAD[0].y, ROAD[-1].y], "levels": ROAD.map(func(p): return [Vector2(p.x, p.z), p.y]), "steep": 0.52, "most_cut": 30.0, "most_fill": 30.0},
			{"add": "road", "kind": "track", "through": HOLLOW_PATH.map(func(p): return Vector2(p.x, p.z)), "find": false, "wide": 2.0, "edge": "", "beside": false, "ends": [HOLLOW_PATH[0].y, HOLLOW.y], "steep": 0.6, "most_cut": 30.0, "most_fill": 30.0},
		]}


## Where nothing should grow: [[where, how far round it], ...]
static func bare() -> Array:
	return [[Vector2(CAMP.x, CAMP.z), 5.4], [Vector2(HOLLOW.x, HOLLOW.z), 7.0], [Vector2(HOLLOW.x, HOLLOW.z - 4.2), 5.0], [Vector2(TURNOUT.x, TURNOUT.z), 3.6]]


static func land():
	if _land == null: _land = load("res://scripts/land/land_maker.gd").plan(order())
	return _land


static func ground_y(x: float, z: float) -> float: return land().height(x, z)
static func covers(x: float, z: float) -> bool: return BOX.has_point(Vector2(x, z)) and rim(Vector2(x, z)) > 1.6
static func rim(p: Vector2) -> float: return load("res://scripts/world/farm_land.gd")._in(EDGE, p)
static func _jade(): return load("res://scripts/world/jade_land.gd")
static func _town(): return load("res://scripts/world/lantern_land.gd")
static func lumps(p: Vector2) -> float: return load("res://scripts/world/bog_land.gd").lumps(p + Vector2(1700, 900))


## [how far off a line of points it is, how high the line is there, which side of it: 1 north, -1 south]
static func beside(line: Array, p: Vector2) -> Vector3:
	var near := INF; var out := Vector3(INF, 0, 0)
	for i in line.size() - 1:
		var a := Vector2(line[i].x, line[i].z); var b := Vector2(line[i + 1].x, line[i + 1].z); var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0); var d := p.distance_squared_to(a.lerp(b, t))
		if d < near: near = d; out = Vector3(sqrt(d), lerpf(line[i].y, line[i + 1].y, t), signf((b - a).cross(p - a)))
	return out


## The bare land: a road's width of level ground that goes down the hill, open snow beside it at the top, and rock closing in on it from where the camp is.
static func _form(q: Vector2, _half: Vector2, _n) -> float:
	var p := q + BOX.get_center(); var J = _jade(); var soft := lumps(p * 0.055) * 0.7 + lumps(p * 0.15) * 0.35; var by := beside(ROAD, p); var south := by.z < 0.0
	var wild := smoothstep(-43.0, -52.0, p.x + 2.0 * lumps(p * 0.09)); var wide := lerpf(5.2, 9.0, smoothstep(-44.0, -54.0, p.x)) if south else 4.4; var far := by.x - wide - 0.9 * lumps(p * 0.12)
	# how high the mountain is on either side
	var top: float = lerpf(3.0, 14.0, smoothstep(-44.0, -72.0, p.x)) + 0.35 * maxf(p.y - 2.0, 0.0) if south else lerpf(9.0, -5.0, smoothstep(-56.0, -80.0, p.x)); top += 5.0 * lumps(p * 0.04) + 1.5 * lumps(p * 0.11)
	var open := 0.10 * maxf(by.x - 3.0, 0.0) + 0.30 * maxf(far - 1.0, 0.0) + 0.9 * soft * smoothstep(1.0, 6.0, far); var y := minf(top, by.y + lerpf(open, J.crag(far, p, 24.0, 11.0 if south else 8.0) + 0.05 * by.x, wild)) + 0.35 * soft * smoothstep(3.0, 7.0, by.x)
	# the camp has rock behind it, the hollow has it all round
	var camp := p.distance_to(Vector2(CAMP.x, CAMP.z)) - 6.8 - 0.8 * lumps(p * 0.13); var back := -17.6 - p.y + 1.2 * lumps(p * 0.10)
	if not south: y = maxf(y, minf(top + 4.0, CAMP.y + J.crag(back, p, 17.0, 7.0))) if p.x > -57.0 and back > -4.0 else y; y = minf(y, CAMP.y + J.crag(camp, p, 15.0, 6.5)) if camp < 9.0 and p.y > -21.0 else y
	var hollow := p.distance_to(Vector2(HOLLOW.x, HOLLOW.z)) - 8.2 - 0.9 * lumps(p * 0.12)
	if hollow < 12.0: y = minf(maxf(y, HOLLOW.y + 9.0 * smoothstep(0.5, 2.5, hollow) * smoothstep(6.0, 3.6, hollow)), HOLLOW.y + J.crag(hollow, p, 15.0, 6.0))
	var path := beside(HOLLOW_PATH, p); var off := path.x - 1.3 - 0.3 * lumps(p * 0.2); if off < 7.0: y = clampf(y, path.y - 4.0 * maxf(off, 0.0), path.y + J.crag(off, p, 14.0, 5.0) + 2.2 * maxf(off, 0.0))
	y = lerpf(by.y, y, smoothstep(2.6, 4.2, by.x)) if by.x < 4.2 else y
	# down to Jade Valley's hill and its floor
	var over: float = -J.rim(p); if over < 16.0 and p.x < -54.0: y = minf(y, J._form(p - J.BOX.get_center(), Vector2.ZERO, null) + J.crag(over - 1.0, p, 20.0, 9.0) + 0.2 * maxf(over, 0.0))
	return y


## As high as next door all round, and in underneath it at the very edge. (Lantern Town and Jade Valley leave this side to us.)
static func _meets(p: Vector2) -> Vector2:
	var far := rim(p)
	if far > 6.4: return Vector2.ZERO
	var J = _jade(); var T = _town(); var in_jade: float = J.rim(p); var in_town: float = T.rim(p); var other = J if in_jade > in_town else T; var into := maxf(in_jade, in_town); var by_it := smoothstep(-6.0, -2.0, into); var next := 0.0
	var share := 1.0 - smoothstep(lerpf(3.1, 1.7, by_it), lerpf(6.4, 3.3, by_it), far)
	if into > 0.0 and other.BOX.has_point(p): next = other.ground_y(p.x, p.y) - lerpf(-0.7, 0.04, smoothstep(0.0, 1.8, into))
	elif old.is_valid(): next = old.call(p.x, p.y)
	else: return Vector2.ZERO
	if p.x < -79.0: next = lerpf(minf(next, -32.7), next, smoothstep(1.1, 2.3, beside(BROOK.slice(-3).map(func(b): return Vector3(b.x, 0, b.y)), p).x))      # (the brook's bed goes on through)
	return Vector2(next + lerpf(-0.7, 0.04, smoothstep(0.0, 1.8, far)), share)
