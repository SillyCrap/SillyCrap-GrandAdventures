extends CanvasLayer
## Fullscreen skippable opening film. Plays a baked video and, when a cues
## JSON sits beside it, draws those subtitles. The game narrator stays silent:
## any narration belongs in the film's own soundtrack.
##
## Drop-in files, none of which are required until the owner supplies them:
##   res://assets/video/opening.ogv
##   res://assets/video/opening_720.ogv   (low / medium quality, and Android)
##   res://assets/video/opening_cues.json
## The existing live 3D title and opening chapter remain separate.

signal finished

const Cues := preload("res://scripts/story/video_cues.gd")
const FULL := "res://assets/video/opening.ogv"
const LIGHT := "res://assets/video/opening_720.ogv"
const CUES := "res://assets/video/opening_cues.json"

var _player: VideoStreamPlayer
var _fade: ColorRect
var _speaker: Label
var _subtitle: Label
var _skip: Label
var _cues: Array = []
var _shown := ""
var _done := false
var _skip_armed := false
var _stream_path := ""
var _elapsed := 0.0
var _last_position := -1.0
var _stall := 0.0
const STALL_SECONDS := 4.0


static func chosen_stream() -> String:
	var light := _wants_light()
	if light and ResourceLoader.exists(LIGHT):
		return LIGHT
	if ResourceLoader.exists(FULL):
		return FULL
	if ResourceLoader.exists(LIGHT):
		return LIGHT
	return ""


static func available() -> bool:
	return not chosen_stream().is_empty()


static func _wants_light() -> bool:
	# Current main uses these real graphics settings, not quality_preset.
	return OS.has_feature("android") or int(SaveGame.get_setting("material_quality")) == 1 or int(SaveGame.get_setting("texture_detail")) == 0


func play(stream_path := "", cues_path := "") -> void:
	layer = 95
	process_mode = Node.PROCESS_MODE_ALWAYS
	_stream_path = stream_path if not stream_path.is_empty() else chosen_stream()
	var cue_file := cues_path
	if cue_file.is_empty():
		cue_file = CUES if FileAccess.file_exists(CUES) else Cues.sidecar_for(_stream_path)
	_cues = Cues.load_cues(cue_file)
	_build()
	if _stream_path.is_empty() or not ResourceLoader.exists(_stream_path):
		_finish(true)
		return
	var stream := load(_stream_path) as VideoStream
	if stream == null:
		_finish(true)
		return
	_player.stream = stream
	_player.play()
	await get_tree().process_frame
	if _done: return
	var tween := create_tween()
	tween.tween_property(_fade, "modulate:a", 0.0, 0.45)


func _build() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(black)
	var frame := AspectRatioContainer.new()
	frame.ratio = 16.0 / 9.0
	frame.stretch_mode = AspectRatioContainer.STRETCH_FIT
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(frame)
	_player = VideoStreamPlayer.new()
	_player.name = "OpeningFilm"
	_player.expand = true
	_player.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_player.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_player.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_player.bus = &"Master"
	# Trailer sits about 1 dB above the loading film; match that film so the
	# handoff into the quieter title theme is not a jump in level.
	_player.volume_db = -1.0
	_player.finished.connect(_on_film_finished)
	frame.add_child(_player)
	_speaker = _label(20, Color("#ffd27a"))
	_subtitle = _label(28, Color("#fff6e4"))
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_skip = _label(18, Color("#ffe3b0"))
	_skip.text = "Any button to skip"
	_skip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(_speaker)
	root.add_child(_subtitle)
	root.add_child(_skip)
	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_fade)
	_fit()
	if get_viewport() and not get_viewport().size_changed.is_connected(_fit):
		get_viewport().size_changed.connect(_fit)


func _label(size: int, color: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.02, 0.01, 0.02, 0.88))
	label.add_theme_constant_override("outline_size", 8)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.visible = false
	return label


func _fit() -> void:
	if get_viewport() == null or _subtitle == null:
		return
	var size := get_viewport().get_visible_rect().size
	var scale := clampf(size.y / 720.0, 0.85, 2.4)
	_subtitle.add_theme_font_size_override("font_size", int(round(28.0 * scale)))
	_speaker.add_theme_font_size_override("font_size", int(round(20.0 * scale)))
	_skip.add_theme_font_size_override("font_size", int(round(18.0 * scale)))
	_speaker.position = Vector2(size.x * 0.08, size.y * 0.78)
	_speaker.size = Vector2(size.x * 0.84, 28.0 * scale)
	_subtitle.position = Vector2(size.x * 0.08, size.y * 0.82)
	_subtitle.size = Vector2(size.x * 0.84, size.y * 0.12)
	_skip.position = Vector2(size.x * 0.55, size.y - 42.0 * scale)
	_skip.size = Vector2(size.x * 0.40, 28.0 * scale)
	_skip.visible = true


func _process(_dt: float) -> void:
	if _done or not is_instance_valid(_player):
		return
	_elapsed += minf(_dt, 0.1)
	_skip_armed = _elapsed >= 0.60
	var position := _player.stream_position
	if position > _last_position + 0.001:
		_last_position = position
		_stall = 0.0
	else:
		_stall += minf(_dt, 0.1)
	if _stall >= STALL_SECONDS:
		_finish(true) # Failed decoding must not trap launch.
		return
	if _player.is_playing():
		_show_cue(Cues.cue_at(_cues, position))


func _show_cue(cue: Dictionary) -> void:
	var text := String(cue.get("text", ""))
	if text == _shown:
		return
	_shown = text
	_subtitle.text = text
	_subtitle.visible = not text.is_empty()
	var who := String(cue.get("speaker", ""))
	_speaker.text = who
	_speaker.visible = not who.is_empty() and not text.is_empty()


func _input(event: InputEvent) -> void:
	var pressed := (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton or event is InputEventScreenTouch) and event.is_pressed()
	if pressed:
		get_viewport().set_input_as_handled()
		if _skip_armed and not _done and not event.is_echo():
			_finish(true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and _skip_armed and not _done:
		_finish(true)


func _on_film_finished() -> void:
	_finish(false)


func _finish(immediate := false) -> void:
	if _done:
		return
	_done = true
	_skip_armed = false
	# Natural end: keep the last title frame and let the final chord drain
	# before the picture is stopped. A skip can cut immediately.
	if not immediate:
		await get_tree().create_timer(0.35).timeout
	if immediate and is_instance_valid(_player):
		_player.stop()
	var tween := create_tween()
	tween.tween_property(_fade, "modulate:a", 1.0, 0.32)
	await tween.finished
	if is_instance_valid(_player):
		_player.stop()
	finished.emit()
	queue_free()
