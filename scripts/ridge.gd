extends Node3D
class_name Ridge
## Cloud Dock's plateau, up the east ridge over the farm terraces, and what stands on it: the watchtower, the timber cargo dock hanging out over the drop,
## and the dolphin that calls there. The way up from the farm is the farm's own (scripts/world/farm_land.gd, CLIFF_PATH): it comes in on the south side.

const PEAK := [44.0, -70.0, 66.0, -48.5, 32.0]     # x0, z0, x1, z1, how high

var tower: Node3D
var dock: Node3D
var crane: Node3D
var ferry: DolphinFerry
var terminal: CloudDock


static func lay_ridge(level) -> void:
	level.ground(Vector3(PEAK[0], PEAK[4], PEAK[1]), Vector3(PEAK[2], PEAK[4], PEAK[3]))


func build(level) -> Ridge:
	name = "Ridge"
	var y: float = PEAK[4]
	var berth := Vector3(58.0, y + 0.15, PEAK[1] - 9.0)
	var destination := Vector3(2.0, MountainLevel.SUMMIT.y + 17.0, -172.0)
	terminal = CloudDock.new().build(berth, destination, level.terrain, true)
	add_child(terminal)
	tower = terminal.tower
	dock = terminal.dock
	crane = terminal.crane
	ferry = DolphinFerry.new().build(null, berth, destination,           # existing stations and trip stay put
		Vector3(58.0, y, PEAK[1] + 1.5), Vector3(4.0, MountainLevel.SUMMIT.y, -171.0))
	add_child(ferry)
	return self
