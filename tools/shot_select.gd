extends SceneTree
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.start(1)
	main.level.town_ext.sky.next_straggle = INF
	for i in 60: await physics_frame
	main.pause.open(1)
	main.pause._show("chars")
	main.pause._char(9, 0)
	for i in 50: await process_frame
	root.get_texture().get_image().save_png("shots/c2_select_ralph.png")
	main.pause._char(1, 0)
	for i in 50: await process_frame
	root.get_texture().get_image().save_png("shots/c3_select_larry_taken.png")
	print("shots done")
	quit()
