extends SceneTree
const AUTHOR=preload("res://tools/land/bound_slope_inventory.gd")
const DATA=preload("res://scripts/land/bound_slope_data.gd")
const PREP=preload("res://scripts/land/high_prepared_generation.gd")
const SPLIT=preload("res://scripts/land/slope_split_reader.gd")
var checks:=0
var bad:=0
func c(ok:bool,label:String):
 checks+=1;bad+=int(not ok);print("NATIVE HEADER NOTES ","PASS " if ok else "FAIL ",label)
func _initialize():call_deferred("run")
func run():
 for owner in ["lower","high"]:
  var pack:Dictionary=AUTHOR.collect(owner)
  if pack.is_empty():quit(1);return
  var data=DATA.open_bound_data(owner,pack.record,pack.artifacts,pack.record.source_sha)
  var header:Resource=data.header_bake()
  var raw:Resource=ResourceLoader.load("user://high-prepared-audit.prepared-draft.res" if owner=="high" else "res://assets/land/lower_slopes.res","",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
  var digest:=PREP._hash(raw.notes)
  c(SPLIT.hash_ok(digest) and PREP._hash(header.notes)==digest,"actual native "+owner+" complete serialized notes exact")
  if owner=="high":
   c(header.notes.mouths is ArrayMesh and raw.notes.mouths is ArrayMesh and header.notes.mouths!=raw.notes.mouths,"different resource instances have exact original mesh content")
   var changed:Dictionary=header.notes.duplicate(true)
   var mesh:ArrayMesh=header.notes.mouths.duplicate(true)
   mesh.resource_name="different QA native geometry marker"
   changed.mouths=mesh
   c(PREP._hash(changed)!=digest,"changed actual mesh metadata fails exact native notes content")
   changed.mouths=RefCounted.new()
   c(PREP._hash(changed).is_empty(),"unknown native object fails closed")
 print("NATIVE HEADER NOTES FINAL ",checks-bad,"/",checks);quit(0 if bad==0 else 1)
