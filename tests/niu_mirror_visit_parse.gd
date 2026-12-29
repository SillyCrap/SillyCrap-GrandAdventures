extends SceneTree
func _initialize()->void:call_deferred("_test")
func _test()->void:
 var s=load("res://scripts/story/niu_mirror_visit_runtime.gd")
 var t=load("res://scripts/story/marty_disturbance_runtime.gd")
 var m=load("res://scripts/main.gd")
 var p=load("res://scripts/pet_camera.gd")
 print("MIRROR PARSE ",s.can_instantiate()," ",t.can_instantiate()," ",m.can_instantiate()," ",p.can_instantiate())
 quit(0 if s.can_instantiate() and t.can_instantiate() and m.can_instantiate() and p.can_instantiate() else 1)
