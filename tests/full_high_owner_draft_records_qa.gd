extends SceneTree
## Read independent native desktop source observations and inspect proposed
## typed profile records without granting the source draft any authority.
var checked:=0
var failed:=0
func _initialize():call_deferred("_run")
func check(ok:bool,label:String):
 checked+=1;failed+=int(not ok);print("FULL_DRAFT ",("PASS " if ok else "FAIL "),label)
func _run():
 var args=OS.get_cmdline_user_args()
 if not OS.is_debug_build() or OS.has_feature("template") or args.size()!=2 or not args[0].is_absolute_path() or args[0].contains(".."):quit(2);return
 var root_path:String=args[0]
 var actual:Resource=ResourceLoader.load(args[1],"Resource",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
 if actual==null or actual.get_meta("physical_authority",true)!=false:quit(2);return
 var whole:Dictionary=actual.get_meta("records",{})
 var fixed=load("res://scripts/world/bound_fixed_land_qa.gd");var lake=load("res://scripts/world/bound_highlake_owner_qa.gd")
 var fine=load("res://scripts/visual/how_fine.gd");fine.lite=false;fine.handheld=0;load("res://scripts/mats.gd").set_handheld_materials(false)
 var full={"lite":false,"plain":false,"handheld":0}
 check(fixed.certified_artifacts(full)==PackedStringArray(["owner.res","saddle/header.res","saddle/far.scn","saddle/vista.scn","monk/header.res","monk/far.scn","monk/vista.scn","city/header.res","city/far.scn","city/vista.scn"]),"exact Full owner-relative added native skyline artifacts")
 check(fixed.certified_artifacts().size()==7 and fixed.certified_artifacts({"lite":true,"plain":true,"handheld":1}).size()==7,"mobile existing fixed artifact scope unchanged")
 var record={"schema":2,"regions":{}}
 for id in fixed.RECORDS:
  var path:=root_path.path_join(id+"-v2")
  var observation:Resource=ResourceLoader.load(path.path_join("owner-observation.draft.res"),"Resource",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
  check(observation!=null and observation.get_meta("native_profile",{})==full and observation.get_meta("actual_native_host_verified",true)==false,"independent unsigned exact Full observation "+id)
  if observation==null:quit(2);return
  var r:Dictionary=observation.get_meta("native_owner_record");r.ready_owner_shape=whole[id].owner_shape;record.regions[id]=r
  var raw:Dictionary=observation.get_meta("artifacts")
  for name_ in ["header.res","far.scn","vista.scn"]:
   var file:=path.path_join(name_)
   check(raw.has(name_) and raw[name_].sha256==FileAccess.get_sha256(file) and raw[name_].bytes==fixed.SPLIT.file_size(file),"independent actual native artifact bytes/sha "+id+"/"+name_)
  var h=fixed._certificate_header(path.path_join("header.res"))
  var scene:PackedScene=ResourceLoader.load(path.path_join("far.scn"),"PackedScene",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
  var node:Node3D=scene.instantiate() if scene!=null else null
  check(is_instance_valid(h) and is_instance_valid(node) and node.get_child_count()==r.far_rows and node.get_children().all(func(child):return fixed.visual_leaf_ok(child,true)),"actual Full land far inert exact row count "+id)
  if is_instance_valid(h) and is_instance_valid(node):
   var material:Material=h.land().skin()
   var valid:=true
   for i in r.material_rows:
    var m=node.get_child(i)
    if not m is MeshInstance3D or not m.material_override is ShaderMaterial or m.material_override.shader.resource_path!=material.shader.resource_path:valid=false;break
   check(valid,"actual Full far terrain material rows bind original live land shader "+id)
   node.free()
  var vista:PackedScene=ResourceLoader.load(path.path_join("vista.scn"),"PackedScene",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
  var skyline:Node3D=vista.instantiate() if vista!=null else null
  check(is_instance_valid(skyline) and skyline.get_child_count()==r.vista_rows and skyline.get_meta("native_profile")==full and skyline.get_meta("physical_authority",true)==false and skyline.get_children().all(func(child):return fixed.visual_leaf_ok(child,true)),"actual Full authored skyline exact inert row count "+id)
  if is_instance_valid(skyline):skyline.free()
 check(fixed.certified_record_ok(record),"genuine independently native observed typed schema v2")
 var bad=record.duplicate(true);bad.regions.saddle.erase("vista_rows")
 check(not fixed.certified_record_ok(bad),"Full typed contract cannot omit real skyline")
 bad=record.duplicate(true);bad.regions.city.vista_rows=0
 check(not fixed.certified_record_ok(bad),"Full typed contract cannot admit empty skyline")
 var lp:=root_path.path_join("highlake-v3")
 var lo:Resource=ResourceLoader.load(lp.path_join("owner-observation.draft.res"),"Resource",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
 var lr:Dictionary=lo.get_meta("native_owner_record",{}) if lo!=null else {}
 check(lo!=null and lo.get_meta("actual_native_host_verified",true)==false and lo.get_meta("native_profile",{})==full and lake.certified_record_ok(lr),"genuine Full Lake native record typed schema no authority")
 var lscene:PackedScene=ResourceLoader.load(lp.path_join("far.scn"),"PackedScene",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
 var ln:Node3D=lscene.instantiate() if lscene!=null else null
 check(is_instance_valid(ln) and ln.get_child_count()==lr.get("far_rows",0) and ln.get_meta("native_profile",{})==full and ln.get_meta("physical_authority",true)==false and ln.get_children().all(func(child):return fixed.visual_leaf_ok(child,true)),"actual Full Lake exact inert proof archive")
 if is_instance_valid(ln):ln.free()
 check(fixed.choose_certified(RefCounted.new()).is_empty() and lake.choose_certified(RefCounted.new(),{}).is_empty(),"Full real source still cannot activate without authentic verified template")
 print("FULL_DRAFT_RESULT ",checked-failed,"/",checked);quit(1 if failed else 0)
