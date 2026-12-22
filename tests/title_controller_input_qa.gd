extends SceneTree
## Exercises the live Main title router and Pause GUI through viewport input events.
const PAD := 3 # Nonzero ID: no reliance on the default gameplay binding.
const GUEST_PAD := 4
var failures := 0
var passed := 0

func _initialize() -> void:
	run.call_deferred()

func expect(ok: bool, label: String) -> void:
	if ok:
		passed += 1
		print("PASS ", label)
	else:
		failures += 1
		push_error("FAIL " + label)

func run() -> void:
	var g = load("res://scenes/main.tscn").instantiate()
	g.force_mobile_budget = true
	root.add_child(g)
	current_scene = g
	while g.pause == null or not g.is_processing():
		await process_frame
	var title = g._title_front
	var pick = g._title_picker
	axis(PAD, .08)
	expect(g._title_devices.is_empty(), "stick drift doesn't join or control")
	press(PAD, JOY_BUTTON_DPAD_DOWN)
	expect(title._intro_done and root.gui_get_focus_owner() == title.play_button, "first D-pad press reveals the title without picking an option")
	expect(g._title_devices == [PAD], "first active pad joins without requiring A")
	press(PAD, JOY_BUTTON_DPAD_DOWN)
	expect(root.gui_get_focus_owner() == title.online_button, "D-pad moves and skips disabled Load")
	axis(PAD, .85)
	expect(root.gui_get_focus_owner() == title.settings_button, "left stick moves focus")
	axis(PAD, .91)
	expect(root.gui_get_focus_owner() == title.settings_button, "held axis doesn't advance twice")
	axis(PAD, 0.)
	axis(PAD, .8)
	expect(root.gui_get_focus_owner() == title.quit_button, "neutral stick rearms; hidden updater is skipped in favor of Quit")
	axis(PAD, 0.)
	axis(PAD, .8)
	expect(root.gui_get_focus_owner() == title.play_button, "Quit wraps to New Game")
	press(GUEST_PAD, JOY_BUTTON_A)
	press(GUEST_PAD, JOY_BUTTON_DPAD_DOWN)
	expect(g._title_devices == [PAD, GUEST_PAD] and root.gui_get_focus_owner() == title.play_button, "second pad joins without stealing focus")
	press(GUEST_PAD, JOY_BUTTON_BACK)
	expect(g._title_devices == [PAD], "secondary pad can leave the title party")
	press(PAD, JOY_BUTTON_A)
	await process_frame
	expect(pick.visible and not g.is_playing(), "A opens the live New Game picker without starting")
	press(PAD, JOY_BUTTON_B)
	expect(not pick.visible and root.gui_get_focus_owner() == title.play_button, "B backs out of the picker")

	# Begin a keyboard-hosted session, then switch input without creating a second
	# gameplay seat; keyboard and first controller share Player 1.
	g._title_device_changed(PAD, false)
	key(KEY_DOWN)
	expect(g._title_devices == [-1] and root.gui_get_focus_owner() == title.online_button, "keyboard navigation owns its gameplay seat")
	press(PAD, JOY_BUTTON_A)
	await process_frame
	expect(g.pause.is_open() and g.pause.page == "net" and g._title_devices == [PAD], "first pad takes P1 and opens Host/Join after keyboard use")
	var original := root.gui_get_focus_owner()
	press(GUEST_PAD, JOY_BUTTON_DPAD_DOWN)
	expect(root.gui_get_focus_owner() == original, "another pad can't steer the online menu")
	press(PAD, JOY_BUTTON_DPAD_DOWN)
	expect(root.gui_get_focus_owner() != original, "D-pad reaches online menu controls on nonzero device")
	press(PAD, JOY_BUTTON_B)
	expect(not g.pause.is_open() and root.gui_get_focus_owner() == title.play_button, "B closes Host/Join")
	key(KEY_UP)
	key(KEY_UP)
	key(KEY_ENTER)
	await process_frame
	expect(g.pause.is_open() and g.pause.page == "settings", "keyboard still opens Settings")
	var current := root.gui_get_focus_owner()
	axis(PAD, .85)
	axis(PAD, 0.)
	expect(root.gui_get_focus_owner() != current, "pad left stick can drive keyboard-opened Settings")
	press(PAD, JOY_BUTTON_B)
	expect(not g.pause.is_open(), "B closes title Settings")
	key(KEY_ENTER)
	await process_frame
	expect(pick.visible, "keyboard accept still opens New Game")
	key(KEY_ESCAPE)
	expect(not pick.visible, "keyboard Escape still dismisses the picker")

	g.queue_free()
	await process_frame
	print("TITLE CONTROLLER INPUT ", passed, " passed / ", failures, " failed")
	quit(0 if failures == 0 else 1)

func press(device: int, button: JoyButton) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.device = device
		e.button_index = button
		e.pressed = down
		e.pressure = float(down)
		root.push_input(e, true)

func axis(device: int, value: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = device
	e.axis = JOY_AXIS_LEFT_Y
	e.axis_value = value
	root.push_input(e, true)

func key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		root.push_input(e, true)
