extends RefCounted
## Copy only the exact closed regional inventory already attested by the
## independently reviewed, genuine native host source certificate. The
## author never changes an observation's flags, creates native evidence,
## signs a package or accepts mutable runtime user data.
const PREP=preload("res://scripts/land/high_prepared_generation.gd")
const SPLIT=preload("res://scripts/land/slope_split_reader.gd")
const BAKE=preload("res://scripts/buildings/assembly_bake.gd")
const ROOT="user://bound-region-author/"
const REPORT="user://world_stream_host_native_acceptance.log"
const MODULES={"named_checkpoints":"bound_named_checkpoint_qa","bowl":"bound_bowl_append_cold_qa","bog":"bound_bog_owner_qa","jade":"bound_jade_owner_qa","fixed_high":"bound_fixed_land_qa","highlake":"bound_highlake_owner_qa","mine":"bound_mine_owner_qa"}
static func add_to_manifest(manifest:Dictionary,stage:String,copy_exact:Callable,c:Dictionary)->Dictionary:
 if OS.has_feature("template") or not copy_exact.is_valid() or not manifest.get("artifacts") is Dictionary or not manifest.get("profile") is Dictionary:return {}
 if c.get("schema")!=1 or c.get("actual_native_host_verified")!=true or c.get("source_commit")!=manifest.get("source_commit") or not SPLIT.hash_ok(c.get("native_report_sha")) or FileAccess.get_sha256(REPORT)!=c.native_report_sha or c.get("profile")!=manifest.profile or c.get("engine_hash")!=Engine.get_version_info().hash:return {}
 if c.get("scope",{}).get("bound_region_contract")!="typed_native_selected_regions_v1":return {}
 var scope:Variant=c.get("scope",{}).get("bound_region_owners")
 if not scope is Dictionary or scope.size()!=MODULES.size() or not scope.has_all(MODULES.keys()):return {}
 var expected:Dictionary={}
 for owner in MODULES:
  var module=load("res://scripts/world/"+String(MODULES[owner])+".gd")
  if module==null or not module.has_method("certified_artifacts") or not module.has_method("certified_record_ok"):return {}
  var paths:PackedStringArray=module.certified_artifacts(c.profile) if owner=="fixed_high" else module.certified_artifacts()
  if paths.is_empty() or not "owner.res" in paths:return {}
  var a:Variant=scope[owner]
  if not a is Dictionary or a.size()!=9 or not a.has_all(["schema","source_commit","engine_hash","profile","native_report_sha","native_owner_verified","record_sha256","artifact_paths","artifact_sha256"]):return {}
  if a.schema!=1 or a.source_commit!=c.source_commit or a.engine_hash!=c.engine_hash or a.profile!=c.profile or a.native_report_sha!=c.native_report_sha or a.native_owner_verified!=true:return {}
  if not a.artifact_paths is PackedStringArray or a.artifact_paths!=paths or not a.artifact_sha256 is Dictionary or a.artifact_sha256.size()!=paths.size() or not a.artifact_sha256.has_all(Array(paths)):return {}
  var region_record:Dictionary={}
  for path in paths:
   if path.is_empty() or path.begins_with("/") or path.contains("..") or path.contains("\\") or path.contains(":"):return {}
   var rel:String="region_owners/"+String(owner)+"/"+path
   var source:String=ROOT+String(owner)+"/"+path
   var native:Variant=a.artifact_sha256[path]
   if expected.has(rel) or manifest.artifacts.has(rel) or not native is Dictionary or native.size()!=2 or not native.get("bytes") is int or native.bytes<=0 or not SPLIT.hash_ok(native.get("sha256")) or FileAccess.get_sha256(source)!=native.sha256 or SPLIT.file_size(source)!=native.bytes:return {}
   if path=="owner.res":
    if a.record_sha256!=native.sha256:return {}
    var r:Resource=ResourceLoader.load(source,"Resource",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
    if r==null or r.get_script()!=null or (r.get_meta_list().size()!=1 or not r.has_meta("native_owner_record")) or not ResourceLoader.get_dependencies(source).is_empty():return {}
    var row:Variant=r.get_meta("native_owner_record")
    if not row is Dictionary or not BAKE.pure(row) or not module.certified_record_ok(row):return {}
    region_record=row
   elif path in ["near_wall.scn","near_houses.res","near_town.res"]:
    var payload:Resource=ResourceLoader.load(source,"",ResourceLoader.CACHE_MODE_IGNORE)
    var near=load("res://scripts/world/native_lowland_near_binding.gd")
    if not near.author_shape_ok(owner,path,payload,region_record,c.profile):return {}
   elif path.ends_with(".scn"):
    if not ResourceLoader.exists(source,"PackedScene"):return {}
   expected[rel]={"info":native.duplicate(true),"source":source}
 for rel in manifest.artifacts:
  if rel is String and rel.begins_with("region_owners/"):return {}
 var all:=expected.keys();all.sort()
 for rel in all:
  var row:Dictionary=expected[rel]
  if not copy_exact.call(row.source,stage,rel,manifest) or manifest.artifacts.get(rel)!=row.info:return {}
 return {"schema":1,"scope_digest":PREP._hash(scope),"artifacts":all.size(),"source_author_only":true}
