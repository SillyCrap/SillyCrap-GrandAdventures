extends RefCounted
## Fixed authored honey pots; stable IDs form the ordinary portion of the Bee-Lantis collection requirement.
## No random or replenished pots. Original 24 remain unchanged.
const ORIGINAL_IDS: Array[String] = [
	"pot:740:-11850",
	"pot:-850:600",
	"pot:1200:-600",
	"pot:0:-2200",
	"pot:560:3860",
	"pot:-540:4540",
	"pot:-1100:-3200",
	"pot:-300:-4300",
	"pot:-400:-6600",
	"pot:1000:-5600",
	"pot:900:-10800",
	"pot:-250:-12750",
	"pot:-900:-13200",
	"pot:0:-15500",
	"pot:-800:-18400",
	"pot:0:-9400",
	"pot:1100:-7500",
	"pot:-1100:-7500",
	"pot:-3220:-3170",
	"pot:-3100:-3170",
	"pot:-2980:-3170",
	"pot:-5900:-12715",
	"pot:-3700:-10300",
	"pot:stump_home",
]
const ADDED_SITES := {
	"pot:trail:west_bend":Vector3(-130.61,74.95753,-440.78),
	"pot:trail:spires_ridge":Vector3(-96.99,96.94461,-562.05),
	"pot:trail:upper_east":Vector3(134.91,109.4563,-625.87),
	"pot:trail:high_ridge":Vector3(112.82,128.9725,-709.84),
	"pot:trail:mine_approach":Vector3(-119.84,152.707,-750.75),
}

static func required_ids() -> Array[String]:
	var ids: Array[String] = ORIGINAL_IDS.duplicate()
	for id in ADDED_SITES:ids.append(str(id))
	return ids

static func install(level:Node3D) -> void:
	var ctor=load("res://scripts/props/honey.gd")
	for id in ADDED_SITES:
		level.add_child(ctor.new().build(ADDED_SITES[id],id))
