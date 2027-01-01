extends SceneTree

const ROOT="user://bound-region-author/"
var failures:=0
func _initialize():run.call_deferred()
func run():
 await process_frame
 var COMMON=load("res://scripts/world/bound_bog_owner_qa.gd")
 for region in ["bog","jade"]:
  var folder:String=ROOT+region+"/"
  var resource=ResourceLoader.load(folder+"owner.res","Resource",ResourceLoader.CACHE_MODE_IGNORE)
  var record:Dictionary=resource.get_meta("native_owner_record",{})
  var path:String=folder+"far.scn"
  var before:=Time.get_ticks_usec()
  if ResourceLoader.load_threaded_request(path,"PackedScene",false,ResourceLoader.CACHE_MODE_IGNORE)!=OK:failures+=1;continue
  var max_frame:=0.
  while ResourceLoader.load_threaded_get_status(path)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
   var frame:=Time.get_ticks_usec();await process_frame;max_frame=maxf(max_frame,(Time.get_ticks_usec()-frame)/1000.)
  if ResourceLoader.load_threaded_get_status(path)!=ResourceLoader.THREAD_LOAD_LOADED:failures+=1;continue
  var packed:PackedScene=ResourceLoader.load_threaded_get(path)
  var read_ms:float=(Time.get_ticks_usec()-before)/1000.
  if not COMMON._certified_far_scene_ok(packed,record):failures+=1;continue
  before=Time.get_ticks_usec();var n:Node3D=packed.instantiate();var inst_ms:float=(Time.get_ticks_usec()-before)/1000.
  if not COMMON._certified_far_root_ok(n,region,record):failures+=1;n.free();continue
  before=Time.get_ticks_usec();root.add_child(n);var attach_ms:float=(Time.get_ticks_usec()-before)/1000.
  await process_frame
  print("FAR NATIVE ",region," bytes=",FileAccess.open(path,FileAccess.READ).get_length()," nodes=",n.get_child_count()," read_ms=",read_ms," inst_ms=",inst_ms," attach_ms=",attach_ms," max_bg_frame_ms=",max_frame," geometry_only=true")
  n.queue_free();await process_frame
 print("FAR NATIVE RESULT ",2-failures,"/2");quit(0 if failures==0 else 1)
