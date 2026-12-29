extends SceneTree
func _initialize():run.call_deferred()
func run():
 var paths=["res://scripts/story/marty_disturbance_state.gd","res://scripts/story/xianhe_native_incoming_review.gd","res://scripts/story/xianhe_native_live_flight_actor.gd","res://scripts/story/xianhe_native_bridge_flight_review.gd","res://scripts/net_coop.gd","res://tests/doc_marty_quest_lan_qa.gd","res://tests/xianhe_native_receipt_wallet_qa.gd","res://tests/marty_disturbance_state_qa.gd","res://tests/old12_xianhe_receipt_net_fixture.gd"]
 var n=0
 for path in paths:
  var script=load(path) as Script;var ok=script!=null and script.can_instantiate()
  print("XIANHE RECEIPT PARSE ","PASS " if ok else "FAIL ",path);n+=int(ok)
 print("XIANHE RECEIPT PARSE SUMMARY ",n,"/",paths.size())
 var fx=root.get_node_or_null("Sfx")
 if is_instance_valid(fx):
  for child in fx.get_children():
   if child is AudioStreamPlayer or child is AudioStreamPlayer3D:child.stop();child.stream=null
 for i in 12:await process_frame
 quit(int(n!=paths.size()))
