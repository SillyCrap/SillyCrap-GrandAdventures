extends Node3D
class_name Ridge
## Cloud Dock's plateau, up the east ridge over the farm terraces, and the dolphin that calls there. The ground is scripts/world/dock_land.gd, what stands on it
## dock_place.gd, who's about dock_folk.gd (docs/cloud-dock.md). The way up from the farm is the farm's own (scripts/world/farm_land.gd, CLIFF_PATH): it comes in on the south side.

const PEAK := [44.0, -70.0, 66.0, -48.5, 32.0]     # x0, z0, x1, z1, how high (the yard)

var place: Node3D
var tower: Node3D                                   # the lookout
var dock: Node3D                                    # the main wharf
var crane: Node3D                                   # the one with the wheel you run in
var ferry: DolphinFerry


static func lay_ridge(level) -> void:
	level.ground(Vector3(PEAK[0], PEAK[4], PEAK[1]), Vector3(PEAK[2], PEAK[4], PEAK[3]))


func build(level, legacy_ferry:=true) -> Ridge:
	name = "Ridge"
	place = preload("res://scripts/world/dock_place.gd").new().build(level); add_child(place)
	tower = place.made.Lookout; dock = place.made.Main; crane = place.made.get("Crane")
	if legacy_ferry:
		var berth := Vector3(58.0, PEAK[4] + 0.15, PEAK[1] - 9.0)                # (the passenger network puts its own dolphins in this one's place: passenger_dolphin_network.gd)
		ferry = DolphinFerry.new().build(null, berth, Vector3(2.0, MountainLevel.SUMMIT.y + 17.0, -172.0), Vector3(58.0, PEAK[4], PEAK[1] + 1.5), Vector3(4.0, MountainLevel.SUMMIT.y, -171.0))
		add_child(ferry)
	return self
