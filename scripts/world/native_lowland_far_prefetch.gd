extends RefCounted
## Reuse the existing exact typed visual-only region artifact. Source review
## and compiled package authority remain distinct; no physical admission.
var path:=""
var region:=""
var context:RefCounted
var record:Dictionary={}
var source_sha:=""
var requested:=false
var finished:=false
var started_ms:=0

func begin(ctx:RefCounted,id:String,owner:Dictionary)->bool:
 if requested or finished or ctx==null:return false
 var common=load("res://scripts/world/bound_bog_owner_qa.gd")
 var review:bool=common._authority().review(ctx)
 if not review and not common._authority().compiled(ctx):return false
 if not ctx.valid_bound_region_record(id,owner):return false
 var binding:Dictionary=ctx.bound_region_binding(id)
 var artifact:Variant=binding.get("artifacts",{}).get("far.scn")
 if not artifact is Dictionary or not artifact.get("path") is String:return false
 var p:String=artifact.path
 if review:
  if p!="user://bound-region-author/"+id+"/far.scn" or not artifact.get("sha256") is String or not artifact.get("bytes") is int:return false
  var file:=FileAccess.open(p,FileAccess.READ)
  if file==null or file.get_length()!=artifact.bytes or FileAccess.get_sha256(p)!=artifact.sha256:return false
  source_sha=artifact.sha256;file.close()
 elif not p.begins_with("res://") or not p.ends_with("/region_owners/"+id+"/far.scn"):return false
 if ResourceLoader.load_threaded_request(p,"PackedScene",false,ResourceLoader.CACHE_MODE_IGNORE)!=OK:return false
 path=p;region=id;context=ctx;record=owner;requested=true;started_ms=Time.get_ticks_msec()
 return true

func poll()->Node3D:
 if not requested or finished:return null
 var status=ResourceLoader.load_threaded_get_status(path)
 if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:return null
 finished=true;requested=false
 if status!=ResourceLoader.THREAD_LOAD_LOADED:
  if status==ResourceLoader.THREAD_LOAD_FAILED:ResourceLoader.load_threaded_get(path)
  return null
 var packed:PackedScene=ResourceLoader.load_threaded_get(path)
 var common=load("res://scripts/world/bound_bog_owner_qa.gd")
 if context==null or not context.valid_bound_region_record(region,record):return null
 if not source_sha.is_empty() and FileAccess.get_sha256(path)!=source_sha:return null
 if not common._certified_far_scene_ok(packed,record):return null
 var n:Node3D=packed.instantiate()
 if not common._certified_far_root_ok(n,region,record):
  if is_instance_valid(n):n.free()
  return null
 for child in n.get_children():
  if child.has_meta("source_qa_rebind_native_tread") and child is GeometryInstance3D and child.material_override is ShaderMaterial:load("res://scripts/land/tread.gd").tell(child.material_override)
 n.name="Original"+region.capitalize()+"FarVisualsNativePrefetch"
 print("NATIVE LOWLAND FAR ready ",region," ms=",Time.get_ticks_msec()-started_ms," nodes=",n.get_child_count())
 return n

func discard()->void:
 if not requested:return
 if ResourceLoader.load_threaded_get_status(path)!=ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:ResourceLoader.load_threaded_get(path)
 requested=false;finished=true
