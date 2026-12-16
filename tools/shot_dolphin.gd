extends SceneTree
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.start(false)
	main.hud.visible = false
	var d = main.level.town_ext.dolphins
	d.whales[0].low = 30.0
	for i in 30: await physics_frame
	var w: Vector3 = d.whales[0].node.global_position
	var p := Vector3(w.x * 0.55, 0.5, w.z * 0.55 + 4.0)                # inside its loop, looking out and up at it
	main.stiffles.global_position = p
	var dd := w - p
	main.players[0].cam.yaw = atan2(-dd.x, -dd.z); main.players[0].cam.pitch = 0.45
	for i in 90: await physics_frame
	await process_frame
	root.get_texture().get_image().save_png("shots/d1_dolphin_low.png")
	d.whales[0].low = 0.0
	main.stiffles.global_position = Vector3(0, 0.5, 40)
	main.players[0].cam.yaw = PI; main.players[0].cam.pitch = 0.5
	for i in 90: await physics_frame
	await process_frame
	root.get_texture().get_image().save_png("shots/d2_dolphin_high.png")
	print("shots done")
	quit()
