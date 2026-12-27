extends RefCounted
## Single explicit source-only writer hook for the jointly accepted physical
## streaming owners. The normal package writer must skip this unless requested.
## Any failure means discard the whole temporary stage; do not sign or export
## a partially admitted configuration. No raw draft booleans are promoted.
const TERRAIN=preload("res://tools/land/shipped_terrain_stream.gd")
const CAVE=preload("res://tools/land/shipped_cave_artifact.gd")
const BUILDINGS=preload("res://tools/land/shipped_building_certificate.gd")
func add_if_requested(requested:bool,manifest:Dictionary,stage:String,copy_exact:Callable)->bool:
	if not requested:return true
	if OS.has_feature("template") or not copy_exact.is_valid() or not manifest.get("artifacts") is Dictionary or manifest.has("physical_stream_profile"):return false
	# The actual combined host certificate separately binds the exact physical
	# terrain, original cave author payload and actual building owner certificate.
	if not TERRAIN.new().add_to_manifest(manifest,stage,copy_exact,true):return false
	var terrain=manifest.get("terrain_stream",{});var owners=terrain.get("owner_registry",{})
	if not owners is Dictionary or not owners.has_all(["queen_hall","building_proxy_certificate"]):return false
	if owners.queen_hall!=FileAccess.get_sha256(CAVE.source_for(manifest.profile)) or owners.building_proxy_certificate!=FileAccess.get_sha256(BUILDINGS.CERT):return false
	if not CAVE.new().add_to_manifest(manifest,stage,copy_exact,true):return false
	if not BUILDINGS.new().add_to_manifest(manifest,stage,copy_exact,true):return false
	var blocks=manifest.get("building_proxy_owners",{})
	if not blocks.get("scope_flags",{})=={"LanternTown":true,"JadeValley":true,"HoneyBog":true} or blocks.get("owners",{}).size()!=21:return false
	if manifest.get("cave_owners",{}).get("queen_hall",{}).get("host_certified",false)!=true:return false
	manifest["physical_stream_profile"]={"schema":1,"host_contract":"combined_physical_xyz_terrain_cave_building_v1","source_commit":manifest.get("source_commit",""),"owner_registry":owners,"scope_digest":terrain.scope_digest,"supported_modes":terrain.supported_modes,"unsupported_modes":terrain.unsupported_modes,"tested_seats":terrain.tested_seats,"tested_mode_seats":terrain.tested_mode_seats,"tested_routes":terrain.tested_routes,"stream_author_sha":FileAccess.get_sha256("res://tools/land/shipped_physical_owners.gd")}
	if terrain.has("tested_lan_host_rosters"):manifest["physical_stream_profile"]["tested_lan_host_rosters"]=terrain.tested_lan_host_rosters
	return true
