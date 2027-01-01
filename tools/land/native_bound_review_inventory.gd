extends SceneTree
## Source-only typed native observation inventory. It intentionally records
## false host authority and never creates the compiled release signature.
const REVIEW=preload("res://scripts/world/native_bound_owner_review.gd")
const SPLIT=preload("res://scripts/land/slope_split_reader.gd")
const BAKE=preload("res://scripts/buildings/assembly_bake.gd")
func _initialize():call_deferred("run")
func run():
 if OS.has_feature("template") or not OS.is_debug_build():quit(2);return
 var opts:Dictionary={}
 for item in OS.get_cmdline_user_args():
  if item.contains("="):var fields=item.split("=",true,1);opts[fields[0]]=fields[1]
 var commit:String=opts.get("source_commit","");var mobile:bool=opts.get("profile","")=="mobile"
 if commit.length()!=40 or not commit.is_valid_hex_number(false) or opts.get("profile") not in ["mobile","full"] or FileAccess.file_exists(REVIEW.INPUT):quit(2);return
 var fine=load("res://scripts/visual/how_fine.gd");fine.lite=mobile
 load("res://scripts/mats.gd").set_handheld_materials(mobile)
 var profile:Dictionary=REVIEW.profile()
 var files:Dictionary=REVIEW.source_identity()
 var owners:Dictionary={}
 for id in REVIEW.MODULES:
  var m=load("res://scripts/world/"+String(REVIEW.MODULES[id])+".gd")
  if m==null or not m.has_method("certified_artifacts") or not m.has_method("certified_record_ok"):quit(1);return
  var paths:PackedStringArray=m.certified_artifacts(profile) if id=="fixed_high" else m.certified_artifacts()
  if paths.is_empty() or not "owner.res" in paths:quit(1);return
  var rows:Dictionary={}
  for rel in paths:
   if rel.is_empty() or rel.contains("..") or rel.begins_with("/") or rel.contains("\\") or rel.contains(":"):quit(1);return
   var p:String=REVIEW.ROOT+String(id)+"/"+rel
   var sha:=FileAccess.get_sha256(p);var bytes:=SPLIT.file_size(p)
   if not SPLIT.hash_ok(sha) or bytes<=0:quit(1);return
   if rel=="owner.res":
    var r:Resource=ResourceLoader.load(p,"Resource",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
    if r==null or r.get_script()!=null or r.get_meta_list().size()!=1 or not r.has_meta("native_owner_record"):quit(1);return
    var data:Variant=r.get_meta("native_owner_record")
    if not data is Dictionary or not BAKE.pure(data) or not m.certified_record_ok(data):quit(1);return
   rows[rel]={"sha256":sha,"bytes":bytes}
  owners[id]=rows
 if files.is_empty() or owners.size()!=REVIEW.MODULES.size():quit(1);return
 var value={"schema":1,"actual_native_host_verified":false,"source_commit":commit,"profile":profile,"source_files":files,"owners":owners}
 var r:=Resource.new();r.set_meta("native_review_inventory",value)
 if ResourceSaver.save(r,REVIEW.INPUT,ResourceSaver.FLAG_COMPRESS)!=OK:quit(1);return
 print("NATIVE REVIEW INVENTORY source files ",files.size()," native typed owners ",owners.size()," source_commit ",commit," authority false")
 quit(0)
