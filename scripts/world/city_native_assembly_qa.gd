extends RefCounted
## Explicit source-only exact original City native assemblies. Native
## ResourceLoader handles bounded background file decode; no worker may
## create physics, scene nodes or authorize a physical arrival.
const TOWN=preload("res://scripts/world/city_town.gd")
const MAKER=preload("res://scripts/buildings/building_maker.gd")
const BAKE=preload("res://scripts/buildings/assembly_bake.gd")
const PIECES=preload("res://scripts/buildings/pieces.gd")
const FINE=preload("res://scripts/visual/how_fine.gd")
const DIR="user://city-native-assembly-candidates/"
const LIMIT=4
const MAX_WAIT_MS=350
const FLAG="--qa-city-native-assembly"
const SOURCE="df38e895d30b0ef3025acced2a86ed6350cbdb771f4f89941f3faf9925a232d6"
const REGISTRY="647648ed3f8e0e691af423dc9481d57b7f4ced5ab851065e0b562397a6cffe4c"
const TOWN_SHA="8be96967869217836379f036cfaa3eaa8a00919beed34680a36352da7e7ebe4a"
const LAND_SHA="01e56ba56bab90d753672cccb7f81e77fd50f3b34c9a3afb1b8066ef70850912"
const EXPECTED={"BootsPants":"fa96d73322408c53e536442f78feb5c6cd0add1d1ddb7b720ab569cf27dcee90","Brewhouse":"70188fd7b5973922106cd29f484bfbd15a0d9ca1f116155034d7d8387013e189","Cooper":"badcd9c87c33f746d0ca69fbdbf9f9dfc57cde3205990aa6f374dc40cc6f2527","FirstRound":"7e96346592f67ce45c32070637cc8ada90970eabc7500cae8b247c1ffc622df7","GateHats":"6f591619e3eb33afe0efb0d3bf9869d6c9b6e2f6076c9fa5f22bce03ef71612a","Grunt":"bd6996c0c36e97e12247f4c6a555a0907b3f999d8ed8ffafd451298dee130a52","Inn":"a57f4b311bc6816131301f705bf116f2d4da85685f8faa9f78ac40f0fdd326a0","KiteMaker":"8bdb05287244dfdc00d9e6d756825c19143c515f251984ce6755581441e3380d","LaneHouse4":"654db13715640e04dd7ea05ad03415a895c300da60c29940ca0a5bfb20c1f226","Opera":"ba416016c87a47cb843c50a580f33ad0b8fff806ab4d8caaa70f734b9c9a8dfb","PaperHouse":"a7313a96029575fa53b20a1a76f95f20f0ce1803a4322b9246ea7544616900ea","PaperInk":"b0289d667aa19a273b214a274d586ccfabb3686da8ed4712396b07fb80a33479","Pies":"157ea4ad2204dcaa00bc4dfdcc4b3f80cdf0aee658baa6ea124edcf7dd7bf808","SpringHouse3":"80314ae2f84fe827cb25dbbb535d6f038ff4473bf23748c346a4d284bc28219f","SpringHouse4":"f34303f3619af0ecf5dcc0619d03159b6747d142eb24309f5494e6c637faaa74","TempleHall":"cb884f9ada17b2fc3f98f99a07c6e47a08dfcf19fb97d92447be45387ce31587","TemplePagoda":"81e9f7699ec534e04767166952a4fad42de0a251175a6a2f26075958fb678015","TipsyGoat":"0290dcfd8e1c4112dc14f7a47653a68e82992440c0fb39f72a5cba56f9fd83e1","WarmWool":"fbe34c63efe7d34398a09c5368f8188ca03c585d2a2bb59f6dcf9bc8b2a0e01c","WeedShop":"c92798b77b28ab4be2fbe52b6d44e01a2b830dd712e96336ca8c5f7dbe1a6818","WestGate":"dfdb9a1915d4023d2345acd02da5cf4d3c0d324a7172de091cf501060ada7b3b","WestShop":"35b3a80d7e25fc82a2d57231083443ec985e7c0956e7477f03f3ffdf612b7653"}
var _queue:Array[String]=[]
var _pending:Dictionary={}
var _rows:Dictionary={}
var _rejected:Dictionary={}
var _used:Dictionary={}
var _houses:Dictionary={}
var _identity_task:=-1
var _identity_ok:=false
var _identity_complete:=false
var _worker_valid:Dictionary={}
var _began:=0
var hits:=0
var misses:=0
var max_in_flight:=0
var max_cached_rows:=0
var waiting_ms:=0
static func allowed()->bool:
 return OS.is_debug_build() and not OS.has_feature("template") and FLAG in OS.get_cmdline_user_args() and "--qa-cold-fixed-high-land" in OS.get_cmdline_user_args() and FINE.lite and FINE.plain_materials() and FINE.handheld==1 and not BAKE.active()
static func placement(h:Array,ground:Callable)->Dictionary:
 # Source-pinned exact original city_town.gd::house() input and placement.
 # Original house callback remains fallback for every unverified row.
 var o:Dictionary=h[3].duplicate(true);o["place"]=TOWN.PLACE;o["pieces"]={"path":"none"}.merged(o.get("pieces",{}),true)
 var at:Vector2=h[1];var turn:=deg_to_rad(h[2]);var plan:=MAKER.roll(o)
 var span:Vector2=load("res://scripts/world/jade_town.gd")._span(MAKER.plot(plan),at,turn,ground)
 var y:float=h[4]+.04 if h.size()>4 else TOWN.level(h)+.06
 var open:Dictionary=TOWN.gaps(h[0]);if not open.is_empty():o["gaps"]=open
 if y-span.x>.1:o["legs"]=maxf(plan.get("legs",0.),plan.base+y-span.x+.4)
 return {"order":o,"at":at,"turn":turn,"y":y}
func begin(host:Node)->bool:
 if not allowed() or _identity_task>=0 or not _queue.is_empty():return false
 _began=Time.get_ticks_msec()
 for h in TOWN.HOUSES+TOWN.BIG+TOWN.HUNG:
  if EXPECTED.has(h[0]):_houses[h[0]]=h;_queue.append(h[0])
 if _houses.size()!=EXPECTED.size():return false
 var points:Array=host.all_pets().filter(func(p):return is_instance_valid(p) and not p.roster_dormant).map(func(p):return Vector2(p.global_position.x,p.global_position.z))
 _queue.sort_custom(func(a,b):return _distance(_houses[a][1],points)<_distance(_houses[b][1],points))
 _identity_task=WorkerThreadPool.add_task(_verify_files,false,"Exact original City source assembly identity")
 if _identity_task<0:return false
 _fill();return true
func _distance(p:Vector2,points:Array)->float:
 var dist:=INF
 for q in points:dist=minf(dist,p.distance_squared_to(q))
 return dist
func _verify_files():
 _identity_ok=BAKE.source_context()==SOURCE and FileAccess.get_sha256("res://scripts/world/city_town.gd")==TOWN_SHA and FileAccess.get_sha256(TOWN.LAND.FILE)==LAND_SHA
 if not _identity_ok:return
 for id in EXPECTED:_worker_valid[id]=FileAccess.get_sha256(_path(id))==EXPECTED[id]
func _path(id:String)->String:return DIR+id+".draft.res"
func _fill():
 if _identity_complete and not _identity_ok:return
 while _pending.size()+_rows.size()<LIMIT and not _queue.is_empty():
  var id:String=_queue.pop_front()
  if _used.has(id) or _rejected.has(id):continue
  if _identity_complete and not _worker_valid.get(id,false):_rejected[id]=true;continue
  var path:=_path(id)
  if not ResourceLoader.exists(path,"Resource") or ResourceLoader.load_threaded_request(path,"Resource",false,ResourceLoader.CACHE_MODE_IGNORE_DEEP)!=OK:_rejected[id]=true;continue
  _pending[id]=path;max_in_flight=maxi(max_in_flight,_pending.size())
func poll():
 if not _identity_complete and _identity_task>=0 and WorkerThreadPool.is_task_completed(_identity_task):
  WorkerThreadPool.wait_for_task_completion(_identity_task);_identity_task=-1;_identity_complete=true
  _identity_ok=_identity_ok and BAKE._registry_context(PIECES)==REGISTRY
 for id in _pending.keys():
  var path:String=_pending[id];var status=ResourceLoader.load_threaded_get_status(path)
  if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:continue
  if not _identity_complete:continue
  _pending.erase(id)
  if status!=ResourceLoader.THREAD_LOAD_LOADED:
   if status==ResourceLoader.THREAD_LOAD_FAILED:ResourceLoader.load_threaded_get(path)
   _rejected[id]=true;continue
  var packed:Resource=ResourceLoader.load_threaded_get(path)
  if _used.has(id) or not _identity_ok or not _worker_valid.get(id,false) or packed==null or packed.get_script()!=null or FileAccess.get_sha256(path)!=EXPECTED[id]:_rejected[id]=true;continue
  var row:Variant=packed.get_meta("city_assembly_row",{})
  if not row is Dictionary or row.get("id")!=id or row.get("schema")!=BAKE.VERSION or row.get("source")!=SOURCE or row.get("registry")!=REGISTRY or row.get("engine")!=Engine.get_version_info().hash or row.get("profile")!=[true,true,1] or row.get("town_sha")!=TOWN_SHA or row.get("raw_land_sha")!=LAND_SHA or not row.get("payload") is Dictionary:_rejected[id]=true;continue
  _rows[id]=row;max_cached_rows=maxi(max_cached_rows,_rows.size())
 _fill()
func wanted(id:String)->bool:return _houses.has(id) and not _used.has(id)
func await_row(id:String,owner:Node)->bool:
 if not wanted(id):return false
 poll()
 if _rows.has(id):return true
 if _rejected.has(id) or (_identity_complete and not _identity_ok):return false
 if _queue.has(id):
  _queue.erase(id);_queue.push_front(id)
  # Actual native next callback changed priority: drop a prefetched but
  # unconsumed row rather than grow the bounded resident window.
  if _pending.size()+_rows.size()>=LIMIT and not _rows.is_empty():
   var other:String=_rows.keys().back();_rows.erase(other);_queue.append(other)
 _fill()
 var start:=Time.get_ticks_msec()
 while is_instance_valid(owner) and owner.is_inside_tree() and Time.get_ticks_msec()-start<MAX_WAIT_MS:
  poll()
  if _rows.has(id) or _rejected.has(id) or (_identity_complete and not _identity_ok):break
  await owner.get_tree().process_frame
 waiting_ms+=Time.get_ticks_msec()-start
 return _rows.has(id)
func materialize(id:String,ground:Callable)->Node3D:
 if not wanted(id):return null
 poll();_used[id]=true;_queue.erase(id)
 if not _rows.has(id):misses+=1;return null
 var row:Dictionary=_rows[id];_rows.erase(id);_fill()
 var p:=placement(_houses[id],ground);var current:=MAKER.roll(p.order)
 if row.get("plan")!=BAKE._digest(current) or row.get("placement")!=[p.at,p.y,p.turn]:misses+=1;printerr("CITY SOURCE original assembly exact plan/placement fallback ",id);return null
 var result:=BAKE._unpack(row.payload,MAKER._bake_materials)
 if result.is_empty():misses+=1;return null
 var node:=MAKER._node(result.order,result.built);node.name=id;node.position=Vector3(p.at.x,p.y,p.at.y);node.rotation.y=p.turn;node.set_meta("source_qa_city_native_assembly",true);hits+=1;return node
func finished()->bool:
 poll();return _pending.is_empty() and _identity_task<0
func close():
 if _identity_task>=0:WorkerThreadPool.wait_for_task_completion(_identity_task);_identity_task=-1
 for path in _pending.values():ResourceLoader.load_threaded_get(path)
 _pending.clear();_queue.clear();_rows.clear()
func report()->Dictionary:return {"hits":hits,"original_fallback":misses,"max_pending":max_in_flight,"max_ready_rows":max_cached_rows,"bounded_wait_ms":waiting_ms,"elapsed":Time.get_ticks_msec()-_began}
