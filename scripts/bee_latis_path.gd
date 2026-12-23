extends RefCounted
## Local -Z points out through wall sector 11. The same section drives the
## roof relief, the north guard, the mountain collision and the walking grade.
const ORIGIN := Vector3(-194.94, -50.16, -236.68)      # (the sealed gate, at the back of the Queen's cave)
const YAW := PI / 8.0
const START := 5.0
const CREST := 141.0
const RISE := 68.0
# In the city's own metres. The mountain's rock is cut back round these (scripts/world/mountain_rock.gd, bee_lantis()).
const PLAZA := Vector3(0,-5.77,-43.7)
const BALCONIES := [Vector3(-26,-3.82,-43.7),Vector3(26,-2.22,-43.7)]
const MOUNTAIN_CUT := Rect2(-231,-305,32,45)

static func local(at: Vector3) -> Vector3:
	return (at - ORIGIN).rotated(Vector3.UP, -YAW)

static func height(run: float) -> float:
	return RISE * clampf((run - START) / (CREST - START), 0.0, 1.0)

static func point(run: float) -> Vector3:
	return Vector3(0, height(run), -run)

static func inside(at: Vector3, margin: float = 0.0) -> bool:
	if at.x > -183 or at.x < -259 or at.z > -220 or at.z < -377:
		return false
	var p := local(at)
	var dy := p.y - height(-p.z)
	return absf(p.x) < 3.08 + margin and p.z < 0.0 and p.z > -CREST \
		and dy > -0.95 - margin and dy < 5.65 + margin

static func shelter(at: Vector3) -> float:
	if not inside(at):
		return 0.0
	return 1.0 - smoothstep(CREST - 11.0, CREST, -local(at).z)

static func behind_arch(center: Vector3) -> bool:
	var p := local(center)
	return absf(p.x) < 3.42 and p.z < -2.7 and p.z > -11.0 and p.y < 5.65
