extends Node
## Shared state and controls. Player 1 is Stiffles, player 2 is Larry.
## Keyboard: P1 = WASD move, Q/E turn the camera, Space jump, F action, Tab swap;
##           P2 = arrows move, [ ] turn the camera, Period jump, Slash action.
## Pads: the first controller is P1, the second P2 (SillyPad phones show up as Xbox pads).

const ACTIONS := ["left", "right", "up", "down", "jump", "action", "swap", "start", "look_left", "look_right", "look_up", "look_down"]

var two_player := true
var honey := 0
var honey_total := 0
var checkpoint := Vector3(2, 1, 0)
var won := false

signal honey_changed(count: int, total: int)
signal checkpoint_changed(pos: Vector3)


func _ready() -> void:
	setup_input()


func reset() -> void:
	honey = 0
	honey_total = 0
	checkpoint = Vector3(2, 1, 0)
	won = false


func add_honey() -> void:
	honey += 1
	honey_changed.emit(honey, honey_total)


func set_checkpoint(pos: Vector3) -> void:
	if pos.x > checkpoint.x:
		checkpoint = pos
		checkpoint_changed.emit(pos)


func setup_input() -> void:
	for p in [1, 2]:
		for a in ACTIONS:
			var n := "p%d_%s" % [p, a]
			if not InputMap.has_action(n):
				InputMap.add_action(n, 0.35)
	_key("p1_left", KEY_A); _key("p1_right", KEY_D); _key("p1_up", KEY_W); _key("p1_down", KEY_S)
	_key("p1_jump", KEY_SPACE); _key("p1_action", KEY_F); _key("p1_action", KEY_E)
	_key("p1_swap", KEY_TAB); _key("p1_start", KEY_ENTER); _key("p1_start", KEY_ESCAPE)
	_key("p2_left", KEY_LEFT); _key("p2_right", KEY_RIGHT); _key("p2_up", KEY_UP); _key("p2_down", KEY_DOWN)
	_key("p2_jump", KEY_PERIOD); _key("p2_jump", KEY_KP_0); _key("p2_action", KEY_SLASH); _key("p2_action", KEY_KP_1)
	_key("p2_start", KEY_BACKSPACE)
	_key("p1_look_left", KEY_Q); _key("p1_look_right", KEY_E); _key("p1_look_up", KEY_R); _key("p1_look_down", KEY_V)
	_key("p2_look_left", KEY_BRACKETLEFT); _key("p2_look_right", KEY_BRACKETRIGHT)
	_key("p2_look_left", KEY_KP_4); _key("p2_look_right", KEY_KP_6); _key("p2_look_up", KEY_KP_8); _key("p2_look_down", KEY_KP_5)
	for p in [1, 2]:
		var d: int = p - 1
		_axis("p%d_left" % p, d, JOY_AXIS_LEFT_X, -1.0); _axis("p%d_right" % p, d, JOY_AXIS_LEFT_X, 1.0)
		_axis("p%d_up" % p, d, JOY_AXIS_LEFT_Y, -1.0); _axis("p%d_down" % p, d, JOY_AXIS_LEFT_Y, 1.0)
		_btn("p%d_left" % p, d, JOY_BUTTON_DPAD_LEFT); _btn("p%d_right" % p, d, JOY_BUTTON_DPAD_RIGHT)
		_btn("p%d_up" % p, d, JOY_BUTTON_DPAD_UP); _btn("p%d_down" % p, d, JOY_BUTTON_DPAD_DOWN)
		_btn("p%d_jump" % p, d, JOY_BUTTON_A)
		_btn("p%d_action" % p, d, JOY_BUTTON_X); _btn("p%d_action" % p, d, JOY_BUTTON_B)
		_btn("p%d_swap" % p, d, JOY_BUTTON_Y); _btn("p%d_start" % p, d, JOY_BUTTON_START)
		_axis("p%d_look_left" % p, d, JOY_AXIS_RIGHT_X, -1.0); _axis("p%d_look_right" % p, d, JOY_AXIS_RIGHT_X, 1.0)
		_axis("p%d_look_up" % p, d, JOY_AXIS_RIGHT_Y, -1.0); _axis("p%d_look_down" % p, d, JOY_AXIS_RIGHT_Y, 1.0)


func _key(action: String, key: Key) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = key
	InputMap.action_add_event(action, e)


func _btn(action: String, device: int, b: JoyButton) -> void:
	var e := InputEventJoypadButton.new()
	e.device = device
	e.button_index = b
	InputMap.action_add_event(action, e)


func _axis(action: String, device: int, axis: JoyAxis, dir: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = device
	e.axis = axis
	e.axis_value = dir
	InputMap.action_add_event(action, e)
