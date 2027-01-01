extends RefCounted
## Exact native source review identity/report capture. Every record is a
## false-marked draft. This code cannot set native host authority, approve
## a report, write a certified file or sign/export a release package.
const PREP=preload("res://scripts/land/high_prepared_generation.gd")
const SPLIT=preload("res://scripts/land/slope_split_reader.gd")
const REVIEW=preload("res://scripts/world/native_bound_owner_review.gd")
const BAKE=preload("res://scripts/buildings/assembly_bake.gd")
const MODES=preload("res://scripts/world/stream_mode_scope.gd")
const AUTHORITY=preload("res://scripts/world/bound_region_authority.gd")
const REGISTRY="user://world_stream_checkpoint_registry.draft.res"
const REPORT="user://world_stream_host_native_acceptance.log"
const BUILD_REPORT="user://building_stream_host_native_acceptance.log"
const BUILD_DRAFT="user://building_stream_host_draft.res"
const OUT="user://world_stream_host_draft.res"
const MODE_ROOT="user://bound-native-review-reports/"
const READY="user://high-prepared-audit.prepared-draft.res"
const CONTRACT="physical_xyz_terrain_scatter_transport_and_checkpoint_v1"
static func _fail(why:String)->Dictionary:return {"ok":false,"reason":why}
static func _closed_write(path:String,data:Dictionary)->bool:
 if FileAccess.file_exists(path) or not BAKE.pure(data):return false
 var f:=FileAccess.open(path,FileAccess.WRITE)
 if f==null:return false
 f.store_string(JSON.stringify(data,"  ",true,true));f.close()
 return SPLIT.hash_ok(FileAccess.get_sha256(path))

## Inspect the actual Main/host and local or authenticated connected roster.
## A caller's label is not certification; the independently reviewed test
## report records only checks performed by the actual source fixture.
static func observe_mode(main:Node3D,source_commit:String,routes:Array)->Dictionary:
 if not REVIEW.requested() or OS.has_feature("template") or not is_instance_valid(main) or not main.is_playing() or main.get_script().resource_path!="res://scripts/main.gd" or source_commit.length()!=40 or not source_commit.is_valid_hex_number(false):return _fail("not actual current source Main")
 var h=main.world_stream_host
 if not is_instance_valid(h) or not h.admitted or h.verified_package!=null or not AUTHORITY.review(h.review_context) or h.runtimes.size()!=2 or not is_instance_valid(main.level) or not main.level.is_inside_tree():return _fail("not actual admitted source review host")
 if h.review_context.registry().get("source_commit")!=source_commit or h.build_profile!={"lite":REVIEW.profile().lite,"plain":REVIEW.profile().plain,"handheld":REVIEW.profile().handheld}:return _fail("source/profile mismatch")
 var decision:Dictionary=main.world_stream_decision
 if not decision.get("stream",false) or decision.mode!=h.review_context.bound_region_selection().mode or routes.is_empty():return _fail("no actual selected route observation")
 var mode:String=decision.mode;var seats:int=decision.seats.size()
 if mode not in MODES.MODES or not h.review_context.permits_mode(mode,seats):return _fail("not actual selected mode/count")
 var roster:Array=[]
 var net=main.net
 if mode=="lan_host":
  if net==null or net.mode!=NetCoop.Mode.HOST:return _fail("actual LAN host missing")
  var local:=0;var remote:=0
  for pl in main.players:
   if pl.leaving:return _fail("departing actor cannot confer host roster")
   if not pl.remote:local+=1;continue
   if not net.quest_remote_owner(pl.slot,pl.pet):return _fail("no actual peer actor authority")
   var connected:=false
   for peer in net.guests:
    if net.guests[peer].slot==pl.slot and peer in main.multiplayer.get_peers():connected=true
   if not connected:return _fail("peer not connected")
   remote+=1
  if local!=seats or remote<1 or local+remote>5:return _fail("actual LAN roster mismatch")
  roster=[[local,local+remote]]
 elif mode=="lan_guest":
  if net==null or not net.is_guest() or net.my_slot<2 or net.my_slot>5 or not net.multiplayer.get_peers().has(1) or seats!=1:return _fail("actual guest authority missing")
 elif main.players.size()!=seats:return _fail("actual offline roster mismatch")
 var unique:Dictionary={}
 for label in routes:
  if not label is String or label.is_empty() or unique.has(label):return _fail("invalid route observation label")
  unique[label]=true
 var standard:Dictionary=load("res://tools/land/standard_building_inventory.gd").load_exact(REVIEW.profile(),BAKE.source_context())
 if standard.is_empty():return _fail("exact independent native standard building inventory missing")
 var evidence={"schema":1,"standard_building_inventory_sha256":standard.sha256,"source_commit":source_commit,"actual_native_host_verified":false,"profile":REVIEW.profile(),"mode":mode,"seat_count":seats,"actual_connected_rosters":roster,"actual_checked_routes":routes.duplicate(true),"host_native":h.diagnostic(),"source_review_only":true}
 if not BAKE.pure(evidence):return _fail("non-data mode report")
 return {"ok":true,"evidence":evidence}

static func write_mode(main:Node3D,source_commit:String,routes:Array)->Dictionary:
 var observed:=observe_mode(main,source_commit,routes)
 if not observed.ok:return observed
 if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MODE_ROOT))!=OK:return _fail("mode report directory")
 var e:Dictionary=observed.evidence;var path:String=MODE_ROOT+e.mode+"-"+str(e.seat_count)+".json"
 if not _closed_write(path,e):return _fail("mode report already exists or write refused")
 return {"ok":true,"sha256":FileAccess.get_sha256(path),"source_only":true}

static func write_fresh_identity(main:Node3D,source_commit:String,routes:Array)->Dictionary:
 var observation:=observe_mode(main,source_commit,routes)
 if not observation.ok:return observation
 var e:Dictionary=observation.evidence;var h=main.world_stream_host;var ctx=h.review_context
 if e.mode!="offline_fresh" or h.building_owners.size()!=21 or h.cave_owners.size()!=1 or h.lower_seen<1 or h.high_seen<1:return _fail("complete actual combined physical host not observed")
 for required in ["actual_bound_owner_fresh_native_profile","actual_lantern_jade_bog_named_portals_native","actual_queen_cave_mouth_to_deep_corridor","actual_west_native_out_and_back","actual_mine_line1_native_ride"]:
  if not required in routes:return _fail("missing actual route check "+required)
 if e.seat_count>=2 and not "actual_bear_cloud_two_rider_departure_staged" in routes:return _fail("missing actual two-rider transport observation")
 for owner in [h.cold_bog_qa,h.cold_jade_qa,h.cold_highlake_qa,h.cold_mine_qa,h.cold_bowl_qa]:
  if not is_instance_valid(owner) or owner.state!=owner.State.READY:return _fail("actual delayed native owner not ready")
 if not is_instance_valid(h.cold_fixed_high_qa) or h.cold_fixed_high_qa.records.size()!=3 or not h.cold_fixed_high_qa.records.values().all(func(r):return r.state==h.cold_fixed_high_qa.State.READY):return _fail("actual fixed high native owner census")
 if not is_instance_valid(h.cold_named_checkpoint_qa) or h.cold_named_checkpoint_qa.resident.is_empty() or not h.cold_named_checkpoint_qa.failures.is_empty():return _fail("actual original named checkpoint publication missing")
 var raw_registry:Resource=ResourceLoader.load(REGISTRY,"Resource",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
 if raw_registry==null or raw_registry.get_meta("checkpoint_registry_v1",{})!=ctx.registry():return _fail("actual author registry changed")
 var raw:Dictionary=tree_for(main).root.get_node("Game").get("_checkpoint_site_pads")
 var sealed:Dictionary=ctx.registry();var omitted:Dictionary={}
 for site in h.cold_named_checkpoint_qa.cold_ids():
  for alias in h.cold_named_checkpoint_qa.rows[site].aliases:omitted[alias]=true
 if is_instance_valid(main.level.canyon):
  for site in main.level.canyon.cold_checkpoint_sites():
   var row:Dictionary=ctx.bound_region_binding("named_checkpoints").record.named.get(site,{})
   if row.is_empty():return _fail("missing exact original Canyon alias")
   for alias in row.aliases:omitted[alias]=true
 for key in sealed.pads:
  if omitted.has(key):
   if raw.has(key):return _fail("unexpected cold checkpoint present")
  elif not raw.has(key) or raw[key]!=sealed.pads[key]:return _fail("live original registered checkpoint differs")
 # Actual immutable original author inputs, not a compact-header rebuild.
 var terrain_author=load("res://tools/land/shipped_terrain_stream.gd").new()
 var split_author=load("res://tools/land/shipped_bound_split_payloads.gd")
 var raw_prepared:Resource=ResourceLoader.load(READY,"",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
 var prepared:Dictionary=terrain_author.inspect_prepared(raw_prepared)
 if prepared.is_empty() or main.level.high.rock!=h.runtimes[1]._bound.header_bake():return _fail("original compact high provider identity")
 var survey_records:Dictionary={};var payloads:Dictionary={};var footprints:Dictionary={};var deps:Dictionary={}
 for i in 2:
  var owner:String=["lower","high"][i];var rt:Node3D=h.runtimes[i]
  var path:String="user://"+owner+"-actual-authoring.draft.res"
  var original_path:String="res://assets/land/lower_slopes.res" if i==0 else PREP.SOURCE
  var raw_bake:Resource=ResourceLoader.load(original_path,"",ResourceLoader.CACHE_MODE_IGNORE_DEEP) if i==0 else raw_prepared
  var draft:Resource=ResourceLoader.load(path,"Resource",ResourceLoader.CACHE_MODE_IGNORE)
  var native:Dictionary=terrain_author.inspect_survey(draft,original_path,raw_bake,i==1)
  var audited:Dictionary=split_author.audit_owner(owner)
  if native.is_empty() or audited.is_empty() or rt.get_script().resource_path!="res://scripts/land/bound_baked_runtime.gd" or rt._bound._record!=audited.record or rt._bound.cell_count()!=native.cells:return _fail("actual bound native "+owner+" source/plan identity")
  var header=rt._bound.header_bake()
  for field in ["w","d","step","from","h","lies","maps","order"]:
   if header.get(field)!=raw_bake.get(field):return _fail("actual compact "+owner+" header differs "+field)
  # The authentic high entrance notes include an independently serialized
  # ArrayMesh. ObjectID equality is not geometry equality; the existing
  # native canonical digest verifies complete original arrays/LODs/bounds.
  var notes_digest:=PREP._hash(raw_bake.notes)
  if not SPLIT.hash_ok(notes_digest) or PREP._hash(header.notes)!=notes_digest:return _fail("actual compact "+owner+" native notes/mesh content differs")
  if i==1 and header.get_meta(PREP.META,{})!=raw_bake.get_meta(PREP.META,{}):return _fail("actual high prepared generation differs")
  var rows:Array=draft.get_meta("survey").rows;var desc:Array=rt._bound.mesh_descriptors()
  if desc.size()!=rows.size():return _fail("native mesh owner count differs")
  for n in desc.size():
   if desc[n].key!=rows[n].key or desc[n].bounds!=rows[n].bounds:return _fail("actual native terrain cell differs")
  survey_records[owner]={"source_sha":native.source_sha,"file_sha":FileAccess.get_sha256(path),"survey_digest":native.survey_digest}
  payloads[owner]=audited.record;footprints[owner]=audited.footprint;deps[owner]=audited.dependency
 var cave:Node3D=h.cave_owners[0];var cave_path:String="user://queen_cave_mobile_stream_exact.res" if h.build_profile.lite else "user://queen_cave_stream_exact.res"
 var original_cave:Resource=ResourceLoader.load(cave_path,"Resource",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
 if cave.state!=cave.State.READY or cave._near_loads!=(0 if h.build_profile.lite else 1) or original_cave==null:return _fail("actual original cave hall not ready")
 var cave_data:Dictionary=original_cave.get_meta("queen_cave_mobile_stream" if h.build_profile.lite else "queen_cave_stream",{})
 if cave_data.is_empty() or cave._proof.faces_sha!=cave_data.faces_sha or cave._proof.sources!=cave_data.sources:return _fail("actual original cave face identity differs")
 if not _closed_write(REPORT,e) or not _closed_write(BUILD_REPORT,e):return _fail("native acceptance evidence report already exists or refused")
 var build_capture=load("res://tests/building_stream_host_capture.gd")
 var built:Dictionary=build_capture.write_draft(main,h,source_commit,REVIEW.profile(),{"LanternTown":true,"JadeValley":true,"HoneyBog":true})
 if not built.get("ok",false) or built.certificate.actual_native_host_verified!=false:return _fail("actual original building capture refused: "+str(built.get("reason")))
 var report_sha:=FileAccess.get_sha256(REPORT);var regions:Dictionary={}
 for owner in REVIEW.MODULES:
  var bind:Dictionary=ctx.bound_region_binding(owner);var module=load("res://scripts/world/"+String(REVIEW.MODULES[owner])+".gd")
  if bind.is_empty():return _fail("missing exact reviewed native source record")
  var paths:PackedStringArray=module.certified_artifacts(REVIEW.profile()) if owner=="fixed_high" else module.certified_artifacts()
  var inventory:Dictionary={}
  for rel in paths:inventory[rel]={"sha256":bind.artifacts[rel].sha256,"bytes":bind.artifacts[rel].bytes}
  regions[owner]={"schema":1,"source_commit":source_commit,"engine_hash":Engine.get_version_info().hash,"profile":REVIEW.profile(),"native_report_sha":report_sha,"native_owner_verified":false,"record_sha256":inventory["owner.res"].sha256,"artifact_paths":paths,"artifact_sha256":inventory}
 var active:Dictionary=main.world_stream_decision.config
 var low_active:Dictionary=active.lower_active.duplicate(true);var high_active:Dictionary=active.high_active.duplicate(true)
 for a in [low_active,high_active]:
  a.seats=[];a.pins=a.pins.filter(func(p):return p.get("registration_only",false))
  if not SPLIT.hash_ok(PREP._hash(a)):return _fail("actual selected value-only interest")
 var count:int=e.seat_count
 var scope={"supported_modes":["offline_fresh"],"unsupported_modes":["offline_continue","lan_host","lan_guest","unknown_checkpoint","sparse_local_roster","dynamic_local_roster"],"tested_seats":[count],"tested_mode_seats":{"offline_fresh":[count]},"tested_routes":routes.duplicate(true),"owner_registry":{"lower":survey_records.lower.source_sha,"high":survey_records.high.source_sha,"queen_hall":FileAccess.get_sha256(cave_path),"building_proxy_certificate":""},"checkpoint_registry_sha":FileAccess.get_sha256(REGISTRY),"split_payloads":payloads,"split_scatter_footprints":footprints,"split_dependencies":deps,"bound_region_contract":"typed_native_selected_regions_v1","bound_region_owners":regions}
 if not MODES.valid(scope):return _fail("actual source draft mode scope")
 var out={"schema":1,"actual_native_host_verified":false,"source_commit":source_commit,"engine_hash":Engine.get_version_info().hash,"profile":REVIEW.profile(),"host_contract":CONTRACT,"scope":scope,"lower_active":low_active,"high_active":high_active,"lower_draft_sha":survey_records.lower.file_sha,"high_draft_sha":survey_records.high.file_sha,"prepared_sha":FileAccess.get_sha256(READY),"lower_survey_digest":survey_records.lower.survey_digest,"high_survey_digest":survey_records.high.survey_digest,"prepared_fingerprint":prepared.identity.fingerprint,"native_report_sha":report_sha,"building_proxy_draft_sha":FileAccess.get_sha256(BUILD_DRAFT),"source_only":true}
 if FileAccess.file_exists(OUT) or not BAKE.pure(out):return _fail("existing source draft or non-value evidence")
 var r:=Resource.new();r.set_meta("world_stream_host_certificate",out)
 if ResourceSaver.save(r,OUT,ResourceSaver.FLAG_COMPRESS)!=OK:return _fail("native false draft write")
 return {"ok":true,"draft_sha256":FileAccess.get_sha256(OUT),"report_sha256":report_sha,"actual_native_host_verified":false}

static func tree_for(main:Node)->SceneTree:return main.get_tree()
