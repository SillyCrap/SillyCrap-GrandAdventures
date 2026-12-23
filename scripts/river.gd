extends Node3D
class_name River
## The glacier river: it comes up out of the rocks beside Medusa's shrine, goes over the cliff by Casey's tavern, winds south between the town and
## the farm terraces and falls away off the lookout towards the valley. The river itself, its falls and its bridges are Lantern Town's
## (scripts/world/lantern_land.gd). This is its spring, and the channel it once cut in the old land (Terrain asks, see carve()), which the new land meets.

const POINTS := [Vector2(45, -6), Vector2(40, 8), Vector2(35.5, 20), Vector2(34, 32), Vector2(33, 44),
	Vector2(30.5, 56), Vector2(25, 68), Vector2(16, 80), Vector2(6, 94), Vector2(-4, 108)]
const CULVERT := preload("res://scripts/stream_culvert.gd")
const SPRING := preload("res://scripts/river_head_spring.gd")
const TOWN_LAND := preload("res://scripts/world/lantern_land.gd")
const WIDTH := 3.2                  # half the water's width
const DEPTH := 1.3                  # the bed, below the water

static var _levels := PackedFloat32Array()   # the water's height at each point (running downhill)


## The water's height at each point, from the land before it was cut (so it always runs downhill).
static func levels(raw: Callable) -> PackedFloat32Array:
	if _levels.is_empty():
		var lv := PackedFloat32Array()
		var prev := INF
		for p in POINTS:
			var lowest := INF                                            # (the lowest ground across it)
			for k in 5:
				var a := TAU * k / 5.0
				lowest = minf(lowest, raw.call(p.x + cos(a) * WIDTH, p.y + sin(a) * WIDTH))
			var y := minf(lowest - 0.6, prev - 0.3)
			lv.append(y)
			prev = y
		_levels = lv
	return _levels


## The nearest point of the river to (x, z): [distance, water height there, how far along (index + t)].
static func nearest(x: float, z: float) -> Array:
	var best := INF; var wy := 0.0; var along := 0.0
	var p := Vector2(x, z)
	for i in POINTS.size() - 1:
		var a: Vector2 = POINTS[i]; var b: Vector2 = POINTS[i + 1]
		var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
		var d := p.distance_to(a.lerp(b, t))
		if d < best:
			best = d; along = i + t
			wy = lerpf(_levels[i], _levels[i + 1], t) if _levels.size() == POINTS.size() else 0.0
	return [best, wy, along]


## Terrain's height at (x, z) with the river's channel cut into it.
static func carve(x: float, z: float, h: float) -> float:
	if _levels.is_empty():
		return h
	var n := nearest(x, z)
	var d: float = n[0]
	var shaped := h
	if d <= WIDTH * 2.6:
		var bed: float = n[1] - DEPTH
		var bank: float = bed + maxf(0.0, d - WIDTH * 0.55) * 1.1
		shaped=lerpf(h, minf(h, bank), 1.0-smoothstep(WIDTH*1.3,WIDTH*2.6,d))
	# Keep the source graded behind the old head and off the live stair,
	# shrine bridge and trails. The existing downstream river is unchanged.
	if x>36.0 and x<52.0 and z>-28.0 and z<-7.0:
		var up := (Vector2(POINTS[0])-Vector2(POINTS[1])).normalized()
		var delta := Vector2(x,z)-Vector2(POINTS[0])
		shaped=SPRING.grade(Vector2(delta.dot(up.orthogonal()),delta.dot(up)),shaped,_levels[0])
	return shaped


## The spring it comes out of, and where it goes in under the rocks at the edge of the world. (All the water in between is Lantern Town's:
## scripts/world/lantern_land.gd.)
func build(terrain: Terrain) -> River:
	name = "River"
	var a: Vector2 = POINTS[0]; var upstream := (a - Vector2(POINTS[1])).normalized(); add_child(SPRING.new().build(terrain, a, upstream, _levels[0]))
	var out: Vector2 = TOWN_LAND.RIVER[-1]; var way: Vector2 = (out - TOWN_LAND.RIVER[-2]).normalized(); var lip := out - way * 0.4
	CULVERT.place(self, Vector3(lip.x, TOWN_LAND.water_y(lip), lip.y), Vector3(-way.x, 0, -way.y), 3.74, "LowerValleyDrain")
	return self
