extends SceneTree
## godot --headless --fixed-fps 60 --script tests/local_split_pause_input_qa.gd

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, reason: String) -> bool:
	if not ok:
		push_error(reason)
		quit(1)
	return ok

func button(device: int, button_index: int, down: bool = true) -> void:
	var e := InputEventJoypadButton.new()
	e.device = device
	e.button_index = button_index
	e.pressed = down
	root.push_input(e, true)

func axis(device: int, value: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = device
	e.axis = JOY_AXIS_LEFT_Y
	e.axis_value = value
	root.push_input(e, true)

func key(code: Key, down: bool = true) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = down
	root.push_input(e, true)

func check_menus(game: Node) -> bool:
	return game.menu_for(1) != null and game.menu_for(2) != null and game.menu_for(3) != null

func run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget = true
	root.add_child(game)
	current_scene = game
	while game.pause == null or not game.is_processing():
		await process_frame
	game.start(0, 0)
	var p2 = game.join(2, 1)
	game.join(3, 2)
	game.open_menu(1)
	# Enter the same dispatcher path used while another player is paused.
	button(1, JOY_BUTTON_START)
	button(2, JOY_BUTTON_START)
	await process_frame
	if not check(check_menus(game) and not paused, "Cannot open three independent panels"):
		return
	var menus := [game.menu_for(1), game.menu_for(2), game.menu_for(3)]
	game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	if not check(check_menus(game), "Device-less Android Back changed a split-screen menu"):
		return
	var p1_focus: Control = menus[0].remembered_focus
	var p2_focus: Control = menus[1].remembered_focus
	var p3_focus: Control = menus[2].remembered_focus
	button(1, JOY_BUTTON_DPAD_DOWN)
	if not check(menus[0].remembered_focus == p1_focus and menus[1].remembered_focus != p2_focus
			and menus[2].remembered_focus == p3_focus, "P2 D-pad moved the wrong menu"):
		return
	p2_focus = menus[1].remembered_focus
	axis(2, .9)
	var p3_step: Control = menus[2].remembered_focus
	axis(2, .82)
	if not check(p3_step != p3_focus and menus[2].remembered_focus == p3_step
			and menus[1].remembered_focus == p2_focus, "P3 stick did not stay local or repeated without neutral"):
		return
	axis(2, 0)
	axis(2, .9)
	if not check(menus[2].remembered_focus != p3_step, "P3 stick did not re-arm after neutral"):
		return

	var counts := [0, 0, 0]
	for i in 3:
		var pane: Control = menus[i].pages[menus[i].page]
		var test_button := Button.new()
		test_button.text = "Seat %d" % (i + 1)
		pane.find_child("List", true, false).add_child(test_button)
		test_button.pressed.connect(func(): counts[i] += 1)
		menus[i].remembered_focus = test_button
	# P2 hasn't released when P3 presses; none of the ups may activate a different menu.
	for device in [1, 2, 0]:
		button(device, JOY_BUTTON_A)
	for device in [2, 0, 1]:
		button(device, JOY_BUTTON_A, false)
	if not check(counts == [1, 1, 1], "Interleaved accept did not activate each owner's control once: %s" % [counts]):
		return
	button(1, JOY_BUTTON_B)
	var start := InputEventJoypadButton.new()
	start.device = 2
	start.button_index = JOY_BUTTON_START
	start.pressed = true
	Input.parse_input_event(start)
	Input.flush_buffered_events()
	await process_frame
	await process_frame
	if not check(game.menu_for(1) != null and game.menu_for(2) == null and game.menu_for(3) == null, "B or Start closed another menu or reopened its own"):
		return
	button(2, JOY_BUTTON_START, false)

	# Put P2 on the keyboard; arrows must not operate P1 even when both are paused.
	p2.device = -1
	game.menu_for(1)._show("main")
	game.open_menu(2)
	await process_frame
	p1_focus = game.menu_for(1).remembered_focus
	p2_focus = game.menu_for(2).remembered_focus
	key(KEY_DOWN)
	if not check(game.menu_for(2).remembered_focus != p2_focus and game.menu_for(1).remembered_focus == p1_focus,
			"Keyboard arrows changed P1's selection"):
		return
	p2_focus = game.menu_for(2).remembered_focus
	key(KEY_S)
	if not check(game.menu_for(1).remembered_focus != p1_focus and game.menu_for(2).remembered_focus == p2_focus,
			"P1 keyboard movement changed P2's selection"):
		return
	game.menu_for(2).close()
	game.menu_for(1).close()
	game._gone(p2)
	game._gone(game.player(3))
	game.open_menu(1)
	if not check(paused and game.menu_for(1) != null, "Solo pause no longer freezes the world"):
		return
	game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	if not check(not paused and game.menu_for(1) == null, "Solo Back did not resume"):
		return
	print("LOCAL SPLIT PAUSE PASS: three open panels, local D-pad/stick, interleaved accepts, local close, keyboard ownership")
	game.queue_free()
	await process_frame
	quit()
