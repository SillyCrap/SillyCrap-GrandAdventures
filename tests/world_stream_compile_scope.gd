extends SceneTree
func _initialize():call_deferred("run")
func run():
 var packed=load("res://scenes/main.tscn")
 print("WORLD COMPILE actual Main packed scene ",is_instance_valid(packed))
 quit(int(not is_instance_valid(packed)))
