extends SceneTree
func _initialize()->void:
	call_deferred("_verify")
func _verify()->void:
	var main_scene=load("res://scenes/main.tscn")
	var morning=load("res://scripts/world/stump_morning.gd")
	var health=load("res://scripts/mobile_runtime_health.gd")
	var guard=load("res://scripts/mobile_startup_guard.gd")
	var ok=main_scene is PackedScene and morning.can_instantiate() and health.can_instantiate()
	print("ENTRY SOURCE COMPILE ",ok)
	var main=main_scene.instantiate()
	main.force_mobile_budget=true
	guard.begin()
	ok=ok and main._startup_visual_stream_ready()
	main.state=main.State.PLAYING
	ok=ok and not main._startup_visual_stream_ready()
	main.force_mobile_budget=false
	ok=ok and main._startup_visual_stream_ready()
	main.force_mobile_budget=true
	guard.complete()
	ok=ok and main._startup_visual_stream_ready()
	main.free()
	print("FIRST PLAYER FRAME VISUAL ALLOCATION GATE ",ok)
	quit(0 if ok else 1)
