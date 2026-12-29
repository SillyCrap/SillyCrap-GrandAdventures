extends SceneTree
func _initialize():call_deferred("run")
func run():
 var paths=["res://scripts/story/xianhe_native_hover_contact_review.gd","res://tests/xianhe_native_hover_contact_qa.gd"]
 var n=0
 for path in paths:
  var source=load(path) as Script;var ok=source!=null and source.can_instantiate()
  print("XIANHE CONTACT PARSE ","PASS " if ok else "FAIL ",path);n+=int(ok);source=null
 print("XIANHE CONTACT PARSE SUMMARY ",n,"/",paths.size())
 _finish_exit.call_deferred(int(n!=paths.size()))
func _finish_exit(status:int):
 var fx=root.get_node_or_null("Sfx")
 if is_instance_valid(fx):
  for child in fx.get_children():
   if child is AudioStreamPlayer or child is AudioStreamPlayer3D:child.stop();child.stream=null
 for i in 20:await process_frame
 quit(status)
