extends SceneTree
func _initialize():run.call_deferred()
func run():
 var paths=["res://scripts/story/marty_disturbance_state.gd","res://scripts/story/xianhe_native_incoming_review.gd","res://scripts/story/xianhe_native_live_flight_actor.gd","res://scripts/story/xianhe_native_bridge_flight_review.gd","res://scripts/story/xianhe_native_live_battle_review.gd","res://scripts/story/xianhe_mirror_visit_runtime.gd","res://scripts/story/xianhe_bridge_counterpart_review.gd","res://scripts/story/marty_disturbance_runtime.gd","res://scripts/pause_menu.gd","res://scripts/net_coop.gd","res://tests/xianhe_actual_local_campaign_qa.gd"]
 var n=0
 for path in paths:
  var script=load(path) as Script;var ok=script!=null and script.can_instantiate()
  print("XIANHE CAMPAIGN PARSE ","PASS " if ok else "FAIL ",path);n+=int(ok)
 print("XIANHE CAMPAIGN PARSE SUMMARY ",n,"/",paths.size())
 var fx=root.get_node_or_null("Sfx")
 if is_instance_valid(fx):
  for child in fx.get_children():
   if child is AudioStreamPlayer or child is AudioStreamPlayer3D:child.stop();child.stream=null
 for i in 12:await process_frame
 quit(int(n!=paths.size()))
