extends Node
## Source QA only: whole original HoneyBog physical owner and its station
## start absent for the authenticated hidden-home Fresh selection. Heights
## remain exact original query metadata; never substitute a synthetic floor.
const QUERY=preload("res://scripts/world/cold_region_query_qa.gd")
const HOME=preload("res://scripts/world/home_lowland_interest.gd")
const TARGET=preload("res://scripts/world/cold_lowland_target_interest_qa.gd")
const FAR=preload("res://scripts/world/cold_lowland_far_qa.gd")
const SITES=preload("res://scripts/upper_route_checkpoints.gd")
const NAMED=preload("res://scripts/world/bound_named_checkpoint_qa.gd")
const IDS=["honey_bog","bee_cave","two_spoons"]
const NATIVE_OWNER="independent:Valley/HoneyBog/BogLand/Ground"
const FLAG="--qa-cold-bog-owner"
const BOUNDS=AABB(Vector3(-222.,-45.,-141.),Vector3(79.,106.,118.))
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
var _plan_task
var _scheduled:=false
var _request_start:=0
var _request_memory:=0
var _phase_max:=0
var _certified_permit:RefCounted
var _certified_record:Dictionary={}
var _review_context:RefCounted
var _pilot_bog_path:=""
var _pilot_bog_requested:=false
var _review_record:Dictionary={}
var _station_paths:Array[String]=[]
var _station_pending:=""
var _station_refs:Array[Resource]=[]
var _station_prefetch_count:=0

# Explicit native review and actual signed package remain distinct objects.
# This shared guard validates the concrete context identity/environment; a
# source review cannot present an is_verified_for_stream package interface.
static func _authority():return load("res://scripts/world/bound_region_authority.gd")
static func review_selection(ctx:RefCounted,physical:String,box:AABB)->Dictionary:
 if not _authority().review(ctx):return {}
 var selected:Dictionary=ctx.bound_region_selection();var seats:Variant=selected.get("seats")
 if not seats is Array or not selected.get("mode") is String or not ctx.permits_mode(selected.mode,seats.size()):return {}
 return _selection_for_owner(selected,ctx.registry(),physical,box)

static func load_review_far(ctx:RefCounted,region:String,record:Dictionary)->Node3D:
 if not _authority().review(ctx) or not ctx.valid_bound_region_record(region,record):return null
 var binding:Dictionary=ctx.bound_region_binding(region)
 var artifact:Variant=binding.get("artifacts",{}).get("far.scn")
 if not artifact is Dictionary or not artifact.get("path") is String:return null
 # Exact file path is provided solely by the closed reviewed binding, not
 # by this caller. Keep the native review file outside package authority.
 var path:String=artifact.path
 if path!="user://bound-region-author/"+region+"/far.scn" or not artifact.get("sha256") is String or not artifact.get("bytes") is int:return null
 var file:=FileAccess.open(path,FileAccess.READ)
 if file==null or file.get_length()!=artifact.bytes or FileAccess.get_sha256(path)!=artifact.sha256:return null
 file.close()
 var packed:PackedScene=ResourceLoader.load(path,"PackedScene",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
 # Unlike compiled immutable resources, the reviewed source file is on a
 # writable volume. Recheck before and after decode in the source seam.
 if FileAccess.get_sha256(path)!=artifact.sha256:return null
 if not _certified_far_scene_ok(packed,record):return null
 var n=packed.instantiate()
 if not _certified_far_root_ok(n,region,record):
  if is_instance_valid(n):n.free()
  return null
 for child in n.get_children():
  if child.has_meta("source_qa_rebind_native_tread") and child is GeometryInstance3D and child.material_override is ShaderMaterial:load("res://scripts/land/tread.gd").tell(child.material_override)
 n.name="Original"+region.capitalize()+"FarVisualsNativeReview"
 return n

static func review_connected(main:Node,ctx:RefCounted,host:Node)->bool:
 if not _authority().review(ctx) or not is_instance_valid(main) or main.get_script()==null or main.get_script().resource_path!="res://scripts/main.gd" or not is_instance_valid(host) or not host.admitted or host.verified_package!=null or host.review_context!=ctx or main.world_stream_host!=host:return false
 var selected:Dictionary=ctx.bound_region_selection();var mode:String=selected.get("mode","");var seats:Variant=selected.get("seats")
 if mode not in ["lan_host","lan_guest"] or not seats is Array or not ctx.permits_mode(mode,seats.size()) or main.world_stream_decision.get("mode")!=mode:return false
 var net=main.net
 if not is_instance_valid(net) or net.get_script().resource_path!="res://scripts/net_coop.gd" or not is_instance_valid(net.peer):return false
 if main.guest:return mode=="lan_guest" and net.is_guest() and net.my_slot>=2 and net.my_slot<=5 and net.multiplayer.get_peers().has(1)
 return mode=="lan_host" and net.mode==net.Mode.HOST

static func choose_review(ctx:RefCounted)->Dictionary:
 return _review_choice(ctx,true)

static func _review_choice(ctx:RefCounted,install_query:bool)->Dictionary:
 if HoneyBog.LAND._land!=null or not _authority().review(ctx) or review_selection(ctx,NATIVE_OWNER,BOUNDS).is_empty():return {}
 var binding:Dictionary=ctx.bound_region_binding("bog")
 var record:Variant=binding.get("record")
 if not record is Dictionary or not certified_record_ok(record) or not certified_registry_matches(ctx,record) or not ctx.valid_bound_region_record("bog",record):return {}
 if install_query:
  if not QUERY.install_review("bog",record.height_grid,ctx):return {}
 elif not QUERY.runtime_allowed("bog"):return {}
 return record.duplicate(true)


# The fixed owner resource is produced only by a real, complete native route
# survey and admitted by the immutable package gate. Never accept an arbitrary
# user path / live dictionary / source QA registry as compiled authority.
static func certified_artifacts()->PackedStringArray:
 return PackedStringArray(["owner.res","far.scn","near_town.res"])

static func certified_record_ok(record:Dictionary)->bool:
 return certified_record_ok_for(record,"bog",NATIVE_OWNER,IDS,HoneyBog.LAND.BOX)

static func certified_record_ok_for(record:Dictionary,region:String,physical:String,ids:Array,box:Rect2)->bool:
 if record.size()!=6 or record.get("schema")!=1 or record.get("owner")!=region or record.get("physical_owner")!=physical:return false
 var far:Variant=record.get("far_visuals")
 if not far is Dictionary or far.size()!=3 or not far.get("rows") is int or far.rows<=0 or far.rows>20000 or not far.get("near_omitted") is int or far.near_omitted<0 or not far.get("source_context") is Dictionary:return false
 var source:Dictionary=far.source_context
 if source.get("schema")!=1 or source.get("region")!=region or source.get("engine_hash")!=Engine.get_version_info().hash:return false
 for field in ["dependencies_sha","lower_cells_sha","raw_lower_sha"]:
  var h:Variant=source.get(field)
  if not h is String or h.length()!=64 or not h.is_valid_hex_number(false):return false
 var grid:Variant=record.get("height_grid")
 if not grid is Dictionary or grid.size()!=5 or not grid.has_all(["w","d","step","from","h"]):return false
 if not grid.w is int or not grid.d is int or grid.w<2 or grid.d<2 or grid.w>8192 or grid.d>8192 or grid.w*grid.d>2000000 or not grid.step is float or not is_finite(grid.step) or grid.step<=0. or not grid.from is Vector2 or not grid.from.is_finite() or grid.from!=box.position:return false
 if not grid.h is PackedFloat32Array or grid.h.size()!=grid.w*grid.d:return false
 for h in grid.h:
  if not is_finite(h):return false
 var rows:Variant=record.get("checkpoints")
 if not rows is Dictionary or rows.size()!=ids.size() or not rows.has_all(ids):return false
 for id in ids:
  var row:Variant=rows[id]
  if not row is Dictionary or not row.get("center") is Vector3 or not row.center.is_finite() or not row.get("key") is Vector3i or row.key!=Vector3i((row.center*10.).round()) or not row.get("fire") is String:return false
  if not SITES.SITES.any(func(source):return source[3]==id and source[0]==row.fire):return false
  if not row.get("pads") is PackedVector3Array or row.pads.size()!=5 or not row.get("owners") is Array or row.owners.size()!=5 or not row.owners.all(func(owner):return owner==physical):return false
  for at in row.pads:
   if not at.is_finite():return false
  if not row.get("aliases") is Array or row.aliases.is_empty() or not row.aliases.has(row.key) or not row.aliases.all(func(alias):return alias is Vector3i):return false
  var seen:Dictionary={}
  for alias in row.aliases:
   if seen.has(alias):return false
   seen[alias]=true
 return true

static func certified_permit_ok(permit:RefCounted)->bool:
 return is_instance_valid(permit) and permit.get_script()!=null and permit.get_script().resource_path=="res://scripts/world/verified_world_stream_package.gd" and permit.is_verified_for_stream() and permit.claims_bound_split() and permit.has_method("bound_region_binding") and permit.has_method("bound_region_selection") and permit.has_method("valid_bound_region_record")

# The actual selected mode and all five durable saved pads are sealed by the
# title package. A native owner selected as a landing floor stays resident.
# Distant Continue may keep this owner cold only with its original signed
# visual shell and independently surveyed physical owners for overlapping pads.
static func certified_selection(permit:RefCounted,physical:String,box:AABB)->Dictionary:
 if not certified_permit_ok(permit):return {}
 var selected:Dictionary=permit.bound_region_selection()
 var seats:Variant=selected.get("seats")
 if not seats is Array or not selected.get("mode") is String or not permit.permits_mode(selected.mode,seats.size()):return {}
 return _selection_for_owner(selected,permit.registry(),physical,box)

# Data-only conservative route filter, not an authority check; the caller
# above must first prove this exact actual title selection belongs to permit.
static func _selection_for_owner(selected:Dictionary,registry:Dictionary,physical:String,box:AABB)->Dictionary:
 var mode:String=selected.get("mode","");var arrival:String=selected.get("arrival_mode","")
 if mode not in ["offline_fresh","offline_continue","lan_host","lan_guest"] or arrival not in ["offline_fresh","offline_continue"] or (mode.begins_with("offline_") and mode!=arrival) or selected.get("durable_complete",false)!=true or selected.get("pending_bear",true)!=false or selected.get("opening_pending_ok",false)!=true:return {}
 var positions:Variant=selected.get("positions");var seats:Variant=selected.get("seats")
 if not positions is Array or not seats is Array or seats.is_empty() or positions.size()!=seats.size():return {}
 var durable:Variant=selected.get("durable_points");var keys:Variant=selected.get("durable_keys")
 if not durable is Array or not keys is Array:return {}
 if arrival=="offline_fresh" and (not durable.is_empty() or not keys.is_empty()):return {}
 if arrival=="offline_continue" and (durable.size()!=5 or keys.size()!=5):return {}
 if not registry.get("pads") is Dictionary or not registry.get("owners") is Dictionary:return {}
 var points:Array=[];var outside_proved:Array=[]
 for i in durable.size():
  var key:Variant=keys[i];var p:Variant=durable[i]
  if not key is Vector3i or not p is Vector3 or not p.is_finite():return {}
  var pads:Variant=registry.pads.get(key);var owners:Variant=registry.owners.get(key)
  if not pads is PackedVector3Array or pads.size()!=5 or not owners is Array or owners.size()!=5 or physical in owners or not pads.has(p):return {}
  points.append(p)
  for other_pad in pads:outside_proved.append(other_pad)
 for row in positions:
  if not row is Dictionary or not row.get("at") is Vector3 or not row.at.is_finite() or not row.get("owner") is String or row.owner==physical:return {}
  points.append(row.at)
 var companion:Variant=selected.get("companion")
 if not companion is Dictionary:return {}
 if not companion.is_empty():
  if not companion.get("at") is Vector3 or not companion.at.is_finite() or not companion.get("owner") is String or companion.owner==physical:return {}
  points.append(companion.at)
 var active:Variant=selected.get("active")
 if not active is Dictionary or not active.has_all(["lower","high"]):return {}
 for key in ["lower","high"]:
  var rows:Variant=active[key]
  if not rows is Dictionary or not rows.get("pins") is Array or not rows.get("cameras") is Array:return {}
  for camera in rows.cameras:
   if not camera is Dictionary or not camera.get("at") is Vector3 or not camera.at.is_finite():return {}
   points.append(camera.at)
  for pin in rows.pins:
   if not pin is Dictionary:return {}
   if pin.get("registration_only",false):continue
   if not pin.get("at") is Vector3 or not pin.at.is_finite():return {}
   points.append(pin.at)
 if points.is_empty():return {}
 if points.all(func(p):return HOME.inside(p)):return {"far":false}
 if arrival!="offline_continue":return {}
 # Existing source proof: only an actual five-seat old pad owner can prove
 # safe overlapping AABB placement on the distinct original region.
 for p in points:
  if box.grow(.55).has_point(p) and not outside_proved.has(p):return {}
 return {"far":true}

static func load_certified_far(permit:RefCounted,region:String,record:Dictionary)->Node3D:
 if not certified_permit_ok(permit) or not permit.valid_bound_region_record(region,record):return null
 var binding:Dictionary=permit.bound_region_binding(region)
 var artifact:Variant=binding.get("artifacts",{}).get("far.scn")
 if not artifact is Dictionary or not artifact.get("path") is String or not artifact.path.begins_with("res://") or not artifact.path.ends_with("/region_owners/"+region+"/far.scn"):return null
 var packed:PackedScene=ResourceLoader.load(artifact.path,"PackedScene",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
 if not _certified_far_scene_ok(packed,record):return null
 var n=packed.instantiate()
 if not _certified_far_root_ok(n,region,record):
  if is_instance_valid(n):n.free()
  return null
 for child in n.get_children():
  if child.has_meta("source_qa_rebind_native_tread") and child is GeometryInstance3D and child.material_override is ShaderMaterial:load("res://scripts/land/tread.gd").tell(child.material_override)
 n.name="Original"+region.capitalize()+"FarVisualsCertified"
 return n

# Structure-only validation is intentionally usable without a permit for
# native author evidence; it never installs a visual, query or physical body.
static func _certified_far_scene_ok(packed:PackedScene,record:Dictionary)->bool:
 if packed==null or not record.get("far_visuals") is Dictionary:return false
 # The authentic far author flattens original visuals to direct children.
 # Reject scripts, nested scene instances and signal connections before
 # instantiate. A physical owner never comes from this visual resource.
 var scene:=packed.get_state()
 if scene==null or scene.get_node_count()!=record.far_visuals.get("rows",0)+1 or scene.get_connection_count()!=0 or scene.get_node_type(0)!=&"Node3D":return false
 for i in scene.get_node_count():
  if scene.get_node_instance(i)!=null:return false
  if i>0 and (scene.get_node_path(i,true)!=NodePath(".") or scene.get_node_type(i) not in [&"MeshInstance3D",&"MultiMeshInstance3D",&"OmniLight3D",&"SpotLight3D",&"DirectionalLight3D",&"OccluderInstance3D",&"Label3D",&"CPUParticles3D",&"GPUParticles3D"]):return false
  for j in scene.get_node_property_count(i):
   if scene.get_node_property_name(i,j)==&"script" and scene.get_node_property_value(i,j)!=null:return false
 return true

static func _certified_far_root_ok(n:Node,region:String,record:Dictionary)->bool:
 if not n is Node3D or not record.get("far_visuals") is Dictionary or n.get_script()!=null or n.get_child_count()!=record.far_visuals.get("rows",0) or n.get_meta("native_visual_schema",0)!=1 or n.get_meta("native_region","")!=region or n.get_meta("physical_authority",true)!=false or n.get_meta("visual_rows",0)!=record.far_visuals.get("rows") or n.get_meta("original_near_omitted",-1)!=record.far_visuals.get("near_omitted") or n.get_meta("source_context",{})!=record.far_visuals.get("source_context") or not n.find_children("*","CollisionObject3D",true,false).is_empty():return false
 for child in n.get_children():
  if child.get_child_count()!=0 or child.get_script()!=null:return false
 return true

# The source-QA network helper remains deliberately unable to grant a
# compiled permit. The latter checks the actual admitted host, exact sealed
# title role, real NetCoop peer and actual assigned host/guest identity.
static func certified_connected(main:Node,permit:RefCounted,host:Node)->bool:
 if not certified_permit_ok(permit) or not is_instance_valid(main) or main.get_script().resource_path!="res://scripts/main.gd" or not is_instance_valid(host) or not host.admitted or host.verified_package!=permit or main.world_stream_host!=host:return false
 var selected:Dictionary=permit.bound_region_selection();var mode:String=selected.get("mode","");var seats:Variant=selected.get("seats")
 if mode not in ["lan_host","lan_guest"] or not seats is Array or not permit.permits_mode(mode,seats.size()) or main.world_stream_decision.get("mode")!=mode:return false
 var net=main.net
 if not is_instance_valid(net) or net.get_script().resource_path!="res://scripts/net_coop.gd" or not is_instance_valid(net.peer):return false
 if main.guest:return mode=="lan_guest" and net.is_guest() and net.my_slot>=2 and net.my_slot<=5 and net.multiplayer.get_peers().has(1)
 return mode=="lan_host" and net.mode==net.Mode.HOST

# Match the original native author floor/edge/capsule/full-body drop proof
# at the actual mounted destination again, before certified READY. This is
# additional to UpperRouteCheckpoints.install's own native registration.
static func certified_pad_clear(host:Node,space:PhysicsDirectSpaceState3D,pad:Vector3,hit:Dictionary,exclusions:Array[RID])->bool:
 if not host._native_standing_clear(space,hit.position,exclusions) or not host._native_full_body_lands(space,pad,exclusions):return false
 for edge:Vector2 in SITES.EDGE_SAMPLES:
  var foot:Dictionary=host._native_floor_at(space,hit.position+Vector3(edge.x,0,edge.y),.25,exclusions)
  if host._owner_name(foot).is_empty() or foot.normal.y<.81 or absf(foot.position.y-hit.position.y)>.24:return false
 return true

static func certified_registry_matches(permit:RefCounted,record:Dictionary)->bool:
 var registry:Dictionary=permit.registry()
 if not registry.get("pads") is Dictionary or not registry.get("owners") is Dictionary:return false
 for row in record.checkpoints.values():
  for alias in row.aliases:
   if registry.pads.get(alias)!=row.pads or registry.owners.get(alias)!=row.owners:return false
 return true

static func choose_certified(permit:RefCounted)->Dictionary:
 return _certified_choice(permit,true)

static func _certified_choice(permit:RefCounted,install_query:bool)->Dictionary:
 if HoneyBog.LAND._land!=null or not certified_permit_ok(permit) or certified_selection(permit,NATIVE_OWNER,BOUNDS).is_empty():return {}
 var binding:Dictionary=permit.bound_region_binding("bog")
 var record:Variant=binding.get("record")
 if not record is Dictionary or not certified_record_ok(record) or not certified_registry_matches(permit,record) or not permit.valid_bound_region_record("bog",record):return {}
 if install_query:
  if not QUERY.install_certified("bog",record.height_grid,permit):return {}
 elif not QUERY.runtime_allowed("bog"):return {}
 return record.duplicate(true)

func runtime_allowed()->bool:
 if _review_context!=null:return _authority().review(_review_context) and _review_context.valid_bound_region_record("bog",_review_record)
 if _certified_permit==null:return allowed()
 return certified_permit_ok(_certified_permit) and _certified_permit.valid_bound_region_record("bog",_certified_record)


static func allowed()->bool:
 return QUERY.allowed() and FLAG in OS.get_cmdline_user_args() and "--qa-bound-world-main" in OS.get_cmdline_user_args()

static func choose(config:Dictionary,inventory:Dictionary)->Dictionary:
 if HoneyBog.LAND._land!=null or not allowed():return {}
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
  if opening.get("version")!=1 or opening.get("stage")!="initial_ambush" or opening.get("route_leg")!=0:return {}
 var source:=NAMED._registry(inventory)
 if source.is_empty():return {}
 var out:Dictionary={}
 for id in IDS:
  var row:Dictionary=source.named.get(id,{})
  if row.is_empty() or row.get("owners",[]).size()!=5 or not row.owners.all(func(v):return v==NATIVE_OWNER) or row.get("pads",[]).size()!=5 or not row.get("aliases",[]).has(row.get("key")):return {}
  for alias in row.aliases:
   if source.registry.pads.get(alias)!=row.pads or source.registry.owners.get(alias)!=row.owners:return {}
  out[id]=row
 # Authenticated original live terrain starts cold only after its full
 # independent exact current plan header is checked.
 if not QUERY.install("bog") or not FAR.select("bog",NATIVE_OWNER,config,inventory,BOUNDS):return {}
 return out

func configure(world:Node3D,owner:Node3D,rows:Dictionary,regional_context:RefCounted=null)->bool:
 if regional_context!=null and _authority().review(regional_context):
  var choice:=_review_choice(regional_context,false)
  if choice.is_empty() or choice!=rows:return false
  var selected:=review_selection(regional_context,NATIVE_OWNER,BOUNDS)
  if selected.is_empty():return false
  if selected.far:
   far_visuals=load_review_far(regional_context,"bog",choice)
   if not is_instance_valid(far_visuals):return false
   add_child(far_visuals)
  _review_context=regional_context;_review_record=choice;level=world;valley=owner;original=choice.checkpoints.duplicate(true)
  return _configure_bound_near(regional_context,choice)
 if regional_context!=null:
  if not _authority().compiled(regional_context):return false
  var permit:RefCounted=regional_context
  var choice:=_certified_choice(permit,false)
  if choice.is_empty() or choice!=rows:return false
  var selected:=certified_selection(permit,NATIVE_OWNER,BOUNDS)
  if selected.is_empty():return false
  if selected.far:
   far_visuals=load_certified_far(permit,"bog",choice)
   if not is_instance_valid(far_visuals):return false
   add_child(far_visuals)
  _certified_permit=permit;_certified_record=choice;level=world;valley=owner;original=choice.checkpoints.duplicate(true)
  return _configure_bound_near(permit,choice)
 if not allowed() or rows.size()!=3:return false
 level=world;valley=owner;original=rows.duplicate(true);far_visuals=FAR.take("bog")
 if is_instance_valid(far_visuals):add_child(far_visuals)
 return true

func _configure_bound_near(ctx:RefCounted,record:Dictionary)->bool:
 _pilot_bog_path=load("res://scripts/world/native_lowland_near_binding.gd").path_for(ctx,"bog",record,"near_town.res")
 return not _pilot_bog_path.is_empty()

func _pilot_bog(actual)->Dictionary:
 if not _pilot_bog_requested:return {}
 while ResourceLoader.load_threaded_get_status(_pilot_bog_path)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
  await get_tree().process_frame
 var status=ResourceLoader.load_threaded_get_status(_pilot_bog_path)
 _pilot_bog_requested=false
 if status!=ResourceLoader.THREAD_LOAD_LOADED:
  if status==ResourceLoader.THREAD_LOAD_FAILED:ResourceLoader.load_threaded_get(_pilot_bog_path)
  return {}
 var bundle:Resource=ResourceLoader.load_threaded_get(_pilot_bog_path)
 var ctx:RefCounted=_review_context if _review_context!=null else _certified_permit
 var record:Dictionary=_review_record if _review_context!=null else _certified_record
 if load("res://scripts/world/native_lowland_near_binding.gd").path_for(ctx,"bog",record,"near_town.res")!=_pilot_bog_path:return {}
 if bundle==null or bundle.get_script()!=null:return {}
 var height_hash:String=load("res://scripts/buildings/assembly_bake.gd")._digest([actual.g.w,actual.g.d,actual.g.from,actual.g.step,actual.g.h])
 if bundle.get_meta("qa_wall_profile",{})!=load("res://scripts/world/native_bound_owner_review.gd").profile() or bundle.get_meta("qa_wall_height","")!=height_hash:return {}
 var scenes:Variant=bundle.get_meta("qa_bog_scenes",{})
 if not scenes is Dictionary or scenes.is_empty():return {}
 var town=HoneyBog.TOWN
 var expected:Array=town.WALKS.keys()+town.HOUSES.filter(func(h):return not h[0] in town.STREAM_HOUSES).map(func(h):return h[0])+town.HUTS.map(func(h):return h[0])
 var banks=preload("res://scripts/world/bog_banks.gd")
 expected.append_array(banks.native_ids())
 if scenes.keys()!=expected:return {}
 for id in scenes:
  if id in town.STREAM_HOUSES or not scenes[id] is PackedScene:return {}
 var native_land:Variant=bundle.get_meta("qa_bog_land",{})
 if native_land is Dictionary and not native_land.is_empty():
  scenes=scenes.duplicate();scenes["__native_land"]=native_land
 var rocker:Variant=bundle.get_meta("qa_bog_rocking_visual",null)
 if rocker is PackedScene:
  scenes=scenes.duplicate();scenes["__native_rocking_visual"]=rocker
 return scenes

func _lan_connected(main:Node)->bool:
 if _review_context!=null:return review_connected(main,_review_context,native_host)
 return certified_connected(main,_certified_permit,native_host) if _certified_permit!=null else load("res://scripts/world/bound_lan_region_qa.gd").connected(main)

func cold_ids()->Array:return IDS.duplicate() if state!=State.READY else []
func set_host(host:Node):native_host=host
func sweep_ready(box:AABB,actor:CharacterBody3D=null)->bool:
 if state==State.READY or not BOUNDS.grow(TARGET.GUARD_MARGIN).intersects(box):return true
 if actor!=null and TARGET.request_for_owner(native_host,actor,BOUNDS,"bog"):request()
 return false
func direct_ready(at:Vector3)->bool:
 if state==State.READY or not requires_arrival(at):return true
 request();return false
func requires_arrival(at:Vector3)->bool:return TARGET.inside_owner(BOUNDS,at,TARGET.GUARD_MARGIN)
func request()->void:
 if state!=State.COLD:return
 if not runtime_allowed():state=State.FAILED;return
 state=State.REQUESTED
 if not _other_busy():_schedule()
func _other_busy()->bool:
 var other=valley.cold_jade_qa
 return is_instance_valid(other) and other.state in [other.State.REQUESTED,other.State.MOUNTING] and other._scheduled
func _schedule():
 if _scheduled or state!=State.REQUESTED:return
 _scheduled=true
 _request_start=Time.get_ticks_msec();_request_memory=OS.get_static_memory_usage()
 _request_near_pilot()
 _plan_task=load("res://scripts/world/cold_region_plan_qa.gd").new()
 var started:bool=false
 if _review_context!=null:started=_plan_task.start_review("bog",HoneyBog.LAND,_review_context)
 elif _certified_permit!=null:started=_plan_task.start_certified("bog",HoneyBog.LAND,_certified_permit)
 else:started=_plan_task.start("bog",HoneyBog.LAND)
 if not started:_plan_task=null;_mount.call_deferred()

# Read/decode is not physical activation. As soon as the distant visual
# shell is prepared, use the native background loader to fetch the bulk
# scenery pack. The ordinary controlled approach still owns construction.
func _request_near_pilot()->void:
 if _pilot_bog_requested or _pilot_bog_path.is_empty():return
 _pilot_bog_requested=ResourceLoader.load_threaded_request(_pilot_bog_path,"Resource",false,ResourceLoader.CACHE_MODE_IGNORE)==OK
 if _pilot_bog_requested:print("COLD BOG background native near pack requested state=",state)

func _poll_timed_far(dt:float)->void:
 if _far_prefetch!=null:
  var n:Node3D=_far_prefetch.poll()
  if n!=null:
   if state==State.READY or is_instance_valid(far_visuals):n.free()
   else:
    far_visuals=n;add_child(far_visuals)
    if state==State.COLD:_request_near_pilot()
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
  if not TARGET.reveal_due("bog",p.pet.global_position,TARGET.intent_velocity(p.pet)):continue
  _far_prefetch_attempted=true
  var loader=load("res://scripts/world/native_lowland_far_prefetch.gd").new()
  var context:RefCounted=_review_context if _review_context!=null else _certified_permit
  var record:Dictionary=_review_record if _review_context!=null else _certified_record
  if loader.begin(context,"bog",record):_far_prefetch=loader
  return

# One native request at a time, only while the actual Bog owner is mounting.
# Keep finished resources alive until the original station consumes them;
# do not compete with visible NPCs by creating a second parallel job queue.
func _poll_station_prefetch()->void:
 if not _station_pending.is_empty():
  var status:=ResourceLoader.load_threaded_get_status(_station_pending)
  if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:return
  if status in [ResourceLoader.THREAD_LOAD_LOADED,ResourceLoader.THREAD_LOAD_FAILED]:
   var r:Resource=ResourceLoader.load_threaded_get(_station_pending)
   if r!=null:_station_refs.append(r);_station_prefetch_count+=1
  _station_pending=""
 if _station_paths.is_empty():return
 var path:String=_station_paths.pop_front()
 if not ResourceLoader.exists(path):return
 if ResourceLoader.has_cached(path):
  var cached:=ResourceLoader.load(path)
  if cached!=null:_station_refs.append(cached);_station_prefetch_count+=1
  return
 if ResourceLoader.load_threaded_get_status(path)!=ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:return
 if ResourceLoader.load_threaded_request(path,"",false,ResourceLoader.CACHE_MODE_REUSE)==OK:_station_pending=path

func _process(dt:float)->void:
 _poll_timed_far(dt)
 if state==State.MOUNTING:_poll_station_prefetch()
 if state==State.REQUESTED and _plan_task==null and not _scheduled:
  if not _other_busy():_schedule()
  return
 if state==State.REQUESTED and _plan_task!=null:
  if _plan_task.ready():
   if not _plan_task.adopt():state=State.FAILED;printerr("COLD BOG worker original plan mismatch");return
   print("COLD BOG native data plan worker ms=",_plan_task.elapsed_ms)
   _plan_task=null;_mount.call_deferred()
  return
 if state!=State.COLD:return
 var main=get_tree().root.get_node_or_null("Main")
 if not is_instance_valid(main) or not main.is_playing():return
 _poll-=dt
 if _poll>0.:return
 _poll=.10
 for p in main.players:
  if is_instance_valid(p.pet) and not p.leaving and not p.pet.puppet and not p.pet.roster_dormant and TARGET.approach("bog",BOUNDS,p.pet.global_position,TARGET.intent_velocity(p.pet)):request();return
  if is_instance_valid(p.cam) and is_instance_valid(p.cam.cam) and not is_instance_valid(far_visuals) and TARGET.approach("bog",BOUNDS,p.cam.cam.global_position,Vector3.ZERO,true):request();return
 if is_instance_valid(main.net) and main.net.mode!=0 and not _lan_connected(main):request()

func _mount()->void:
 if state!=State.REQUESTED or not is_instance_valid(level) or not is_instance_valid(valley):return
 if not runtime_allowed():state=State.FAILED;return
 var main=get_tree().root.get_node_or_null("Main")
 if not is_instance_valid(main) or not is_instance_valid(main.folk):state=State.FAILED;return
 state=State.MOUNTING
 var start:=_request_start
 var before:=_request_memory
 # The original live plan uses the same source old callback and exact
 # procedural rows. Verify the authored query before publishing any floor.
 var actual=HoneyBog.LAND.land()
 if not QUERY.exact("bog",actual):state=State.FAILED;printerr("COLD BOG refused actual original query mismatch");return
 var stream_options:Dictionary={}
 if _review_context!=null:
  stream_options=_review_context.base_config().get("building_options",{})
 elif _certified_permit!=null:
  stream_options=_certified_permit.base_config().get("building_options",{})
  if not stream_options.get("runtime_admission",false) or not stream_options.get("bog_admission",false) or not stream_options.get("verified_proxy_provider") is Callable or not stream_options.verified_proxy_provider.is_valid() or not stream_options.get("verified_full_provider") is Callable or not stream_options.verified_full_provider.is_valid():state=State.FAILED;return
 var bog:=HoneyBog.new()
 var native_scenes:Dictionary=await _pilot_bog(actual)
 if is_instance_valid(level):_station_paths=load("res://scripts/two_spoons_station.gd").prefetch_paths(level);_poll_station_prefetch()
 if not is_instance_valid(level) or not is_instance_valid(valley):bog.free();return
 var phase:=Time.get_ticks_msec()
 var land_worst:int=await bog._land_phase_paced(get_tree(),native_scenes.get("__native_land",{}))
 _phase_max=maxi(_phase_max,land_worst)
 print("COLD BOG land total paced elapsed_ms=",Time.get_ticks_msec()-phase)
 await get_tree().process_frame
 if not is_instance_valid(level) or not is_instance_valid(valley):bog.free();return
 phase=Time.get_ticks_msec()
 bog._town_phase(stream_options,true,native_scenes,false);_phase("original core town [native scene]" if not native_scenes.is_empty() else "original core town",phase)
 await get_tree().process_frame
 if not is_instance_valid(level) or not is_instance_valid(valley):bog.free();return
 phase=Time.get_ticks_msec();bog._bank_phase(native_scenes);_phase("original banks",phase)
 await get_tree().process_frame
 while bog.home_detail_pending():
  if not is_instance_valid(level) or not is_instance_valid(valley):bog.free();return
  phase=Time.get_ticks_msec()
  bog.home_detail_step();_phase("original deferred house",phase)
  await get_tree().process_frame
 if not is_instance_valid(level) or not is_instance_valid(valley):bog.free();return
 phase=Time.get_ticks_msec()
 bog._cave_phase(false);_phase("original cave mouth",phase)
 await get_tree().process_frame
 if not is_instance_valid(level) or not is_instance_valid(valley):bog.free();return
 phase=Time.get_ticks_msec()
 bog._life_phase(level);_phase("original life and lake",phase)
 await get_tree().process_frame
 if not is_instance_valid(level) or not is_instance_valid(valley):bog.free();return
 phase=Time.get_ticks_msec()
 load("res://scripts/world_budget.gd").tidy(bog,main._mobile_mode());_phase("native world budget",phase)
 var rocker_visual:Variant=native_scenes.get("__native_rocking_visual")
 if rocker_visual is PackedScene:
  for n in bog.get_children():
   if n.get_script()==preload("res://scripts/props/rocking_chair.gd"):n.native_visual=rocker_visual
 if not await _publish_bog_paced(bog):return
 valley.bog=bog
 await get_tree().process_frame
 phase=Time.get_ticks_msec()
 # Never block on a pending native request. Retain the original fallback.
 _station_paths.clear()
 while not _station_pending.is_empty():
  _poll_station_prefetch()
  if not _station_pending.is_empty():await get_tree().process_frame
 if not is_instance_valid(level) or not is_instance_valid(valley):return
 print("COLD BOG native station resources retained=",_station_prefetch_count)
 phase=Time.get_ticks_msec()
 var station:Node3D=load("res://scripts/two_spoons_station.gd").install(level,level.terrain)
 _station_refs.clear()
 if not is_instance_valid(station):state=State.FAILED;printerr("COLD BOG original station refused");return
 load("res://scripts/world_budget.gd").tidy(station,main._mobile_mode());_phase("original station",phase)
 await get_tree().process_frame
 load("res://scripts/world/frogs.gd").on(main.folk,bog)
 var contact=level.get_node_or_null("WorldWaterContact")
 if is_instance_valid(contact):contact.install(level)
 if _review_context!=null and (not runtime_allowed() or not is_instance_valid(native_host) or not native_host.refresh_review_regional_owners("bog")):state=State.FAILED;printerr("COLD BOG source native review owner refresh refused");return
 if _certified_permit!=null and (not runtime_allowed() or not is_instance_valid(native_host) or not native_host.refresh_certified_regional_owners("bog")):state=State.FAILED;printerr("COLD BOG certified native building/owner refresh refused");return
 # Original native pads then compare every previously observed floor,
 # center, alias, and full 5-pad set. No synthetic register/teleport.
 while _attempts<60:
  _attempts+=1
  await SITES.install(level,IDS)
  await get_tree().physics_frame
  if not is_instance_valid(main) or not is_instance_valid(level):return
  if _exact_ready(main):
   for frog in main.folk.all:
    if is_instance_valid(frog) and frog.has_meta("source_qa_cold_bog_actor"):
     frog.remove_meta("source_qa_cold_bog_actor");frog.set_played(false)
   if is_instance_valid(main.exploration_map):main.exploration_map._register_new_public_sites(level)
   bog.show()
   if is_instance_valid(far_visuals):far_visuals.hide();far_visuals.queue_free();far_visuals=null
   state=State.READY
   print("COLD BOG actual original owner READY ms=",Time.get_ticks_msec()-start," static_delta=",OS.get_static_memory_usage()-before," max_main_stage_ms=",_phase_max," native checkpoints=",IDS)
   return
 state=State.FAILED;printerr("COLD BOG refused real original pad/alias/owner mismatch")

## Original detached construction still owns every node and its ordering.
## Register small batches in the active scene while the already-admitted far
## shell remains visible. The existing full physical owner gate stays closed.
func _publish_bog_paced(bog:Node3D)->bool:
 var children:Array=bog.get_children();var rows:Array=[]
 for child in children:
  bog.remove_child(child);rows.append([bog,child])
  # These are plain grouping roots; keep their original children and order,
  # but do not register all terrain surfaces and all banks in one frame.
  if child.name in ["BogLand","Banks"]:
   for descendant in child.get_children():child.remove_child(descendant);rows.append([child,descendant])
 bog.hide();valley.add_child(bog)
 var worst:=0;var worst_name:="";var batch_start:=Time.get_ticks_usec();var count:=0
 for row in rows:
  if not is_instance_valid(bog) or not is_instance_valid(valley) or not is_instance_valid(level) or not is_instance_valid(row[0]):
   for detached in rows:
    if is_instance_valid(detached[1]) and detached[1].get_parent()==null:detached[1].free()
   return false
  var begin:=Time.get_ticks_msec();row[0].add_child(row[1]);var elapsed:=Time.get_ticks_msec()-begin;count+=1
  if elapsed>worst:worst=elapsed;worst_name=str(row[1].get_path())
  if count>=3 or Time.get_ticks_usec()-batch_start>=1800:
   await get_tree().process_frame
   batch_start=Time.get_ticks_usec();count=0
 _phase_max=maxi(_phase_max,worst)
 print("COLD BOG paced native scene registration children=",rows.size()," max_child_ms=",worst," child=",worst_name)
 return is_instance_valid(bog) and is_instance_valid(valley)

func _phase(name_:String,start:int):
 var elapsed:=Time.get_ticks_msec()-start;_phase_max=maxi(_phase_max,elapsed)
 print("COLD BOG main original phase ",name_," ms=",elapsed)

func _exit_tree()->void:
 _station_paths.clear();_station_refs.clear()
 if not _station_pending.is_empty():
  if ResourceLoader.load_threaded_get_status(_station_pending)!=ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:ResourceLoader.load_threaded_get(_station_pending)
  _station_pending=""
 if _far_prefetch!=null:_far_prefetch.discard();_far_prefetch=null
 if _pilot_bog_requested:
  ResourceLoader.load_threaded_get(_pilot_bog_path);_pilot_bog_requested=false
 if _plan_task!=null:_plan_task.close();_plan_task=null
 if HoneyBog.LAND._land!=null and QUERY.exact("bog",HoneyBog.LAND._land):HoneyBog.LAND._land=null

func _exact_ready(main)->bool:
 if not is_instance_valid(native_host) or not runtime_allowed():return false
 var pads:Dictionary=get_tree().root.get_node("Game").get("_checkpoint_site_pads")
 var space:=level.get_world_3d().direct_space_state
 var exclusions:Array[RID]=[]
 for id in IDS:
  var row:Dictionary=original[id]
  var fire=level.find_child(row.fire,true,false)
  if not is_instance_valid(fire) or fire.get_meta("checkpoint_site","")!=id or not fire.checkpoint_position().is_equal_approx(row.center) or not NAMED._same_pads(fire.seat_pads,row.pads):return false
  for i in row.pads.size():
   var hit:Dictionary=native_host._native_floor_at(space,row.pads[i]-Vector3.UP,1.,exclusions)
   if native_host._owner_name(hit)!=row.owners[i] or hit.normal.y<.81 or absf(row.pads[i].y-hit.position.y-1.)>.035:return false
   if (_certified_permit!=null or _review_context!=null) and not certified_pad_clear(native_host,space,row.pads[i],hit,exclusions):return false
  for alias in row.aliases:
   if not pads.has(alias) or not NAMED._same_pads(pads[alias],row.pads):return false
 return is_instance_valid(valley.bog) and is_instance_valid(valley.bog.get_node_or_null("BogLand/Ground")) and is_instance_valid(level.get_node_or_null("TwoSpoonsIceCream"))
