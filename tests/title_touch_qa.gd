extends SceneTree
## Mobile-style title taps travel through GUI, not the play-mode touch layer.
func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var g = load("res://scenes/main.tscn").instantiate()
	g.force_mobile_budget = true
	g.force_touch = true
	root.add_child(g)
	current_scene = g
	while g.pause == null or not g.is_processing():
		await process_frame
	for i in 3:
		await process_frame
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.position = Vector2(42,52)
	touch.pressed = true
	root.push_input(touch,true)
	touch.pressed = false
	root.push_input(touch,true)
	await process_frame
	if g.is_playing() or g._title_picker.visible or g.touch.root.visible:
		push_error("A background tap started the game or gameplay touch controls appeared over the title")
		quit(1)
		return
	var button: Button = g._title_front.play_button
	for down in [true,false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = button.get_global_rect().get_center()
		e.global_position = e.position
		e.pressed = down
		root.push_input(e,true)
	await process_frame
	if not g._title_picker.visible or g.is_playing():
		push_error("A GUI tap on New Game did not show the name field")
		quit(2)
		return
	print("TITLE TOUCH PASS: background tap stays on title, gameplay layer hidden, GUI press opens name picker")
	g.queue_free()
	await process_frame
	quit()
