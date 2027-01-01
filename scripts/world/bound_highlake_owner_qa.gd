extends Node3D
## Explicit source-only cold original High Lake. Native visual archive has
## NO bodies, checkpoint, quest, or Dragon authority. Authentic original
## source owner must publish and register both exact named groups before
## any controlled actor may arrive. Ordinary/exported path is unchanged.
const FLAG="--qa-cold-highlake-owner"
const LAND=preload("res://scripts/high_lake_landform.gd")
const NAMED=preload("res://scripts/world/bound_named_checkpoint_qa.gd")
const TARGET=preload("res://scripts/world/cold_lowland_target_interest_qa.gd")
const HOME=preload("res://scripts/world/home_lowland_interest.gd")
const SHAPES=preload("res://scripts/world/highlake_native_shape_qa.gd")
const BAKE=preload("res://scripts/buildings/assembly_bake.gd")
const PREP=preload("res://scripts/land/high_prepared_generation.gd")
const DATA=preload("res://scripts/land/bound_slope_data.gd")
const FIXED=preload("res://scripts/world/bound_fixed_land_qa.gd")
const FINE=preload("res://scripts/visual/how_fine.gd")
const PATH="user://highlake-original-far.draft.scn"
const IDS=["great_wall_lakeshore","great_wall_play_shore"]
# Conservative real authored native High Lake extent plus 12m edge margin;
# original distant photograph cards are visual-only and outside this box.
const BOX=AABB(Vector3(-189.,90.,-949.),Vector3(390.,167.,246.))
const LEAD=190.
const FAR_LEAD=650.
const GUARD=1.0
const SHA="73674629bd28151a3071486d53d1008c3cbf277a85e2220eaddc682f2e1fa28e"
const ROWS=869
const SHAPE={"count":256,"sha":"458084e16cedb03b05c98f71ff0ecd16139977b2655f73756dcf195124a7f11a"}
# Exact original native constructor after its own deferred lower-dock
# barrier update. Independently checked all 256 original/staged rows.
const SETTLED_SHAPE={"count":256,"sha":"c706d5f52be5811933678a4182d8512780af003c152e23951ea217c51795caed"}
const CONTEXT={"owner_source":{"res://scripts/high_lake_adventure.gd":"9048e241bee315d958765034ef6761d628339cc801e988ee57c278f5c5c72d2a","res://scripts/high_lake_landform.gd":"59ef8c078f3d1e4bd33524c9a9dc94d60d01c987b4085b462ce76c66ea129845","res://scripts/high_lake_market_plan.gd":"5367e2ae033b822c1fc1c68bb6d5c24c82e8262ea0c2982970fe1bbcb9ea4607","res://scripts/high_lake_south_wet_plan.gd":"e95160e715d5f25ffa8b1f21e1149cbbf1c7fe2570f2efa7e5da1c6aa905f829","res://scripts/high_lake_rail_plan.gd":"c057f7ff55b808e1a18fb2bb5e069c61de2703a20181049b60fca1784983abb8","res://scripts/high_lake_photo_backdrop.gd":"a286ab8047bc5ac8cacdcba155c99041184ed9839b43ad482f59c353e719e19c","res://scripts/high_lake_grand_falls.gd":"94a99af2484ca2ca7c30c26a9a7f9b37910a75413ef61815178abaa4ce9d0af7","res://scripts/high_lake_descent.gd":"60528afc82cd7355af0cdd96c6676875311437cec61d8c3904e22f2d2c3f8b62","res://scripts/high_lake_path_lanterns.gd":"034bc73c580961c8c4aac073991c616f89c257e885265f9ed154cd8203402f44","res://scripts/high_lake_shore_residents.gd":"c189dd4caa262fd8e792ed380b14a6115c17cacd2d4fbec9ed8328402573b418","res://scripts/high_lake_shoreline.gd":"c192ea34760d1b64e056e3c65a3aebacfe50ad2f055c6192e173334706a904ce","res://scripts/high_lake_snow_play.gd":"f537acdc0f7b13fa6b8c965983109546bd8476a86f72fcae07660b5372461500","res://scripts/props/high_lake_shops.gd":"38e544842c2993b1d56413ecea5fe7ba95b27f875143b4565d405c8fa3a86005","res://scripts/props/high_lake_falls_lift.gd":"aa5f161f3fe13387e9fdf17cfa7ecb02a54503aec7d0bef6dc70ff9bb594658a","res://scripts/props/stump_hidden_home.gd":"2699ea7485d9f88c3b6558febbbdfaa59337ce9fef096cf8ccecb6c017e7e53d","res://scripts/visual/high_lake_cliff_detail.gd":"0799b2ca4da4c8487cdcb4270413030ba9b123ba06dd933d6f1bf4b0fc1a3d22","res://scripts/visual/high_lake_forest_detail.gd":"5264b407193c5f3fe4d5de4657fc6ec64943b7509ed2c12d6e5bc3d548ea349d","res://scripts/ambient/waterfall_soundscape.gd":"6ac98b7eea731bf647b4061c9161fd01305907da13f6d33bd3ea551e96004de1","res://scripts/land/dress.gd":"ce534e30aa0cd374307161c54f7c8ee000832c70caa0cb1585f597805b6a3c8d","res://scripts/land/skin.gd":"be16ed87d9fb4b26b1292a31fd36015bee2efa7c421fffc80f6f6e343048e45d","res://scripts/mats.gd":"ef767352d49cb23d5760422981b70eda1ea60a579ae7c4a6fdc0cf6a2001fa04","res://shaders/high_lake_water.gdshader":"e7b8c973809dacfea76f6f95697e54703ee0893d51de9968102bbbc7217ddbba"},"original_raw_high":"eb9508670e791fb8dcd182cbe424983f7af0afbca646df26b2c8834cc6ff8abc","original_prepared_high":"43516d16fd35b43b546e319e3810c57171bc7bdfb5a3bd0a73c7c99f62278b60","native_engine":"6b1d9928daae3867beddb1110a99468b4b09cf34","building_context":"df38e895d30b0ef3025acced2a86ed6350cbdb771f4f89941f3faf9925a232d6"}
enum State {COLD,REQUESTED,MOUNTING,PUBLISHED,READY,FAILED}
var state:=State.COLD
var level:Node3D
var high:Node3D
var host:Node
var far_visuals:Node3D
var photo_holder:Node3D
var _far_pending:=false
var _far_started:=0
var _poll:=0.
var _request_start:=0
var _memory:=0
var max_stage:=0
var _scheduled:=false
const OWNER="highlake"
var _permit:RefCounted
var _review:RefCounted
func _context()->RefCounted:return _permit if _permit!=null else _review
var _certificate:Dictionary={}
var _path:=PATH
static func certified_artifacts()->PackedStringArray:return PackedStringArray(["owner.res","far.scn"])
static func certified_record_ok(record:Dictionary)->bool:
 if record.get("schema") not in [1,2] or record.size()!=(7 if record.schema==2 else 6) or not record.get("far_rows") is int or record.far_rows<=0 or not FIXED._shape_ok(record.get("shape")) or not FIXED._shape_ok(record.get("settled_shape")) or not FIXED._sites_ok(record.get("sites"),IDS,"high"):return false
 if record.schema==2 and not FIXED._shape_ok(record.get("ready_shape")):return false
 if not record.get("source_context") is Dictionary:return false
 var context:Dictionary=record.source_context
 if context.size()!=5 or not context.get("owner_source") is Dictionary or not context.owner_source.has_all(CONTEXT.owner_source.keys()) or not context.get("native_engine") is String or context.native_engine.is_empty():return false
 for key in ["original_raw_high","original_prepared_high","building_context"]:
  if not FIXED.SPLIT.hash_ok(context.get(key)):return false
 for key in context.owner_source:
  if not key is String or not (key.begins_with("res://scripts/") or key.begins_with("res://shaders/")) or key.contains("..") or key.contains("\\") or not FIXED.SPLIT.hash_ok(context.owner_source[key]):return false
 return true
static func choose_certified(permit,cold_named:Dictionary)->Dictionary:
 return _choose_bound(permit,cold_named,false) if FIXED._permit_ok(permit) else {}
static func choose_review(ctx,cold_named:Dictionary)->Dictionary:
 return _choose_bound(ctx,cold_named,true) if FIXED.review_ok(ctx) else {}
static func _choose_bound(ctx,cold_named:Dictionary,native_review:bool)->Dictionary:
 if (not FIXED.review_ok(ctx) if native_review else not FIXED._permit_ok(ctx)):return {}
 var binding:Dictionary=ctx.bound_region_binding(OWNER)
 if binding.is_empty() or not certified_record_ok(binding.get("record",{})):return {}
 var record:Dictionary=binding.record
 if record.schema!=(2 if not FINE.lite else 1):return {}
 for id in IDS:
  if cold_named.get(id)!=record.sites[id]:return {}
 if not FIXED._registry_matches(record.sites,ctx.registry()):return {}
 var selection:Dictionary=ctx.bound_region_selection();var points:=FIXED._selection_points(selection,"high",ctx);var lower:=FIXED._selection_points(selection,"lower",ctx)
 if points.is_empty() or lower.is_empty():return {}
 points.append_array(lower)
 if points.any(func(p):return BOX.grow(6.).has_point(p)):return {}
 var high_binding:Dictionary=ctx.bound_split_owner_binding("high")
 if high_binding.is_empty() or record.source_context.original_prepared_high!=high_binding.dependency.source_sha or record.source_context.native_engine!=Engine.get_version_info().hash or record.source_context.building_context!=ctx.building_source():return {}
 var path:=FIXED._artifact(binding,OWNER,"far.scn",ctx)
 if path.is_empty() or not ResourceLoader.exists(path,"PackedScene"):return {}
 var choice={"record":record.duplicate(true),"far":path,"need_far":points.any(func(p):return not HOME.inside(p) and _distance(p)<=FAR_LEAD)}
 if native_review:choice.native_review=true
 else:choice.certified=true
 return choice
func _bound_live()->bool:
 var ctx=_context()
 return (FIXED.review_ok(ctx) if _review!=null else FIXED._permit_ok(ctx)) and ctx.valid_bound_region_record(OWNER,_certificate)
static func allowed()->bool:
 return OS.is_debug_build() and not OS.has_feature("template") and FLAG in OS.get_cmdline_user_args() and "--qa-bound-world-main" in OS.get_cmdline_user_args() and FINE.lite and FINE.plain_materials() and FINE.handheld==1
static func _identity()->bool:
 if FileAccess.get_sha256(PATH)!=SHA or not ResourceLoader.exists(PATH,"PackedScene") or FileAccess.get_sha256(PREP.SOURCE)!=CONTEXT.original_raw_high or FileAccess.get_sha256(DATA.HIGH)!=CONTEXT.original_prepared_high or Engine.get_version_info().hash!=CONTEXT.native_engine or BAKE.source_context()!=CONTEXT.building_context:return false
 for p in CONTEXT.owner_source:
  if FileAccess.get_sha256(p)!=CONTEXT.owner_source[p]:return false
 return true
static func choose(config:Dictionary,inventory:Dictionary,cold_named:Dictionary)->Dictionary:
 if not allowed() or not cold_named.has_all(IDS) or config.get("bound_actual_mode") not in ["offline_fresh","offline_continue"] or config.get("bound_actual_arrival")!=config.get("bound_actual_mode"):return {}
 var saved:=NAMED.saved_interest(config,inventory)
 if not saved.get("ok",false):return {}
 var points:Array=saved.points.duplicate()
 var active:Dictionary=config.get("high_active",{})
 for seat in active.get("seats",[]):points.append(seat.get("at"))
 points.append_array(active.get("cameras",[]))
 for row in active.get("pins",[]):
  if not row.get("registration_only",false):points.append(row.get("at"))
 if points.is_empty() or not points.all(func(p):return p is Vector3 and p.is_finite()) or points.any(func(p):return BOX.grow(6.).has_point(p)) or not _identity():return {}
 var need_far:=points.any(func(p):return not HOME.inside(p) and _distance(p)<=FAR_LEAD)
 var pending:=false
 if need_far:
  pending=ResourceLoader.load_threaded_request(PATH,"PackedScene",false,ResourceLoader.CACHE_MODE_IGNORE_DEEP)==OK
  if not pending:return {}
 return {"source_only":true,"shape":SHAPE,"far_pending":pending,"need_far":need_far}
static func _distance(p:Vector3)->float:
 var at:=Vector3(clampf(p.x,BOX.position.x,BOX.end.x),clampf(p.y,BOX.position.y,BOX.end.y),clampf(p.z,BOX.position.z,BOX.end.z))
 return p.distance_to(at)
func configure(world:Node3D,owner:Node3D,choice:Dictionary,permit:RefCounted=null,review:RefCounted=null)->bool:
 if permit!=null and review!=null:return false
 if permit!=null:
  if not FIXED._permit_ok(permit) or not certified_record_ok(choice.get("record",{})) or choice!=choose_certified(permit,choice.record.sites):return false
  _permit=permit;_certificate=choice.record.duplicate(true);_path=choice.far
 elif review!=null:
  if not FIXED.review_ok(review) or not certified_record_ok(choice.get("record",{})) or choice!=choose_review(review,choice.record.sites):return false
  _review=review;_certificate=choice.record.duplicate(true);_path=choice.far
 elif not allowed() or choice.get("source_only",false)!=true or choice.get("shape",{})!=SHAPE:return false
 name="OriginalHighLakeColdOwnerSourceQA";level=world;high=owner;_far_pending=choice.get("far_pending",false)
 if _context()!=null and choice.get("need_far",false):
  _far_pending=ResourceLoader.load_threaded_request(_path,"PackedScene",false,ResourceLoader.CACHE_MODE_IGNORE_DEEP)==OK
 if choice.get("need_far",false):
  # Earlier native source phases already gave this standard request lead.
  if not _far_pending:return false
  var scene:PackedScene=ResourceLoader.load_threaded_get(_path);_far_pending=false
  if not _install_far(scene):return false
 print("HIGHLAKE COLD actual original owner omitted; original far resident=",is_instance_valid(far_visuals)," physical authority=false")
 return true
func _install_far(scene:PackedScene)->bool:
 if scene==null:return false
 if _context()==null:
  if FileAccess.get_sha256(PATH)!=SHA:return false
 elif not _bound_live() or FIXED._artifact(_context().bound_region_binding(OWNER),OWNER,"far.scn",_context())!=_path:return false
 var expected_rows:int=ROWS if _context()==null else _certificate.far_rows
 var expected_context:Dictionary=CONTEXT if _context()==null else _certificate.source_context
 var expected_shape:Dictionary=SHAPE if _context()==null else _certificate.shape
 var n:Node3D=scene.instantiate()
 if n==null or n.get_script()!=null or n.get_child_count()!=expected_rows or (_context()==null and n.get_meta("source_only",false)!=true) or n.get_meta("physical_authority",true)!=false or n.get_meta("native_region","")!="highlake" or n.get_meta("source_context",{})!=expected_context or n.get_meta("original_physical_observation",{})!=expected_shape or not n.find_children("*","CollisionObject3D",true,false).is_empty():
  if is_instance_valid(n):n.free()
  return false
 if _context()!=null:
  if not FINE.lite and n.get_meta("native_profile",{})!={"lite":false,"plain":false,"handheld":0}:n.free();return false
  for child in n.get_children():
   if not FIXED.visual_leaf_ok(child,true):n.free();return false
 n.name="OriginalHighLakeFarVisualsSourceQA";far_visuals=n;add_child(n)
 for v in n.get_children():
  if v.has_meta("source_qa_rebind_native_tread") and v is GeometryInstance3D and v.material_override is ShaderMaterial:load("res://scripts/land/tread.gd").tell(v.material_override)
 # The original two native photo cards retain their own standard live
 # photo residency and shader clipping. They were not frozen in the archive.
 photo_holder=Node3D.new();photo_holder.name="OriginalHighLakePhotoSourceQA";load("res://scripts/high_lake_photo_backdrop.gd").install(photo_holder,true);add_child(photo_holder)
 return true
func set_host(h:Node):host=h
func can_register()->bool:return state in [State.PUBLISHED,State.READY]
func preview_destination(at:Vector3):
 if state==State.COLD and at.is_finite() and not HOME.inside(at) and _distance(at)<=FAR_LEAD:_request_far()
func _request_far():
 if state!=State.COLD or _far_pending or is_instance_valid(far_visuals):return
 _far_started=Time.get_ticks_msec();_far_pending=ResourceLoader.load_threaded_request(_path,"PackedScene",false,ResourceLoader.CACHE_MODE_IGNORE_DEEP)==OK
 if not _far_pending:request("original exact far request failed; native owner fallback")
func direct_ready(at:Vector3)->bool:
 preview_destination(at)
 if state==State.READY or not BOX.grow(GUARD).has_point(at):return true
 request("actual direct native target");return false
func sweep_ready(box:AABB,actor:CharacterBody3D=null)->bool:
 if state==State.READY:return true
 if not BOX.grow(GUARD).intersects(box):
  if actor!=null and TARGET.controlled(host,actor) and host._seat_for_actor(actor)>0:preview_destination(box.get_center())
  return true
 if actor!=null and TARGET.request_for_shape(host,actor,BOX,LEAD):request("actual assigned native body sweep")
 return false
func request(reason:="actual original region interest"):
 if state!=State.COLD:return
 state=State.REQUESTED;_request_start=Time.get_ticks_msec();_memory=OS.get_static_memory_usage();print("HIGHLAKE COLD actual native owner request ",reason)
 if not _scheduled:_scheduled=true;_mount.call_deferred()
func _process(dt:float):
 if _far_pending:
  var status=ResourceLoader.load_threaded_get_status(_path)
  if status!=ResourceLoader.THREAD_LOAD_IN_PROGRESS:
   _far_pending=false
   var scene:PackedScene=ResourceLoader.load_threaded_get(_path) if status in [ResourceLoader.THREAD_LOAD_LOADED,ResourceLoader.THREAD_LOAD_FAILED] else null
   if state==State.COLD:
    if not _install_far(scene):request("exact native far unavailable; native fallback")
    else:print("HIGHLAKE COLD standard original far native ready ms=",Time.get_ticks_msec()-_far_started," rows=",ROWS)
 if state!=State.COLD or not is_instance_valid(host) or not host.admitted:return
 var main=host.get_parent()
 if not is_instance_valid(main) or not main.is_playing():return
 _poll-=dt
 if _poll>0.:return
 _poll=.15
 for seat in main.players:
  if not is_instance_valid(seat.pet) or seat.leaving or seat.pet.puppet or seat.pet.roster_dormant:continue
  var p:Vector3=seat.pet.global_position;preview_destination(p)
  if is_instance_valid(seat.cam) and is_instance_valid(seat.cam.cam):preview_destination(seat.cam.cam.global_position)
  var v:=TARGET.intent_velocity(seat.pet);var q:=Vector3(clampf(p.x,BOX.position.x,BOX.end.x),clampf(p.y,BOX.position.y,BOX.end.y),clampf(p.z,BOX.position.z,BOX.end.z));var delta:=q-p
  if delta.length()<=6. or (delta.length()<=LEAD and v.length()>.15 and v.normalized().dot(delta.normalized())>.15):request("actual controlled approaching native owner");return
 if is_instance_valid(main.net) and main.net.mode!=0 and not load("res://scripts/world/bound_lan_region_qa.gd").connected(main):request("network conservative source fallback")
func _phase(label:String,start:int):
 var ms:=Time.get_ticks_msec()-start;max_stage=maxi(max_stage,ms);print("HIGHLAKE COLD original phase ",label," ms=",ms)
func _append(owner:Node3D,path:String):owner.add_child(load(path).new().build(high))
func _live()->bool:return is_instance_valid(level) and is_instance_valid(high) and is_instance_valid(host) and is_inside_tree()
func _fail(reason:String):state=State.FAILED;printerr("HIGHLAKE COLD refused ",reason)
func _mount():
 if not _live() or state!=State.REQUESTED:return
 if _context()!=null and not _bound_live():_fail("verified package owner binding no longer matches");return
 state=State.MOUNTING
 var main=host.get_parent()
 if not is_instance_valid(main.folk) or not is_instance_valid(host.cold_named_checkpoint_qa):_fail("physical owner dependencies unavailable");return
 if _context()!=null:
  for id in IDS:
   if host.cold_named_checkpoint_qa.rows.get(id)!=_certificate.sites[id]:_fail("verified named physical registration owner differs");return
 var owner:Node3D=load("res://scripts/high_lake_adventure.gd").new();owner.name="HighLakeAdventure";owner._terrain=high
 owner._finish=ShaderMaterial.new();owner._finish.shader=owner.WATER;owner._finish.render_priority=-3;owner._finish.set_shader_parameter("upwell",owner.UPWELL)
 load("res://scripts/high_lake_photo_backdrop.gd").install(owner,true)
 # Exact original high_lake_adventure.gd::build() ordered native source
 # calls. The pinned script SHA prevents stale replay if author changes it.
 var phases:Array=[
  ["lake",owner._lake],["receiver",owner._receiver],["cascade",owner._cascade],
  ["grand falls",_append.bind(owner,"res://scripts/high_lake_grand_falls.gd")],
  ["cliff detail",_append.bind(owner,"res://scripts/visual/high_lake_cliff_detail.gd")],
  ["bridge",owner._bridge],["descent",_append.bind(owner,"res://scripts/high_lake_descent.gd")],
  ["path lanterns",_append.bind(owner,"res://scripts/high_lake_path_lanterns.gd")],
  ["shops",_append.bind(owner,"res://scripts/props/high_lake_shops.gd")],
  ["falls lift",_append.bind(owner,"res://scripts/props/high_lake_falls_lift.gd")],
  ["shop groves",owner._shop_groves],
  ["shore residents",_append.bind(owner,"res://scripts/high_lake_shore_residents.gd")],
  ["dress",owner._dress],["pine shore",owner._pine_shore],
  ["forest detail",func():owner.add_child(load("res://scripts/visual/high_lake_forest_detail.gd").new().build(high,owner))],
  ["shoreline",_append.bind(owner,"res://scripts/high_lake_shoreline.gd")],
  ["snow play",_append.bind(owner,"res://scripts/high_lake_snow_play.gd")],["snow swamp",owner._snow_swamp]]
 var home_path="res://scripts/props/stump_hidden_home.gd"
 if ResourceLoader.exists(home_path):phases.append(["hidden home",func():var n:Node3D=load(home_path).new().build();n.position=LAND.HOME;owner.add_child(n)])
 for step in phases:
  if not _live():owner.free();return
  var start:=Time.get_ticks_msec();step[1].call();_phase(step[0],start)
  await get_tree().process_frame
 if not _live():owner.free();return
 var observation:=SHAPES.capture(owner)
 var expected_shape:Dictionary=SETTLED_SHAPE if _context()==null else _certificate.settled_shape
 if observation!=expected_shape:print("HIGHLAKE original shape actual ",observation," expected settled original ",expected_shape);owner.free();_fail("exact original authored native physical shapes differ");return
 print("HIGHLAKE COLD original shape observation exact ",observation)
 # Ordinary Level installs the exact camera-only mesh barrier on this
 # original market ledge before world budget. The cold region was absent
 # at that original pass, so acquire it with the actual owner now.
 var camera_walls:int=load("res://scripts/camera_walls.gd").install(owner)
 print("HIGHLAKE COLD original native camera walls ",camera_walls)
 var start:=Time.get_ticks_msec();load("res://scripts/world_budget.gd").tidy(owner,main._mobile_mode());_phase("native world budget",start)
 if is_instance_valid(far_visuals):far_visuals.hide();far_visuals.queue_free();far_visuals=null
 if is_instance_valid(photo_holder):photo_holder.hide();photo_holder.queue_free();photo_holder=null
 high.add_child(owner);await get_tree().physics_frame;await get_tree().physics_frame
 if not _live():return
 if not owner.has_node("LakeInletBridge/ContinuousStoneDeck") or not owner.has_node("HighLakeSnowJungleShops") or not owner.has_node("RockyLakeshoreDescent"):_fail("original physical bridge, shops, or descent absent");return
 if _context()!=null and _certificate.has("ready_shape") and SHAPES.capture(owner)!=_certificate.ready_shape:_fail("complete original Full native camera/physical shape differs");return
 state=State.PUBLISHED
 # Current shipped source base shader does not contain the old original
 # RIM_TINT hook. Preserve ordinary behavior; no unsupported shader patch.
 main.folk._high_lake_sellers()
 var water=level.get_node_or_null("WorldWaterContact")
 if is_instance_valid(water):water.install(level)
 var named=host.cold_named_checkpoint_qa
 for site in IDS:named._request(site)
 named._pump()
 for frame in 2400:
  await get_tree().physics_frame
  if not _live():return
  if IDS.any(func(id):return named.failures.has(id)):_fail("original exact shoreline checkpoint native proof failed");return
  if IDS.all(func(id):return named.resident.has(id)):break
 if not IDS.all(func(id):return named.resident.has(id)):_fail("original shoreline checkpoints not physically registered");return
 if is_instance_valid(main.exploration_map):main.exploration_map._register_new_public_sites(level)
 if _context()!=null and not _bound_live():_fail("verified package owner binding no longer matches");return
 state=State.READY;print("HIGHLAKE COLD actual original owner READY ms=",Time.get_ticks_msec()-_request_start," static_delta=",OS.get_static_memory_usage()-_memory," max_main_stage_ms=",max_stage," sites=",IDS)
func _exit_tree():
 if _far_pending:ResourceLoader.load_threaded_get(_path);_far_pending=false
