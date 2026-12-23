extends SceneTree
## Native Main title/input regression. Run with disposable XDG_DATA_HOME.
## Idle clock is advanced directly; the six-second movie is decoded by Godot.

var passed := 0
var failed := 0

func _initialize() -> void:
	run.call_deferred()

func expect(ok: bool, label: String) -> void:
	if ok:
		passed += 1
		print("PASS ", label)
	else:
		failed += 1
		push_error("FAIL " + label)

func key(code: Key, down := true) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	root.push_input(event, true)

func pad(button: JoyButton, down := true) -> void:
	var event := InputEventJoypadButton.new()
	event.device = 3
	event.button_index = button
	event.pressed = down
	event.pressure = float(down)
	root.push_input(event, true)

func run() -> void:
	var data := OS.get_environment("XDG_DATA_HOME")
	if data.is_empty():
		push_error("Use a clean XDG_DATA_HOME.")
		quit(1)
		return
	var g = load("res://scenes/main.tscn").instantiate()
	g.force_mobile_budget = true
	root.add_child(g)
	current_scene = g
	while g.pause == null or not g.is_processing():
		await process_frame
	await process_frame
	var a = g.get_node_or_null("TitleAttract")
	var title = g._title_front
	expect(a != null, "actual Main scene includes the attract layer")
	if a == null:
		quit(1)
		return
	a.set_process(false)
	if not title._intro_done:
		title.skip_intro()
	await process_frame
	var old_focus := root.gui_get_focus_owner()
	var original_slots = g._title_devices.duplicate()
	var old_stage = title._stage.render_target_update_mode
	expect(title._theme.playing, "real title song playing")
	a._idle = 0.0
	a._process(59.99)
	expect(not a._active, "no attract before 60 seconds")
	a._process(0.01)
	# floating-point addition can land just below sixty; one tick permits normal frame granularity.
	if not a._active:
		a._process(0.001)
	expect(a._active and a._player.is_playing(), "60-second idle starts actual OGV player")
	expect(title._theme.stream_paused, "real title track paused during video")
	expect(title._stage.render_target_update_mode == SubViewport.UPDATE_DISABLED, "title rendering suspended beneath reel")
	key(KEY_ENTER)
	key(KEY_ENTER, false)
	expect(not a._active and not g._title_picker.visible, "first Enter dismisses, does not open New Game")
	expect(g._title_devices == original_slots and root.gui_get_focus_owner() == old_focus, "wake preserves title focus and seats")
	expect(not title._theme.stream_paused and title._stage.render_target_update_mode == old_stage, "title music and stage restored")
	a._process(0.25)
	key(KEY_ENTER)
	key(KEY_ENTER, false)
	await process_frame
	expect(g._title_picker.visible, "next Enter opens New Game normally")
	a._process(90.0)
	expect(not a._active and a._idle == 0.0, "save modal never plays attract")
	g._title_picker.dismiss()
	await process_frame
	a._process(60.0)
	expect(a._active, "re-arms following modal close")
	var pre_wake_slots = g._title_devices.duplicate()
	pad(JOY_BUTTON_A)
	pad(JOY_BUTTON_A, false)
	expect(not a._active and g._title_devices == pre_wake_slots and not g._title_picker.visible, "first controller A dismisses without joining or starting")
	a._process(0.25)
	g._open_title_settings()
	await process_frame
	a._process(90.0)
	expect(not a._active, "actual Settings modal respects attract guard")
	g.pause._back()
	await process_frame
	a._process(60.0)
	expect(a._active, "returns after Settings")
	var touch := InputEventScreenTouch.new()
	touch.position = Vector2(200, 200)
	touch.pressed = true
	root.push_input(touch, true)
	expect(not a._active and not g._title_picker.visible, "touch immediately dismisses")
	a._process(0.25)
	a._process(60.0)
	expect(a._active, "re-arms for natural completion")
	a.set_process(true)
	await create_timer(7.5).timeout
	expect(not a._active and not title._theme.stream_paused and not a._unavailable, "actual video finishes and title track returns")
	a.set_process(false)
	g.queue_free()
	await process_frame
	print("TITLE ATTRACT LIVE ", passed, " passed / ", failed, " failed")
	quit(0 if failed == 0 else 1)
