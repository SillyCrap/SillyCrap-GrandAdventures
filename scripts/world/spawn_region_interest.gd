extends RefCounted
## Startup construction interest uses selected actual seat positions,
## not the title camera. Horizontal and vertical bounds are independent.
## Unknown save/mode is refused rather than guessing a physical return.
## A mobile ordinary Continue may defer only the distant optional authored
## regions from exact read-only saved centers; this is construction interest,
## never authority to stream/certify or alter the actual checkpoint spawn.
const FLAG:="--experimental-spawn-local-harbors" # legacy source QA only
const REFERENCE_FLAG:="--full-world-startup-reference"
const QA_FLAG:="--spawn-local-production-qa"
const PORT_SITES:=["west_switchback_dock","bear_wharf","bear_watch_terrace"]
const DEFERRED_SITES:=["west_switchback_dock","bear_wharf","bear_watch_terrace","three_lantern_city","cloud_dock","medusa_shrine","east_terraces","glacier_overlook"]

static func production_enabled(args:PackedStringArray,exported:bool,interactive:bool)->bool:
 if "--no-thread" in args or REFERENCE_FLAG in args:return false
 return exported or interactive or QA_FLAG in args or FLAG in args

# A compiled package must identify each deferred group by exact original
# native registry key. The old complete-world certificate remains intact.
static func certified_site_keys(registry:Dictionary)->Dictionary:
 var sites=registry.get("deferred_harbor_site_keys",{})
 if not sites is Dictionary or sites.size()!=DEFERRED_SITES.size():return {}
 var keys:=[]
 for site in DEFERRED_SITES:
  var key=sites.get(site)
  if not key is Vector3i or key in keys or not registry.get("pads",{}).has(key):return {}
  keys.append(key)
 return sites
const HORIZONTAL_LEAD:=105.
const VERTICAL_LEAD:=48.
# A missing native survey never silently changes or relocates a save. The
# exact affected bytes can be retried via the pre-existing complete path in
# this session; another save still receives ordinary local construction.
static var _retry_complete:Dictionary={}
static var retry_notice:=""
const PORT_ANCHORS:=[
 [Vector3(55.,32.,-58.),Vector3(147.10,33.333,-72.12),Vector3(297.,37.31,-102.4)],
 [Vector3(-198.,84.,-500.),Vector3(-204.,84.,-500.)],
 [Vector3(-168.5,172.84,-908.6),Vector3(-157.,225.,-911.45)],
 [Vector3(0.,192.,-925.),Vector3(65.,205.,-966.),Vector3(-47.475,192.67,-945.237)]
]
static func select(decision:Dictionary,request:Dictionary,enabled:bool,game=null,ordinary_mobile_continue:=false)->Dictionary:
 if not enabled:return {}
 var points:=PackedVector3Array()
 var fresh_local:=false
 var source_canyon_local:=false
 var certified_canyon:RefCounted=null
 if decision.get("stream",false):
  for row in decision.get("positions",[]):
   if not row is Dictionary or not row.get("at") is Vector3 or not row.at.is_finite():return {}
   points.append(row.at)
  var companion:Dictionary=decision.get("companion",{})
  if not companion.is_empty():
   if not companion.get("at") is Vector3 or not companion.at.is_finite():return {}
   points.append(companion.at)
  # The old signed-stream selector intentionally did not grant the
  # ordinary Canyon's additional omitted checkpoint groups. Only this
  # explicit source-only native review may prove the same locality from
  # the real selected title request / original surveyed recovery pads.
  var source:Dictionary=decision.get("config",{})
  var mode:String=decision.get("mode","")
  var permit:RefCounted=source.get("verified_package")
  if OS.has_feature("template") and permit!=null and permit.get_script()!=null and permit.get_script().resource_path=="res://scripts/world/verified_world_stream_package.gd":
   var native_points:Array=permit.canyon_certified_points()
   if not native_points.is_empty():
    points=PackedVector3Array(native_points);certified_canyon=permit
  if OS.is_debug_build() and not OS.has_feature("template") and "--qa-bound-world-main" in OS.get_cmdline_user_args() and "--qa-cold-existing-canyon" in OS.get_cmdline_user_args() and source.get("bound_source_qa",false)==true and source.get("verified_package")==null and mode in ["offline_fresh","offline_continue"] and decision.get("arrival_mode",mode)==mode and request.get("kind","")=="adventure" and request.get("data",{}).get("host")==false and request.get("data",{}).get("fresh")== (mode=="offline_fresh"):
   var q:=source.duplicate(true)
   q["bound_actual_arrival"]=mode;q["bound_actual_mode"]=mode;q["bound_actual_slot"]=decision.get("slot_id","");q["bound_actual_save_sha"]=decision.get("save_sha256","")
   var original:Dictionary=load("res://scripts/world/bound_named_checkpoint_qa.gd").saved_interest(q,q.get("bound_inventory",{}))
   if original.get("ok",false):
    source_canyon_local=true
    for at:Vector3 in original.points:
     if not points.has(at):points.append(at)
 elif request.get("kind","")=="adventure" and request.get("data",{}).get("fresh",false) and not request.get("data",{}).get("host",false):
  # Authentic fresh-game home source, not a guessed player save location.
  points.append(load("res://scripts/world/stump_home.gd").FIRE)
  fresh_local=true
 elif ordinary_mobile_continue:
  return ordinary_continue_interest(request,game)
 if points.is_empty():return {}
 var result:Dictionary={"schema":1,"points":points,"fresh_local":fresh_local}
 if source_canyon_local:result["source_canyon_local"]=true
 if certified_canyon!=null:result["canyon_certified_permit"]=certified_canyon
 return result

# The ordinary Android fallback was eagerly assembling every unrelated
# harbor/dock/farm/city for a Continue while New deferred them. Inspect all
# stored recovery centers, even seats not yet reconnected: Game.join may
# resume any numbered seat later. Never derive a new save or move one.
static func ordinary_continue_interest(request:Dictionary,game)->Dictionary:
 if request.get("kind")!="adventure" or not request.get("data") is Dictionary:return {}
 var data:Dictionary=request.data
 if data.get("fresh")!=false or not data.get("fresh") is bool:return {}
 if data.get("host")!=false or not data.get("host") is bool:return {}
 var id:Variant=data.get("slot_id")
 if not id is String or id!=SaveGame.active_slot() or not is_instance_valid(game):return {}
 var devices:Variant=data.get("devices")
 if not devices is Array or devices.is_empty() or devices.size()>5:return {}
 var seen:Dictionary={}
 for device:Variant in devices:
  if not device is int or device < -2:return {}
  if device==-2:continue
  if seen.has(device):return {}
  seen[device]=true
 if devices[0]==-2:return {}
 # Use the exact same migration/record reader as a real selected Continue.
 # Five numbered return positions are useful even when currently solo.
 var preview:Dictionary=load("res://scripts/world/save_arrival_preview.gd").selected(id,[1,2,3,4,5],game)
 if not preview.get("ok",false):return {}
 if _retry_complete.get(id)==preview.save_sha256:return {}
 var centers:=PackedVector3Array()
 for row:Dictionary in preview.rows:
  var center:Vector3=row.checkpoint_center
  if not center.is_finite():return {}
  if not centers.has(center):centers.append(center)
 if centers.is_empty():return {}
 var points:=centers.duplicate()
 # The existing unowned companion returns slightly beside P1, not at
 # an invented checkpoint. Preserve construction interest on that side.
 points.append(preview.rows[0].checkpoint_center+Vector3(-1.5,.5,1.98))
 if points.is_empty():return {}
 return {"schema":1,"points":points,"centers":centers,"ordinary_continue":true,"slot_id":id,"save_sha256":preview.save_sha256}

# The selected file must still be the same when the complete native
# checkpoint survey and actual save restore follow construction. This is
# not a general save-write API and never modifies the source record.
static func ordinary_still_selected(interest:Dictionary)->bool:
 if not interest.get("ordinary_continue",false):return true
 var id:Variant=interest.get("slot_id")
 if not id is String or id!=SaveGame.active_slot():return false
 var path:String
 if id==SaveGame.LEGACY_SLOT:path=SaveGame.SAVE
 elif SaveGame._valid_id(id):path=SaveGame._slot_path(id)
 else:return false
 var before:Variant=interest.get("save_sha256")
 return before is String and not before.is_empty() and FileAccess.get_sha256(path)==before

# Once the original native world finishes its normal checkpoint survey,
# every center used to omit distant geometry must have its actual pads
# registered. Existing migrated aliases are trusted only through that
# registry, not through a guessed distance/position. No gameplay state or
# save is loaded before this test.
static func ordinary_pads_ready(interest:Dictionary,game)->bool:
 if not interest.get("ordinary_continue",false):return true
 if not is_instance_valid(game):return false
 var centers:Variant=interest.get("centers")
 var registry:Variant=game.get("_checkpoint_site_pads")
 if not centers is PackedVector3Array or centers.is_empty() or not registry is Dictionary:return false
 for center:Vector3 in centers:
  if not center.is_finite():return false
  var pads:Variant=registry.get(Vector3i((center*10.).round()))
  if not pads is PackedVector3Array or pads.size()!=game.CHECKPOINT_PADS.size():return false
  for pad:Vector3 in pads:
   if not pad.is_finite():return false
 return true

static func retry_on_complete_world(interest:Dictionary)->void:
 if not ordinary_still_selected(interest) or not interest.get("ordinary_continue",false):return
 _retry_complete[interest.slot_id]=interest.save_sha256
 retry_notice="A saved checkpoint needs the complete world. Select the same adventure again; its save is unchanged."

static func required(points:PackedVector3Array)->Array[int]:
 var result:Array[int]=[]
 for port in PORT_ANCHORS.size():
  for pos in points:
   if not pos.is_finite():continue
   var near:=false
   for anchor:Vector3 in PORT_ANCHORS[port]:
    if absf(pos.y-anchor.y)<=VERTICAL_LEAD and Vector2(pos.x-anchor.x,pos.z-anchor.z).length()<=HORIZONTAL_LEAD:
     near=true;break
   if near:
    result.append(port)
    break
 return result
