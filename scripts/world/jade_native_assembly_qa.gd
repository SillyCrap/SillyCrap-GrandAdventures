extends RefCounted
## Source-only exact original BuildingMaker assemblies. Standard native
## ResourceLoader prefetch overlaps the earlier Bog owner. No scene nodes
## or physical authority are published by the worker.
const MAKER=preload("res://scripts/buildings/building_maker.gd")
const BAKE=preload("res://scripts/buildings/assembly_bake.gd")
const PIECES=preload("res://scripts/buildings/pieces.gd")
const FINE=preload("res://scripts/visual/how_fine.gd")
const PATH="user://jade-native-house-assembly.draft.res"
const SHA="8205fa264cf7c34c5b029b346107a9aab001974b055e6430cd7fde6205de2cae"
const WALL_PATH="user://jade-native-rampart-owned.draft.res"
const WALL_SHA="68f2cd76d2820e796b04abce0a34a2c646aa61ebc00972915b865f6ec8c3eae7"
const SOURCE="df38e895d30b0ef3025acced2a86ed6350cbdb771f4f89941f3faf9925a232d6"
const IDS=["GoldenHall","PeachPagoda","TravellersGuild","TownHall","GateHouse","HillHouse2","HillTeahouse"]
var task:=-1
var _identity_ok:=false
var _requested:=false
var _wall_requested:=false
var _wall_identity_ok:=false
var wall_hits:=0
var _failed:=false
var _rows:Dictionary={}
var hits:=0
var misses:=0
var _begin:=0
static func allowed()->bool:
 return OS.is_debug_build() and not OS.has_feature("template") and "--qa-jade-native-assembly" in OS.get_cmdline_user_args() and "--qa-cold-jade-owner" in OS.get_cmdline_user_args() and FINE.lite and FINE.plain_materials() and FINE.handheld==1 and not BAKE.active() and not "--qa-jade-bog-far-source" in OS.get_cmdline_user_args() and not "--qa-monk-assembly" in OS.get_cmdline_user_args()
func begin()->bool:
 if not allowed() or task>=0 or _requested or not ResourceLoader.exists(PATH,"Resource"):return false
 _begin=Time.get_ticks_msec()
 # Unlike ordinary source loader, this disk/hash validation overlaps Bog and
 # holds no scene-tree mutex. Initiate the native threaded decode separately.
 task=WorkerThreadPool.add_task(_verify_source,false,"Exact original Jade assembly source fingerprint")
 if task<0:return false
 _requested=ResourceLoader.load_threaded_request(PATH,"Resource",false,ResourceLoader.CACHE_MODE_IGNORE_DEEP)==OK
 if ResourceLoader.exists(WALL_PATH,"Resource"):_wall_requested=ResourceLoader.load_threaded_request(WALL_PATH,"Resource",false,ResourceLoader.CACHE_MODE_IGNORE_DEEP)==OK
 return _requested or _wall_requested
func _verify_source():
 var actual_source:=BAKE.source_context()
 _identity_ok=FileAccess.get_sha256(PATH)==SHA and actual_source==SOURCE
 _wall_identity_ok=FileAccess.get_sha256(WALL_PATH)==WALL_SHA and actual_source==SOURCE
func poll()->bool:
 if not _rows.is_empty():return true
 if not _requested or _failed:return false
 if task>=0:
  if not WorkerThreadPool.is_task_completed(task):return false
  WorkerThreadPool.wait_for_task_completion(task);task=-1
 var status=ResourceLoader.load_threaded_get_status(PATH)
 if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:return false
 if status!=ResourceLoader.THREAD_LOAD_LOADED:
  if status==ResourceLoader.THREAD_LOAD_FAILED:ResourceLoader.load_threaded_get(PATH)
  _requested=false;_failed=true;return false
 var packed:Resource=ResourceLoader.load_threaded_get(PATH);_requested=false
 if not _identity_ok or packed==null or packed.get_script()!=null or FileAccess.get_sha256(PATH)!=SHA:_failed=true;return false
 var meta=packed.get_meta("jade_assembly",{})
 if not meta is Dictionary or meta.get("schema")!=BAKE.VERSION or meta.get("source")!=SOURCE or meta.get("engine")!=Engine.get_version_info().hash or meta.get("profile")!=[true,true,1] or meta.get("registry")!=BAKE._registry_context(PIECES) or not meta.get("rows") is Dictionary or not meta.rows.has_all(IDS):_failed=true;return false
 _rows=meta.rows
 print("COLD JADE original 7 native assemblies prefetched ms=",Time.get_ticks_msec()-_begin)
 return true
func build(order:Dictionary,id:String)->Node3D:
 if not id in IDS:return null # original TOWN path performs ordinary exact fallback
 if not poll() or not _rows.has(id):misses+=1;print("COLD JADE assembly original fallback ",id," not prefetched/exact row absent");return null
 var row:Dictionary=_rows[id];_rows.erase(id)
 var plan:=MAKER.roll(order)
 if row.get("plan")!=BAKE._digest(plan) or not row.get("payload") is Dictionary:
  misses+=1;print("COLD JADE assembly original fallback ",id," exact plan digest differs ",BAKE._digest(plan)," expected ",row.get("plan"))
  var after=bytes_to_var(row.payload.get("order_after",PackedByteArray())) if row.get("payload") is Dictionary else {}
  if after is Dictionary:
   for key in plan:
    if not after.has(key) or after[key]!=plan[key]:print("COLD JADE source plan field ",key," actual=",plan[key]," authored final=",after.get(key))
  return null
 var result:=BAKE._unpack(row.payload,MAKER._bake_materials)
 if result.is_empty():misses+=1;print("COLD JADE assembly original fallback ",id," exact existing material/assembly decoder refused");return null
 var node:=MAKER._node(result.order,result.built);node.set_meta("source_qa_jade_native_assembly",true);hits+=1
 return node
# The native original Rampart uses BuildingMaker.own's ordinary immutable
# keyed assembly catalog; preserve its pure values and original descriptor
# decoder, never cache live bodies or invent route/sockets.
func prime_wall(land)->void:
 if not allowed() or not _wall_requested or task>=0 or not _wall_identity_ok:return
 var status:=ResourceLoader.load_threaded_get_status(WALL_PATH)
 if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:return
 _wall_requested=false
 if status!=ResourceLoader.THREAD_LOAD_LOADED:
  if status==ResourceLoader.THREAD_LOAD_FAILED:ResourceLoader.load_threaded_get(WALL_PATH)
  return
 var pack:Resource=ResourceLoader.load_threaded_get(WALL_PATH)
 if pack==null or pack.get_script()!=null or FileAccess.get_sha256(WALL_PATH)!=WALL_SHA:return
 var meta=pack.get_meta("jade_native_rampart",{})
 var actual_height:=BAKE._digest([land.g.w,land.g.d,land.g.from,land.g.step,land.g.h])
 if not meta is Dictionary or meta.get("schema")!=1 or meta.get("source")!=SOURCE or meta.get("registry")!=BAKE._registry_context(PIECES) or meta.get("height")!=actual_height or meta.get("profile")!=[true,true,1] or not meta.get("rows") is Dictionary or meta.rows.size()!=24:return
 var start:=Time.get_ticks_msec()
 for key in meta.rows:
  if not key is String or not key.begins_with("rampart ") or key.find("{")<0 or MAKER._kept.has(key):continue
  var row:Dictionary=meta.rows[key]
  if not row.get("plan") is PackedByteArray or not row.get("meta") is PackedByteArray:continue
  var plan:Variant=bytes_to_var(row.plan)
  if not plan is Dictionary or not BAKE.pure(plan) or str_to_var(key.substr(key.find("{")))!=plan:continue
  var built:=_unpack_wall(row,plan)
  if built.is_empty():continue
  MAKER._kept[key]=built;wall_hits+=1
 print("COLD JADE original Rampart native own rows primed=",wall_hits," adoption_ms=",Time.get_ticks_msec()-start)
func _unpack_wall(row:Dictionary,plan:Dictionary)->Dictionary:
 var out:Variant=bytes_to_var(row.meta)
 if not out is Dictionary or not BAKE.pure(out) or not row.get("near") is Dictionary or not row.get("far") is Dictionary or not row.get("doors") is Array:return {}
 var current:=MAKER._bake_materials(plan);var names:Dictionary={}
 out.near=BAKE._read_mesh(row.near,current,names);out.far=BAKE._read_mesh(row.far,current,names);out.doors=[]
 if out.near==null or out.far==null:return {}
 for d in row.doors:
  if not d is Dictionary or not d.get("meta") is PackedByteArray or not d.get("mesh") is Dictionary:return {}
  var value:Variant=bytes_to_var(d.meta)
  if not value is Dictionary or not BAKE.pure(value):return {}
  value.mesh=BAKE._read_mesh(d.mesh,current,names)
  if value.mesh==null:return {}
  out.doors.append(value)
 return out
func close():
 if task>=0:WorkerThreadPool.wait_for_task_completion(task);task=-1
 # This source candidate owns its request. On early world teardown,
 # consume the completed native request before dropping all references.
 if _requested:
  ResourceLoader.load_threaded_get(PATH);_requested=false
 if _wall_requested:
  ResourceLoader.load_threaded_get(WALL_PATH);_wall_requested=false
 _rows.clear()
