extends CanvasLayer
class_name TouchControls
## On-screen controls for phones and tablets with no controller: a thumbstick on the left (it appears where
## your thumb lands), Jump / Action / Swap on the right, drag anywhere else on the right to turn the camera,
## and a pause button top-right. They drive player 1's actions, so everything else works as with a pad.
## Title buttons receive ordinary GUI touches. Gameplay controls appear only in play.

const PREFIX := "p1_"
var main
var stick_id := -1
var stick_origin := Vector2.ZERO
var stick_now := Vector2.ZERO
var look_id := -1
var look_camera: PetCamera
const TOUCH_LOOK := 1.25            # (a finger drag, in screen pixels, turns a little more than a mouse would)
var held := {}                     # touch index -> action name
var _touch_axes := {}              # only actions actually held by the touch stick
var root: Control
var buttons := {}                  # action -> [centre, radius, label]
var stick_base: Control
var stick_knob: Control
var shown := true
static var active := false              # on-screen overlay / touch presentation
static var stick_driven := false        # P1 only; analog touch stick sets the pace
var taps := 0


func setup(main_) -> TouchControls:
	main = main_
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	name = "TouchControls"
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.draw.connect(_draw_controls)
	add_child(root)
	_layout.call_deferred()
	return self


## Phones and tablets with no pad plugged in (or forced on for tests).
static func wanted() -> bool:
	return (DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")) and Input.get_connected_joypads().is_empty()


## Actual dynamic virtual signature legend, also used by character previews
## before the selected character's gameplay touch overlay exists.
static func signature_button_label(who:String,moving:bool,offline:bool)->String:
	if not moving:
		if who=="super_slug":return "Milk"
		if who=="cheeks":return "Honk"
		if who=="casey" and offline:return "Swig"
	return "Dodge"


func _layout() -> void:
	var sz := root.get_viewport_rect().size
	var r := clampf(sz.y * 0.085, 38.0, 80.0)
	var br := sz - Vector2(r * 2.2, r * 2.0)
	buttons = {
		"jump": [br, r * 1.15, "A"],
		"action": [br + Vector2(-r * 2.5, r * 0.4), r, "X"],
		"interact": [br + Vector2(r * 1.3, -r * 1.5), r * 0.75, "B"],
		"swap": [br + Vector2(-r * 0.4, -r * 2.5), r * 0.8, "Y"],
		"pause": [Vector2(sz.x - r * 0.9, r * 0.9), r * 0.6, "II"],
	}
	var host = main.player(1) if main else null
	if host and is_instance_valid(host.view):
		var prompt=host.view.get_node_or_null("ContextInteraction")
		if is_instance_valid(prompt) and prompt.has_method("fight_touch") and prompt.fight_touch():
			buttons["combat_guard"]=[br+Vector2(-r*.40,-r*4.55),r*.78,"Guard"]
			buttons["combat_strike"]=[br+Vector2(-r*4.45,-r*2.55),r*.80,"Strike"]
	# Only appear when this seat actually has an equipped crafted charge,
	# no extra screen clutter for ordinary berries or wild powers.
	var equipped: String=""
	if main and main.guest and is_instance_valid(main.net):
		if not main.net.guest_jui.is_empty():equipped=main.net.guest_jui[0].get("equipped","")
	else:equipped=Game.jui_conversions.row(1).equipped
	if not equipped.is_empty():
		buttons["jui"]=[br+Vector2(-r*2.38,-r*3.8),r*.72,"Jui"]
	if host and host.pet and (host.pet.who == "larry" or host.pet.who in preload("res://scripts/roster_moves.gd").EVADE):
		var moving:=stick_id>=0 and stick_now.distance_squared_to(stick_origin)>=r*r*.04
		var offline:bool=not main.guest and (not main.net or main.net.mode==NetCoop.Mode.OFF)
		var label:=signature_button_label(host.pet.who,moving,offline)
		buttons["signature"] = [br + Vector2(-r * 2.38, -r * 1.72), r * .78, label]


func _process(dt: float) -> void:
	var want: bool = main.is_playing() and (wanted() or main.get("force_touch") == true) and main.menu_for(1) == null and not (main.has_method("ferry_input_blocked") and main.ferry_input_blocked(1))
	active = want
	var changed:=want!=shown
	if changed:
		shown = want
		root.visible = want
		if not want:
			_release_all()
	if not shown:
		if changed and main.has_method("_hint"):main._hint()
		return
	_layout()
	if changed and main.has_method("_hint"):main._hint()
	# the stick: how far your thumb is from where it landed
	var v := Vector2.ZERO
	if stick_id >= 0:
		var r: float = buttons.jump[1] * 1.3
		v = (stick_now - stick_origin) / r
		if v.length() > 1.0:
			v = v.normalized()
	_axis("left", maxf(0.0, -v.x)); _axis("right", maxf(0.0, v.x))
	_axis("up", maxf(0.0, -v.y)); _axis("down", maxf(0.0, v.y))
	stick_driven = not _touch_axes.is_empty()
	root.queue_redraw()


func _axis(a: String, strength: float) -> void:
	var act := PREFIX + a
	if not InputMap.has_action(act):
		return
	if strength > 0.05:
		_touch_axes[a] = true
		Input.action_press(act, strength)
	elif _touch_axes.erase(a):
		_release_touch_action(a)


## Godot's action state is shared with physical InputMap events. Release only
## what this overlay pressed, preserving a physical key/pad still held.
func _release_touch_action(a: String) -> void:
	var act := PREFIX + a
	if not InputMap.has_action(act): return
	var strength := 0.0
	for event in InputMap.action_get_events(act):
		if event is InputEventKey:
			var down := Input.is_physical_key_pressed(event.physical_keycode) if event.physical_keycode != 0 else Input.is_key_pressed(event.keycode)
			if down: strength = 1.0
		elif event is InputEventJoypadButton and event.device >= 0 and Input.is_joy_button_pressed(event.device,event.button_index):
			strength = 1.0
		elif event is InputEventJoypadMotion and event.device >= 0:
			strength = maxf(strength,Input.get_joy_axis(event.device,event.axis)*signf(event.axis_value))
	if strength > InputMap.action_get_deadzone(act):
		Input.action_press(act, strength)
	else:
		Input.action_release(act)


func _input(e: InputEvent) -> void:
	if not shown or buttons.is_empty() or not main.is_playing() or main.menu_for(1) != null or (main.has_method("ferry_input_blocked") and main.ferry_input_blocked(1)):
		return
	if e is InputEventScreenTouch:
		_touch(e.index, e.position, e.pressed and not e.canceled)
	elif e is InputEventScreenDrag:
		if e.index == stick_id:
			stick_now = e.position
		elif e.index == look_id:                                     # the camera turns with your finger, one to one
			var scale := 1280.0 / maxf(root.get_viewport_rect().size.x, 1.0)       # (the same turn for the same swipe on any screen)
			if is_instance_valid(look_camera):
				look_camera.pending_drag += e.relative * TOUCH_LOOK * scale


func _touch(i: int, pos: Vector2, down: bool) -> void:
	if down:
		taps += 1
		if main and main.menu_for(1):
			return                                                    # (the menu's own buttons take the tap)
		# The context popup is an additional physical touch target for the
		# exact same mapped action; ordinary controls and bindings remain.
		var context_seat = main.player(1) if main else null
		if context_seat and is_instance_valid(context_seat.view):
			var context = context_seat.view.get_node_or_null("ContextInteraction")
			if is_instance_valid(context):
				var contextual:String=context.touch_action_at(pos)
				if not contextual.is_empty() and InputMap.has_action(PREFIX+contextual):
					if held.values().has(contextual):return
					held[i]=contextual
					Input.action_press(PREFIX+contextual)
					return
		for a in buttons:
			var b: Array = buttons[a]
			if pos.distance_to(b[0]) <= b[1] * 1.25:
				if a == "pause":
					main.open_menu(1)
					_release_all()
					return
				# A popup and the existing B circle represent the same action.
				# A second finger must not create a duplicate edge or release it.
				if held.values().has(a):return
				held[i] = a
				Input.action_press(PREFIX + a)
				return
		var sz := root.get_viewport_rect().size
		if pos.x < sz.x * 0.45 and stick_id < 0:
			stick_id = i; stick_origin = pos; stick_now = pos
		elif look_id < 0:
			var pl = main.player(1) if main else null
			if pl and is_instance_valid(pl.cam):
				look_id = i
				look_camera = pl.cam
				look_camera.touch_look_held = true
	else:
		if held.has(i):
			_release_touch_action(held[i])
			held.erase(i)
		if i == stick_id:
			stick_id = -1
		if i == look_id:
			_release_look()


func _release_look() -> void:
	if is_instance_valid(look_camera):
		look_camera.touch_look_held = false
	look_camera = null
	look_id = -1


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_release_all()


func _exit_tree() -> void:
	_release_all()
	active = false


func _release_all() -> void:
	for a in held.values():
		_release_touch_action(a)
	for a in _touch_axes:
		_release_touch_action(a)
	held.clear(); _touch_axes.clear(); stick_id = -1
	stick_driven = false
	if is_instance_valid(look_camera): look_camera.pending_drag = Vector2.ZERO
	_release_look()


func _draw_controls() -> void:
	if buttons.is_empty():
		_layout()
	if not shown or not main.is_playing() or main.menu_for(1):
		return
	var font := ThemeDB.fallback_font
	for a in buttons:
		var b: Array = buttons[a]
		var on := held.values().has(a)
		root.draw_circle(b[0], b[1], Color(1, 1, 1, 0.32 if on else 0.16))
		root.draw_arc(b[0], b[1], 0, TAU, 40, Color(1, 1, 1, 0.55), 3.0)
		var fs := int(b[1] * (.52 if b[2] in ["Guard","Strike"] else .59 if b[2] == "Dodge" else .8))
		var tw := font.get_string_size(b[2], HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		root.draw_string(font, b[0] + Vector2(-tw.x * 0.5, fs * 0.35), b[2], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, 0.85))
	if stick_id >= 0:
		var r: float = buttons.jump[1] * 1.3
		root.draw_circle(stick_origin, r, Color(1, 1, 1, 0.12))
		root.draw_arc(stick_origin, r, 0, TAU, 48, Color(1, 1, 1, 0.45), 3.0)
		var k := stick_now - stick_origin
		if k.length() > r:
			k = k.normalized() * r
		root.draw_circle(stick_origin + k, r * 0.45, Color(1, 1, 1, 0.45))
	else:                                                              # a hint of where the stick goes
		var sz := root.get_viewport_rect().size
		var r2: float = buttons.jump[1] * 1.3
		root.draw_arc(Vector2(r2 * 1.6, sz.y - r2 * 1.6), r2, 0, TAU, 48, Color(1, 1, 1, 0.25), 2.0)
