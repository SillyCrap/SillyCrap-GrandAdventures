extends CanvasLayer
## A title-only, idle attract reel. Kept independent of title/save/update menu code.
## Wake input is eaten so a player cannot accidentally select New Game underneath it.

const FILM := "res://assets/video/title_attract.ogv"
const REEL := preload("res://scripts/story/attract_reel.gd")
## Owner asked for attract after about 20-30 seconds of title idle.
const IDLE_SECONDS := 25.0
var idle_seconds := IDLE_SECONDS
const WAKE_GUARD_SECONDS := 0.20
const STALL_SECONDS := 3.0

var _idle := 0.0
var _wake_guard := 0.0
var _active := false
var _unavailable := false
var _cover: Control
var _player: VideoStreamPlayer
var _front: Control
var _theme: AudioStreamPlayer
var _theme_was_paused := false
var _stage: SubViewport
var _stage_previous := SubViewport.UPDATE_DISABLED
var _last_position := -1.0
var _stalled := 0.0
var _reel_index := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100
	_cover = Control.new()
	_cover.name = "TitleAttractCover"
	add_child(_cover)
	_cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cover.mouse_filter = Control.MOUSE_FILTER_STOP
	var black := ColorRect.new()
	black.color = Color.BLACK
	_cover.add_child(black)
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame := AspectRatioContainer.new()
	frame.ratio = 16.0 / 9.0
	frame.stretch_mode = AspectRatioContainer.STRETCH_FIT
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cover.add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_player = VideoStreamPlayer.new()
	_player.name = "TitleAttractVideo"
	_player.expand = true
	_player.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_player.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_player.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_player.bus = &"Music" if AudioServer.get_bus_index(&"Music") >= 0 else &"Master"
	_player.finished.connect(_finish)
	frame.add_child(_player)
	_cover.hide()

func _eligible() -> bool:
	if _unavailable or "--no-film" in OS.get_cmdline_user_args() or not bool(SaveGame.get_setting("intro_film")):
		return false
	var main := get_parent()
	if not is_instance_valid(main) or main.get("state") != 0 or bool(main.get("_title_loading")):
		return false
	var front = main.get("_title_front")
	if not is_instance_valid(front) or not front.is_visible_in_tree() or not bool(front.get("_intro_done")):
		return false
	var menu = front.get("_menu")
	if not is_instance_valid(menu) or not menu.is_visible_in_tree():
		return false # Settings, New/Load, online dialogs, and startup never attract.
	var picker = main.get("_title_picker")
	if is_instance_valid(picker) and picker.is_visible_in_tree():
		return false
	var pause = main.get("pause")
	if is_instance_valid(pause) and pause.is_open():
		return false
	var updater = main.get("updater")
	if is_instance_valid(updater) and String(updater.get("state")) in ["downloading", "verifying", "restarting"]:
		return false
	if DisplayServer.get_name() != "headless" and not get_window().has_focus():
		return false
	return true

func _process(dt: float) -> void:
	_wake_guard = maxf(0.0, _wake_guard - dt)
	if not _eligible():
		if _active:
			_finish()
		_idle = 0.0
		return
	if _active:
		return
	if _wake_guard > 0.0:
		return
	_idle += dt
	if _idle >= idle_seconds:
		_begin()

func _begin() -> void:
	_idle = 0.0
	if _active or not _eligible():
		return
	_front = get_parent().get("_title_front") as Control
	_theme = _front.get("_theme") as AudioStreamPlayer if is_instance_valid(_front) else null
	if is_instance_valid(_theme):
		_theme_was_paused = _theme.stream_paused
		_theme.stream_paused = true
	_stage = _front.get("_stage") as SubViewport if is_instance_valid(_front) else null
	if is_instance_valid(_stage):
		_stage_previous = _stage.render_target_update_mode
		_stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_active = true
	_cover.hide()
	var reel = REEL.new()
	reel.name = "AttractReel"
	add_child(reel)
	reel.finished.connect(_finish)
	reel.play(_reel_index)
	_reel_index = (_reel_index + 1) % 6

func _finish() -> void:
	if not _active:
		return
	_active = false
	if is_instance_valid(_player):
		_player.stop()
		_player.stream = null
	var reel := get_node_or_null("AttractReel")
	if reel:
		reel.queue_free()
	if is_instance_valid(_cover):
		_cover.hide()
	if is_instance_valid(_theme):
		_theme.stream_paused = _theme_was_paused
	if is_instance_valid(_stage) and is_instance_valid(_front) and _front.is_visible_in_tree():
		_stage.render_target_update_mode = _stage_previous
	_theme = null
	_stage = null
	_front = null
	_idle = 0.0
	_stalled = 0.0

func _meaningful(event: InputEvent) -> bool:
	if event is InputEventJoypadMotion:
		return absf(event.axis_value) >= 0.50
	if event is InputEventMouseMotion:
		return event.relative.length() >= 1.0
	return event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton \
		or event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventGesture

func _input(event: InputEvent) -> void:
	if not _meaningful(event):
		return
	_idle = 0.0
	if _active:
		_finish()
		_wake_guard = WAKE_GUARD_SECONDS
		get_viewport().set_input_as_handled()
	elif _wake_guard > 0.0:
		# Consume duplicated mouse-from-touch and held controller/key wake events.
		get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_FOCUS_IN \
		or what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_idle = 0.0
		if _active:
			_finish()
			_wake_guard = WAKE_GUARD_SECONDS

func _exit_tree() -> void:
	if _active:
		_finish()
