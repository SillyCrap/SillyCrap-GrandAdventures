extends RefCounted
## Jade Valley's own ground (docs/WORLD_ROUTE.md, stop 3; docs/refs/world_map.jpg): the only flat land on the mountain, with a walled city on
## it. The river comes out of a hole high up in the east cliff, falls into a pool, runs down between the city and the hill, turns along the
## south wall and goes underground again where the honey bog begins. East of it the hill goes up in three steps, with houses on them. Green
## and mild: the snow starts further up, at Lantern Town.
##
## It's set into the old land like the bog (terrain.gd, SET_IN), and meets it at its edges. All in the world's own metres.

const BOX := Rect2(-148.5, -160, 92.5, 148)         # (it goes in under the bog's edge a little)
const FLOOR := -32.0                              # the valley's floor, outside the walls
const TOWN := -31.55                              # and inside them
const HILL := [-28.0, -23.3, -18.6]               # the three steps of the hill
const WALL := [Vector2(-139.5, -131.5), Vector2(-129.0, -133.6), Vector2(-101.5, -131.0), Vector2(-99.4, -108.0), Vector2(-100.9, -84.0), Vector2(-100.4, -44.5), Vector2(-119.0, -43.6), Vector2(-138.6, -44.5), Vector2(-140.6, -74.0), Vector2(-139.2, -104.0)]      # where the middle of the city wall goes
const SPRING := Vector2(-71.5, -141.8)            # the hole in the cliff it all comes out of
const BROW := 6.5                                 # and how high that is
const RIVER := [Vector2(-67.5, -142.2), Vector2(-72, -141.9), Vector2(-77, -141.4), Vector2(-81.5, -140.8), Vector2(-86.5, -138.5), Vector2(-90, -128), Vector2(-91.4, -112), Vector2(-90.6, -95), Vector2(-91.6, -78), Vector2(-90.8, -58), Vector2(-91.2, -45), Vector2(-96, -35.8), Vector2(-108, -33.2), Vector2(-123, -32.6), Vector2(-135, -33.4), Vector2(-142.5, -34.0)]
const PAGODA := Vector2(-129.8, -123.6)           # on its own little hill, in the garden behind the hall
const BROOK := [Vector2(-76.4, -33.0), Vector2(-80.4, -35.0), Vector2(-84.0, -36.6), Vector2(-88.2, -38.4), Vector2(-93.4, -40.2)]      # what comes down beside the road from the pass (pass_land.gd), into the river
const CORNER := Vector2(-80.0, -51.0)             # east and south of here the old land stays: it's the way down from Lantern Town

static var _land
static var old: Callable


static func order() -> Dictionary:
	return {"form": _form, "high": 1.0, "at": BOX.get_center(), "size": BOX.size, "seed": 41, "step": 1.25, "wear": 0.12, "blocky": 0.65, "meets": _meets,
		"place": {"green": 0.85, "wet": 0.25, "mud": 0.12, "water": 0.4}, "climate": true,
		"scatter": {"pine": {"per": 0.006}, "leaning pine": {"per": 0.04}, "flowers": {"per": 0.35}, "bamboo": {"per": 0.02}, "blossom": {"per": 0.012}, "reeds": {"per": 0.8}, "cobbles": {"per": 0.3}, "fern": {"per": 0.35}},
		"floors": load("res://scripts/world/jade_town.gd").plots(),
		"with": load("res://scripts/world/jade_town.gd").yards() + [
			{"add": "river", "through": RIVER, "wander": 1.0, "wide": 7.4, "deep": 1.15, "source": 0.55, "frozen": 0.0},
			{"add": "river", "through": BROOK, "wander": 0.2, "wide": 2.1, "deep": 0.5, "source": 0.9, "frozen": 0.0, "step": 0.4, "levels": [[BROOK[0], -31.98], [BROOK[1], -32.0], [BROOK[2], -32.1], [BROOK[3], -32.6], [Vector2(-91.0, -39.4), -33.05]]},
			{"add": "road", "through": [Vector2(-79.6, -46.1), Vector2(-81.4, -46.6), Vector2(-83.6, -48.2), Vector2(-84.6, -52), Vector2(-84.4, -59), Vector2(-84.0, -67), Vector2(-84.4, -76)], "find": false, "wide": 4.2, "edge": "", "beside": false, "steep": 0.25, "levels": [[Vector2(-79.6, -46.1), -31.9], [Vector2(-83.6, -48.2), -31.85], [Vector2(-84.6, -54.0), -31.32], [Vector2(-84.4, -59.0), -31.24]]},
			{"add": "road", "through": [Vector2(-84.0, -57.5), Vector2(-88, -57.5), Vector2(-94, -57.5), Vector2(-99.5, -57.5)], "find": false, "wide": 5.0, "edge": "", "beside": false, "bridge": "stone", "steep": 0.3},
			{"add": "road", "kind": "track", "through": [Vector2(-84.4, -84.0), Vector2(-91, -84.0), Vector2(-98.0, -84.0)], "find": false, "wide": 3.2, "edge": "", "beside": false, "bridge": "wood", "steep": 0.3},
			{"add": "road", "kind": "stairs", "through": [Vector2(-84.4, -73), Vector2(-79.6, -75.4), Vector2(-75.2, -78.4), Vector2(-70.2, -80.2), Vector2(-66.0, -79.7), Vector2(-63.0, -79.2)], "find": false, "wide": 2.8, "edge": "", "beside": {"lamps": 10.0, "rail": false, "flags": 1, "shrines": 0, "cairns": 0, "banks": 0}, "ends": [-31.9, -18.65], "steep": 0.62},
			{"add": "road", "kind": "track", "through": [Vector2(-146, -60.3), Vector2(-143.6, -58.4), Vector2(-139, -57.5)], "find": false, "wide": 4.0, "edge": "", "beside": false, "steep": 0.2},
			{"add": "road", "kind": "track", "through": [Vector2(-146.4, -44.5), Vector2(-146.5, -52), Vector2(-146.2, -59.6)], "find": false, "wide": 3.4, "edge": "", "beside": false, "steep": 0.2},
			{"add": "road", "kind": "track", "through": [Vector2(-146, -102.6), Vector2(-144.0, -108), Vector2(-144.2, -121), Vector2(-146.0, -127), Vector2(-146.2, -134.6), Vector2(-143.6, -138.8), Vector2(-134, -139.6), Vector2(-126, -139.2), Vector2(-117, -141), Vector2(-104, -140.5)], "find": false, "wide": 3.4, "edge": "", "steep": 0.2},
			{"add": "road", "kind": "track", "through": [Vector2(-117, -141), Vector2(-117, -136), Vector2(-117, -131)], "find": false, "wide": 4.0, "edge": "", "beside": false, "steep": 0.2},
		]}


static func land():
	if _land == null: _land = load("res://scripts/land/land_maker.gd").plan(order())
	return _land


static func ground_y(x: float, z: float) -> float:
	# Explicit source QA only: exact original native ground interpolation.
	# The header never constructs/authorizes a physical owner.
	var cached:float=load("res://scripts/world/cold_region_query_qa.gd").height("jade",x,z)
	if is_finite(cached):return cached
	return land().height(x,z)
static func covers(x: float, z: float) -> bool: return rim(Vector2(x, z)) > 1.6


## How far it is from the edge of our land, going in.
static func rim(p: Vector2) -> float:
	var west := p.x - BOX.position.x + 1.4 * smoothstep(-138.0, -135.0, p.y) * smoothstep(-26.0, -29.0, p.y)      # (no strip of old land between us and the bog)
	var box := minf(minf(west, BOX.end.x - p.x), minf(p.y - BOX.position.y, BOX.end.y - p.y)); var out := (CORNER - p).max(Vector2.ZERO) if p.x < CORNER.x or p.y < CORNER.y else Vector2.ZERO
	return minf(box, out.length()) if out != Vector2.ZERO else minf(box, -1.0)


static var _poly := PackedVector2Array()
static func in_town(p: Vector2) -> bool:
	if _poly.is_empty(): _poly = PackedVector2Array(WALL)
	return p.x > -141.0 and p.x < -99.0 and Geometry2D.is_point_in_polygon(p, _poly)


## The bare land: flat, cliffs on three sides of it, the hill in steps on the fourth.
static func _form(q: Vector2, _half: Vector2, _n) -> float:
	var p := q + BOX.get_center(); var y := FLOOR + (lumps(p * 0.05) * 0.5 + lumps(p * 0.14) * 0.25) * (0.1 if in_town(p) else 1.0) + 0.1
	if in_town(p): y = TOWN + 1.9 * (1.0 - smoothstep(5.0, 10.5, p.distance_to(PAGODA)))
	var south := p.y - (-27.0 + lumps(p * 0.045 + Vector2(70, 3)) * 2.6); var north := (-151.0 + lumps(p * 0.04 + Vector2(9, 31)) * 4.0) - p.y; var east := p.x - (-84.0 + lumps(p * 0.05 + Vector2(5, 80)) * 3.0)
	var hill := smoothstep(-103.0, -96.0, p.y) * smoothstep(-47.0, -54.0, p.y)
	y += crag(south, p, 88.0, 16.5) + crag(north, p, 15.0, 9.0) + crag(east, p, 84.0, 25.0) * smoothstep(-96.0, -103.0, p.y)
	# (a slot in the east cliff: the river comes along the bottom of it, high up, and goes over the edge into a hollow at its foot)
	var slot := smoothstep(6.4, 4.6, absf(p.y - SPRING.y) + lumps(p * 0.2) * 0.8) * smoothstep(-65.0, -67.0, p.x); var bowl := smoothstep(9.5, 6.0, p.distance_to(Vector2(-84.5, SPRING.y)) + lumps(p * 0.16) * 1.6); y = lerpf(y, BROW + 0.5, slot * smoothstep(-80.6, -79.6, p.x)); y = lerpf(y, FLOOR, maxf(bowl, slot * smoothstep(-90.0, -88.0, p.x)) * smoothstep(-79.6, -80.6, p.x))
	return lerpf(y, _steps(p), hill) if p.x > -87.5 and hill > 0.0 else y


## The hill: three broad ledges, one behind the other, that bend with it.
static func _steps(p: Vector2) -> float:
	var x := p.x + 1.2 * sin(p.y * 0.085 + 1.0) + lumps(p * 0.09) * 0.6; var from := [-81.0, -71.7, -62.4]; var y := FLOOR      # (as deep as a house, and room to walk past the front of it)
	for i in 3: y = lerpf(y, HILL[i] + lumps(p * 0.1) * 0.12, smoothstep(from[i], from[i] + 1.5, x))
	return y


## A rock face [far] metres in from its foot: buttresses and gullies, a broken lower wall, a ledge wide enough for pines, and another wall behind it.
static func crag(far: float, p: Vector2, tall: float, deep: float) -> float:
	if far < -5.0: return 0.0
	var rib := 1.0 - 2.0 * absf(lumps(p * 0.052 + Vector2(33, 7))); far += (rib - 0.35) * 0.17 * deep + lumps(p * 0.19) * 1.1
	var low := (0.40 + 0.16 * lumps(p * 0.03 + Vector2(61, 13))) * tall; var B = load("res://scripts/world/bog_land.gd")
	return B.cliff(far, p, low, deep * 0.33) + B.cliff(far - deep * (0.50 + 0.12 * lumps(p * 0.06 + Vector2(5, 44))), p + Vector2(70, 0), tall - low, deep * 0.42)
static func lumps(p: Vector2) -> float: return load("res://scripts/world/bog_land.gd").lumps(p + Vector2(400, 0))


## Level with the old land all round, and in underneath it at the very edge.
static func _meets(p: Vector2) -> Vector2:
	if not old.is_valid(): return Vector2.ZERO
	var far := rim(p); var share := 1.0 - smoothstep(3.1, 6.2, far)
	if share <= 0.0: return Vector2.ZERO
	if far < 1.8 and load("res://scripts/world/pass_land.gd").rim(p) > -2.0: return Vector2(-75.0, 1.0) if far < -0.6 else Vector2(INF, lerpf(0.7, -0.04, smoothstep(0.0, 1.8, far)) + maxf(-far, 0.0) * 12.0)      # (the pass comes to meet us: in underneath it at the very edge, and past that right down out of its way)
	share *= 1.0 - smoothstep(-5.0, -1.5, load("res://scripts/world/pass_land.gd").rim(p))      # (the pass comes to meet us)
	return Vector2(old.call(p.x, p.y) + lerpf(-0.7, 0.04, smoothstep(0.0, 1.8, far)), share)
