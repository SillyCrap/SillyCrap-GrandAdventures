extends RefCounted
## Fixed, authored mobile far visual meshes for the seven existing Harbour
## houses. Original near assembly and all physical descriptors stay live.
## Never reads mutable user cache or claims any physical streaming authority.
const MAKER:=preload("res://scripts/buildings/building_maker.gd")
const BAKE:=preload("res://scripts/buildings/assembly_bake.gd")
const PIECES:=preload("res://scripts/buildings/pieces.gd")
const FINE:=preload("res://scripts/visual/how_fine.gd")
const PATH:="res://assets/land/harbour_mobile_far_bakes.res"
const PACK_SHA:="e497c7eae675320e1818e36cd61bc373dd0e9e8b222db44623de759b8317ce27"
const SOURCE_SHA:="5cc58bcede151b941699ed6f4c929515d8c6f8ea5c7e0fa5f008f9f8913ebd52"
static var _checked:=false
static var _rows:Dictionary={}
static var _hits:=0
static var _misses:=0
static var _read_ms:=0.0
static func stats()->Dictionary:return {"hits":_hits,"misses":_misses,"read_ms":_read_ms}
static func eligible()->bool:
	return FINE.lite and FINE.plain_materials() and FINE.handheld==1 and not BAKE.active() and (OS.has_feature("template") or "--qa-harbour-far-source" in OS.get_cmdline_user_args())
static func for_house(id:String)->Callable:
	return lookup.bind(id) if eligible() else Callable()
## Exact near-selected piece decisions, including bound source model paths.
## Unknown closures/objects/impure values refuse reuse.
static func chosen_signature(chosen:Array)->String:
	var out:Array=[]
	for item in chosen:
		if item is Dictionary:
			var row:Dictionary=item.duplicate(true)
			var cb:Callable=row.get("make",Callable())
			var target=cb.get_object()
			if not cb.is_valid() or not target is Script or not target.resource_path.begins_with("res://scripts/buildings/") or str(cb.get_method()).begins_with("<"):return ""
			row.erase("make")
			var bound:=cb.get_bound_arguments()
			if not BAKE.pure(row) or not BAKE.pure(bound):return ""
			out.append([row,target.resource_path,str(cb.get_method()),bound])
		else:
			if not BAKE.pure(item):return ""
			out.append(item)
	return BAKE._digest(out)
static func _read_pack()->bool:
	if _checked:return not _rows.is_empty()
	_checked=true;var start:=Time.get_ticks_usec()
	if not ResourceLoader.exists(PATH) or FileAccess.get_sha256(PATH)!=PACK_SHA:return false
	var res:=ResourceLoader.load(PATH,"Resource",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
	if res==null or res.get_script()!=null:return false
	var meta=res.get_meta("harbour_far",{})
	var engine:=Engine.get_version_info()
	if not meta is Dictionary or meta.get("schema")!=MAKER.AUTHORED_FAR_SCHEMA or meta.get("source")!=SOURCE_SHA or meta.get("engine_hash")!=engine.hash or meta.get("engine_string")!=engine.string or meta.get("lite")!=FINE.lite or meta.get("plain")!=FINE.plain_materials() or meta.get("handheld")!=FINE.handheld or not meta.get("rows") is Dictionary:return false
	# The authored immutable asset SHA is the export identity; in a source
	# checkout also verify exactly the original assembly-generator/input
	# fingerprint. Compiled exports do not rely on raw script/user files.
	if not OS.has_feature("template") and BAKE.source_context()!=SOURCE_SHA:return false
	var registry:=BAKE._registry_context(PIECES)
	if registry.is_empty() or meta.get("registry")!=registry:return false
	_rows=meta.rows;_read_ms=(Time.get_ticks_usec()-start)/1000.0
	return not _rows.is_empty()
static func lookup(plan:Dictionary,chosen:Array,id:String)->Dictionary:
	if not eligible() or not _read_pack() or not _rows.has(id) or not BAKE.pure(plan):_misses+=1;return {}
	var row:Dictionary=_rows[id]
	if row.get("near_order")!=BAKE._digest(plan) or row.get("chosen")!=chosen_signature(chosen) or not row.get("final_order") is PackedByteArray or not row.get("mesh") is Dictionary or not row.get("triangles") is int or row.triangles<1:_misses+=1;return {}
	var final_order=bytes_to_var(row.final_order)
	if not final_order is Dictionary or not BAKE.pure(final_order):_misses+=1;return {}
	# Decode only far rendering geometry/materials. No original physical
	# assembly descriptor ever enters this authored payload.
	var mesh:=BAKE._read_mesh(row.mesh,MAKER._bake_materials(final_order),{})
	if mesh==null:_misses+=1;return {}
	_hits+=1
	return {"mesh":mesh,"order":final_order,"triangles":row.triangles}
