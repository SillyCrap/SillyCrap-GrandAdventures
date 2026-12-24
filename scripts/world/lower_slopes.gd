extends RefCounted
## The land between and round the lower places: the ridge south of the bog and Jade Valley, the pass, the walls of the climb, the shoulders
## up to the high mountain and the foot of it all in the mist. Worked out beforehand (tools/land/lower.sh) and set into the old land
## (terrain.gd, SET_IN) like the bog, Jade Valley and Lantern Town, which it meets at their edges. All in the world's own metres.
##
## Moved a road, a floor or a building down here? Run tools/land/lower.sh and commit assets/land/lower_slopes.res with your change.
## tests/lower_slopes_qa.gd says when that's been forgotten.

const FILE := "res://assets/land/lower_slopes.res"
const BOX := Rect2(-220, -240, 380.1, 350)          # as much of it as lies in the old land (it goes on outside, to the east and south)
## What's still the old land: Cloud Dock, its harbour and the way to Medusa's shrine. (On the south it ends a little inside the farm's edge.)
const STILL_OLD := [Vector2(22, -124), Vector2(162, -124), Vector2(162, -79), Vector2(122, -79), Vector2(122, -60), Vector2(120.5, -40), Vector2(119, -36), Vector2(112, -39.4), Vector2(101, -38.6), Vector2(90, -38.6), Vector2(78, -41), Vector2(66, -44.2), Vector2(44, -44.2), Vector2(38, -46), Vector2(22, -64)]
const ORDER := {"place": {"snow": 0.62, "green": 0.62}, "seed": 47, "stone": Color(0.95, 0.98, 1.03), "scatter": {
	"pine": {"share": 2.1, "also": {"wood": [0.42, 0.56], "clump": [0.20, 0.46]}}, "tall pine": {"per": 0.011, "also": {"wood": [0.54, 0.68]}}, "leaning pine": {"share": 1.3}, "crag": {"share": 0.7}, "boulder": {"share": 0.9}}}

static var old: Callable                            # how high the old land was (world x, z)
static var bare := false                            # (for the survey: the land without this)
static var _it: Resource
static var _there := -1


static func there() -> bool:
	if _there < 0: _there = int(ResourceLoader.exists(FILE))
	return _there == 1 and not bare


static func baked() -> Resource:
	if _it == null: _it = load(FILE)
	return _it


## The rock, the snow, the trees and what you bump into, for the terrain to put up.
static func put_up() -> Node3D: var root: Node3D = baked().build(); root.name = "LowerSlopes"; return root


static func land(): return baked().land()


## How far inside the old part (x, z) is, in metres; under nought outside it.
static func old_part(x: float, z: float) -> float:
	var p := Vector2(x, z); var near := INF; var b: Vector2 = STILL_OLD[-1]
	for a: Vector2 in STILL_OLD: near = minf(near, p.distance_to(Geometry2D.get_closest_point_to_segment(p, b, a))); b = a
	return near if Geometry2D.is_point_in_polygon(p, PackedVector2Array(STILL_OLD)) else -near


static func covers(x: float, z: float) -> bool: return there() and BOX.has_point(Vector2(x, z)) and old_part(x, z) < 0.0


static func ground_y(x: float, z: float) -> float:
	var it := baked(); var fx := clampf((x - it.from.x) / it.step, 0.0, it.w - 1.001); var fz := clampf((z - it.from.y) / it.step, 0.0, it.d - 1.001); var i := int(fx); var j := int(fz); var u := fx - i; var v := fz - j; var k: int = j * it.w + i; var h: PackedFloat32Array = it.h
	if u + v <= 1.0: return h[k] + (h[k + 1] - h[k]) * u + (h[k + it.w] - h[k]) * v
	return h[k + it.w + 1] + (h[k + it.w] - h[k + it.w + 1]) * (1.0 - u) + (h[k + 1] - h[k + it.w + 1]) * (1.0 - v)
