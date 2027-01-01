extends RefCounted
## Local device preferences, independent of campaign slots and LAN world state.
const FILE := "user://combat_controls.cfg"
const VIEWS := ["Assisted", "Wide", "Manual"]
const AIM := ["Standard","Fine","Fast"]
const RATES := [1.,.62,1.30]
static var config: ConfigFile

static func read(slot:int, key:String) -> int:
	if config == null:
		config = ConfigFile.new()
		var err := config.load(FILE)
		if err != OK and err != ERR_FILE_NOT_FOUND:push_warning("Combat settings could not be loaded")
	var value = config.get_value("P%d"%slot,key,0)
	return clampi(value,0,2 if key in ["view","aim"] else 1) if value is int else 0

static func cycle(slot:int, key:String) -> void:
	var next := (read(slot,key)+1) % (3 if key in ["view","aim"] else 2)
	config.set_value("P%d"%slot,key,next)
	if config.save(FILE) != OK:push_warning("Combat settings could not be saved")
