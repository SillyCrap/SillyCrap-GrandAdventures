extends SceneTree
func _initialize():call_deferred("run")
func run():
 var paths=["res://scripts/story/fengxi_tabletop_mirror_review.gd","res://scripts/story/fengxi_mirror_visit_runtime.gd","res://scripts/story/fengxi_native_tusk_contact_review.gd","res://scripts/story/fengxi_native_live_battle_review.gd","res://scripts/story/marty_disturbance_runtime.gd","res://scripts/story/niu_mirror_visit_runtime.gd","res://scripts/pause_menu.gd","res://tests/fengxi_actual_local_campaign_qa.gd","res://tests/fengxi_native_battle_review_qa.gd","res://tests/fengxi_native_receipt_wallet_qa.gd","res://tests/fengxi_native_roster_review_qa.gd","res://tests/fengxi_native_rotated_threat_locator_qa.gd","res://tests/fengxi_native_tusk_contact_review_qa.gd","res://tests/fengxi_tabletop_mirror_review_qa.gd","res://tests/fengxi_native_live_battle_main_qa.gd"]
 var n=0
 for path in paths:
  var source=load(path) as Script;var ok=source!=null and source.can_instantiate()
  print("FENGXI LOCAL CAMPAIGN PARSE ","PASS " if ok else "FAIL ",path);n+=int(ok)
 print("FENGXI LOCAL CAMPAIGN PARSE SUMMARY ",n,"/",paths.size())
 var fx=root.get_node_or_null("Sfx")
 if is_instance_valid(fx):
  for child in fx.get_children():
   if child is AudioStreamPlayer or child is AudioStreamPlayer3D:child.stop();child.stream=null
 for i in 12:await process_frame
 quit(int(n!=paths.size()))
