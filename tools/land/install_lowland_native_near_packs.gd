extends SceneTree
## Author-only transfer into the existing native regional evidence directory.
## Run the original wall/house/Bog author tools first. This command neither
## issues a native certificate nor grants compiled package authority.
func _initialize():run.call_deferred()
func run():
 if OS.has_feature("template") or not OS.is_debug_build():quit(2);return
 var profile_name:="";var source_dir:="user://"
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--profile="):profile_name=arg.get_slice("=",1)
  if arg.begins_with("--source-dir="):source_dir=arg.substr(13)
 if profile_name not in ["mobile","full"] or source_dir.is_empty():quit(2);return
 var mobile:bool=profile_name=="mobile";var suffix:="-mobile" if mobile else ""
 var fine=load("res://scripts/visual/how_fine.gd");fine.lite=mobile;fine.handheld=1 if mobile else 0
 load("res://scripts/mats.gd").set_handheld_materials(mobile)
 var profile:Dictionary=load("res://scripts/world/native_bound_owner_review.gd").profile()
 var bind=load("res://scripts/world/native_lowland_near_binding.gd")
 var planned:Array=[]
 for row in [["jade","near_wall.scn","jade_wall_native_pilot"+suffix+".scn"],["jade","near_houses.res","jade_houses_native_pilot"+suffix+".res"],["bog","near_town.res","bog_native_town_pilot"+suffix+".res"]]:
  var folder:String="user://bound-region-author/"+row[0]+"/"
  var owner:Resource=ResourceLoader.load(folder+"owner.res","Resource",ResourceLoader.CACHE_MODE_IGNORE)
  if owner==null or owner.get_script()!=null:quit(3);return
  var record:Variant=owner.get_meta("native_owner_record",{})
  var module=load("res://scripts/world/bound_"+row[0]+"_owner_qa.gd")
  if not record is Dictionary or not module.certified_record_ok(record):quit(3);return
  var from:String=source_dir.path_join(row[2]);var to:String=folder+row[1]
  if not ResourceLoader.exists(from):quit(3);return
  var sha:=FileAccess.get_sha256(from)
  var payload:Resource=ResourceLoader.load(from,"",ResourceLoader.CACHE_MODE_IGNORE)
  if sha.length()!=64 or not bind.author_shape_ok(row[0],row[1],payload,record,profile) or FileAccess.get_sha256(from)!=sha:quit(3);return
  if FileAccess.file_exists(to) and FileAccess.get_sha256(to)!=sha:
   printerr("NATIVE NEAR INSTALL refused differing existing canonical artifact ",to);quit(4);return
  planned.append([from,to,sha])
 for row in planned:
  if not FileAccess.file_exists(row[1]):
   if DirAccess.copy_absolute(ProjectSettings.globalize_path(row[0]),ProjectSettings.globalize_path(row[1]))!=OK:quit(4);return
  if FileAccess.get_sha256(row[1])!=row[2]:quit(4);return
  print("NATIVE NEAR INSTALL ",row[1]," sha256=",row[2])
 print("NATIVE NEAR INSTALL 3/3 source only, authority false")
 quit(0)
