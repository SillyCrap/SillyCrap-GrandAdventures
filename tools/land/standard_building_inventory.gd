extends RefCounted
## Source-only exact observed standard assembly inventory. This is a
## false-marked native writer record, never package or host authority.
const PATH="user://standard_building_inventory.draft.res"
const TAG="standard_building_inventory_v1"
const ROOT="user://building_assembly_bakes_v3/"
const BAKE=preload("res://scripts/buildings/assembly_bake.gd")
const SPLIT=preload("res://scripts/land/slope_split_reader.gd")
static func metadata_ok(row:Dictionary,profile:Dictionary,building_source:String)->bool:
 if row.size()!=5 or row.get("schema")!=1 or row.get("actual_native_host_verified")!=false or row.get("building_source")!=building_source or not SPLIT.hash_ok(building_source):return false
 var expected={"lite":profile.get("lite"),"plain":profile.get("plain"),"handheld":profile.get("handheld")}
 if not expected.lite is bool or not expected.plain is bool or not expected.handheld is int or row.get("profile")!=expected:return false
 if not row.get("packs") is Dictionary or row.packs.is_empty():return false
 for key in row.packs:
  var info:Variant=row.packs[key]
  if not SPLIT.hash_ok(key) or not info is Dictionary or info.size()!=2 or not SPLIT.hash_ok(info.get("sha256")) or not info.get("bytes") is int or info.bytes<=0:return false
 return BAKE.pure(row)
static func artifact_set_ok(row:Dictionary,artifacts:Dictionary)->bool:
 var observed:Dictionary={}
 for path in artifacts:
  if not path is String:return false
  if not path.begins_with("buildings/"):continue
  var key:String=path.trim_prefix("buildings/").trim_suffix(".res")
  if not path=="buildings/"+key+".res" or not SPLIT.hash_ok(key) or observed.has(key):return false
  observed[key]=artifacts[path]
 return observed==row.packs
static func load_exact(profile:Dictionary,building_source:String)->Dictionary:
 if OS.has_feature("template"):return {}
 var r:Resource=ResourceLoader.load(PATH,"Resource",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
 if r==null or r.get_script()!=null or r.get_meta_list().size()!=1 or not r.has_meta(TAG):return {}
 var row:Variant=r.get_meta(TAG)
 if not row is Dictionary or not metadata_ok(row,profile,building_source):return {}
 var observed:Dictionary={}
 for file in DirAccess.get_files_at(ROOT):
  if not file.ends_with(".res"):continue
  var key:String=file.get_basename();var path:=ROOT+file
  if not row.packs.has(key) or observed.has(key):return {}
  var sha:=FileAccess.get_sha256(path)
  if FileAccess.get_file_as_string(path+".sha256").strip_edges()!=sha:return {}
  observed[key]={"sha256":sha,"bytes":SPLIT.file_size(path)}
 if observed!=row.packs:return {}
 var digest:=FileAccess.get_sha256(PATH)
 return {"record":row,"sha256":digest} if SPLIT.hash_ok(digest) else {}
