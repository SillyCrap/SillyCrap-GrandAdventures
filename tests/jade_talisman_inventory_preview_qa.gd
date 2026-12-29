extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
 var ui=load("res://scripts/pause_menu.gd")
 var script=load("res://scripts/story/jade_talisman_inventory_preview.gd")
 var runtime=load("res://scripts/story/marty_disturbance_runtime.gd")
 var net=load("res://scripts/net_coop.gd")
 var preview=script.new()
 var ok=preview.build()
 root.add_child(preview)
 await process_frame;await process_frame
 var models=preview.find_children("*","MeshInstance3D",true,false)
 print("TALISMAN PREVIEW ",ok," auth meshes ",models.size()," protocol ",net.PROTO," UI parse ",ui.can_instantiate()," runtime parse ",runtime.can_instantiate())
 var passed=ok and not models.is_empty() and net.PROTO==10 and ui.can_instantiate() and runtime.can_instantiate()
 preview.queue_free();await process_frame
 quit(0 if passed else 1)
