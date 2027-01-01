extends RefCounted
## Source-only, explicit typed native observation review. There is no
## is_verified_for_stream() and this object is never a verified_package.
## The current original source, profile and artifacts are matched exactly.
const FLAG="--qa-native-typed-owner-review"
const ROOT="user://bound-region-author/"
const INPUT="user://native-bound-owner-review-inventory.res"
const SPLIT=preload("res://scripts/land/slope_split_reader.gd")
const PREP=preload("res://scripts/land/high_prepared_generation.gd")
const FINE=preload("res://scripts/visual/how_fine.gd")
const BAKE=preload("res://scripts/buildings/assembly_bake.gd")
const MODULES={"named_checkpoints":"bound_named_checkpoint_qa","bowl":"bound_bowl_append_cold_qa","bog":"bound_bog_owner_qa","jade":"bound_jade_owner_qa","fixed_high":"bound_fixed_land_qa","highlake":"bound_highlake_owner_qa","mine":"bound_mine_owner_qa"}
var _ready:=false
var _profile:Dictionary={}
var _regions:Dictionary={}
var _selection:Dictionary={}
var _registry:Dictionary={}
var _base:Dictionary={}
var _split:Dictionary={}
static func requested()->bool:
 return OS.is_debug_build() and not OS.has_feature("template") and FLAG in OS.get_cmdline_user_args() and "--qa-bound-world-main" in OS.get_cmdline_user_args()
static func profile()->Dictionary:
 return {"engine_hash":Engine.get_version_info().hash,"engine_string":Engine.get_version_info().string,"os":OS.get_name(),"arch":"x86_64" if OS.has_feature("x86_64") else "arm64","features":[],"game_version":str(ProjectSettings.get_setting("application/config/version","")),"lite":FINE.lite,"plain":FINE.plain_materials(),"handheld":FINE.handheld}
static func _source_files(path:String,out:Dictionary)->bool:
 var d:=DirAccess.open(path)
 if d==null:return false
 var dirs:=d.get_directories();dirs.sort()
 for child in dirs:
  if not child.begins_with(".") and not _source_files(path.path_join(child),out):return false
 var files:=d.get_files();files.sort()
 for file in files:
  if not file.ends_with(".gd") and not file.ends_with(".gdshader") and not file.ends_with(".gdshaderinc"):continue
  var p:=path.path_join(file);var sha:=FileAccess.get_sha256(p)
  if not SPLIT.hash_ok(sha):return false
  out[p]=sha
 return true
static func source_identity()->Dictionary:
 if OS.has_feature("template"):return {}
 var out:Dictionary={}
 for folder in ["res://scripts","res://shaders"]:
  if not _source_files(folder,out):return {}
 return out
func open(config:Dictionary,decision:Dictionary,registry:Dictionary,game:Node)->bool:
 if not requested() or _ready or config.get("verified_package")!=null or config.get("bound_source_qa")!=true or not decision.get("stream",false) or not decision.get("mode") in ["offline_fresh","offline_continue","lan_host","lan_guest"]:
  print("NATIVE REVIEW REFUSAL source review admission guard 2")
  return false
 var input:Resource=ResourceLoader.load(INPUT,"Resource",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
 if input==null or input.get_script()!=null or input.get_meta_list().size()!=1 or not input.has_meta("native_review_inventory"):
  print("NATIVE REVIEW REFUSAL source review admission guard 4")
  return false
 var inventory:Variant=input.get_meta("native_review_inventory")
 if not inventory is Dictionary or inventory.size()!=6 or inventory.get("schema")!=1 or inventory.get("actual_native_host_verified")!=false or not inventory.get("source_commit") is String or inventory.source_commit.length()!=40 or not inventory.source_commit.is_valid_hex_number(false) or inventory.get("profile")!=profile() or inventory.get("source_files")!=source_identity():
  print("NATIVE REVIEW REFUSAL source review admission guard 6")
  return false
 if not inventory.get("owners") is Dictionary or inventory.owners.size()!=MODULES.size() or not inventory.owners.has_all(MODULES.keys()):
  print("NATIVE REVIEW REFUSAL source review admission guard 7")
  return false
 if registry.get("actual_native_host_verified")!=false or registry.get("source_commit")!=inventory.source_commit or registry.get("engine_hash")!=Engine.get_version_info().hash or not registry.get("pads") is Dictionary or not registry.get("owners") is Dictionary:
  print("NATIVE REVIEW REFUSAL source review admission guard 8")
  return false
 var supplied:Dictionary=config.get("bound_inventory",{})
 for owner in ["lower","high"]:
  if not supplied.has(owner) or supplied[owner].get("actual_native_host_verified")!=false:
   print("NATIVE REVIEW REFUSAL source review admission guard 11")
   return false
  var record:Dictionary=supplied[owner].record
  _split[owner]={"record":record.duplicate(true),"dependency":{"source_sha":record.source_sha}}
 for owner in MODULES:
  var module=load("res://scripts/world/"+String(MODULES[owner])+".gd")
  if module==null or not module.has_method("certified_artifacts") or not module.has_method("certified_record_ok"):
   print("NATIVE REVIEW REFUSAL source review admission guard 16")
   return false
  var paths:PackedStringArray=module.certified_artifacts(inventory.profile) if owner=="fixed_high" else module.certified_artifacts()
  var rows:Variant=inventory.owners[owner]
  if not rows is Dictionary or rows.size()!=paths.size() or not rows.has_all(Array(paths)) or not "owner.res" in paths:
   print("NATIVE REVIEW REFUSAL source review admission guard 19")
   return false
  var artifacts:Dictionary={}
  for rel in paths:
   if rel.is_empty() or rel.begins_with("/") or rel.contains("..") or rel.contains("\\") or rel.contains(":"):
    print("NATIVE REVIEW REFUSAL source review admission guard 22")
    return false
   var p:String=ROOT+String(owner)+"/"+rel
   var row:Variant=rows[rel]
   if not row is Dictionary or row.size()!=2 or not row.get("bytes") is int or row.bytes<=0 or SPLIT.file_size(p)!=row.bytes or not SPLIT.hash_ok(row.get("sha256")) or FileAccess.get_sha256(p)!=row.sha256:
    print("NATIVE REVIEW REFUSAL source review admission guard 25")
    return false
   artifacts[rel]={"path":p,"bytes":row.bytes,"sha256":row.sha256}
  var r:Resource=ResourceLoader.load(artifacts["owner.res"].path,"Resource",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
  if r==null or r.get_script()!=null or r.get_meta_list().size()!=1 or not r.has_meta("native_owner_record"):
   print("NATIVE REVIEW REFUSAL source review admission guard 28")
   return false
  var data:Variant=r.get_meta("native_owner_record")
  if not data is Dictionary or not BAKE.pure(data) or not module.certified_record_ok(data):
   print("NATIVE REVIEW REFUSAL source review admission guard 30")
   return false
  _regions[owner]={"record":data,"artifacts":artifacts,"observation_only":true}
 var sel:Dictionary={"mode":decision.mode,"arrival_mode":decision.arrival_mode,"positions":decision.positions.duplicate(true),"companion":decision.companion.duplicate(true),"seats":decision.seats.duplicate(),"active":{"lower":config.lower_active.duplicate(true),"high":config.high_active.duplicate(true)},"durable_complete":decision.arrival_mode=="offline_fresh","durable_points":[],"durable_keys":[],"pending_bear":false,"opening_pending_ok":decision.arrival_mode=="offline_fresh"}
 if decision.arrival_mode=="offline_continue":
  var save=load("res://scripts/save_game.gd")
  var view:Dictionary=load("res://scripts/world/save_arrival_preview.gd").selected(decision.slot_id,[1,2,3,4,5],game,Vector3.INF,registry.pads)
  if view.get("ok",false) and view.get("all_have_survey",false) and view.get("save_sha256")==decision.save_sha256:
   for row in view.rows:sel.durable_keys.append(row.center_key);sel.durable_points.append(row.pad_candidate)
   sel.durable_complete=view.rows.size()==5
  var p:Variant=save._slot_record(decision.slot_id).get("progress",{})
  var bear:Variant=p.get("checkpoint_bear",{}) if p is Dictionary else null
  sel.pending_bear=not bear is Dictionary or not bear.get("pending",[]).is_empty() or not bear.get("proposed_slots",[]).is_empty() or int(bear.get("retry_slot",0))>0
  var opening:Variant=p.get("opening_chapter") if p is Dictionary else null
  sel.opening_pending_ok=sel.durable_complete and opening is Dictionary and opening.get("version")==1 and opening.get("stage")=="initial_ambush" and opening.get("route_leg")==0 and opening.get("early_cave_seen",false)==false
 _profile=inventory.profile.duplicate(true);_registry=registry.duplicate(true);_selection=sel
 _base={"building_options":config.get("building_options",{}).duplicate(true)}
 _ready=true
 return true
func review_allowed()->bool:return requested() and _ready and _profile==profile()
func bound_region_binding(owner:String)->Dictionary:return _regions.get(owner,{}).duplicate(true) if review_allowed() else {}
func valid_bound_region_runtime(owner:String)->bool:return review_allowed() and _regions.has(owner)
func valid_bound_region_record(owner:String,record:Dictionary)->bool:return valid_bound_region_runtime(owner) and _regions[owner].record==record
func bound_region_selection()->Dictionary:return _selection.duplicate(true) if review_allowed() else {}
func bound_split_owner_binding(owner:String)->Dictionary:return _split.get(owner,{}).duplicate(true) if review_allowed() else {}
func registry()->Dictionary:return _registry.duplicate(true) if review_allowed() else {}
func base_config()->Dictionary:return _base.duplicate(true) if review_allowed() else {}
func building_source()->String:return BAKE.source_context() if review_allowed() else ""
# Source review checks only this actual selected role/count, never a
# certificate for any other mode, seat or target platform.
func permits_mode(mode:String,seats:int)->bool:return review_allowed() and _selection.mode==mode and _selection.seats.size()==seats
