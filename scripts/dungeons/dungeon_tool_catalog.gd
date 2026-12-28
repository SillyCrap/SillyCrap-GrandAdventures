extends RefCounted
## Actual native pickup receipts are fixed by the five authored scenes.
## Recipe association is independent and remains unapproved/empty.
const TOOLS := {
	"hall_optical_tool":{"dungeon":"hall_of_mirrors","receipt":"hall_mirror_optical_tool_preview","name":"Mirror Optical Tool"},
	"knives_jade_fan":{"dungeon":"mountain_of_knives","receipt":"mountain_jade_fan_preview","name":"Jade Fan"},
	"cauldron_trial_bell":{"dungeon":"cauldron_of_reincarnation","receipt":"cauldron_reincarnation_bell_preview","name":"Reincarnation Bell"},
	"dragon_vault_pearl":{"dungeon":"dragon_kings_vault","receipt":"dragon_vault_pearl_preview","name":"Dragon Pearl"},
	"weaver_jade_shuttle":{"dungeon":"weaver_maidens_loom","receipt":"weaver_maiden_jade_shuttle_preview","name":"Jade Shuttle"},
}
const APPROVED_RECIPES: Dictionary = {}

static func tool_for(dungeon:String,receipt:String)->String:
	for id:String in TOOLS:
		if TOOLS[id].dungeon==dungeon and TOOLS[id].receipt==receipt:return id
	return ""

static func dungeon_for(tool:String)->String:
	return str(TOOLS.get(tool,{}).get("dungeon",""))
