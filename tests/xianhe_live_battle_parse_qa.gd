extends SceneTree
func _initialize():call_deferred("run")
func run():
 var paths=["res://scripts/story/xianhe_native_hover_contact_review.gd","res://scripts/story/xianhe_native_live_flight_actor.gd","res://scripts/story/xianhe_native_live_battle_review.gd","res://scripts/story/xianhe_mirror_visit_runtime.gd","res://scripts/story/xianhe_bridge_counterpart_review.gd","res://scripts/story/marty_disturbance_runtime.gd","res://scripts/main.gd","res://scripts/pet.gd","res://scripts/pet_camera.gd","res://scripts/pause_menu.gd","res://tests/xianhe_live_battle_main_qa.gd"]
 var n=0
 for path in paths:
  var script=load(path) as Script;var ok=script!=null and script.can_instantiate()
  print("XIANHE LIVE BATTLE PARSE ","PASS " if ok else "FAIL ",path);n+=int(ok)
 print("XIANHE LIVE BATTLE PARSE SUMMARY ",n,"/",paths.size())
 var fx=root.get_node_or_null("Sfx")
 if is_instance_valid(fx):
  for child in fx.get_children():
   if child is AudioStreamPlayer or child is AudioStreamPlayer3D:child.stop();child.stream=null
 for i in 12:await process_frame
 quit(int(n!=paths.size()))
