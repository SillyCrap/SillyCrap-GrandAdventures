extends SceneTree
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.start(4)
	main.hud.visible = false
	main.level.town_ext.sky.next_straggle = INF
	var who := ["Ralph", "Granny Ram", "Casey", "Walter", "Cheeks"]
	for i in 5:
		var pl = main.player(i + 1)
		pl.pet.global_position = Vector3(-4 + i * 2.0, 0.5, 6)
		main.play_as(pl, who[i])
	for i in 200:
		await physics_frame
	await process_frame
	root.get_texture().get_image().save_png("shots/c1_five_characters.png")
	print("shots done")
	quit()
