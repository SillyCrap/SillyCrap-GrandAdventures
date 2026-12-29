extends SceneTree
func _initialize():call_deferred("run")
func run():
 var paths=["res://scripts/story/fengxi_native_tusk_contact_review.gd","res://tests/fengxi_native_roster_review_qa.gd","res://scripts/pet.gd"]
 var n=0
 for path in paths:
  var script=load(path) as Script;var ok=script!=null and script.can_instantiate()
  print("FENGXI CONTACT PARSE ","PASS " if ok else "FAIL ",path);n+=int(ok)
 print("FENGXI CONTACT PARSE SUMMARY ",n,"/",paths.size())
 var fx=root.get_node_or_null("Sfx")
 if is_instance_valid(fx):
  for child in fx.get_children():
   if child is AudioStreamPlayer or child is AudioStreamPlayer3D:child.stop();child.stream=null
 for i in 12:await process_frame
 quit(int(n!=paths.size()))
