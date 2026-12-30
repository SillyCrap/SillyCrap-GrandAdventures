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
const APPROVED_SITES: Dictionary = {
	"hall_of_mirrors": {
		"site_id":"diyu_hall_lantern_pass_north_ledge",
		"interior_scene":"res://dungeons/hall_of_mirrors.tscn",
		"surface_gate_path":"Threshold",
		"surface_return_path":"ReturnPad",
		"interior_entry_path":"EntryMarker",
		"interior_exit_path":"ExitGate",
		"surface_world_transform":Transform3D(Basis(Vector3.UP,-2.094395102),Vector3(-61.75,89.28569775,-527.0)),
		"interior_world_transform":Transform3D(Basis.IDENTITY,Vector3(2500.0,600.0,-2200.0)),
		"interior_bounds_local":AABB(Vector3(-40.0,-10.0,-15.0),Vector3(80.0,32.0,80.0)),
		"aperture":Vector2(2.25,2.40),
	},
	"mountain_of_knives": {
		"site_id":"diyu_knives_frostbite_hollow",
		"interior_scene":"res://dungeons/mountain_of_knives.tscn",
		"surface_gate_path":"Threshold",
		"surface_return_path":"ReturnPad",
		"interior_entry_path":"EntryMarker",
		"interior_exit_path":"ExitGate",
		"surface_world_transform":Transform3D(Basis(Vector3.UP,-PI/2.),Vector3(-106.0,165.80,-922.0)),      # (owner, Dec 30: "spread out across the world"; it stood 95 m from the Hall's)
		"interior_world_transform":Transform3D(Basis.IDENTITY,Vector3(2750.0,600.0,-2400.0)),
		"interior_bounds_local":AABB(Vector3(-40.0,-10.0,-15.0),Vector3(80.0,32.0,80.0)),
		"aperture":Vector2(2.25,2.40),
	},
	# Actual original Old Survey Walk widening reached by its existing secret
	# rail. Native source compact gate/pad + both body-shape approaches
	# measured in detached source; complete actual Main approval pending
	# this source candidate's campaign regression.
	"cauldron_of_reincarnation": {
		"site_id":"diyu_cauldron_old_survey_walk",
		"interior_scene":"res://dungeons/cauldron_of_reincarnation.tscn",
		"surface_gate_path":"Threshold",
		"surface_return_path":"ReturnPad",
		"interior_entry_path":"EntryMarker",
		"interior_exit_path":"ExitGate",
		"surface_world_transform":Transform3D(Basis(Vector3.UP,PI/2.),Vector3(254.5,-209.20090579986572,-224.0)),
		"interior_world_transform":Transform3D(Basis.IDENTITY,Vector3(3000.0,600.0,-2600.0)),
		"interior_bounds_local":AABB(Vector3(-40.0,-10.0,-15.0),Vector3(80.0,32.0,80.0)),
		"aperture":Vector2(1.50,2.25),
	},
	# Actual secluded HighLake eastern shoulder on original native path,
	# grounded original sculpted rock, real native return/stone tread.
	# Resident-local only, no recipe mapping or additional checkpoint.
	"dragon_kings_vault": {
		"site_id":"diyu_dragon_highlake_east_recess",
		"interior_scene":"res://dungeons/dragon_kings_vault.tscn",
		"surface_gate_path":"Threshold",
		"surface_return_path":"ReturnPad",
		"interior_entry_path":"EntryMarker",
		"interior_exit_path":"ExitGate",
		"surface_world_transform":Transform3D(Basis(Vector3.UP,PI),Vector3(110.25,167.9341,-858.5)),
		"interior_world_transform":Transform3D(Basis.IDENTITY,Vector3(3250.0,600.0,-2800.0)),
		"interior_bounds_local":AABB(Vector3(-40.0,-10.0,-15.0),Vector3(80.0,32.0,80.0)),
		"aperture":Vector2(1.50,2.25),
	},
	# Actual original Summit shoulder compact gate with preserved eastern
	# native path and authentic lower stone courses. Resident-local only.
	"weaver_maidens_loom": {
		"site_id":"diyu_weaver_summit_recess",
		"interior_scene":"res://dungeons/weaver_maidens_loom.tscn",
		"surface_gate_path":"Threshold",
		"surface_return_path":"ReturnPad",
		"interior_entry_path":"EntryMarker",
		"interior_exit_path":"ExitGate",
		"surface_world_transform":Transform3D(Basis(Vector3.UP,PI),Vector3(25.4875,20.82716,-252.475)),
		"interior_world_transform":Transform3D(Basis.IDENTITY,Vector3(3500.0,600.0,-3000.0)),
		"interior_bounds_local":AABB(Vector3(-40.0,-10.0,-35.0),Vector3(80.0,32.0,72.0)),
		"aperture":Vector2(1.50,2.25),
	},
}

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
