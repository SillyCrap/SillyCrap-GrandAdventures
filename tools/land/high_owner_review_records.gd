extends SceneTree
## Data-only source review inventory. Exact independent native observations
## and actual whole Main Full census; never signs or grants a package.
var checked:=0
var failed:=0
func _initialize():call_deferred("_run")
func check(ok:bool,label:String):
 checked+=1;failed+=int(not ok);print("HIGH_REVIEW_DATA ",("PASS " if ok else "FAIL "),label)
func same_sites(native:Dictionary,whole:Dictionary,normalize_high:bool)->bool:
 if native.size()!=whole.size():return false
 for id in native:
  if not whole.has(id):return false
  var a:Dictionary=native[id].duplicate(true);var b:Dictionary=whole[id].duplicate(true)
  a.erase("bounds");a.aliases.sort();b.aliases.sort()
  if normalize_high:
   for i in b.owners.size():
    if b.owners[i]=="independent:HighMountain/Land/Ground":b.owners[i]="high"
  if a!=b:return false
 return true
func copy_exact(src:String,dst:String,expected:Dictionary)->bool:
 if FileAccess.file_exists(dst) or not expected.has_all(["sha256","bytes"]) or FileAccess.get_sha256(src)!=expected.sha256:return false
 var f:=FileAccess.open(src,FileAccess.READ)
 if f==null or f.get_length()!=expected.bytes:return false
 if DirAccess.make_dir_recursive_absolute(dst.get_base_dir())!=OK or DirAccess.copy_absolute(src,dst)!=OK:return false
 var copy:=FileAccess.open(dst,FileAccess.READ)
 return copy!=null and copy.get_length()==expected.bytes and FileAccess.get_sha256(dst)==expected.sha256
func save_owner(path:String,record:Dictionary)->bool:
 if FileAccess.file_exists(path):return false
 var r:=Resource.new();r.set_meta("native_owner_record",record)
 if DirAccess.make_dir_recursive_absolute(path.get_base_dir())!=OK or ResourceSaver.save(r,path,ResourceSaver.FLAG_COMPRESS)!=OK:return false
 var saved:Resource=ResourceLoader.load(path,"Resource",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
 return saved!=null and saved.get_script()==null and saved.get_meta_list()==[&"native_owner_record"] and saved.get_meta("native_owner_record")==record and ResourceLoader.get_dependencies(path).is_empty()
func _run():
 var a=OS.get_cmdline_user_args()
 if not OS.is_debug_build() or OS.has_feature("template") or a.size()!=4 or a[0] not in ["full","mobile"] or not a[1].is_absolute_path() or not a[3].is_absolute_path() or a[1].contains("..") or a[3].contains(".."):quit(2);return
 var mobile:bool=a[0]=="mobile";var root_:String=a[1];var target:String=a[3]
 var profile={"lite":mobile,"plain":mobile,"handheld":1 if mobile else 0}
 var fixed=load("res://scripts/world/bound_fixed_land_qa.gd")
 var lake=load("res://scripts/world/bound_highlake_owner_qa.gd")
 var whole:Dictionary={}
 if not mobile:
  var observed:Resource=ResourceLoader.load(a[2],"Resource",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
  if observed==null or observed.get_meta("source_draft_only",false)!=true or observed.get_meta("physical_authority",true)!=false or observed.get_meta("profile")!=profile:quit(2);return
  whole=observed.get_meta("records",{})
 var record={"schema":1 if mobile else 2,"regions":{}}
 for id in fixed.RECORDS:
  var path:=root_.path_join(id+("-mobile-v2" if mobile else "-v2"))
  if mobile and not FileAccess.file_exists(path.path_join("owner-observation.draft.res")):path=root_.path_join(id+"-mobile")
  var obs:Resource=ResourceLoader.load(path.path_join("owner-observation.draft.res"),"Resource",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
  if obs==null or obs.get_meta("source_only",false)!=true or obs.get_meta("actual_native_host_verified",true)!=false or obs.get_meta("native_profile")!=profile:check(false,"exact independent native observation "+id);quit(2);return
  var r:Dictionary=obs.get_meta("native_owner_record").duplicate(true)
  if mobile:r.erase("vista_rows")
  else:
   var real:Dictionary=whole.get(id,{})
   var ok=real.get("present",false) and real.get("land_shape")==r.land_shape and same_sites(r.sites,real.get("checkpoints",{}),false)
   if id!="city":ok=ok and real.get("owner_shape")==r.owner_shape
   check(ok,"actual whole Main native shape, registered five pads and aliases match independent original source "+id)
   r.ready_owner_shape=real.get("owner_shape")
  record.regions[id]=r
  var artifacts:Dictionary=obs.get_meta("artifacts")
  for rel in ["header.res","far.scn"] if mobile else ["header.res","far.scn","vista.scn"]:
   check(copy_exact(path.path_join(rel),target.path_join("fixed_high").path_join(id).path_join(rel),artifacts.get(rel,{})),"exact native bytes "+id+"/"+rel)
 check(fixed.certified_record_ok(record),"typed fixed profile-native source record structural schema")
 if failed==0:check(save_owner(target.path_join("fixed_high/owner.res"),record),"canonical data-only fixed source review record")
 var lp:=root_.path_join("highlake-mobile-v2" if mobile else "highlake-v3")
 if mobile and not FileAccess.file_exists(lp.path_join("owner-observation.draft.res")):lp=root_.path_join("highlake-mobile")
 var lo:Resource=ResourceLoader.load(lp.path_join("owner-observation.draft.res"),"Resource",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
 if lo==null or lo.get_meta("source_only",false)!=true or lo.get_meta("actual_native_host_verified",true)!=false or lo.get_meta("native_profile")!=profile:check(false,"exact independent native Lake source observation");quit(2);return
 var lr:Dictionary=lo.get_meta("native_owner_record")
 if not mobile:
  var actual:Dictionary=whole.highlake
  check(lr.ready_shape==actual.owner_shape and same_sites(lr.sites,actual.checkpoints,true),"actual whole Main Lake shape incl original camera barrier; exact native high support normalization only")
 check(lake.certified_record_ok(lr),"typed Lake profile-native source record structural schema")
 check(copy_exact(lp.path_join("far.scn"),target.path_join("highlake/far.scn"),lo.get_meta("artifacts",{}).get("far.scn",{})),"exact native Lake visual archive bytes")
 if failed==0:check(save_owner(target.path_join("highlake/owner.res"),lr),"canonical data-only Lake source review record")
 print("HIGH_REVIEW_DATA_RESULT ",a[0]," ",checked-failed,"/",checked);quit(1 if failed else 0)
