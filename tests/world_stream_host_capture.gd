extends RefCounted
## Actual source Main host identity capture only. This never promotes a
## terrain or building certificate. The operator must independently review
## exact final-source same-platform native logs, scope and package smoke.
const PREP=preload("res://scripts/land/high_prepared_generation.gd")
const LOW="user://lower-actual-authoring.draft.res"
const HIGH="user://high-actual-authoring.draft.res"
const READY="user://high-prepared-audit.prepared-draft.res"
const CAVE="user://queen_cave_stream_exact.res"
const REGISTRY="user://world_stream_checkpoint_registry.draft.res"
const BUILDING="user://building_stream_host_draft.res"
const REPORT="user://world_stream_host_native_acceptance.log"
const OUT="user://world_stream_host_draft.res"
const CONTRACT="physical_xyz_terrain_scatter_transport_and_checkpoint_v1"

static func fail(reason:String)->Dictionary:return {"ok":false,"reason":reason}
static func _hex(s:Variant,n:int)->bool:
 if not s is String or s.length()!=n:return false
 for c in s:
  if not c in "0123456789abcdef":return false
 return true

static func _native_draft(path:String,source:String,cells:int,cut:bool)->Dictionary:
 var r=ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE)
 if not is_instance_valid(r):return {}
 var p:Variant=r.get_meta("plan",{});var s:Variant=r.get_meta("survey",{})
 if not p is Dictionary or not s is Dictionary or p.get("native_route_certificate",true) or p.get("admission_owner_verified",true) or p.get("source_sha")!=FileAccess.get_sha256(source) or s.get("runtime_geometry_mutated")!=cut:return {}
 if not p.get("grid_keys") is PackedStringArray or p.grid_keys.size()!=cells or not s.get("rows") is Array or s.rows.size()!=cells or not s.get("missing_probes") is PackedStringArray or not s.get("unassigned") is Dictionary:return {}
 return {"source_sha":p.source_sha,"file_sha":FileAccess.get_sha256(path),"survey_digest":PREP._hash([p,s.rows,s.missing_probes,s.unassigned,s.runtime_geometry_mutated])}

static func write_draft(main:Node3D,source_commit:String,profile:Dictionary,observed_routes:Array)->Dictionary:
 if OS.has_feature("template") or not _hex(source_commit,40) or not is_instance_valid(main) or main.get_script()==null or main.get_script().resource_path!="res://scripts/main.gd":return fail("not exact native source Main")
 var h=main.get("world_stream_host")
 if not is_instance_valid(h) or not h.admitted or h.runtimes.size()!=2 or h.building_owners.size()!=21 or h.cave_owners.size()!=1 or main.level.campfires.size()!=load("res://scripts/checkpoint_bear.gd").registered_ids().size():return fail("not actual all-owner admitted Main")
 if not main.world_stream_decision.get("stream",false) or main.players.is_empty() or h.lower_seen<=0 or h.high_seen<=0:return fail("no actual selected world route evidence")
 if profile.get("engine_hash")!=Engine.get_version_info().hash or profile.get("os")!=OS.get_name() or profile.get("lite")!=h.build_profile.lite or profile.get("plain")!=h.build_profile.plain or profile.get("handheld")!=h.build_profile.handheld:return fail("build source profile mismatch")
 for fire in main.level.campfires:
  if fire.seat_pads.size()!=5:return fail("missing original native checkpoint pads")
 var low:=_native_draft(LOW,"res://assets/land/lower_slopes.res",129,false)
 var high:=_native_draft(HIGH,PREP.SOURCE,343,true)
 if low.is_empty() or high.is_empty():return fail("original raw survey mismatch")
 var prepared=ResourceLoader.load(READY,"",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
 if not PREP.verify_draft(prepared):return fail("exact prepared native generation mismatch")
 var meta:Dictionary=prepared.get_meta(PREP.META)
 if PREP.components(main.level.high.rock)!=meta.components:return fail("live high original prepared geometry differs")
 var registry=ResourceLoader.load(REGISTRY,"",ResourceLoader.CACHE_MODE_IGNORE)
 var buildings=ResourceLoader.load(BUILDING,"",ResourceLoader.CACHE_MODE_IGNORE)
 if registry==null or buildings==null:return fail("missing actual owner registry drafts")
 var r:Dictionary=registry.get_meta("checkpoint_registry_v1",{})
 var b:Dictionary=buildings.get_meta("building_proxy_host_certificate",{})
 if r.get("actual_native_host_verified",true) or b.get("actual_native_host_verified",true) or r.get("source_commit")!=source_commit or b.get("source_commit")!=source_commit or b.get("profile")!=profile or b.get("owners",{}).size()!=21:return fail("draft identity or scope mismatch")
 var config:Dictionary=main.world_stream_decision.config
 var lower_active:Dictionary=config.lower_active.duplicate(true)
 var high_active:Dictionary=config.high_active.duplicate(true)
 # Certificate template may not retain the previous selected companion's
 # per-adventure pins. The next real selection supplies its own.
 for active in [lower_active,high_active]:
  active.seats=[]
  active.pins=active.pins.filter(func(p):return p.get("registration_only",false))
  if PREP._hash(active).is_empty():return fail("non value-only selection configuration")
 var report_sha:=FileAccess.get_sha256(REPORT)
 if not _hex(report_sha,64) or observed_routes.is_empty():return fail("missing exact closed native acceptance report")
 for item in observed_routes:
  if not item is String or item.is_empty():return fail("invalid actual scope labels")
 var mode:String=main.world_stream_decision.mode
 var local_count:int=main.world_stream_decision.get("seats",[]).size()
 if local_count<1 or local_count>5:return fail("invalid actual title local count")
 var pairs:Array=[]
 var net=main.get("net")
 if mode=="lan_host":
  if net==null or net.mode!=NetCoop.Mode.HOST:return fail("no real authenticated LAN host")
  var actual_local:=0;var actual_remote:=0
  for pl in main.players:
   if pl.leaving:return fail("leaving actor not an accepted roster")
   if not pl.remote:actual_local+=1;continue
   if not net.quest_remote_owner(pl.slot,pl.pet):return fail("remote seat has no peer authority")
   var connected:=false
   for peer in net.guests:
    if net.guests[peer].slot==pl.slot and peer in main.multiplayer.get_peers():connected=true
   if not connected:return fail("remote seat is not connected")
   actual_remote+=1
  if actual_local!=local_count or actual_local+actual_remote>5:return fail("actual connected roster mismatch")
  pairs=[[actual_local,actual_local+actual_remote]]
 elif mode=="lan_guest":
  if net==null or not net.is_guest() or local_count!=1 or net.my_slot<=0:return fail("no actual authenticated guest seat")
 elif main.players.size()!=local_count:return fail("offline roster does not match title")
 var matrix:={}
 matrix[mode]=[local_count]
 var unsupported=["lan_host","lan_guest","unknown_checkpoint","sparse_local_roster","dynamic_local_roster"]
 unsupported.erase(mode)
 var scope={"tested_mode_seats":matrix,"supported_modes":[mode],"unsupported_modes":unsupported,"tested_seats":[local_count],"tested_routes":observed_routes.duplicate(),"owner_registry":{"lower":low.source_sha,"high":high.source_sha,"queen_hall":FileAccess.get_sha256("user://queen_cave_mobile_stream_exact.res" if h.build_profile.lite else CAVE),"building_proxy_certificate":""},"checkpoint_registry_sha":FileAccess.get_sha256(REGISTRY)}
 if not pairs.is_empty():scope["tested_lan_host_rosters"]=pairs
 var draft:={"schema":1,"actual_native_host_verified":false,"source_commit":source_commit,"engine_hash":Engine.get_version_info().hash,"profile":profile.duplicate(true),"host_contract":CONTRACT,
  "scope":scope,"lower_active":lower_active,"high_active":high_active,"lower_draft_sha":low.file_sha,"high_draft_sha":high.file_sha,"prepared_sha":FileAccess.get_sha256(READY),
  "lower_survey_digest":low.survey_digest,"high_survey_digest":high.survey_digest,"prepared_fingerprint":meta.identity.fingerprint,"native_report_sha":report_sha,
  "building_proxy_draft_sha":FileAccess.get_sha256(BUILDING),"native_host_diagnostic":h.diagnostic(),"note":"False source draft only; exact final-source independent review, supported mode union, approved building certificate digest and compiled template proof still required."}
 var resource:=Resource.new();resource.set_meta("world_stream_host_certificate",draft);resource.set_meta("native_source_profile_evidence",{"build":h.build_profile,"runtime_lite":preload("res://scripts/visual/how_fine.gd").lite,"runtime_plain":preload("res://scripts/visual/how_fine.gd").plain_materials(),"runtime_handheld":preload("res://scripts/visual/how_fine.gd").handheld})
 if ResourceSaver.save(resource,OUT,ResourceSaver.FLAG_COMPRESS)!=OK:return fail("false draft write failed")
 return {"ok":true,"path":OUT,"sha256":FileAccess.get_sha256(OUT),"scope":scope,"prepared_fingerprint":meta.identity.fingerprint,"note":"Not a certificate."}
