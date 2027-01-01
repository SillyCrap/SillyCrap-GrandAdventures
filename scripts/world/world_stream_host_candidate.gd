extends Node
## Explicit native integration candidate. No default activation. Native
## conservative actor sweep, exact source providers, no arbitrary height
## slices, no eviction or duplicate ordinary builds.
const CELL=preload("res://scripts/land/cell_stream.gd")
const LOWER=preload("res://scripts/world/lower_slopes.gd")
const HIGH=preload("res://scripts/world/high_stream_candidate.gd")
const SNOW_PINS=preload("res://scripts/world/snow_stream_support_pins.gd")
const PUBLICATION_BUDGET=preload("res://scripts/land/stream_publication_budget.gd")
const OPT:="--experimental-world-stream-host"
static var active:Node
static var package_suppressed_for_session:=false
static var package_suppression_reason:=""
var runtimes:Array[Node3D]=[]
var ticks:=0.
var checks:=0
var waits:=0
var lower_seen:=0
var high_seen:=0
var actor_ids:={}
var actor_cover:={}
var actor_cold_wait:={}
var cached_cold_denials:=0
var cached_motion:=0
var residency_invalidations:=0
var admitted:=false
var setup_failure:=""
var initial_blocker:=""
var building_owners:Array[Node3D]=[]
var cave_owners:Array[Node3D]=[]
var owner_waits:=0
var selected_decision:Dictionary={}
var verified_package:RefCounted
var review_context:RefCounted
const REGION_AUTHORITY=preload("res://scripts/world/bound_region_authority.gd")
var build_profile:Dictionary={}
var material_deferred_notice:=false
var _snow_window_cache:Dictionary={}
var cold_named_checkpoint_qa:Node
var cold_bowl_qa:Node
var cold_bog_qa:Node
var cold_jade_qa:Node
var cold_fixed_high_qa:Node
var cold_highlake_qa:Node
var cold_mine_qa:Node
const SITES=preload("res://scripts/upper_route_checkpoints.gd")
const SEATS=preload("res://scripts/world/lan_stream_seats.gd")

static func _refuse(reason:String)->Dictionary:
 if "--cache-release-smoke" in OS.get_cmdline_user_args() or "--startup-profile" in OS.get_cmdline_user_args():
  printerr("WORLD STREAM PREFLIGHT host: "+reason)
 return {}

## Validate and detach both original source providers before ordinary world
## construction; invalid/missing one means zero partial providers.
static func prepare(config:Dictionary)->Dictionary:
 LOWER.set_source_qa_header(null)
 LOWER.clear_certified_header()
 if config.get("bound_source_qa",false) and config.get("verified_package")==null and "--qa-bound-world-main" in OS.get_cmdline_user_args() and not OS.has_feature("template"):
  return load("res://scripts/world/bound_world_main_qa.gd").prepare(config)
 if config.is_empty():return _refuse("empty verified owner configuration")
 var permit:RefCounted=config.get("verified_package")
 if permit!=null:
  if not CELL.stream_allowed(permit):return _refuse("signed cell permit refused")
  if permit.claims_bound_split():
   return load("res://scripts/world/certified_bound_native_details.gd").prepare(permit,config)
 elif not OPT in OS.get_cmdline_user_args() or OS.has_feature("template"):return _refuse("source-only world permit unavailable")
 if not config.has_all(["lower_plan","lower_active","high_plan","high_active","prepared_path"]):return _refuse("provider configuration incomplete")
 var ppath:String=config.prepared_path
 var prepared=ResourceLoader.load(ppath,"",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
 if not is_instance_valid(prepared):return _refuse("exact prepared resource unavailable")
 var low_plan:Dictionary=config.lower_plan
 if low_plan.get("source_sha")!=FileAccess.get_sha256(LOWER.FILE):return _refuse("original lower source bytes mismatch")
 var low_land:Resource=LOWER.baked()
 var low_rects:Array=[]
 if "--experimental-lowland-snow" in OS.get_cmdline_user_args():
  var lowland=load("res://scripts/lowland_snow_road.gd")
  low_rects=SNOW_PINS.rectangles({lowland.KEY:lowland.windows(load("res://scripts/valley.gd").pass_trail())})
 # Current exact local-window API replaces only eager snow pins. The
 # original registration, transport, terrain and Bowl permits stay intact.
 var lazy_snow:=SNOW_PINS.supports_live_requests()
 var low_support:Dictionary={"ok":true,"active":config.lower_active,"keys":PackedStringArray(),"batches":PackedStringArray()}
 if not lazy_snow:low_support=SNOW_PINS.apply(low_land,low_plan,config.lower_active,low_rects,permit)
 if not low_support.ok:return _refuse("eager lower snow support refused")
 var low:Node3D=low_land.build_stream_candidate(low_plan,low_support.active,permit)
 if not is_instance_valid(low):return _refuse("actual lower baked runtime refused")
 var lrt:Node3D=low.get_meta("cell_stream")
 lrt.set_meta("eager_snow_support_batches",low_support.batches)
 lrt.set_meta("eager_snow_support_keys",low_support.keys)
 lrt.set_meta("lazy_snow_support",lazy_snow)
 var rects:=SNOW_PINS.rectangles(load("res://scripts/snow_enemy_encounters.gd").STRETCHES)
 var high:=HIGH.compose(prepared,config.high_plan,config.high_active,rects,permit,lazy_snow)
 if high.is_empty():low.free();return _refuse("actual high provider refused")
 # Both actual providers share one optional budget. Native exact support
 # and certification are separate from cosmetic/proximity publication.
 var publication_budget=PUBLICATION_BUDGET.new()
 publication_budget.bind([lrt,high.root.get_meta("cell_stream")])
 low.name="LowerSlopes"
 return {"low":low,"high":high,"building_options":config.get("building_options",{}),"cave_artifact":config.get("cave_artifact"),"cave_host_verified":config.get("cave_host_verified",false)}

func setup(level:Node3D)->bool:
 setup_failure=""
 var low:Node3D=level.terrain.get_node_or_null("LowerSlopes")
 var high:Node3D=level.high.get_node_or_null("Land")
 for root in [low,high]:
  if not is_instance_valid(root) or not root.has_meta("cell_stream"):
   setup_failure="original terrain root missing";return false
  var runtime:Node3D=root.get_meta("cell_stream")
  if not is_instance_valid(runtime):
   setup_failure="original terrain runtime missing";return false
  if not _bind_physical_residency(runtime):setup_failure="physical invalidation contract missing";return false
  runtimes.append(runtime)
 for owner in level.get_tree().get_nodes_in_group("building_stream_owner"):
  if level.is_ancestor_of(owner):building_owners.append(owner)
 for owner in level.get_tree().get_nodes_in_group("cave_stream_owner"):
  if level.is_ancestor_of(owner):cave_owners.append(owner)
 var certified_regions:bool=is_instance_valid(verified_package) and verified_package.claims_bound_split()
 if certified_regions or (OS.is_debug_build() and not OS.has_feature("template") and "--qa-bound-world-main" in OS.get_cmdline_user_args() and verified_package==null):
  var cold:Dictionary=high.get_meta("certified_named_cold",{}) if certified_regions else high.get_meta("source_qa_named_cold",{})
  if not cold.is_empty():
   cold_named_checkpoint_qa=load("res://scripts/world/bound_named_checkpoint_qa.gd").new()
   if not cold_named_checkpoint_qa.configure(self,level,cold,verified_package if certified_regions else review_context):
    cold_named_checkpoint_qa.free();setup_failure="source QA exact cold checkpoint owner refused";return false
   add_child(cold_named_checkpoint_qa)
  cold_bowl_qa=high.get_node_or_null("OriginalBowlColdSourceQA")
  if is_instance_valid(cold_bowl_qa):cold_bowl_qa.set_host(self)
  if is_instance_valid(level.valley) and is_instance_valid(level.valley.cold_bog_qa):
   cold_bog_qa=level.valley.cold_bog_qa;cold_bog_qa.set_host(self)
  if is_instance_valid(level.valley) and is_instance_valid(level.valley.cold_jade_qa):
   cold_jade_qa=level.valley.cold_jade_qa;cold_jade_qa.set_host(self)
  cold_fixed_high_qa=level.high.get_node_or_null("OriginalFixedHighOwnersSourceQA")
  if is_instance_valid(cold_fixed_high_qa):cold_fixed_high_qa.set_host(self)
  cold_highlake_qa=level.high.get_node_or_null("OriginalHighLakeColdOwnerSourceQA")
  if is_instance_valid(cold_highlake_qa):cold_highlake_qa.set_host(self)
  cold_mine_qa=level.get_node_or_null("OriginalMineColdOwnerSourceQA")
  if is_instance_valid(cold_mine_qa):cold_mine_qa.set_host(self)
 var fine=preload("res://scripts/visual/how_fine.gd")
 build_profile={"lite":fine.lite,"plain":fine.plain_materials(),"handheld":fine.handheld}
 if is_instance_valid(verified_package) and not verified_package.verify_live_owners(level,building_owners,cave_owners):
  setup_failure=verified_package.live_owner_reason;return false
 # The host is the sole author of combined interest, even for a source
 # plan that was authored with standalone auto-interest enabled.
 for runtime in runtimes:runtime._auto_interest=false
 name="WorldStreamHostCandidate"
 process_physics_priority=-100
 return runtimes.size()==2

## Source-only review refreshes actual attached source building/cave owners
## after a true native region mount. No package/host certificate is granted.
func refresh_review_regional_owners(region:String)->bool:
 if not admitted or verified_package!=null or not REGION_AUTHORITY.review(review_context) or region not in ["jade","bog"]:return false
 var level:Node3D=get_parent().level
 if not is_instance_valid(level) or not is_instance_valid(level.valley):return false
 var publishing:Node=level.valley.cold_jade_qa if region=="jade" else level.valley.cold_bog_qa
 if not is_instance_valid(publishing) or not publishing.runtime_allowed() or publishing.state!=publishing.State.MOUNTING:return false
 var new_buildings:Array[Node3D]=[];var new_caves:Array[Node3D]=[]
 for owner in get_tree().get_nodes_in_group("building_stream_owner"):
  if level.is_ancestor_of(owner) and owner.get_script()!=null and owner.get_script().resource_path=="res://scripts/world/building_stream_owner.gd":new_buildings.append(owner)
 for owner in get_tree().get_nodes_in_group("cave_stream_owner"):
  if level.is_ancestor_of(owner) and owner.get_script()!=null and owner.get_script().resource_path=="res://scripts/world/queen_cave_stream_owner.gd":new_caves.append(owner)
 building_owners=new_buildings;cave_owners=new_caves
 return true

## A genuinely selected whole lowland region may attach its original
## already-signed building stream owners after initial admission. Recheck
## exact owner census/plan/transform and publish the host list atomically.
func refresh_certified_regional_owners(region:String)->bool:
 if not admitted or not is_instance_valid(verified_package) or not verified_package.claims_bound_split() or region not in ["jade","bog"]:return false
 var level:Node3D=get_parent().level
 if not is_instance_valid(level) or not is_instance_valid(level.valley):return false
 var publishing:Node=level.valley.cold_jade_qa if region=="jade" else level.valley.cold_bog_qa
 if not is_instance_valid(publishing) or publishing.state!=publishing.State.MOUNTING:return false
 var new_buildings:Array[Node3D]=[];var new_caves:Array[Node3D]=[]
 for owner in get_tree().get_nodes_in_group("building_stream_owner"):
  if level.is_ancestor_of(owner):new_buildings.append(owner)
 for owner in get_tree().get_nodes_in_group("cave_stream_owner"):
  if level.is_ancestor_of(owner):new_caves.append(owner)
 if not verified_package.verify_live_owners(level,new_buildings,new_caves,publishing):return false
 building_owners=new_buildings;cave_owners=new_caves
 var main=get_parent()
 if main.guest and is_instance_valid(main.net):
  var presentation=main.net.guest_presentation()
  if not is_instance_valid(presentation) or not presentation.refresh_native_owners(main,self,verified_package):return false
 return true

# Before the original eager pad survey, request only cold buildings whose
# exact authored collision/clearance envelope intersects the real site.
# The one deep cave row is intentionally installed when its owner is ready.
func registration_owners_ready()->bool:
 var ready:=true
 for row in SITES.SITES+SITES.LEGACY:
  var legacy:bool=row.size()==3
  var center:Vector3=row[2] if legacy else (row[4] if row.size()>4 else row[1])
  var layout:Array=SITES.FIVE_FEET if legacy else SITES.PAD_LAYOUTS.get(row[3],SITES.FIVE_FEET)
  var probes:Array=[row[1]]
  for offset:Vector2 in layout:probes.append(center+Vector3(offset.x,0,offset.y))
  for at:Vector3 in probes:
   var box:=AABB(at-Vector3(.65,1.1,.65),Vector3(1.3,4.0,1.3))
   for owner in building_owners:
    if not owner._local_bounds.grow(.35).intersects(owner.global_transform.affine_inverse()*box):continue
    if not owner.request_registration_bounds(box,true):ready=false
 return ready

func selected_dependencies_ready()->bool:
 if selected_decision.is_empty() or not selected_decision.get("stream",false):return true
 var ready:=true
 var positions:Array=selected_decision.positions.duplicate()
 if not selected_decision.companion.is_empty():
  positions.append({"at":selected_decision.companion.at,"seat":0})
 for row in positions:
  var at:Vector3=row.at
  var box:=AABB(at-Vector3(.65,1.45,.65),Vector3(1.3,4.0,1.3))
  for owner in building_owners:
   if not owner._local_bounds.grow(.35).intersects(owner.global_transform.affine_inverse()*box):continue
   if row.seat>0:
    if not owner.request_point(row.seat,at,true):ready=false
   elif not owner.request_registration_bounds(box,true):ready=false
  for cave in cave_owners:
   if not cave.request_point(at,true):ready=false
 return ready

func initial_ready()->bool:
 initial_blocker=""
 if runtimes.size()!=2:
  initial_blocker="terrain owner count";return false
 if not selected_dependencies_ready():
  initial_blocker="selected spawn collision";return false
 if not registration_owners_ready():
  initial_blocker="checkpoint support collision";return false
 for i in runtimes.size():
  var r:Node3D=runtimes[i]
  if not r.initial_ready():
   initial_blocker="lower terrain readiness" if i==0 else "upper terrain readiness";return false
  var scatter:Node3D=r.scatter_stream
  if not is_instance_valid(scatter):
   initial_blocker="terrain scatter owner";return false
  for key in r.get_meta("eager_snow_support_batches",[]):
   if not scatter._rows.has(key) or int(scatter._rows[key].state)!=3:
    initial_blocker="snow road scatter support";return false # BatchState.READY
 return true

## Host-only local snow support. Actual director passes an unshifted
## authored window after a verified player's XYZ approach. Compute all
## original jitter/clearance bounds once, then wait for native publication.
func lazy_snow_support()->bool:
 return admitted and selected_decision.get("mode")!="lan_guest" and runtimes.size()==2 and bool(runtimes[0].get_meta("lazy_snow_support",false)) and bool(runtimes[1].get_meta("lazy_snow_support",false))

func snow_window_ready(data:Dictionary,lowland:bool)->bool:
 if not lazy_snow_support():return false
 var runtime:Node3D=runtimes[0 if lowland else 1]
 var rects:=SNOW_PINS.rectangles({"local":[data]})
 if rects.size()!=1:return false
 var cache_key:=str(runtime.get_instance_id())+":"+str(rects[0])
 if not _snow_window_cache.has(cache_key):
  _snow_window_cache[cache_key]=SNOW_PINS.live_requirements(runtime,rects)
 return SNOW_PINS.live_request_ready(runtime,_snow_window_cache[cache_key])


func admit()->void:
 if initial_ready():
  admitted=true
  if selected_decision.get("mode")!="lan_guest":active=self
  else:set_physics_process(false)

func _exit_tree()->void:
 if active==self:active=null

## Every body sweep includes true original physical XYZ bounds for whole
## sloping source cells and exact scatter mesh bounds. Unknown independent
## providers remain ordinary full; no inferred destination authorization.
func sweep(a:Vector3,b:Vector3,radius:float,height:float,actor:CharacterBody3D=null)->bool:
 if not admitted or not a.is_finite() or not b.is_finite():return false
 var start:=Vector3(minf(a.x,b.x)-radius,minf(a.y,b.y)-.8,minf(a.z,b.z)-radius)
 var end:=Vector3(maxf(a.x,b.x)+radius,maxf(a.y,b.y)+height+.8,maxf(a.z,b.z)+radius)
 return _check_box(AABB(start,end-start),actor)

func _check_box(box:AABB,actor:CharacterBody3D=null)->bool:
 var at:=box.get_center()
 var reach:=Vector2(box.size.x,box.size.z).length()*.5
 var allowed:=true
 for i in runtimes.size():
  var rt:=runtimes[i]
  var missing:=PackedStringArray()
  for key in rt.interested(at,reach):
   if not rt.bounds(key).grow(.10).intersects(box):continue
   if i==0:lower_seen+=1
   else:high_seen+=1
   if rt.state(key)!=CELL.CellState.READY:
    missing.append(key)
  if not missing.is_empty():
   rt.request_cell_keys(missing);allowed=false
  if is_instance_valid(rt.scatter_stream) and not rt.scatter_stream.sweep_ready(box):
   allowed=false
  # Exact collision requests above are sufficient for an actor sweep. Broad
  # scenery prefetch belongs exclusively to the live player/camera union in
  # _physics_process; otherwise every distant blocked NPC repeats the region
  # scan and replaces the pending visual proxy queue.
 var owner_allowed:=_owners_ready(box,actor)
 if not owner_allowed:owner_waits+=1
 allowed=allowed and owner_allowed
 if admitted:
  if is_instance_valid(cold_named_checkpoint_qa) and not cold_named_checkpoint_qa.sweep_ready(box,actor):allowed=false
  if is_instance_valid(cold_bowl_qa) and not cold_bowl_qa.sweep_ready(box,actor):allowed=false
  if is_instance_valid(cold_bog_qa) and not cold_bog_qa.sweep_ready(box,actor):allowed=false
  if is_instance_valid(cold_jade_qa) and not cold_jade_qa.sweep_ready(box,actor):allowed=false
  if is_instance_valid(cold_fixed_high_qa) and not cold_fixed_high_qa.sweep_ready(box,actor):allowed=false
  if is_instance_valid(cold_highlake_qa) and not cold_highlake_qa.sweep_ready(box,actor):allowed=false
  if is_instance_valid(cold_mine_qa) and not cold_mine_qa.sweep_ready(box,actor):allowed=false
 checks+=1;waits+=int(not allowed)
 return allowed

static func motion(body:CharacterBody3D,delta:Vector3,radius:float,height:float)->bool:
 if not is_instance_valid(active):return true
 if SEATS.assigned(active.get_parent(),body) and not active._actor_verified(body):return false
 var id:=body.get_instance_id()
 active.actor_ids[id]=true
 var a:=body.global_position;var b:=a+delta
 if not a.is_finite() or not b.is_finite():return false
 if is_instance_valid(active.cold_fixed_high_qa) and not active.cold_fixed_high_qa.far_motion_ready(body,b):return false
 if is_instance_valid(active.cold_mine_qa) and not active.cold_mine_qa.reveal_ready(body,b):return false
 var origin:=Vector3(minf(a.x,b.x)-radius,minf(a.y,b.y)-.8,minf(a.z,b.z)-radius)
 var end:=Vector3(maxf(a.x,b.x)+radius,maxf(a.y,b.y)+height+.8,maxf(a.z,b.z)+radius)
 var box:=AABB(origin,end-origin)
 # A distant ambient actor already blocked by an exact cold owner
 # does not resurvey all terrain/scatter every tick. Actual player
 # proximity, owner publication/state, actor identity or sweep exit
 # invalidates this deny immediately; never cache an admission.
 if active._cached_cold_deny(body,box):return false
 # Legacy one-way residency keeps this fast path. Any future admitted
 # retirement synchronously invalidates all cached physical admissions.
 if active.actor_cover.has(id) and active.actor_cover[id].encloses(box):
  active.cached_motion+=1;return true
 if not active._check_box(box,body):return false
 var margin:=box.grow(1.5)
 if active._check_box(margin,body):active.actor_cover[id]=margin
 return true

## Strict checkpoint provider readiness; actual checkpoint root supplied by
## Game registry. Original route floor authority remains separate.
static func checkpoint_motion(body:CharacterBody3D,root_point:Vector3,radius:float,height:float,slot:int=0,center:Vector3=Vector3.INF)->bool:
 if not is_instance_valid(active):return true
 if not active.sweep(root_point,root_point+Vector3.DOWN*1.35,radius,height,body):return false
 for cave in active.cave_owners:
  if not cave.request_point(root_point,true):return false
 # Unowned companion requests must use the separate exact original
 # return + native physical unused-pad authority below, never fake seat0.
 if slot==0:return false
 var game=body.get_tree().root.get_node_or_null("Game")
 if not is_instance_valid(game) or not center.is_finite():return false
 var key:=Vector3i((center*10.).round())
 var registry:Dictionary=game.get("_checkpoint_site_pads")
 if not registry.has(key) or slot<1 or slot>5 or not registry[key][slot-1].is_equal_approx(root_point):return false
 return active._registered_floor_ready(body,root_point)

# The real solo companion is not a numbered player/inventory seat. First
# retain its exact ordinary return, if every native floor/edge/drop is
# valid. Otherwise choose a currently unused original surveyed physical
# pad only; no guessed coordinates or unregistered return.
static func companion_checkpoint_target(body:CharacterBody3D,original:Vector3,radius:float,height:float,center:Vector3)->Vector3:
 if not is_instance_valid(active):return original
 return active._companion_return(body,original,radius,height,center)

func _companion_return(body:CharacterBody3D,original:Vector3,radius:float,height:float,center:Vector3)->Vector3:
 if not _actor_verified(body) or not center.is_finite():return Vector3.INF
 var main=get_parent()
 if main.players.size()!=1 or not body in [main.stiffles,main.larry] or main._owned(body) or body.roster_dormant:return Vector3.INF
 var game=main.get_tree().root.get_node("Game")
 var key:=Vector3i((center*10.).round())
 var registry:Dictionary=game.get("_checkpoint_site_pads")
 if not registry.has(key):return Vector3.INF
 # Wait for original provider and cave owner if still publishing.
 if not sweep(original,original+Vector3.DOWN*1.35,radius,height,body):return Vector3.INF
 for cave in cave_owners:
  if not cave.request_point(original,true):return Vector3.INF
 if _companion_floor(body,original):return original
 var candidates:Array=[]
 for i in registry[key].size():
  if main.player(i+1)!=null:continue
  candidates.append(registry[key][i])
 candidates.sort_custom(func(a,b):return a.distance_squared_to(original)<b.distance_squared_to(original))
 for at:Vector3 in candidates:
  if not sweep(at,at+Vector3.DOWN*1.35,radius,height,body):continue
  if _companion_floor(body,at):return at
 return Vector3.INF

func _companion_floor(body:CharacterBody3D,target:Vector3)->bool:
 if not target.is_finite():return false
 for p in get_parent().all_pets():
  if p==body or not is_instance_valid(p) or p.roster_dormant:continue
  if absf(target.y-p.global_position.y)<1.9 and Vector2(target.x-p.global_position.x,target.z-p.global_position.z).length()<1.15:return false
 var space:=body.get_world_3d().direct_space_state
 var probe=preload("res://scripts/upper_route_checkpoints.gd")
 var exclusion:Array[RID]=[body.get_rid()]
 var hit:Dictionary=_native_floor_at(space,target-Vector3.UP,1.,exclusion)
 if not _floor_owner(hit) or hit.normal.y<.81 or not _native_standing_clear(space,hit.position,exclusion):return false
 for edge:Vector2 in probe.EDGE_SAMPLES:
  var foot:Dictionary=_native_floor_at(space,hit.position+Vector3(edge.x,0,edge.y),.25,exclusion)
  if not _floor_owner(foot) or foot.normal.y<.81 or absf(foot.position.y-hit.position.y)>.24:return false
 return _native_full_body_lands(space,target,exclusion)

func _seat_for_actor(actor:CharacterBody3D)->int:
 return SEATS.slot_for(get_parent(),actor)

func _actor_verified(actor:CharacterBody3D)->bool:
 if not is_instance_valid(actor) or not actor.is_inside_tree() or actor.is_queued_for_deletion() or not get_parent().is_ancestor_of(actor) or ("puppet" in actor and actor.puppet) or ("roster_dormant" in actor and actor.roster_dormant):return false
 # An assigned remote Pet without live host authority is not an ambient NPC.
 return not SEATS.assigned(get_parent(),actor) or _seat_for_actor(actor)>0

func _local_interest(actor:CharacterBody3D,seat:int,owner:Node3D,cave:bool)->bool:
 var main=get_parent()
 if seat>0:return true
 if actor in [main.stiffles,main.larry] and not SEATS.assigned(main,actor) and not main.players.is_empty():return true
 for pl in main.players:
  var pet:=SEATS.actor(main,pl)
  if pet==null:continue
  if cave:
   if owner._touches(AABB(pet.global_position-Vector3.ONE,Vector3.ONE*2.),owner._approach):return true
  elif owner.requires_point(pet.global_position,12.):return true
 return false

func _remember_cold_wait(actor:CharacterBody3D,owner:Node3D,cave:bool)->void:
 actor_cold_wait[actor.get_instance_id()]={"actor":weakref(actor),"owner":weakref(owner),"cave":cave}

func _cached_cold_deny(actor:CharacterBody3D,box:AABB)->bool:
 var id:=actor.get_instance_id()
 if not actor_cold_wait.has(id):return false
 var record:Dictionary=actor_cold_wait[id]
 var owner:Node3D=record.owner.get_ref()
 var cave:bool=record.cave
 var same:bool=record.actor.get_ref()==actor and _actor_verified(actor) and is_instance_valid(owner) and owner.is_inside_tree() and (cave_owners.has(owner) if cave else building_owners.has(owner))
 if not same:
  actor_cold_wait.erase(id);return false
 var still_cold:bool=owner.state==owner.State.COLD if cave else owner.state()==owner.State.PROXY
 var intersects:bool=owner._touches(box,owner._guards) if cave else owner._local_bounds.grow(.35).intersects(owner.global_transform.affine_inverse()*box)
 if not still_cold or not intersects or _local_interest(actor,_seat_for_actor(actor),owner,cave):
  actor_cold_wait.erase(id);return false
 cached_cold_denials+=1
 return true

func _owners_ready(box:AABB,actor:CharacterBody3D)->bool:
 var verified:=_actor_verified(actor)
 var seat:=_seat_for_actor(actor) if verified else 0
 var ready:=true
 for owner in building_owners:
  if not owner._local_bounds.grow(.35).intersects(owner.global_transform.affine_inverse()*box):continue
  if owner.resident():continue
  var interested:=verified and _local_interest(actor,seat,owner,false)
  if verified and not interested and owner.state()==owner.State.PROXY:
   _remember_cold_wait(actor,owner,false)
  if not interested or not owner.gate_swept_bounds(seat,box,true,actor):ready=false
 for cave in cave_owners:
  var interested:=verified and _local_interest(actor,seat,cave,true)
  if verified and not interested and cave.state==cave.State.COLD and cave._touches(box,cave._guards):
   _remember_cold_wait(actor,cave,true)
  if not cave.gate_swept_bounds(seat,box,interested,actor):ready=false
 return ready

func _floor_owner(hit:Dictionary)->bool:
 if hit.is_empty():return false
 var b=hit.get("collider")
 if not is_instance_valid(b) or not b is PhysicsBody3D or not b.is_inside_tree() or b.is_queued_for_deletion():return false
 for rt in runtimes:
  if rt.is_ancestor_of(b):return rt.owns_ready_floor(b,hit.position)
 # The exact pad belongs to the live complete independent provider in
 # this one assembled Main, not an atlas pin or a generic group.
 return get_parent().level.is_ancestor_of(b)

# Current live host-authoritative actor, exact original named portal, owner authenticated
# by attached Level registry. Acquires physical publication, never teleports.
func request_actual_portal(actor:CharacterBody3D,owner:Node3D,socket_name:String,at:Vector3)->bool:
 if not admitted or not is_instance_valid(actor) or not building_owners.has(owner):return false
 var seat:=_seat_for_actor(actor)
 return seat>0 and owner.request_portal(seat,socket_name,at,true)

func _owner_name(hit:Dictionary)->String:
 if not _floor_owner(hit):return ""
 var body=hit.collider
 for i in runtimes.size():
  if runtimes[i].is_ancestor_of(body):return "lower" if i==0 else "high"
 var path:=String(get_parent().level.get_path_to(body))
 return "" if "@" in path else "independent:"+path

func _selected_owner_matches(hit:Dictionary,expected:String)->bool:
 if _owner_name(hit)==expected:return true
 if is_instance_valid(verified_package):
  return _floor_owner(hit) and load("res://scripts/world/bound_mine_owner_qa.gd").certified_saved_owner_matches(get_parent(),hit,expected,verified_package)
 if REGION_AUTHORITY.review(review_context):
  return _floor_owner(hit) and load("res://scripts/world/bound_mine_owner_qa.gd").review_saved_owner_matches(get_parent(),hit,expected,review_context)
 if not _floor_owner(hit) or not OS.is_debug_build() or OS.has_feature("template") or not expected.begins_with("independent:SourceQAMine/"):return false
 return load("res://scripts/world/bound_mine_owner_qa.gd").source_saved_owner_matches(get_parent(),hit,expected)

# Each newly deferred original region's sealed site rows contribute only
# their actual cold exact aliases. A shared alias or unexpected live group
# fails closed rather than silently lowering the original registry census.
# The exact fixed-owner manager may include original supplemental named
# checkpoints that stand on its certified independent native floor. Use
# the identical closed cross-binding as its selected physical owner
# construction, so compiled initial dispatch never guesses an omission.
static func _fixed_cold_sites(record:Dictionary,named:Dictionary,sealed:Dictionary)->Dictionary:
 var source=load("res://scripts/world/bound_fixed_land_qa.gd")
 var named_source=load("res://scripts/world/bound_named_checkpoint_qa.gd")
 if not source.certified_record_ok(record) or not named_source.certified_record_ok(named):return {}
 var out:Dictionary={}
 for region in record.regions:
  var rows:Dictionary=source._complete_bound_sites(region,record.regions[region].sites,named.named,sealed)
  if rows.is_empty():return {}
  for site in rows:
   if out.has(site):return {}
   out[site]=rows[site]
 return out
func _certified_regional_cold_aliases(sealed:Dictionary)->Dictionary:
 var groups:Dictionary={}
 var sources=[["named_checkpoints",cold_named_checkpoint_qa],["bog",cold_bog_qa],["jade",cold_jade_qa],["fixed_high",cold_fixed_high_qa],["mine",cold_mine_qa]]
 for row in sources:
  if not is_instance_valid(row[1]):continue
  var binding:Dictionary=verified_package.bound_region_binding(row[0])
  if binding.is_empty():return {}
  var record:Dictionary=binding.record
  var sites:Dictionary={}
  match row[0]:
   "named_checkpoints":sites=record.named
   "bog","jade":sites=record.checkpoints
   "fixed_high":
    var named_binding:Dictionary=verified_package.bound_region_binding("named_checkpoints")
    if named_binding.is_empty():return {}
    sites=_fixed_cold_sites(record,named_binding.record,sealed)
    if sites.is_empty():return {}
   "highlake":sites=record.sites
   "mine":sites=record.original.duplicate(true);sites.merge(record.gold.sites)
  for site in row[1].cold_ids():
   if not sites.has(site) or groups.has(site):return {}
   var native:Dictionary=sites[site]
   if not native.get("aliases") is Array or native.aliases.is_empty():return {}
   for alias in native.aliases:
    if not sealed.pads.has(alias) or sealed.pads[alias]!=native.pads:return {}
   groups[site]=native.aliases.duplicate()
 if is_instance_valid(get_parent().level.canyon):
  var canyon=get_parent().level.canyon
  var binding:Dictionary=verified_package.bound_region_binding("named_checkpoints")
  for site in canyon.cold_checkpoint_sites():
   if not verified_package.permits_native_route("actual_canyon_native_settlement") or binding.is_empty() or groups.has(site) or not binding.record.named.has(site):return {}
   var record:Dictionary=binding.record.named[site]
   for alias in record.aliases:
    if not sealed.pads.has(alias) or sealed.pads[alias]!=record.pads:return {}
   groups[site]=record.aliases.duplicate()
 return {"ok":true,"groups":groups}

# The fixed native city owns the original CityPlace node, which also
# reports its ordinary lazy checkpoint when that very same node is cold.
# Suppress only that redundant ordinary report after exact owner identity;
# another node, conflicting record or missing certificate remains a refusal.
static func _same_fixed_city_checkpoint_report(city:Node,manager:Node,expected:Dictionary,sites:Array)->bool:
 if not is_instance_valid(city) or not is_instance_valid(manager) or sites!=["three_lantern_city"] or expected.is_empty():return false
 if city.get_script()==null or city.get_script().resource_path!="res://scripts/world/city_place.gd" or manager.get_script()==null or manager.get_script().resource_path!="res://scripts/world/bound_fixed_high_owner_qa.gd":return false
 if city.get_parent()!=manager.high or city.get_meta("source_qa_fixed_managed",false)!=true or city.is_resident() or not manager.records.has("city"):return false
 var row:Dictionary=manager.records.city
 return row.get("owner")==city and row.get("state")==manager.State.COLD and row.get("original",{}).get("three_lantern_city",{})==expected and "three_lantern_city" in manager.cold_ids()

func _ordinary_city_cold_sites(city:Node,sealed:Dictionary)->Dictionary:
 if not is_instance_valid(city):return {"ok":true,"sites":[]}
 var sites:Array=city.cold_checkpoint_sites()
 if sites.is_empty() or not is_instance_valid(verified_package) or not verified_package.claims_bound_split() or not is_instance_valid(cold_fixed_high_qa) or not cold_fixed_high_qa.records.has("city"):return {"ok":true,"sites":sites}
 var manager=cold_fixed_high_qa
 var binding:Dictionary=verified_package.bound_region_binding("fixed_high")
 var named:Dictionary=verified_package.bound_region_binding("named_checkpoints")
 if binding.is_empty() or named.is_empty() or manager._context()!=verified_package or not manager._bound_choice_ok(manager.records.city.get("far_record",{})):return {"ok":false,"sites":sites}
 var exact:=_fixed_cold_sites(binding.record,named.record,sealed)
 if not _same_fixed_city_checkpoint_report(city,manager,exact.get("three_lantern_city",{}),sites):return {"ok":false,"sites":sites}
 return {"ok":true,"sites":[]}

func selected_dispatch_ready()->bool:
 if selected_decision.is_empty() or not selected_decision.get("stream",false):return true
 if not selected_dependencies_ready():return false
 var main=get_parent()
 var positions:Array=selected_decision.positions
 var game=main.get_tree().root.get_node("Game")
 if is_instance_valid(verified_package):
  var sealed:Dictionary=verified_package.registry()
  var original:Dictionary=game.get("_checkpoint_site_pads")
  var cold:Array=main.level.passenger_network.cold_checkpoint_sites() if is_instance_valid(main.level.passenger_network) else []
  var city=main.level.high.get_node_or_null("Three Lantern City")
  var city_sites:=_ordinary_city_cold_sites(city,sealed)
  if not city_sites.get("ok",false):return false
  cold.append_array(city_sites.sites)
  if is_instance_valid(main.level.ridge):cold.append_array(main.level.ridge.cold_checkpoint_sites())
  if is_instance_valid(main.level.farm):cold.append_array(main.level.farm.cold_checkpoint_sites())
  var omitted:=[]
  var physical_cold_count:=0
  if verified_package.claims_bound_split():
   var regions:=_certified_regional_cold_aliases(sealed)
   if not regions.get("ok",false):return false
   for site in regions.groups:
    if site in cold:return false
    physical_cold_count+=1
    for key in regions.groups[site]:
     if original.has(key) or key in omitted:return false
     omitted.append(key)
  if not cold.is_empty():
   var sites=preload("res://scripts/world/spawn_region_interest.gd").certified_site_keys(sealed)
   if sites.is_empty():return false
   for site in cold:
    if not sites.has(site):return false
    var key:Vector3i=sites[site]
    if original.has(key) or key in omitted:return false
    omitted.append(key)
    physical_cold_count+=1
  if main.level.campfires.size()!=load("res://scripts/checkpoint_bear.gd").registered_ids().size()-physical_cold_count or original.size()!=int(sealed.get("original_registered_groups",-1))-omitted.size():return false
  for key in sealed.pads:
   if key in omitted:continue
   if not original.has(key) or original[key].size()!=sealed.pads[key].size():return false
   for i in original[key].size():
    if not original[key][i].is_equal_approx(sealed.pads[key][i]):return false
 if selected_decision.get("arrival_mode",selected_decision.mode)=="offline_fresh":
  for row in positions:
   if not main.level.home.bunk(row.seat-1).is_equal_approx(row.at) or not main.level.home.indoors(row.at) or row.owner!="independent:"+String(main.level.get_path_to(main.level.home)):return false
  var c:Dictionary=selected_decision.companion
  return c.is_empty() or (main.level.home.bunk(1).is_equal_approx(c.at) and c.owner=="independent:"+String(main.level.get_path_to(main.level.home)))
 var registered:Dictionary=game.get("_checkpoint_site_pads")
 var space=main.get_world_3d().direct_space_state
 var probe=preload("res://scripts/upper_route_checkpoints.gd")
 var transient:Array[RID]=[]
 if main.players.is_empty():
  for p in [main.stiffles,main.larry]:
   if is_instance_valid(p):transient.append(p.get_rid())
 for row in positions:
  if not registered.has(row.center_key) or not registered[row.center_key][row.seat-1].is_equal_approx(row.at):return false
  if not sweep(row.at,row.at+Vector3.DOWN*1.35,.55,1.7):return false
  var hit:Dictionary=_native_floor_at(space,row.at-Vector3.UP,1.,transient)
  if not _selected_owner_matches(hit,row.owner) or not _registered_floor_ready(main.stiffles,row.at,transient):return false
 var c:Dictionary=selected_decision.companion
 if not c.is_empty():
  if c.get("reason")=="actual original surveyed solo companion pad":
   if positions.size()!=1 or c.get("pad_index")!=2 or c.get("center_key")!=positions[0].center_key:return false
   if is_instance_valid(verified_package):
    if not verified_package.claims_bound_split():return false
    var exact:Dictionary=verified_package.registry().companion_returns.get(c.center_key,{})
    if exact.get("kind")!="surveyed_pad" or exact.get("pad_index")!=2 or exact.get("at")!=c.at or exact.get("owner")!=c.owner:return false
   elif not OS.is_debug_build() or OS.has_feature("template") or not "--qa-bound-world-main" in OS.get_cmdline_user_args():return false
   var key:Vector3i=c.center_key
   if not registered.has(key) or registered[key].size()!=5 or not registered[key][2].is_equal_approx(c.at) or not sweep(c.at,c.at+Vector3.DOWN*1.35,.55,1.7) or not _registered_floor_ready(main.larry,c.at,transient):return false
  var hit:Dictionary=_native_floor_at(space,c.at-Vector3.UP,1.,transient)
  if not _selected_owner_matches(hit,c.owner) or hit.normal.y<.81 or not _native_standing_clear(space,hit.position,transient) or not _native_full_body_lands(space,c.at,transient):return false
  for edge:Vector2 in probe.EDGE_SAMPLES:
   var foot:Dictionary=_native_floor_at(space,hit.position+Vector3(edge.x,0,edge.y),.25,transient)
   if not _floor_owner(foot) or foot.normal.y<.81 or absf(foot.position.y-hit.position.y)>.24:return false
 return true

# The original eager site survey runs before any players. A dynamic
# respawn must ignore ONLY the requesting body's current collider, never
# another live actor or scenery. Preserve original exact ray, capsule,
# full-width box/drop and edge tolerances from UpperRouteCheckpoints.
func _native_floor_at(space:PhysicsDirectSpaceState3D,at:Vector3,depth:float,exclusions:Array[RID])->Dictionary:
 return space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*.65,at-Vector3.UP*depth,1,exclusions))

func _native_standing_clear(space:PhysicsDirectSpaceState3D,at:Vector3,exclusions:Array[RID])->bool:
 var capsule:=CapsuleShape3D.new();capsule.radius=.46;capsule.height=1.78
 var q:=PhysicsShapeQueryParameters3D.new();q.collision_mask=1|8;q.shape=capsule;q.exclude=exclusions
 q.transform=Transform3D(Basis.IDENTITY,at+Vector3.UP*1.02)
 return space.intersect_shape(q,1).is_empty()

func _native_full_body_lands(space:PhysicsDirectSpaceState3D,root_point:Vector3,exclusions:Array[RID])->bool:
 var shape:=BoxShape3D.new();shape.size=Vector3(1.10,1.70,1.10)
 var q:=PhysicsShapeQueryParameters3D.new();q.shape=shape;q.collision_mask=1|8;q.exclude=exclusions
 q.transform=Transform3D(Basis.IDENTITY,root_point+Vector3.UP*shape.size.y*.5)
 if not space.intersect_shape(q,1).is_empty():return false
 q.motion=Vector3(0,-1.30,0)
 var travel:=space.cast_motion(q)
 return travel.size()==2 and travel[0]>.52 and travel[0]<.86

func _registered_floor_ready(body:CharacterBody3D,target:Vector3,transient:Array[RID]=[])->bool:
 var space:=body.get_world_3d().direct_space_state
 var probe=load("res://scripts/upper_route_checkpoints.gd")
 var exclusions:Array[RID]=[body.get_rid()]
 for rid in transient:
  if not exclusions.has(rid):exclusions.append(rid)
 var hit:Dictionary=_native_floor_at(space,target-Vector3.UP,1.,exclusions)
 if not _floor_owner(hit) or hit.normal.y<.81 or absf(target.y-hit.position.y-1.)>.035 or not _native_standing_clear(space,hit.position,exclusions):return false
 for edge:Vector2 in probe.EDGE_SAMPLES:
  var foot:Dictionary=_native_floor_at(space,hit.position+Vector3(edge.x,0,edge.y),.25,exclusions)
  if not _floor_owner(foot) or foot.normal.y<.81 or absf(foot.position.y-hit.position.y)>.24:return false
 return _native_full_body_lands(space,target,exclusions)

func _physics_process(dt:float)->void:
 if not admitted:return
 ticks+=dt
 if ticks<.15:return
 ticks=0.
 for id in actor_cold_wait.keys():
  var row:Dictionary=actor_cold_wait[id]
  if not is_instance_valid(row.actor.get_ref()) or not is_instance_valid(row.owner.get_ref()):actor_cold_wait.erase(id)
 var main=get_parent()
 var interest:=SEATS.collect(main)
 var points:Dictionary=interest.points
 var cameras:Dictionary=interest.cameras
 for p in get_tree().get_nodes_in_group("pet"):
  if not p is CharacterBody3D or not _actor_verified(p) or SEATS.assigned(main,p):continue
  # Preserve live ordinary companion/escort gameplay; an invalid remote
  # seat cannot masquerade as ambient Pet interest.
  _interest_points(points,p)
 for rt in runtimes:rt.request_points(points.keys(),cameras.keys())

static func _interest_points(points:Dictionary,body:CharacterBody3D)->void:
 SEATS.row_points(points,body)

# Keep the actual signed build's profile immutable until an ordinary reload.
# Other graphics settings remain independent and apply immediately.
func allow_material_profile(lite:bool,plain:bool,handheld:int)->bool:
 if not is_instance_valid(verified_package):return true
 if verified_package.profile_compatible(lite,plain,handheld):
  material_deferred_notice=false
  return true
 if not material_deferred_notice and is_instance_valid(get_parent()):
  material_deferred_notice=true
  get_parent()._flash("Material quality saved. It will apply after you save and return to the title.")
 return false

func diagnostic()->Dictionary:
 return {"checks":checks,"waits":waits,"lower_seen":lower_seen,"high_seen":high_seen,"actor_count":actor_ids.size(),"cached_motion":cached_motion,"building_owners":building_owners.size(),"cave_owners":cave_owners.size(),"owner_waits":owner_waits,"cached_cold_denials":cached_cold_denials,"cold_wait_actors":actor_cold_wait.size()}

## Actual setup binds each exact native terrain provider before admission.
## The same synchronous callback is required for future scatter retirement.
## Legacy monotone providers never emit this, so their existing hot path
## and physical certificate checks remain unchanged.
func _bind_physical_residency(runtime:Node)->bool:
 if not is_instance_valid(runtime) or not runtime.has_signal("physical_residency_invalidated"):return false
 if not runtime.is_connected("physical_residency_invalidated",_on_physical_residency_invalidated):
  runtime.connect("physical_residency_invalidated",_on_physical_residency_invalidated)
 return true

func _on_physical_residency_invalidated(_epoch:int,_key:String)->void:
 actor_cover.clear()
 actor_cold_wait.clear()
 residency_invalidations+=1

## Future retirement caller obtains a fresh complete real host union, not
## a stale/ad-hoc seat list. No existing signed provider calls it.
func retirement_interest()->Dictionary:
 if not admitted:return {}
 var main=get_parent()
 var interest:=SEATS.retirement_snapshot(main)
 if interest.is_empty():return {}
 var points:Dictionary=interest.points
 for p in get_tree().get_nodes_in_group("pet"):
  if not p is CharacterBody3D or not _actor_verified(p) or SEATS.assigned(main,p):continue
  _interest_points(points,p)
 return interest