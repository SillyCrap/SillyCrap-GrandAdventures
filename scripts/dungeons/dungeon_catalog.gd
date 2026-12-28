extends RefCounted
## Owner-confirmed identity only. Do not confuse these with Tarot bosses,
## capture beasts, the ordinary Honey Bog pagoda, or an inventory recipe.
const IDS: Array[String] = [
	"hall_of_mirrors",
	"mountain_of_knives",
	"cauldron_of_reincarnation",
	"dragon_kings_vault",
	"weaver_maidens_loom",
]
const NAMES := {
	"hall_of_mirrors":"Hall of Mirrors",
	"mountain_of_knives":"Mountain of Knives",
	"cauldron_of_reincarnation":"Cauldron of Reincarnation",
	"dragon_kings_vault":"Dragon King's Vault",
	"weaver_maidens_loom":"Weaver Maiden's Loom",
}
const THEME := "Diyu"
const PORTAL_TYPE := "shadow"
# No actual terrain survey/interior completion or owner-approved recipe
# exists yet. Only a reviewed, authored site may populate this table.
# Never accept a site/scene path/slot/part from an arbitrary client.
const APPROVED_SITES: Dictionary = {}

static func has_id(id: String) -> bool:
	return IDS.has(id)

static func display_name_for(id: String) -> String:
	return str(NAMES.get(id,""))

static func identity_for(id: String) -> Dictionary:
	if not has_id(id):return {}
	return {"id":id,"name":display_name_for(id),"theme":THEME,"entrance":PORTAL_TYPE,"hidden":true,"optional":true}

static func approved_site(id: String) -> Dictionary:
	if not has_id(id):return {}
	var row: Dictionary=APPROVED_SITES.get(id,{})
	return row.duplicate(true)

static func scene_ready(id: String)->bool:
	# Required future checked fields: exact site identity, genuine scene
	# resource, stable interior/recovery anchors and surface route survey.
	# No recipe category or completion receipt can be inferred from these.
	var row:=approved_site(id)
	return not row.is_empty() and str(row.get("site_id",""))!="" and str(row.get("interior_scene","")).begins_with("res://") and not str(row.get("surface_gate_path","")).is_empty() and not str(row.get("surface_return_path","")).is_empty() and not str(row.get("interior_entry_path","")).is_empty() and not str(row.get("interior_exit_path","")).is_empty() and ResourceLoader.exists(str(row.get("interior_scene","")),"PackedScene")
