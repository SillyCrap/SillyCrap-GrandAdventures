extends RefCounted
## Branch off Cliffworks near the mine, through the west hillside and
## onto a lower timber trestle running along the lake face of the stone bridge.
const TRACK := [
	Vector3(-184.2,159.80,-777.1),Vector3(-178.2,159.46,-771.7),
	Vector3(-167.1,158.39,-776.6),Vector3(-157.4,156.85,-791.5),
	Vector3(-152.2,156.31,-812.2),Vector3(-148.3,156.05,-828.4),Vector3(-137.0,155.48,-840.9),
	Vector3(-119.0,154.97,-848.8),Vector3(-100.5,154.67,-849.7),
	Vector3(-84.2,154.49,-847.2),Vector3(-72.4,154.48,-844.4),
	Vector3(-59.3,154.52,-837.7),Vector3(-60.8,154.52,-829.3),
	Vector3(-62.1,154.52,-823.1),Vector3(-59.3,154.52,-816.),
	Vector3(-56.3,154.52,-809.),Vector3(-55.4,154.52,-802.),
	Vector3(-49.9,154.62,-797.2),Vector3(-41.4,154.92,-793.9),
	Vector3(-35.8,155.12,-790.4),Vector3(-31.4,155.12,-786.7)]
const OPEN := [
	Vector3(-72.4,154.48,-844.4),Vector3(-59.3,154.52,-837.7),
	Vector3(-60.8,154.52,-829.3),Vector3(-62.1,154.52,-823.1),
	Vector3(-59.3,154.52,-816.),Vector3(-56.3,154.52,-809.),Vector3(-55.4,154.52,-802.),
	Vector3(-49.9,154.62,-797.2),Vector3(-41.4,154.92,-793.9),Vector3(-35.8,155.12,-790.4),Vector3(-31.4,155.12,-786.7)]
const ROCK := [Vector3(-167.1,158.39,-776.6),Vector3(-157.4,156.85,-791.5),
	Vector3(-152.2,156.31,-812.2),Vector3(-148.3,156.05,-828.4),Vector3(-137.0,155.48,-840.9),
	Vector3(-119.0,154.97,-848.8),Vector3(-100.5,154.67,-849.7),
	Vector3(-84.2,154.49,-847.2),Vector3(-72.4,154.48,-844.4),Vector3(-65.2,154.50,-840.8)]
const CUT := Rect2(-172.,-861.,114.,92.)
const PORTAL_RADIUS := 3.0
const REVEAL := Vector2(-837.,-797.)

static func is_open_bridge(p:Vector3)->bool:
	return p.x> -71. and p.z>=REVEAL.x and p.z<=REVEAL.y

const WEST_LABEL := "CLIFFWORKS TRANSFER"
const EAST_LABEL := "FALLS ARCADE"
