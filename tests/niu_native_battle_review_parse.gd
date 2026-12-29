extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
 var s=load("res://scripts/story/niu_native_battle_review.gd")
 print("NIU ACTUAL BATTLE PARSE ",s!=null and s.can_instantiate())
 quit(0 if s!=null and s.can_instantiate() else 1)
