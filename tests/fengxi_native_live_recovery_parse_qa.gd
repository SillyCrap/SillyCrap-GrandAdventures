extends SceneTree
func _initialize():call_deferred("run")
func run():
 var source=load("res://tests/fengxi_native_live_battle_recovery_qa.gd") as Script
 var ok=source!=null and source.can_instantiate()
 print("FENGXI LIVE NATIVE RECOVERY PARSE ","PASS" if ok else "FAIL")
 var fx=root.get_node_or_null("Sfx")
 if is_instance_valid(fx):
  for child in fx.get_children():
   if child is AudioStreamPlayer or child is AudioStreamPlayer3D:child.stop();child.stream=null
 for i in 12:await process_frame
 quit(int(not ok))
