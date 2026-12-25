extends RefCounted
## Source-only identity capture from an actually attached Main/Level host.
## Never certifies an actual host automatically. Only writes a false-marked
## draft; independent final host acceptance must explicitly review the report,
## physical actor and portal assertions, source/profile, and captured evidence.
const BAKE=preload("res://scripts/buildings/assembly_bake.gd")
const STREAM=preload("res://scripts/world/building_stream_owner.gd")
const FINE=preload("res://scripts/visual/how_fine.gd")
const DRAFT:="user://building_stream_host_draft.res"
const REPORT:="user://building_stream_host_native_acceptance.log"
const CONTRACT:="physical_xyz_and_explicit_portal_destinations_v1"
const EXPECTED:={
 "LanternTown":["LanternInn","NoodleHouse","BoozeShop","DumplingShop","MilkBar","MusicShop","HatShop","WeedShop","GloveShop","CanalHouse","LanternMaker","HillHouse1","HillTeahouse","HillHouse2","HillHouse3"],
 "JadeValley":["HillHouse1","HillHouse2","LanternWorkshop","HillTeahouse","HillHouse3"],
 "HoneyBog":["ToadstoolTeahouse"]
}

static func _hex(value:Variant,length:int)->bool:
 if not value is String or value.length()!=length:return false
 for c in value:
  if not c in "0123456789abcdef":return false
 return true
static func _failure(reason:String)->Dictionary:return {"ok":false,"reason":reason}
static func _transform_ok(t:Transform3D)->bool:
 return t.origin.is_finite() and t.basis.x.is_finite() and t.basis.y.is_finite() and t.basis.z.is_finite() and t.basis.determinant()>0.0001
static func _profile_ok(profile:Dictionary,build_profile:Dictionary={})->bool:
 var version:=Engine.get_version_info()
 if not profile.has_all(["engine_hash","engine_string","game_version","os","arch","features","lite","plain","handheld"]):return false
 if profile.engine_hash!=version.hash or profile.engine_string!=version.string or profile.game_version!=str(ProjectSettings.get_setting("application/config/version","")) or profile.os!=OS.get_name() or not profile.arch is String or not OS.has_feature(profile.arch):return false
 if profile.lite!=FINE.lite or profile.plain!=FINE.plain_materials() or not profile.features is Array:return false
 if build_profile.is_empty():
  if int(profile.handheld)!=FINE.handheld:return false
 else:
  if profile.lite!=build_profile.get("lite") or profile.plain!=build_profile.get("plain") or profile.handheld!=build_profile.get("handheld"):return false
  if int(profile.handheld)!=FINE.handheld and (profile.plain or not OS.get_name() in ["Linux","Windows"] or not int(profile.handheld) in [-1,0] or not FINE.handheld in [-1,0]):return false
 for feature in profile.features:
  if not feature is String or not OS.has_feature(feature):return false
 return true

# The acceptance writer must close the report first. This captures the report
# byte SHA but does NOT itself decide whether its behavioral assertions passed.
# A report generated from a scoped region fixture is insufficient: actual
# Main, Level, and admitted actual host are required here.
static func capture(main:Node3D,host:Node,source_commit:String,profile:Dictionary,scope_flags:Dictionary)->Dictionary:
 if OS.has_feature("template") or not _hex(source_commit,40):return _failure("source_or_native_profile_mismatch")
 if not is_instance_valid(main) or not main.is_inside_tree() or main.get_script()==null or main.get_script().resource_path!="res://scripts/main.gd":return _failure("not_actual_main")
 var level:Variant=main.get("level")
 if not is_instance_valid(level) or not level is Node3D or not level.is_inside_tree() or level.get_script()==null or level.get_script().resource_path!="res://scripts/level.gd" or not main.is_ancestor_of(level):return _failure("not_actual_main_level")
 if not is_instance_valid(host) or not host.is_inside_tree() or not main.is_ancestor_of(host) or host.get_script()==null or host.get_script().resource_path!="res://scripts/world/world_stream_host_candidate.gd" or main.get("world_stream_host")!=host or host.get("admitted")!=true or int(host.get("checks"))<=0:return _failure("not_actual_admitted_host")
 var build_profile:Variant=host.get("build_profile")
 if not _profile_ok(profile,build_profile if build_profile is Dictionary else {}):return _failure("source_or_native_profile_mismatch")
 var source:=BAKE.source_context()
 if not _hex(source,64):return _failure("no_exact_building_source")
 if scope_flags.size()!=EXPECTED.size():return _failure("scope_flag_count")
 var expected:={}
 for region:String in EXPECTED:
  if not scope_flags.get(region,null) is bool:return _failure("scope_flag_type:"+region)
  if scope_flags[region]:
   for name_:String in EXPECTED[region]:expected[region+"/"+name_]=true
 if expected.is_empty():return _failure("empty_scope")
 var sha:=FileAccess.get_sha256(REPORT)
 if not _hex(sha,64):return _failure("actual_native_report_missing")
 var owners:={};var evidence:={};var resident_counts:={};var cold_counts:={}
 for n in main.get_tree().get_nodes_in_group("building_stream_owner"):
  if not level.is_ancestor_of(n):continue
  if not n is Node3D or n.get_script()==null or n.get_script().resource_path!="res://scripts/world/building_stream_owner.gd" or not n.is_inside_tree():return _failure("unexpected_stream_owner")
  var region:Node=n.get_parent()
  if not is_instance_valid(region) or not EXPECTED.has(str(region.name)) or not level.is_ancestor_of(region):return _failure("unexpected_region:"+str(n.name))
  var authentic:Node
  if str(region.name)=="LanternTown":authentic=level.get("town")
  else:
   var valley:Variant=level.get("valley")
   if not is_instance_valid(valley):return _failure("actual_valley_missing")
   authentic=valley.get("jade") if str(region.name)=="JadeValley" else valley.get("bog")
  if authentic!=region:return _failure("wrong_actual_region_owner:"+str(region.name))
  var id:=str(region.name)+"/"+str(n.name)
  if not expected.has(id) or owners.has(id):return _failure("unexpected_or_duplicate_owner:"+id)
  # The package's stable authored path is relative to the region's original
  # parent (Valley or Level), obtained from the actual scene tree. Preserve
  # additional full Level-relative path separately for independent QA review.
  var relative:=str(region.get_parent().get_path_to(n))
  var level_relative:=str(level.get_path_to(n))
  if relative!=id or relative.contains("..") or level_relative.contains(".."):return _failure("owner_path_mismatch:"+id)
  var key:Variant=n.get("_key");var order:Variant=n.get_meta("order",null);var original:Variant=n.get("_original_order")
  if not _hex(key,64) or not order is Dictionary or not BAKE.pure(order) or not original is Dictionary or STREAM._key_for(original)!=key:return _failure("owner_key_or_plan_mismatch:"+id)
  var transform_:Transform3D=n.global_transform
  if not _transform_ok(transform_):return _failure("owner_transform_mismatch:"+id)
  var count:int=int(n.get("_expected_shapes"));var bounds:Variant=n.get("_local_bounds")
  if count<=0 or not bounds is AABB or not STREAM._valid_bounds(bounds):return _failure("owner_bounds_or_shape_mismatch:"+id)
  var state:int=n.state();var status:Dictionary={}
  if n.resident():
   var body:StaticBody3D=n.body()
   if body==null or not body.is_inside_tree() or PhysicsServer3D.body_get_space(body.get_rid())!=n.get_world_3d().space or PhysicsServer3D.body_get_shape_count(body.get_rid())!=count or n.admissions()!=1 or n.fallback_used():return _failure("owner_native_body_or_pack_mismatch:"+id)
   resident_counts[str(region.name)]=int(resident_counts.get(str(region.name),0))+1
   status={"resident":true,"native_shapes":count,"admissions":n.admissions(),"fallback":n.fallback_used()}
  elif state==STREAM.State.PROXY:
   var far:MeshInstance3D=n.get_node_or_null("Far") as MeshInstance3D
   if far==null or far.mesh==null or n.has_node("Near") or n.has_node("Body") or n.admissions()!=0:return _failure("cold_owner_allocated_full_geometry:"+id)
   for child in n.get_children():
    if child.get_script()!=null and child.get_script().resource_path=="res://scripts/buildings/swing_door.gd":return _failure("cold_owner_allocated_door:"+id)
   cold_counts[str(region.name)]=int(cold_counts.get(str(region.name),0))+1
   status={"resident":false,"native_shapes":0,"admissions":0,"fallback":false}
  else:return _failure("owner_pending_or_blocked:"+id)
  owners[id]={"key":key,"relative_path":relative,"transform":transform_,"plan_sha":BAKE._digest(order)}
  status["level_relative_path"]=level_relative;status["bounds_local"]=bounds;status["expected_shapes"]=count;evidence[id]=status
 if owners.size()!=expected.size():return _failure("missing_expected_actual_owner")
 var cert:={"schema":1,"actual_native_host_verified":false,"source_commit":source_commit,"engine_hash":Engine.get_version_info().hash,"profile":profile.duplicate(true),"source":source,"scope_flags":scope_flags.duplicate(true),"owners":owners,"native_report_sha":sha,"host_contract":CONTRACT}
 var diagnostics:Variant=host.diagnostic() if host.has_method("diagnostic") else {}
 if not BAKE.pure(diagnostics):return _failure("host_diagnostics_not_value_only")
 return {"ok":true,"certificate":cert,"evidence":{"owners":evidence,"resident_counts":resident_counts,"cold_counts":cold_counts,"host_checks":int(host.get("checks")),"host_diagnostics":diagnostics,"runtime_profile":{"lite":FINE.lite,"plain":FINE.plain_materials(),"handheld":FINE.handheld},"note":"Identity capture only; final actor/portal/report review not an automatic certificate."}}

# Explicitly cannot write the certified file or set the true flag. The final
# package author must independently approve exact actual acceptance evidence.
static func write_draft(main:Node3D,host:Node,source_commit:String,profile:Dictionary,scope_flags:Dictionary)->Dictionary:
 var captured:=capture(main,host,source_commit,profile,scope_flags)
 if not captured.ok:return captured
 var resource:=Resource.new();resource.set_meta("building_proxy_host_certificate",captured.certificate);resource.set_meta("building_proxy_native_capture",captured.evidence)
 if ResourceSaver.save(resource,DRAFT,ResourceSaver.FLAG_COMPRESS)!=OK:return _failure("draft_write_failed")
 captured["draft_path"]=DRAFT
 return captured
