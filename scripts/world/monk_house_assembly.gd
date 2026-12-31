extends RefCounted
## Five original heavy mobile Monk Hall assemblies. Unlike world-cell
## streaming this is the authored existing native BuildingMaker order:
## live materials, doors, physical bodies and sockets are reconstructed
## by its existing exact assembly serializer. No alternate collision data.
const MAKER:=preload("res://scripts/buildings/building_maker.gd")
const BAKE:=preload("res://scripts/buildings/assembly_bake.gd")
const PIECES:=preload("res://scripts/buildings/pieces.gd")
const FINE:=preload("res://scripts/visual/how_fine.gd")
const PATH:="res://assets/land/monk_mobile_assemblies.res"
const SHA:="484eec295a68a2d174a4f0891ca735eda60be12c2eae9ccffa343c298d383c04"
const SOURCE:="5cc58bcede151b941699ed6f4c929515d8c6f8ea5c7e0fa5f008f9f8913ebd52"
const IDS:=["Hall","Pagoda","Library","Cells","Gate"]
var _admitted:=false
var _rows:Dictionary={}
var _requested:=false
var _failed:=false
var hits:=0
var misses:=0
static var _pending:=false
static var _owner:WeakRef
static var _tree:SceneTree
static func eligible()->bool:
	return FINE.lite and FINE.plain_materials() and FINE.handheld==1 and not BAKE.active() and (OS.has_feature("template") or "--qa-monk-assembly" in OS.get_cmdline_user_args())
func admit_source()->bool:
	# Source fingerprint can be expensive; do it during selected startup,
	# not in any gameplay frame. Exports have immutable exact payload SHA.
	_admitted=eligible() and SHA!="PENDING" and ResourceLoader.exists(PATH,"Resource") and FileAccess.get_sha256(PATH)==SHA
	if _admitted and not OS.has_feature("template"):_admitted=BAKE.source_context()==SOURCE
	return _admitted
static func _live_owner():return _owner.get_ref() if _owner else null
static func _drain()->void:
	if not _pending or is_instance_valid(_live_owner()):return
	var status:=ResourceLoader.load_threaded_get_status(PATH)
	if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:return
	if status in [ResourceLoader.THREAD_LOAD_LOADED,ResourceLoader.THREAD_LOAD_FAILED]:ResourceLoader.load_threaded_get(PATH)
	_clear_lease()
static func _clear_lease()->void:
	_pending=false;_owner=null
	if is_instance_valid(_tree) and _tree.process_frame.is_connected(_drain):_tree.process_frame.disconnect(_drain)
	_tree=null
func prefetch(tree:SceneTree)->void:
	if not _admitted or _requested or _failed or not eligible():return
	if _pending:
		if is_instance_valid(_live_owner()):return
	else:
		if ResourceLoader.load_threaded_request(PATH,"Resource",false,ResourceLoader.CACHE_MODE_IGNORE_DEEP)!=OK:_failed=true;return
	_pending=true;_owner=weakref(self);_tree=tree;_requested=true
	if not tree.process_frame.is_connected(_drain):tree.process_frame.connect(_drain)
func poll()->bool:
	if not _rows.is_empty():return true
	if not _requested or _failed or _live_owner()!=self:return false
	var status:=ResourceLoader.load_threaded_get_status(PATH)
	if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:return false
	var packed:Resource
	if status in [ResourceLoader.THREAD_LOAD_LOADED,ResourceLoader.THREAD_LOAD_FAILED]:packed=ResourceLoader.load_threaded_get(PATH)
	_clear_lease()
	if not is_instance_valid(packed) or packed.get_script()!=null:_failed=true;return false
	var row=packed.get_meta("monk_assembly",{})
	var engine:=Engine.get_version_info()
	if not row is Dictionary or row.get("schema")!=BAKE.VERSION or row.get("source")!=SOURCE or row.get("engine")!=engine.hash or row.get("profile")!=[true,true,1] or not row.get("rows") is Dictionary or not row.rows.has_all(IDS):_failed=true;return false
	# Only the registry and material identities are checked on the main
	# thread; all resource bytes have already been decoded by Godot.
	if row.get("registry")!=BAKE._registry_context(PIECES):_failed=true;return false
	_rows=row.rows
	return true
func build(order:Dictionary,id:String)->Node3D:
	if not id in IDS:return MAKER.make(order)
	if not eligible() or not poll() or not _rows.has(id):misses+=1;return MAKER.make(order)
	var row:Dictionary=_rows[id];_rows.erase(id)
	var plan:=MAKER.roll(order)
	if row.get("plan")!=BAKE._digest(plan) or not row.get("payload") is Dictionary:misses+=1;return MAKER.make(order)
	var result:=BAKE._unpack(row.payload,MAKER._bake_materials)
	if result.is_empty():misses+=1;return MAKER.make(order)
	var node:=MAKER._node(result.order,result.built);node.set_meta("monk_native_assembly",true);hits+=1
	return node
func cancel_prefetch()->void:
	if _live_owner()==self:_owner=null
	_rows.clear();_requested=false
func close()->void:
	if _live_owner()==self:_owner=null # tree heartbeat drains any active request without a blocking get
	_rows.clear();_admitted=false;_requested=false