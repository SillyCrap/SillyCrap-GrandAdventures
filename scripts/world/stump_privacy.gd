extends RefCounted
## Stiffles and Larry's hidden wood: ambient actors only. Player movement,
## checkpoints, terrain, story daughter/son and the kids are not filtered here.
const WOOD := preload("res://scripts/world/stump_wood.gd")
# Keep the protected air volume identical to the existing Walter and snow
# encounter sanctuary, including the ivy approach, at every altitude.
const AIR := Rect2(WOOD.BOX.position - Vector2(10.,10.), WOOD.BOX.size + Vector2(23.,20.))
# The wood's eastern terrain overlaps the public bog under its cliffs. On
# foot protect the interior to the wall at x=-218 and the private crack to
# its ivy mouth, not the public bog beyond it.
const FOOT := Rect2(WOOD.BOX.position, Vector2(-218. - WOOD.BOX.position.x, WOOD.BOX.size.y))
const CRACK := Rect2(-218., -64., 15., 34.)

static func _touches(a: Vector3, b: Vector3, rect: Rect2, margin: float) -> bool:
	var area := rect.grow(maxf(0., margin))
	var p := Vector2(a.x, a.z)
	var d := Vector2(b.x, b.z) - p
	var lo := 0.
	var hi := 1.
	for axis in 2:
		if absf(d[axis]) <= .000001:
			if p[axis] < area.position[axis] or p[axis] > area.end[axis]:
				return false
		else:
			var x := (area.position[axis] - p[axis]) / d[axis]
			var y := (area.end[axis] - p[axis]) / d[axis]
			lo = maxf(lo, minf(x, y))
			hi = minf(hi, maxf(x, y))
			if lo > hi:
				return false
	return true

static func air_segment_allowed(a: Vector3, b: Vector3, margin := 0.) -> bool:
	return not _touches(a, b, AIR, margin)

static func air_allowed(at: Vector3, margin := 0.) -> bool:
	return air_segment_allowed(at, at, margin)

static func foot_segment_allowed(role: String, a: Vector3, b: Vector3, margin := 0.) -> bool:
	if role == "ratkid":
		return true # The kids are the explicit story exception.
	return not _touches(a, b, FOOT, margin) and not _touches(a, b, CRACK, margin)

static func foot_allowed(role: String, at: Vector3, margin := 0.) -> bool:
	return foot_segment_allowed(role, at, at, margin)
