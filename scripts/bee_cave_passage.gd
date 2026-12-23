class_name BeeCavePassage
extends RefCounted
## Where the Queen's cave is: the way down from the honey cave's mouth, and the hall (world/queen_cave.gd draws it; tools/land/sculpt_hive.py cut it).
## The terrain leaves a hole for it, and the camera, the weather and the map ask here whether somebody's inside.

const MOUTH := Vector3(-181.0, -30.02, -135.4)
const CHAMBER := Vector3(-181.0, -58.5, -204.0)     # the middle of the hall, as high as the honey
const CHAMBER_R := 50.0
const SHAFT := Vector2(-180.45, -148.4)             # the crack in the tunnel's roof
const HALF_W := 3.28
const ROOF_H := 5.0                                # (over the way down: the ground above keeps clear of that)
## Down the middle, to the top of the first bridge. (Heights from the sculpture: spots.res "down".)
const ROUTE := [
	Vector3(-181.0, -30.10, -134.25), Vector3(-181.0, -30.09, -138.0), Vector3(-181.0, -31.75, -142.15), Vector3(-180.7, -34.3, -147.2),
	Vector3(-176.4, -38.1, -155.0), Vector3(-177.6, -42.3, -162.8), Vector3(-182.6, -46.1, -169.6), Vector3(-181.6, -49.45, -176.5), Vector3(-181.0, -49.45, -182.0),
]


static func centerline() -> PackedVector3Array: return PackedVector3Array(ROUTE)


## The ground's cut away here, where the way in goes through it.
static func terrain_opening(x: float, z: float) -> bool:
	if x < -187.0 or x > -175.0 or z < -151.4 or z > -138.1: return false
	return (absf(x - MOUTH.x) <= 3.55 and z <= -140.0 and z >= -148.7) or Vector2(x, z).distance_squared_to(SHAFT) < 5.76


static func floor_at_z(z: float) -> float:
	for i in ROUTE.size() - 1:
		var a: Vector3 = ROUTE[i]; var b: Vector3 = ROUTE[i + 1]
		if z > b.z: return lerpf(a.y, b.y, clampf((z - a.z) / (b.z - a.z), 0.0, 1.0))
	return CHAMBER.y


## Is that in here? (Then falling a long way is all right, and it's the Bee Cave you're in.)
static func protects_fall(pos: Vector3) -> bool:
	if pos.z > -137.0 or pos.z < CHAMBER.z - CHAMBER_R or absf(pos.x - CHAMBER.x) > CHAMBER_R or pos.y > -27.0 or pos.y < CHAMBER.y - 21.0: return false
	if Vector2(pos.x - CHAMBER.x, pos.z - CHAMBER.z).length_squared() < CHAMBER_R * CHAMBER_R and pos.z < -174.0: return true
	var q := Vector2(pos.x, pos.z)
	for i in ROUTE.size() - 1:
		var a: Vector3 = ROUTE[i]; var b: Vector3 = ROUTE[i + 1]; var from := Vector2(a.x, a.z); var d := Vector2(b.x, b.z) - from; var t := clampf((q - from).dot(d) / d.length_squared(), 0.0, 1.0)
		if q.distance_squared_to(from + d * t) < 7.3 * 7.3 and pos.y < lerpf(a.y, b.y, t) + 12.0: return true
	return false
