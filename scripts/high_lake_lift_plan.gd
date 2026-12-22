extends RefCounted

# Falls Arcade sits under the SOUTH market shelf, not Cliffworks.
const CENTER := Vector2(-38.5, -791.5)
const LOWER := 160.18
const UPPER := 168.59
const HALF := 1.73
const CARVE_HALF := 1.88
const MASK := Rect2(-45.0, -798.0, 13.0, 13.0)

static func shaft_air(p: Vector3, padding := 0.0) -> bool:
	return p.y > LOWER - .32 - padding and p.y < UPPER + 3.5 + padding \
		and absf(p.x - CENTER.x) < CARVE_HALF + padding \
		and absf(p.z - CENTER.y) < CARVE_HALF + padding
