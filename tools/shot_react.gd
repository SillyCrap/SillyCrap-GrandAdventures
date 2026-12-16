extends SceneTree
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.start(false)
	main.hud.visible = false
	main.level.town_ext.sky.next_straggle = INF
	main.stiffles.global_position = Vector3(0, 0.5, 4)
	for i in 30: await physics_frame
	main.react(main.stiffles, "OUCH!!", Color(0.95, 0.2, 0.2))
	for i in 2: await process_frame
	root.get_texture().get_image().save_png("shots/r1_reaction.png")
	print("shots done")
	quit()
