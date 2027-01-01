extends Node
## Source-only cold exact named checkpoint owner. No source signature is
## created. Cold decisions are made only from the actual prior native
## complete registry; original UpperRouteCheckpoints.install does all
## current floor, edge, capsule, body drop and alias work on arrival.
const SITES=preload("res://scripts/upper_route_checkpoints.gd")
const PREP=preload("res://scripts/land/high_prepared_generation.gd")
const DATA=preload("res://scripts/land/bound_slope_data.gd")
const BASE="0087be579246429a45b405cf045c1f92783629d3"
const PATH="user://current-bound-native-named-pads.draft.res"
const FLAG="--qa-bound-cold-checkpoints"
const APPROACH:=180.
const BODY_NEAR:=8.
const CAMERA_NEAR:=18.
const TARGET=preload("res://scripts/world/cold_lowland_target_interest_qa.gd")
const AUTHORITY=preload("res://scripts/world/bound_region_authority.gd")
var level:Node3D
var native_host:Node
var rows:Dictionary={}
var pending:Dictionary={}
var resident:Dictionary={}
var failures:Dictionary={}
var retries:Dictionary={}
var _poll:=0.
var _building:=false

static func allowed()->bool:
 return OS.is_debug_build() and not OS.has_feature("template") and FLAG in OS.get_cmdline_user_args() and "--qa-bound-world-main" in OS.get_cmdline_user_args()

static func _registry(inventory:Dictionary)->Dictionary:
 var draft:Resource=ResourceLoader.load(PATH,"",ResourceLoader.CACHE_MODE_IGNORE)
 if draft==null:return {}
 var identity:Dictionary=draft.get_meta("identity",{})
 var registry:Dictionary=draft.get_meta("registry",{})
 var named:Dictionary=draft.get_meta("named_sites",{})
 if identity.get("actual_native_host_verified")!=false or registry.get("actual_native_host_verified")!=false or identity.get("source_commit")!=BASE or registry.get("source_commit")!=BASE or registry.get("engine_hash")!=Engine.get_version_info().hash:return {}
 if identity.get("source_raw_lower")!=FileAccess.get_sha256(DATA.LOWER) or identity.get("source_raw_high")!=FileAccess.get_sha256(PREP.SOURCE) or identity.get("prepared_high")!=FileAccess.get_sha256(DATA.HIGH):return {}
 for owner in ["lower","high"]:
  if identity.get(owner)!=inventory[owner].record:return {}
 var mine_source=load("res://scripts/world/bound_mine_owner_qa.gd")
 if mine_source.allowed():
  var extended:Dictionary=mine_source.supplement_registry(registry)
  if not extended.is_empty():registry=extended
 return {"registry":registry,"named":named}

static func saved_interest(config:Dictionary,inventory:Dictionary)->Dictionary:
 if config.get("bound_actual_mode")=="offline_fresh" and config.get("bound_actual_arrival")=="offline_fresh":return {"ok":true,"keys":[],"points":[]}
 if config.get("bound_actual_mode")!="offline_continue" or config.get("bound_actual_arrival")!="offline_continue":return {}
 var source:=_registry(inventory)
 if source.is_empty() or OS.get_thread_caller_id()!=OS.get_main_thread_id():return {}
 var tree=Engine.get_main_loop()
 var game=tree.root.get_node_or_null("Game") if tree is SceneTree else null
 if not is_instance_valid(game):return {}
 var slot:String=config.get("bound_actual_slot","")
 var preview:Dictionary=load("res://scripts/world/save_arrival_preview.gd").selected(slot,[1,2,3,4,5],game,Vector3.INF,source.registry.pads)
 if not preview.get("ok",false) or not preview.get("all_have_survey",false) or preview.get("save_sha256")!=config.get("bound_actual_save_sha"):return {}
 # No new cold authority for an older/missing/malformed save or a
 # pending Bear challenge whose actual site may be elsewhere.
 var save=load("res://scripts/save_game.gd")
 if not save._valid_id(slot):return {}
 var progress:Variant=save._slot_record(slot).get("progress")
 if not progress is Dictionary:return {}
 var bear:Variant=progress.get("checkpoint_bear",{})
 if not bear is Dictionary:return {}
 var pending:Dictionary={}
 if not bear.get("pending",[]).is_empty() or not bear.get("proposed_slots",[]).is_empty() or int(bear.get("retry_slot",0))>0:
  # Only the independently observed coupled physical Mine group can
  # preserve this exact unresolved proposal with other regions cold;
  # unrelated, unknown or retry proposals keep the original fallback.
  pending=load("res://scripts/world/bound_mine_owner_qa.gd").pending_native_selection(bear,preview,source.registry)
  if pending.is_empty():return {}
 var points:Array=[];var keys:Array=[]
 for row in preview.rows:
  points.append(row.pad_candidate);keys.append(row.center_key)
 if not pending.is_empty():
  for key in pending.aliases:
   if not keys.has(key):keys.append(key)
 return {"ok":true,"keys":keys,"points":points,"pending_native_mine":pending}

static func choose(config:Dictionary,inventory:Dictionary)->Dictionary:
 if not allowed() or not config.get("bound_actual_mode") in ["offline_fresh","offline_continue"]:return {}
 var source:=_registry(inventory)
 if source.is_empty():return {}
 var saved:=saved_interest(config,inventory)
 if not saved.get("ok",false):return {}
 return _choose_rows(source.registry,source.named,saved)

static func certified_artifacts()->PackedStringArray:return PackedStringArray(["owner.res"])
static func certified_record_ok(record:Dictionary)->bool:
 if record.size()!=2 or record.get("schema")!=1 or not record.get("named") is Dictionary or record.named.is_empty():return false
 for site in record.named:
  var r:Variant=record.named[site]
  if not site is String or not r is Dictionary or not r.get("center") is Vector3 or not r.center.is_finite() or not r.get("fire") is String or not r.get("key") is Vector3i or not r.get("pads") is PackedVector3Array or r.pads.size()!=5 or not r.get("owners") is Array or r.owners.size()!=5 or not r.get("aliases") is Array or r.aliases.is_empty():return false
  for p in r.pads:
   if not p.is_finite():return false
  for alias in r.aliases:
   if not alias is Vector3i:return false
 return true

static func choose_certified(permit:RefCounted)->Dictionary:
 return _choose_context(permit) if AUTHORITY.compiled(permit) else {}
static func choose_review(ctx:RefCounted)->Dictionary:
 return _choose_context(ctx) if AUTHORITY.review(ctx) else {}
static func _choose_context(permit:RefCounted)->Dictionary:
 if not AUTHORITY.accepts(permit):return {}
 var binding:Dictionary=permit.bound_region_binding("named_checkpoints")
 var sel:Dictionary=permit.bound_region_selection()
 if binding.is_empty() or sel.is_empty() or not sel.durable_complete or sel.pending_bear:return {}
 var points:Array=sel.durable_points.duplicate()
 for row in sel.positions:points.append(row.at)
 if not sel.companion.is_empty():points.append(sel.companion.at)
 return _choose_rows(permit.registry(),binding.record.named,{"keys":sel.durable_keys,"points":points})

static func _choose_rows(registry:Dictionary,named:Dictionary,saved:Dictionary)->Dictionary:
 var selected:Dictionary={}
 for source_row:Array in SITES.SITES:
  var site:String=source_row[3]
  # Exclude shared/legacy or separate owner-managed transport/kettle
  # groups. These retain the existing exact original registration path.
  if site in ["summit_camp","stump_home","bear_wharf","bear_watch_terrace","west_switchback_dock","mount_gloom","gloom_wharf","jade_mine","three_lantern_city","cloud_dock","medusa_shrine","east_terraces","glacier_overlook","chasm_settlements","chasm_north_bank","chasm_bell_tower"]:continue
  var row:Dictionary=named.get(site,{})
  if row.is_empty() or row.get("fire")!=source_row[0] or not row.get("center") is Vector3 or not row.center.is_finite() or not row.get("key") is Vector3i or row.key!=Vector3i((row.center*10.).round()) or not row.get("pads") is PackedVector3Array or row.pads.size()!=5 or not row.get("owners") is Array or row.owners.size()!=5 or not row.owners.all(func(owner):return owner=="high") or not row.get("aliases") is Array or row.aliases.is_empty() or not row.aliases.has(row.key):continue
  if not registry.pads.has(row.key) or registry.pads[row.key]!=row.pads or registry.owners[row.key]!=row.owners:continue
  # All five durable saved seats, even inactive ones, remain native
  # registered. Preserve actual near visible site shoulders on Continue.
  if row.aliases.any(func(alias):return alias in saved.get("keys",[])):continue
  var valid:=true
  var bounds:=AABB(row.center,Vector3.ZERO)
  for p:Vector3 in row.pads:
   if not p.is_finite() or p.distance_to(row.center)>10.:valid=false;break
   bounds=bounds.expand(p)
  for alias in row.aliases:
   if not registry.pads.has(alias) or registry.pads[alias]!=row.pads or registry.owners[alias]!=row.owners:valid=false;break
  # Shared exact native aliases between unrelated named fires are kept
  # resident until an explicit grouped ownership proof is provided.
  for other in named:
   if other==site:continue
   var n:Dictionary=named[other]
   if n.get("key") in row.aliases:valid=false;break
  if not valid:continue
  if saved.get("points",[]).any(func(p):return bounds.grow(BODY_NEAR).has_point(p)):continue
  var r:=row.duplicate(true);r.bounds=bounds.grow(5.)
  selected[site]=r
 return selected

static func without_cold_pins(active:Dictionary,cold:Dictionary)->Dictionary:
 var out:=active.duplicate(true)
 var removed:=0
 var kept:Array=[]
 for pin:Dictionary in active.pins:
  var cold_pin:=false
  if String(pin.get("reason",""))=="actual original native continue registration":
   for site in cold:
    var r:Dictionary=cold[site]
    # Native original survey stores the actual floor hit, not
    # the seat's root one metre above it or kettle center.
    if pin.at.is_equal_approx(r.center-Vector3.UP*.515) or Array(r.pads).any(func(p):return (p-Vector3.UP).is_equal_approx(pin.at)):
     cold_pin=true;break
  if cold_pin:removed+=1
  else:kept.append(pin)
 out.pins=kept
 print("BOUND COLD NAMED SOURCE QA sites=",cold.keys()," removed original registration pins=",removed)
 return out

func configure(host:Node,world:Node3D,exact:Dictionary,permit:RefCounted=null)->bool:
 if exact.is_empty():return false
 if permit==null:
  if not allowed():return false
 elif exact!=(choose_review(permit) if AUTHORITY.review(permit) else choose_certified(permit)):return false
 native_host=host;level=world;rows=exact.duplicate(true)
 return true

func cold_ids()->Array:
 return rows.keys().filter(func(id):return not resident.has(id))

func _physics_process(dt:float)->void:
 if not is_instance_valid(native_host) or not native_host.admitted:return
 var main=native_host.get_parent()
 if not is_instance_valid(main) or not main.is_playing():return
 _poll-=dt
 if _poll>0.:return
 _poll=.25
 for pl in main.players:
  var pet=pl.pet
  if not is_instance_valid(pet) or pl.leaving or pet.puppet or pet.roster_dormant or not pet.controlled:continue
  for site in cold_ids():
   var row:Dictionary=rows[site]
   if absf(pet.global_position.y-row.center.y)>85.:continue
   var delta:=Vector2(row.center.x-pet.global_position.x,row.center.z-pet.global_position.z)
   var v:Vector3=TARGET.intent_velocity(pet)
   var horizontal:=Vector2(v.x,v.z)
   if delta.length()<=BODY_NEAR or (delta.length()<=APPROACH and horizontal.length()>.15 and horizontal.normalized().dot(delta.normalized())>.15):_request(site)
   elif is_instance_valid(pl.cam) and is_instance_valid(pl.cam.cam) and pl.cam.cam.global_position.distance_to(row.center)<=CAMERA_NEAR:_request(site)
 _pump()

func sweep_ready(box:AABB,actor:CharacterBody3D=null)->bool:
 var ready:=true
 for site in cold_ids():
  var row:Dictionary=rows[site]
  if not row.bounds.intersects(box):continue
  ready=false
  # Ambient NPCs may be parked by a cold owner; only actual host-authored
  # destination query or verified actual player may warm a distant site.
  if actor==null or TARGET.request_for_shape(native_host,actor,row.bounds,APPROACH):_request(site)
 return ready

func _request(site:String):
 if resident.has(site) or failures.has(site) or pending.has(site):return
 pending[site]=true

func _pump():
 if _building or pending.is_empty() or not is_instance_valid(native_host) or not native_host.admitted:return
 _building=true
 _hydrate.call_deferred()

func _hydrate():
 if not is_instance_valid(native_host) or not is_instance_valid(level):_building=false;return
 var site:String=pending.keys()[0]
 var lake=native_host.cold_highlake_qa
 if is_instance_valid(lake) and site in lake.IDS and not lake.can_register():
  if lake.state==lake.State.FAILED:failures[site]="original source High Lake native owner refused";pending.erase(site)
  else:lake.request("actual original named shoreline interest");pending.erase(site);pending[site]=true
  _building=false;return
 var row:Dictionary=rows[site]
 var rt:Node3D=native_host.runtimes[1]
 var needed:=PackedStringArray()
 for p in [row.center]+Array(row.pads):
  for key in rt.interested(p,5.):
   if not needed.has(key):needed.append(key)
 rt.request_cell_keys(needed)
 var supported:=not needed.is_empty()
 for key in needed:
  if rt.state(key)!=rt.CellState.READY:supported=false
 if supported:
  var scatter:Node3D=rt.scatter_stream
  if not scatter.sweep_ready(row.bounds.grow(1.)):supported=false
 if not supported:
  pending.erase(site);pending[site]=true
  _building=false
  return
 # Existing original native installation only; no fake Fire, no original
 # position/geometry modifications and no synthetic checkpoint alias.
 await SITES.install(level,[site])
 await get_tree().physics_frame
 await get_tree().physics_frame
 if not is_instance_valid(level):_building=false;return
 var game=get_tree().root.get_node("Game")
 var pads:Dictionary=game.get("_checkpoint_site_pads")
 var fire=level.find_child(row.fire,true,false)
 # A moving original local actor can temporarily occupy a pad; the
 # original installer refuses it. Retry without teleporting that actor,
 # and never accept a partial or differently placed fire.
 if not is_instance_valid(fire):
  retries[site]=int(retries.get(site,0))+1
  if retries[site]<60:
   pending.erase(site);pending[site]=true;_building=false;return
 var valid:bool=is_instance_valid(fire) and fire.get_meta("checkpoint_site","")==site and fire.checkpoint_position().is_equal_approx(row.center) and _same_pads(fire.seat_pads,row.pads)
 if valid:
  var space:=level.get_world_3d().direct_space_state
  var exclusions:Array[RID]=[]
  for i in row.pads.size():
   var hit:Dictionary=native_host._native_floor_at(space,row.pads[i]-Vector3.UP,1.,exclusions)
   if native_host._owner_name(hit)!=row.owners[i] or hit.normal.y<.81 or absf(row.pads[i].y-hit.position.y-1.)>.035:valid=false;break
 if valid:
  for alias in row.aliases:
   if not pads.has(alias) or not _same_pads(pads[alias],row.pads):valid=false;break
 if not valid:
  failures[site]="original native registration mismatch"
  printerr("BOUND COLD NAMED SOURCE QA refused original site ",site)
 else:
  resident[site]=true
  var main=native_host.get_parent()
  if is_instance_valid(main.exploration_map):main.exploration_map._register_new_public_sites(level)
  print("BOUND COLD NAMED SOURCE QA actual original site native ready ",site)
 pending.erase(site);_building=false

static func _same_pads(a:PackedVector3Array,b:PackedVector3Array)->bool:
 if a.size()!=b.size():return false
 for i in a.size():
  if not a[i].is_equal_approx(b[i]):return false
 return true
