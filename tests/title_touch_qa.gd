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
	click(button.get_global_rect().get_center())
	await process_frame
	if g._title_picker.visible or g.is_playing() or not button.is_visible_in_tree():
		push_error("Skipping the cinematic also selected New Game, or did not reveal the button")
		quit(2)
		return
	click(button.get_global_rect().get_center())
	await process_frame
	if not g._title_picker.visible or g.is_playing():
		push_error("A GUI tap on New Game did not show the name field")
		quit(3)
		return
	print("TITLE TOUCH PASS: no click-through on intro skip, gameplay layer hidden, second press opens the name picker")
	g.queue_free()
	await process_frame
	quit()


func click(at: Vector2) -> void:
	for down in [true,false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = at
		e.global_position = at
		e.pressed = down
		root.push_input(e,true)
