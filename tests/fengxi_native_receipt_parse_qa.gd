extends SceneTree
func _initialize():call_deferred("run")
func run():
 var paths=["res://scripts/story/fengxi_native_tusk_contact_review.gd","res://scripts/story/marty_disturbance_state.gd","res://scripts/story/fengxi_mirror_visit_runtime.gd","res://scripts/story/marty_disturbance_runtime.gd","res://scripts/net_coop.gd","res://scripts/pause_menu.gd","res://tests/fengxi_native_receipt_wallet_qa.gd","res://tests/doc_marty_quest_lan_qa.gd","res://tests/marty_disturbance_state_qa.gd","res://tests/fengxi_native_live_battle_main_qa.gd"]
 var n=0
 for path in paths:
  var src=load(path) as Script;var ok=src!=null and src.can_instantiate()
  print("FENGXI RECEIPT PARSE ","PASS " if ok else "FAIL ",path);n+=int(ok)
 print("FENGXI RECEIPT PARSE SUMMARY ",n,"/",paths.size())
 var fx=root.get_node_or_null("Sfx")
 if is_instance_valid(fx):
  for child in fx.get_children():
   if child is AudioStreamPlayer or child is AudioStreamPlayer3D:child.stop();child.stream=null
 for i in 12:await process_frame
 quit(int(n!=paths.size()))
