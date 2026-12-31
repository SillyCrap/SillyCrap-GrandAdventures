extends RefCounted
## Original mobile far rendering meshes of Jade and Bog's standard houses.
## Uses the same verified authored far contract as the Harbour. The live
## builder still creates every original near mesh, physical shape and socket.
const MAKER:=preload("res://scripts/buildings/building_maker.gd")
const BAKE:=preload("res://scripts/buildings/assembly_bake.gd")
const PIECES:=preload("res://scripts/buildings/pieces.gd")
const FINE:=preload("res://scripts/visual/how_fine.gd")
const SHARED:=preload("res://scripts/world/harbour_house_far_bake.gd")
const PATH:="res://assets/land/jade_bog_mobile_far_bakes.res"
const PACK_SHA:="6a6cc1b8f993cc8c86cc7fc5bb84016178bc84d2c14b81422e0c29a4aa17bdcb"
const SOURCE_SHA:="5cc58bcede151b941699ed6f4c929515d8c6f8ea5c7e0fa5f008f9f8913ebd52"
static var _checked:=false
static var _rows:Dictionary={}
static var _hits:=0
static var _misses:=0
static func stats()->Dictionary:return {"hits":_hits,"misses":_misses}
static func eligible()->bool:
	return FINE.lite and FINE.plain_materials() and FINE.handheld==1 and not BAKE.active() and (OS.has_feature("template") or "--qa-jade-bog-far-source" in OS.get_cmdline_user_args())
static func for_house(region:String,id:String)->Callable:
	return lookup.bind(region+":"+id) if eligible() else Callable()
static func _read_pack()->bool:
	if _checked:return not _rows.is_empty()
	_checked=true
	if not ResourceLoader.exists(PATH) or FileAccess.get_sha256(PATH)!=PACK_SHA:return false
	var res:=ResourceLoader.load(PATH,"Resource",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
	if res==null or res.get_script()!=null:return false
	var meta=res.get_meta("jade_bog_far",{})
	var engine:=Engine.get_version_info()
	if not meta is Dictionary or meta.get("schema")!=MAKER.AUTHORED_FAR_SCHEMA or meta.get("source")!=SOURCE_SHA or meta.get("engine_hash")!=engine.hash or meta.get("engine_string")!=engine.string or meta.get("lite")!=FINE.lite or meta.get("plain")!=FINE.plain_materials() or meta.get("handheld")!=FINE.handheld or not meta.get("rows") is Dictionary:return false
	if not OS.has_feature("template") and BAKE.source_context()!=SOURCE_SHA:return false
	var registry:=BAKE._registry_context(PIECES)
	if registry.is_empty() or meta.get("registry")!=registry:return false
	_rows=meta.rows
	return not _rows.is_empty()
static func lookup(plan:Dictionary,chosen:Array,id:String)->Dictionary:
	if not eligible() or not _read_pack() or not _rows.has(id) or not BAKE.pure(plan):_misses+=1;return {}
	var row:Dictionary=_rows[id]
	if row.get("near_order")!=BAKE._digest(plan) or row.get("chosen")!=SHARED.chosen_signature(chosen) or not row.get("final_order") is PackedByteArray or not row.get("mesh") is Dictionary or not row.get("triangles") is int or row.triangles<1:_misses+=1;return {}
	var final_order=bytes_to_var(row.final_order)
	if not final_order is Dictionary or not BAKE.pure(final_order):_misses+=1;return {}
	var mesh:=BAKE._read_mesh(row.mesh,MAKER._bake_materials(final_order),{})
	if mesh==null:_misses+=1;return {}
	# Once the original builder owns the decoded mesh, discard the packed
	# row; this does not duplicate native geometry across a later world reset.
	_rows.erase(id)
	_hits+=1
	return {"mesh":mesh,"order":final_order,"triangles":row.triangles}