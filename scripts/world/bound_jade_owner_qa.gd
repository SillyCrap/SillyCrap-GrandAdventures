extends Node
## Exact source-only whole Jade region, pending *enrollment* is not the
## original ambush/cast physical certificate. Admission waits for both
## actual original owner and existing native opening route/cast checks.
const QUERY=preload("res://scripts/world/cold_region_query_qa.gd")
const HOME=preload("res://scripts/world/home_lowland_interest.gd")
const TARGET=preload("res://scripts/world/cold_lowland_target_interest_qa.gd")
const FAR=preload("res://scripts/world/cold_lowland_far_qa.gd")
const SITES=preload("res://scripts/upper_route_checkpoints.gd")
const NAMED=preload("res://scripts/world/bound_named_checkpoint_qa.gd")
const LAND=preload("res://scripts/world/jade_land.gd")
const SITE="jade_valley"
const NATIVE_OWNER="independent:Valley/JadeValley/JadeLand/Ground"
const FLAG="--qa-cold-jade-owner"
const BOUNDS=AABB(Vector3(-152.,-45.,-163.),Vector3(100.,120.,155.))
const ACTORS=["Mayor Chuanshan","Noodle Seller Fu","Mei Mei","Bao","Captain Hu","Forest Monk Jin","Stallkeeper Lan","Tea Seller Min","Lampkeeper Qiu","Queen Bee"]
enum State {COLD,REQUESTED,MOUNTING,READY,FAILED}
var state:=State.COLD
var level:Node3D
var valley:Node3D
var original:Dictionary={}
var native_host:Node
var far_visuals:Node3D
var _far_prefetch:RefCounted
var _far_prefetch_attempted:=false
var _far_poll:=0.0
var _poll:=0.
var _attempts:=0
var _scheduled:=false
var _plan_task
var _assembly
var _request_start:=0
var _request_memory:=0
var _phase_max:=0
var _certified_permit:RefCounted
var _certified_record:Dictionary={}
var _review_context:RefCounted
var _review_record:Dictionary={}
# Explicit source-review experiment only. The compiled package is unchanged.
var _pilot_wall_path:=""
var _pilot_wall_requested:=false
var _pilot_houses_path:=""
var _pilot_houses_requested:=false
var _pilot_prefetch_attempted:=false

static func choose_review(ctx:RefCounted)->Dictionary:
 return _review_choice(ctx,true)

static func _review_choice(ctx:RefCounted,install_query:bool)->Dictionary:
 var common=_certified_common()
 if LAND._land!=null or not common._authority().review(ctx) or common.review_selection(ctx,NATIVE_OWNER,physical_box()).is_empty():return {}
 var binding:Dictionary=ctx.bound_region_binding("jade")
 var record:Variant=binding.get("record")
 if not record is Dictionary or not certified_record_ok(record) or not common.certified_registry_matches(ctx,record) or not ctx.valid_bound_region_record("jade",record):return {}
 if install_query:
  if not QUERY.install_review("jade",record.height_grid,ctx):return {}
 elif not QUERY.runtime_allowed("jade"):return {}
 return record.duplicate(true)


static func _certified_common():return load("res://scripts/world/bound_bog_owner_qa.gd")
static func certified_artifacts()->PackedStringArray:
 return PackedStringArray(["owner.res","far.scn"])
static func certified_record_ok(record:Dictionary)->bool:
 return _certified_common().certified_record_ok_for(record,"jade",NATIVE_OWNER,[SITE],LAND.BOX)
static func choose_certified(permit:RefCounted)->Dictionary:
 return _certified_choice(permit,true)

static func _certified_choice(permit:RefCounted,install_query:bool)->Dictionary:
 var common=_certified_common()
 if LAND._land!=null or not common.certified_permit_ok(permit) or common.certified_selection(permit,NATIVE_OWNER,physical_box()).is_empty():return {}
 var binding:Dictionary=permit.bound_region_binding("jade")
 var record:Variant=binding.get("record")
 if not record is Dictionary or not certified_record_ok(record) or not common.certified_registry_matches(permit,record) or not permit.valid_bound_region_record("jade",record):return {}
 if install_query:
  if not QUERY.install_certified("jade",record.height_grid,permit):return {}
 elif not QUERY.runtime_allowed("jade"):return {}
 return record.duplicate(true)
func runtime_allowed()->bool:
 if _review_context!=null:return _certified_common()._authority().review(_review_context) and _review_context.valid_bound_region_record("jade",_review_record)
 if _certified_permit==null:return allowed()
 return _certified_common().certified_permit_ok(_certified_permit) and _certified_permit.valid_bound_region_record("jade",_certified_record)


static func allowed()->bool:
 return QUERY.allowed() and FLAG in OS.get_cmdline_user_args() and "--qa-bound-world-main" in OS.get_cmdline_user_args()

static func choose(config:Dictionary,inventory:Dictionary)->Dictionary:
 if LAND._land!=null or not allowed():return {}
 var mode:String=config.get("bound_actual_mode","")
 if mode not in ["offline_fresh","offline_continue"] or config.get("bound_actual_arrival")!=mode:return {}
 if mode=="offline_continue":
  var saved:=NAMED.saved_interest(config,inventory)
  if not saved.get("ok",false) or saved.points.size()!=5:return {}
  var save=load("res://scripts/save_game.gd")
  var slot:String=config.get("bound_actual_slot","")
  if not save._valid_id(slot):return {}
  var progress:Variant=save._slot_record(slot).get("progress")
  if not progress is Dictionary or not progress.get("opening_chapter") is Dictionary:return {}
  var opening:Dictionary=progress.opening_chapter
  if opening.get("version")!=1 or opening.get("stage")!="initial_ambush" or opening.get("route_leg")!=0 or opening.get("early_cave_seen",false)!=false:return {}
 var source:=NAMED._registry(inventory)
 if source.is_empty():return {}
 var row:Dictionary=source.named.get(SITE,{})
 if row.is_empty() or row.get("owners",[]).size()!=5 or not row.owners.all(func(v):return v==NATIVE_OWNER) or row.get("pads",[]).size()!=5 or not row.get("aliases",[]).has(row.get("key")):return {}
 for alias in row.aliases:
  if source.registry.pads.get(alias)!=row.pads or source.registry.owners.get(alias)!=row.owners:return {}
 if not QUERY.install("jade") or not FAR.select("jade",NATIVE_OWNER,config,inventory,physical_box()):return {}
 return row

func configure(world:Node3D,owner:Node3D,row:Dictionary,regional_context:RefCounted=null)->bool:
 if regional_context!=null and _certified_common()._authority().review(regional_context):
  var choice:=_review_choice(regional_context,false)
  if choice.is_empty() or choice!=row:return false
  var common=_certified_common()
  var selected:Dictionary=common.review_selection(regional_context,NATIVE_OWNER,physical_box())
  if selected.is_empty():return false
  if selected.far:
   far_visuals=common.load_review_far(regional_context,"jade",choice)
   if not is_instance_valid(far_visuals):return false
   add_child(far_visuals)
  _review_context=regional_context;_review_record=choice;level=world;valley=owner;original=choice.checkpoints[SITE].duplicate(true)
  _configure_native_wall_pilot()
  _configure_native_houses_pilot()
  return true
 if regional_context!=null:
  if not _certified_common()._authority().compiled(regional_context):return false
  var permit:RefCounted=regional_context
  var choice:=_certified_choice(permit,false)
  if choice.is_empty() or choice!=row:return false
  var common=_certified_common()
  var selected:Dictionary=common.certified_selection(permit,NATIVE_OWNER,physical_box())
  if selected.is_empty():return false
  if selected.far:
   far_visuals=common.load_certified_far(permit,"jade",choice)
   if not is_instance_valid(far_visuals):return false
   add_child(far_visuals)
  _certified_permit=permit;_certified_record=choice;level=world;valley=owner;original=choice.checkpoints[SITE].duplicate(true)
  return true
 if not allowed() or row.is_empty():return false
 level=world;valley=owner;original=row.duplicate(true);far_visuals=FAR.take("jade")
 if is_instance_valid(far_visuals):add_child(far_visuals)
 return true
# Validate the exact locally authored candidate before initiating background
# decode. No artifact in user data is eligible for compiled package use.
func _configure_native_wall_pilot()->void:
 if not OS.is_debug_build() or OS.has_feature("template") or _review_context==null:return
 if not "--qa-native-jade-wall-pilot" in OS.get_cmdline_user_args():return
 var sha:=""
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--qa-native-jade-wall-sha="):sha=arg.get_slice("=",1)
 if sha.length()!=64 or not sha.is_valid_hex_number(false):return
 var fine=load("res://scripts/visual/how_fine.gd")
 var path:="user://jade_wall_native_pilot-mobile.scn" if fine.lite else "user://jade_wall_native_pilot.scn"
 if FileAccess.get_sha256(path)!=sha:return
 _pilot_wall_path=path

func _configure_native_houses_pilot()->void:
 if not OS.is_debug_build() or OS.has_feature("template") or _review_context==null:return
 if not "--qa-native-jade-houses-pilot" in OS.get_cmdline_user_args():return
 var sha:=""
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--qa-native-jade-houses-sha="):sha=arg.get_slice("=",1)
 if sha.length()!=64 or not sha.is_valid_hex_number(false):return
 var fine=load("res://scripts/visual/how_fine.gd")
 var path:="user://jade_houses_native_pilot-mobile.res" if fine.lite else "user://jade_houses_native_pilot.res"
 if FileAccess.get_sha256(path)==sha:_pilot_houses_path=path

func _pilot_houses(actual)->Dictionary:
 if not _pilot_houses_requested:return {}
 while ResourceLoader.load_threaded_get_status(_pilot_houses_path)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
  await get_tree().process_frame
 var status=ResourceLoader.load_threaded_get_status(_pilot_houses_path)
 _pilot_houses_requested=false
 if status!=ResourceLoader.THREAD_LOAD_LOADED:
  if status==ResourceLoader.THREAD_LOAD_FAILED:ResourceLoader.load_threaded_get(_pilot_houses_path)
  return {}
 var bundle:Resource=ResourceLoader.load_threaded_get(_pilot_houses_path)
 if bundle==null or bundle.get_script()!=null:return {}
 var height_hash:String=load("res://scripts/buildings/assembly_bake.gd")._digest([actual.g.w,actual.g.d,actual.g.from,actual.g.step,actual.g.h])
 if bundle.get_meta("qa_wall_profile",{})!=load("res://scripts/world/native_bound_owner_review.gd").profile() or bundle.get_meta("qa_wall_height","")!=height_hash:return {}
 var scenes:Variant=bundle.get_meta("qa_houses",{})
 if not scenes is Dictionary or scenes.is_empty():return {}
 var town=load("res://scripts/world/jade_town.gd")
 for id in scenes:
  if id in town.STREAM_HOUSES or not town.HOUSES.any(func(h):return h[0]==id) or not scenes[id] is PackedScene:return {}
 return scenes

func _pilot_wall(actual)->PackedScene:
 if not _pilot_wall_requested:return null
 while ResourceLoader.load_threaded_get_status(_pilot_wall_path)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
  await get_tree().process_frame
 var status=ResourceLoader.load_threaded_get_status(_pilot_wall_path)
 _pilot_wall_requested=false
 if status!=ResourceLoader.THREAD_LOAD_LOADED:
  if status==ResourceLoader.THREAD_LOAD_FAILED:ResourceLoader.load_threaded_get(_pilot_wall_path)
  return null
 var scene:=ResourceLoader.load_threaded_get(_pilot_wall_path) as PackedScene
 if scene==null:return null
 var height_hash:String=load("res://scripts/buildings/assembly_bake.gd")._digest([actual.g.w,actual.g.d,actual.g.from,actual.g.step,actual.g.h])
 if scene.get_meta("qa_wall_profile",{})!=load("res://scripts/world/native_bound_owner_review.gd").profile() or scene.get_meta("qa_wall_height","")!=height_hash:
  print("NATIVE JADE WALL PILOT original fallback: profile or ground mismatch");return null
 return scene

func _lan_connected(main:Node)->bool:
 if _review_context!=null:return _certified_common().review_connected(main,_review_context,native_host)
 return _certified_common().certified_connected(main,_certified_permit,native_host) if _certified_permit!=null else load("res://scripts/world/bound_lan_region_qa.gd").connected(main)
func cold_ids()->Array:return [SITE] if state!=State.READY else []
func set_host(host:Node):native_host=host
static func physical_box()->AABB:
 return AABB(Vector3(LAND.BOX.position.x,BOUNDS.position.y,LAND.BOX.position.y),Vector3(LAND.BOX.size.x,BOUNDS.size.y,LAND.BOX.size.y))
func sweep_ready(box:AABB,actor:CharacterBody3D=null)->bool:
 if state==State.READY or not physical_box().grow(TARGET.GUARD_MARGIN).intersects(box):return true
 if actor!=null and TARGET.request_for_owner(native_host,actor,physical_box(),"jade"):request("native sweep actor=%s at=%s velocity=%s box=%s"%[actor.name,actor.global_position,actor.velocity,box])
 return false
func direct_ready(at:Vector3)->bool:
 if state==State.READY or not requires_arrival(at):return true
 request("direct physical target="+str(at));return false
func requires_arrival(at:Vector3)->bool:return TARGET.inside_owner(physical_box(),at,TARGET.GUARD_MARGIN)
func request(reason:="other native arrival")->void:
 if state!=State.COLD:return
 if not runtime_allowed():state=State.FAILED;return
 print("COLD JADE first request ",reason," stack=",get_stack().slice(0,4))
 state=State.REQUESTED
 if _certified_permit==null and _review_context==null:
  var cache=load("res://scripts/world/jade_native_assembly_qa.gd").new()
  if cache.begin():_assembly=cache
 # Only serialize genuinely requested native owner work. A Jade visit
 # does not request Bog or its station. The original opening ambush
 # and cast anchors are all physically owned by Jade itself.
 if not _other_busy():_schedule()
func _other_busy()->bool:
 var other=valley.cold_bog_qa
 return is_instance_valid(other) and other.state in [other.State.REQUESTED,other.State.MOUNTING] and other._scheduled
func _schedule():
 if state!=State.REQUESTED or _scheduled:return
 _scheduled=true
 _request_start=Time.get_ticks_msec();_request_memory=OS.get_static_memory_usage()
 _start_native_asset_prefetch()
 _plan_task=load("res://scripts/world/cold_region_plan_qa.gd").new()
 var started:bool=false
 if _review_context!=null:started=_plan_task.start_review("jade",LAND,_review_context)
 elif _certified_permit!=null:started=_plan_task.start_certified("jade",LAND,_certified_permit)
 else:started=_plan_task.start("jade",LAND)
 if not started:_plan_task=null;_mount.call_deferred()

# Reads complete on the engine loader without attaching any nodes. This stage
# can start from Bog's entrance while the current world remains live.
func _start_native_asset_prefetch()->void:
 if _pilot_prefetch_attempted or (_pilot_wall_path.is_empty() and _pilot_houses_path.is_empty()):return
 _pilot_prefetch_attempted=true
 if not _pilot_wall_path.is_empty() and not _pilot_wall_requested:
  _pilot_wall_requested=ResourceLoader.load_threaded_request(_pilot_wall_path,"PackedScene",false,ResourceLoader.CACHE_MODE_IGNORE)==OK
 if not _pilot_houses_path.is_empty() and not _pilot_houses_requested:
  _pilot_houses_requested=ResourceLoader.load_threaded_request(_pilot_houses_path,"Resource",false,ResourceLoader.CACHE_MODE_IGNORE)==OK

func _poll_timed_far(dt:float)->void:
 if _far_prefetch!=null:
  var n:Node3D=_far_prefetch.poll()
  if n!=null:
   if state==State.READY or is_instance_valid(far_visuals):n.free()
   else:far_visuals=n;add_child(far_visuals)
  if _far_prefetch.finished:_far_prefetch=null
 if state==State.READY or is_instance_valid(far_visuals) or _far_prefetch_attempted:return
 if _review_context==null and _certified_permit==null:return
 _far_poll-=dt
 if _far_poll>0.0:return
 _far_poll=.10
 var main=get_tree().root.get_node_or_null("Main")
 if not is_instance_valid(main) or not main.is_playing():return
 for p in main.players:
  if not is_instance_valid(p.pet) or p.leaving or p.pet.puppet or p.pet.roster_dormant:continue
  if not TARGET.reveal_due("jade",p.pet.global_position,TARGET.intent_velocity(p.pet)):continue
  _far_prefetch_attempted=true
  var loader=load("res://scripts/world/native_lowland_far_prefetch.gd").new()
  var context:RefCounted=_review_context if _review_context!=null else _certified_permit
  var record:Dictionary=_review_record if _review_context!=null else _certified_record
  if loader.begin(context,"jade",record):_far_prefetch=loader
  return

func _process(dt:float)->void:
 _poll_timed_far(dt)
 if state==State.REQUESTED:
  if _assembly!=null:_assembly.poll()
  if _plan_task!=null:
   if _plan_task.ready():
    if not _plan_task.adopt():state=State.FAILED;printerr("COLD JADE worker original plan mismatch");return
    print("COLD JADE native data plan worker ms=",_plan_task.elapsed_ms)
    _plan_task=null;_mount.call_deferred()
   return
  if not _other_busy():_schedule()
  return
 if state!=State.COLD:return
 var main=get_tree().root.get_node_or_null("Main")
 if not is_instance_valid(main) or not main.is_playing():return
 _poll-=dt
 if _poll>0.:return
 _poll=.10
 for p in main.players:
  if is_instance_valid(p.pet) and not p.leaving and not p.pet.puppet and not p.pet.roster_dormant:
   var intent:Vector3=TARGET.intent_velocity(p.pet)
   if TARGET.approach("jade",physical_box(),p.pet.global_position,intent):request("player directional/near slot=%s at=%s velocity=%s"%[p.slot,p.pet.global_position,p.pet.velocity]);return
   if not _pilot_prefetch_attempted and (not _pilot_wall_path.is_empty() or not _pilot_houses_path.is_empty()) and TARGET.approach("jade",physical_box(),p.pet.global_position,intent,false,true):_start_native_asset_prefetch()
  if is_instance_valid(p.cam) and is_instance_valid(p.cam.cam) and not is_instance_valid(far_visuals) and TARGET.approach("jade",physical_box(),p.cam.cam.global_position,Vector3.ZERO,true):request("camera no far shell at="+str(p.cam.cam.global_position));return
 if is_instance_valid(main.net) and main.net.mode!=0 and not _lan_connected(main):request("network conservative fallback")

# Source-only exact title enrollment may establish the actual first story
# objective but does NOT certify a remote ambush or put cast on missing floor.
func startup_pending(main,chapter,producer,cast,daughter,director,fresh:bool)->bool:
 if not runtime_allowed() or state!=State.COLD or not is_instance_valid(native_host) or not native_host.admitted or main.is_playing():return false
 if main.level!=level or valley.cold_jade_qa!=self or not is_instance_valid(level.home) or not daughter.can_prepare_story() or not director.has_method("can_prepare_story") or not producer.has_method("preflight_actual_world"):return false
 if not is_instance_valid(cast._queen()) or not is_instance_valid(cast._mayor()):return false
 return chapter.begin_pending_native_source(main,self,fresh)

func _cast_screened(main)->bool:
 # Original source cast staging is permitted only before any camera or
 # controlled body has actually approached Jade. Transit query is denied
 # until this native owner and cast are both ready.
 var route=load("res://scripts/opening_chapter_route.gd")
 var core:Rect2=route.TOWN_BOUNDS.grow(4.)
 for seat in main.players:
  if is_instance_valid(seat.pet) and (core.has_point(Vector2(seat.pet.global_position.x,seat.pet.global_position.z)) or seat.pet.global_position.distance_to(route.QUEEN_ANCHOR)<18. or seat.pet.global_position.distance_to(route.MAYOR_ANCHOR)<18.):return false
  if not is_instance_valid(seat.cam) or not is_instance_valid(seat.cam.cam):continue
  var cam:Camera3D=seat.cam.cam
  for anchor in [route.QUEEN_ANCHOR,route.MAYOR_ANCHOR]:
   var target:Vector3=anchor+Vector3.UP*1.2
   if cam.global_position.distance_to(target)>36.:continue
   if not cam.is_position_in_frustum(target):continue
   # Actual original wall/terrain occlusion after the owner is published.
   if not is_instance_valid(valley.jade) or not valley.jade.is_inside_tree():return false
   var ray=PhysicsRayQueryParameters3D.create(cam.global_position,target,1)
   var hit=level.get_world_3d().direct_space_state.intersect_ray(ray)
   if hit.is_empty():return false
 return true

func _mount()->void:
 if state!=State.REQUESTED or not is_instance_valid(level) or not is_instance_valid(valley):return
 if not runtime_allowed():state=State.FAILED;return
 var main=get_tree().root.get_node_or_null("Main")
 if not is_instance_valid(main) or not is_instance_valid(main.folk):state=State.FAILED;return
 var guest_native:bool=main.guest and _lan_connected(main)
 if not guest_native and not _cast_screened(main):state=State.FAILED;return
 state=State.MOUNTING
 var start:=_request_start
 var before:=_request_memory
 var actual=LAND.land()
 if not QUERY.exact("jade",actual):state=State.FAILED;printerr("COLD JADE refused actual original query mismatch");return
 var stream_options:Dictionary={}
 if _review_context!=null:
  stream_options=_review_context.base_config().get("building_options",{})
 elif _certified_permit!=null:
  stream_options=_certified_permit.base_config().get("building_options",{})
  if not stream_options.get("runtime_admission",false) or not stream_options.get("jade_admission",false) or not stream_options.get("verified_proxy_provider") is Callable or not stream_options.verified_proxy_provider.is_valid() or not stream_options.get("verified_full_provider") is Callable or not stream_options.verified_full_provider.is_valid():state=State.FAILED;return
 var jade:Node3D=load("res://scripts/world/jade_valley.gd").new()
 var phase:=Time.get_ticks_msec()
 jade._land_phase();_phase("native land",phase)
 await get_tree().process_frame
 if not is_instance_valid(level) or not is_instance_valid(valley):jade.free();return
 var town=jade.TOWN
 jade.made={}
 var packed:PackedScene=await _pilot_wall(actual)
 var packed_houses:Dictionary=await _pilot_houses(actual)
 if not is_instance_valid(level) or not is_instance_valid(valley):jade.free();return
 phase=Time.get_ticks_msec()
 if _assembly!=null:_assembly.poll();_assembly.prime_wall(actual)
 town._wall(jade,LAND.ground_y,jade.made,packed);_phase("original wall [native scene]" if packed!=null else "original wall",phase)
 await get_tree().process_frame
 for h in town.HOUSES:
  if not is_instance_valid(level) or not is_instance_valid(valley):jade.free();return
  phase=Time.get_ticks_msec()
  var cached:Node3D=null
  if _assembly!=null:
   var placement:Dictionary=town.house_order(h,LAND.ground_y)
   cached=_assembly.build(placement.order,h[0])
   if is_instance_valid(cached):
    cached.name=h[0];cached.position=Vector3(placement.at.x,placement.y,placement.at.y);cached.rotation.y=placement.turn;jade.add_child(cached);jade.made[h[0]]=cached
  var prebuilt:PackedScene=packed_houses.get(h[0])
  if not is_instance_valid(cached):town._house(jade,LAND.ground_y,stream_options,jade.made,h,prebuilt)
  var result:Node3D=jade.made.get(h[0])
  var native_scene:bool=prebuilt!=null and is_instance_valid(result) and result.get_meta("qa_native_house_scene",false)==true
  _phase("original house "+h[0]+(" [native assembly]" if is_instance_valid(cached) else (" [native scene]" if native_scene else "")),phase)
  await get_tree().process_frame
 if not is_instance_valid(level) or not is_instance_valid(valley):jade.free();return
 phase=Time.get_ticks_msec()
 jade.made.Streets=town.pave(jade,LAND.ground_y);_phase("original streets",phase)
 await get_tree().process_frame
 if not is_instance_valid(level) or not is_instance_valid(valley):jade.free();return
 phase=Time.get_ticks_msec()
 load("res://scripts/world/jade_yard.gd").build(jade,LAND.ground_y,jade.made,false);_phase("original yards",phase)
 await get_tree().process_frame
 if not is_instance_valid(level) or not is_instance_valid(valley):jade.free();return
 phase=Time.get_ticks_msec()
 jade._lantern_phase();_phase("original lanterns",phase)
 await get_tree().process_frame
 if not is_instance_valid(level) or not is_instance_valid(valley):jade.free();return
 phase=Time.get_ticks_msec()
 load("res://scripts/world_budget.gd").tidy(jade,main._mobile_mode());_phase("native world budget",phase)
 valley.jade=jade;valley.add_child(jade)
 if is_instance_valid(far_visuals):far_visuals.hide();far_visuals.queue_free();far_visuals=null
 var contact=level.get_node_or_null("WorldWaterContact")
 if is_instance_valid(contact):contact.install(level)
 if _review_context!=null and (not runtime_allowed() or not is_instance_valid(native_host) or not native_host.refresh_review_regional_owners("jade")):state=State.FAILED;printerr("COLD JADE source native review owner refresh refused");return
 if _certified_permit!=null and (not runtime_allowed() or not is_instance_valid(native_host) or not native_host.refresh_certified_regional_owners("jade")):state=State.FAILED;printerr("COLD JADE certified native building/owner refresh refused");return
 while _attempts<60:
  _attempts+=1
  await SITES.install(level,[SITE])
  await get_tree().physics_frame
  if not is_instance_valid(main) or not is_instance_valid(level):return
  if not _exact_ready():continue
  if guest_native:
   # Guest has original native physical support but no opening/cast
   # authority. Only the existing authenticated host Folk snapshots
   # may place/show these original puppet actor identities.
   if not _lan_connected(main):break
   for name_ in ACTORS:
    var actor=main.folk.by_name.get(name_)
    if is_instance_valid(actor) and actor.has_meta("source_qa_cold_jade_actor"):
     actor.remove_meta("source_qa_cold_jade_actor");actor.puppet=true;actor.set_played(false);actor.hide()
   if is_instance_valid(main.exploration_map):main.exploration_map._register_new_public_sites(level)
   state=State.READY
   if _assembly!=null:_assembly.close();_assembly=null
   print("COLD JADE authenticated guest native original physical READY; no local opening/cast authority")
   return
  if not _cast_screened(main):break
  var chapter=get_tree().root.get_node("Game").opening_chapter
  var producer=main.get_node_or_null("OpeningStoryAmbush")
  var director=main.get_node_or_null("OpeningCinematics")
  var cast=main.get_node_or_null("OpeningStoryCast")
  if not chapter.pending_native_source(main,self) or not is_instance_valid(producer) or not is_instance_valid(director) or not is_instance_valid(cast):break
  if not director.can_prepare_story() or not chapter.certify_ambush(main,producer):break
  # Restore original logical actors from their parked state before
  # ordinary _place_actor chooses exact physically certified anchors.
  # Screened native pre-arrival so no visible teleport.
  for name_ in ACTORS:
   var actor=main.folk.by_name.get(name_)
   if is_instance_valid(actor) and actor.has_meta("source_qa_cold_jade_actor"):
    actor.remove_meta("source_qa_cold_jade_actor");actor.set_played(false)
  if not cast.prepare_after_pending_native(self) or not chapter.finish_pending_native_source(main,self):
   chapter.invalidate_world_certificate()
   break
  if is_instance_valid(main.exploration_map):main.exploration_map._register_new_public_sites(level)
  state=State.READY
  if _assembly!=null:
   print("COLD JADE actual native assembly hits=",_assembly.hits," fallback=",_assembly.misses)
   _assembly.close();_assembly=null
  print("COLD JADE actual original owner, opening route and cast READY ms=",Time.get_ticks_msec()-start," static_delta=",OS.get_static_memory_usage()-before," max_main_stage_ms=",_phase_max)
  return
 state=State.FAILED;printerr("COLD JADE refused actual owner/route/cast")
 var failed_cast=main.get_node_or_null("OpeningStoryCast")
 if is_instance_valid(failed_cast):failed_cast.abort_pending_native_source()
 # Failed source proof stays professionally fail-closed. Park the
 # original actor IDs again; never grant progression or fake arrival.
 for name_ in ACTORS:
  var actor=main.folk.by_name.get(name_)
  if is_instance_valid(actor):actor.set_meta("source_qa_cold_jade_actor",true);actor.set_played(true)

func _phase(name_:String,start:int):
 var elapsed:=Time.get_ticks_msec()-start;_phase_max=maxi(_phase_max,elapsed)
 print("COLD JADE main original phase ",name_," ms=",elapsed)

func _exit_tree()->void:
 if _far_prefetch!=null:_far_prefetch.discard();_far_prefetch=null
 if _assembly!=null:_assembly.close();_assembly=null
 if _pilot_wall_requested:
  ResourceLoader.load_threaded_get(_pilot_wall_path);_pilot_wall_requested=false
 if _pilot_houses_requested:
  ResourceLoader.load_threaded_get(_pilot_houses_path);_pilot_houses_requested=false
 if _plan_task!=null:_plan_task.close();_plan_task=null
 if LAND._land!=null and QUERY.exact("jade",LAND._land):LAND._land=null

func _exact_ready()->bool:
 if not is_instance_valid(native_host) or not runtime_allowed():return false
 var row:Dictionary=original
 var fire=level.find_child(row.fire,true,false)
 if not is_instance_valid(fire) or fire.get_meta("checkpoint_site","")!=SITE or not fire.checkpoint_position().is_equal_approx(row.center) or not NAMED._same_pads(fire.seat_pads,row.pads):return false
 var pads:Dictionary=get_tree().root.get_node("Game").get("_checkpoint_site_pads")
 var space:=level.get_world_3d().direct_space_state
 var exclusions:Array[RID]=[]
 for i in row.pads.size():
  var hit:Dictionary=native_host._native_floor_at(space,row.pads[i]-Vector3.UP,1.,exclusions)
  if native_host._owner_name(hit)!=row.owners[i] or hit.normal.y<.81 or absf(row.pads[i].y-hit.position.y-1.)>.035:return false
  if (_certified_permit!=null or _review_context!=null) and not _certified_common().certified_pad_clear(native_host,space,row.pads[i],hit,exclusions):return false
 for alias in row.aliases:
  if not pads.has(alias) or not NAMED._same_pads(pads[alias],row.pads):return false
 return is_instance_valid(valley.jade) and is_instance_valid(valley.jade.get_node_or_null("JadeLand/Ground"))
