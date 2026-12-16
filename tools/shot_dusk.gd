extends SceneTree
## The midnight sun at its lowest (the golden almost-sunset), with "The Very Next Day" up.
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.start(false)
	main.level.town_ext.sky.next_straggle = INF
	main.narrator.queue.clear()
	main.stiffles.global_position = Vector3(0, 0.6, 20)
	main.players[0].cam.yaw = PI; main.players[0].cam.pitch = -0.05
	main.day.t = 0.47
	main.day.advance(0.0)
	main.sun.light_energy = 1.05 * main.day.light
	for i in 10: await physics_frame
	main.day.next_day()
	for i in 10: await physics_frame
	await process_frame
	root.get_texture().get_image().save_png("shots/d1_dusk.png")
	print("shots done")
	quit()
