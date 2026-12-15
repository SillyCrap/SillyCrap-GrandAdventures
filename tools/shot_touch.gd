extends SceneTree
var out := "shots"
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()
func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.force_touch = true
	main.start(false)
	for i in 90:
		await physics_frame
	var e := InputEventScreenTouch.new(); e.index = 1; e.position = Vector2(160, 560); e.pressed = true
	main.touch._input(e)
	var d := InputEventScreenDrag.new(); d.index = 1; d.position = Vector2(210, 530); d.relative = Vector2(50, -30)
	main.touch._input(d)
	for i in 10:
		await physics_frame
	await process_frame
	root.get_texture().get_image().save_png("%s/t1_touch.png" % out)
	print("shot t1_touch")
	quit()
