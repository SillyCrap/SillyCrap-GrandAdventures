extends CanvasLayer
## Count completed startup stages; these are not estimates of seconds remaining.
## A small isolated draw uses selected real materials without submitting the mountain.
## Godot and the GPU driver own their caches and invalidation.
const WARMED := &"startup_spawn_sample_drawn"
const PHASES := 5
const BUDDY := preload("res://scripts/loading_stiffles.gd")
const HEY := preload("res://assets/ui/loading_stiffles/stiffles_hey.wav")
const HAPPY := preload("res://assets/ui/loading_stiffles/stiffles_happy.wav")
const TAP := preload("res://assets/ui/loading_stiffles/stiffles_tap.wav")
var status: Label
var bar: ProgressBar
var _drew := false
var _box: VBoxContainer
var _lane: Control
var _goat: BUDDY
var _voice: AudioStreamPlayer
var _last_value := 0.0
var _sound_ms := -3000


func _ready() -> void:
	name = "StartupProgress"
	layer = 55
	var screen := ColorRect.new()
	screen.color = Color("#131c29")
	add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_STOP
	var center := CenterContainer.new()
	screen.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_box = VBoxContainer.new()
	get_viewport().size_changed.connect(_fit)
	_fit()
	_box.add_theme_constant_override("separation", 14)
	center.add_child(_box)
	var title := Label.new()
	title.text = "STIFFLES & LARRY"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color("#ffc86a"))
	title.add_theme_font_size_override("font_size", 38)
	_box.add_child(title)
	status = Label.new()
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.add_theme_font_size_override("font_size", 20)
	_box.add_child(status)
	_lane = Control.new()
	_lane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lane.custom_minimum_size.y = 110
	_box.add_child(_lane)
	_goat = BUDDY.new()
	_goat.scale = Vector2.ONE * 0.26
	_lane.add_child(_goat)
	_voice = AudioStreamPlayer.new()
	_voice.bus = &"Voice"
	_voice.volume_db = -14.0
	add_child(_voice)
	bar = ProgressBar.new()
	bar.max_value = PHASES
	bar.step = 0.01
	bar.show_percentage = false
	bar.custom_minimum_size.y = 12
	bar.add_theme_stylebox_override("background", _track(Color("#344457")))
	bar.add_theme_stylebox_override("fill", _track(Color("#ffc86a")))
	_box.add_child(bar)


func _fit() -> void:
	_box.custom_minimum_size.x = clampf(get_viewport().get_visible_rect().size.x * 0.58, 240.0, 720.0)


func _track(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(4)
	return style


func _process(dt: float) -> void:
	if film:
		_film_t += minf(dt, 0.10)
		if is_instance_valid(_film_progress):
			_film_progress.value = bar.value
		_skip.modulate.a = clampf(_film_t - 0.8, 0.0, 0.85)
		var position := film.stream_position
		if position > _film_position + 0.001:
			_film_position = position
			_film_stall = 0.0
		else:
			# Count responsive decoder polls, not the wall time of a blocked renderer/frame.
			# A hitch during threaded loading is not evidence that the decoder has failed.
			_film_stall += minf(dt, 0.10)
		if _film_stall >= OPENING.STALL_SECONDS: # Retry smaller native tier, then release startup.
			if not _retry_lower_film():
				_end_film()
	var walking := absf(bar.value - _last_value) > 0.001
	var gravity := Input.get_gravity() if OS.has_feature("android") or OS.has_feature("ios") else Vector3.ZERO
	var tilt := _goat.pose(dt, gravity, walking)
	var margin := minf(61.0, _lane.size.x * 0.5)
	var x := lerpf(margin, _lane.size.x - margin, bar.value / PHASES)
	_goat.position = Vector2(clampf(x + tilt * 17.0, margin - 8.0, _lane.size.x - margin + 8.0),
		_lane.size.y - 2.0 - (1.6 * absf(sin(_goat._clock * 22.0)) if walking else 0.0))
	_last_value = bar.value


func show_phase(completed: int, label: String) -> void:
	status.text = label
	if is_instance_valid(_film_status):
		_film_status.text = label
	# Sparse authentic cues. Use the regular Voice bus; honor mute before play.
	var now := Time.get_ticks_msec()
	if not film_active() and completed < PHASES and now - _sound_ms >= 1500:
		var clip: AudioStream = HEY if completed == 0 else (HAPPY if completed == 3 else TAP)
		_voice.stream = clip
		_voice.play()
		_sound_ms = now
	if bar.value < completed:
		# Only animate a completed milestone, never creep ahead while blocked.
		var entry := create_tween()
		entry.tween_property(bar, "value", float(completed), 0.12)
		await entry.finished
	# Permit a frame without hanging on a GPU signal when minimized.
	await get_tree().process_frame
	await get_tree().process_frame


# ------------------------------------------------------------------ the opening film

const OPENING := preload("res://scripts/story/video_intro.gd")
const INTRO_SHOWN := OPENING.INTRO_SHOWN
signal film_done
var film: VideoStreamPlayer
var _skip: Label
var _film_t := 0.0
var _film_position := -1.0
var _film_stall := 0.0
var _film_stream_path := ""
var _film_switching := false
var _film_fading := false
var _film_status: Label
var _film_progress: ProgressBar


func film_active() -> bool:
	return film != null or _film_fading


## Play the approved in-engine opening itself over startup, never the
## previous loading movie. The title fallback shares this one-shot guard.
func roll_film() -> bool:
	if film_active() or Game.has_meta(INTRO_SHOWN) or Game.has_meta(WARMED) or not SaveGame.get_setting("intro_film") \
			or "--no-film" in OS.get_cmdline_user_args():
		return false
	var path := OPENING.chosen_stream()
	var stream: VideoStream
	while not path.is_empty():
		stream = load(path) as VideoStream
		if stream != null: break
		path = OPENING.lower_stream(path)
	if stream == null:
		return false
	_film_stream_path = path
	Game.set_meta(INTRO_SHOWN, true)
	_voice.stop() # Do not play the loading goat voice on top of the intro soundtrack.
	var dark := ColorRect.new()
	dark.name = "Film"
	dark.color = Color.BLACK
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dark)
	var frame := AspectRatioContainer.new()
	frame.ratio = 16.0 / 9.0
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dark.add_child(frame)
	film = VideoStreamPlayer.new()
	film.stream = stream
	film.expand = true
	film.mouse_filter = Control.MOUSE_FILTER_IGNORE
	film.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	film.size_flags_vertical = Control.SIZE_EXPAND_FILL
	film.bus = &"Master"
	film.volume_db = -1.0 # Preserve the approved opening trailer sound level.
	film.finished.connect(_on_film_finished)
	frame.add_child(film)
	_skip = Label.new()
	_skip.text = "Any button to skip"
	_skip.add_theme_font_size_override("font_size", 18)
	_skip.add_theme_color_override("font_color", Color("#ffe3b0"))
	_skip.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	_skip.add_theme_constant_override("outline_size", 6)
	_skip.modulate.a = 0.0
	dark.add_child(_skip)
	_skip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 26)
	_film_status = Label.new()
	_film_status.text = status.text if not status.text.is_empty() else "Loading the adventure…"
	_film_status.add_theme_font_size_override("font_size", 15)
	_film_status.add_theme_color_override("font_color", Color("#ffe3b0"))
	_film_status.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_film_status.add_theme_constant_override("outline_size", 5)
	_film_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dark.add_child(_film_status)
	_film_status.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 24)
	# Keep the same real five-stage loading progress on screen WITH the movie.
	# It is intentionally small so the original cinematic remains the main view.
	_film_progress = ProgressBar.new()
	_film_progress.max_value = PHASES
	_film_progress.step = 0.01
	_film_progress.value = bar.value
	_film_progress.show_percentage = false
	_film_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_film_progress.add_theme_stylebox_override("background", _track(Color(0.10, 0.13, 0.18, 0.80)))
	_film_progress.add_theme_stylebox_override("fill", _track(Color("#ffc86a")))
	dark.add_child(_film_progress)
	_film_progress.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_KEEP_SIZE)
	_film_progress.offset_left = 24
	_film_progress.offset_right = 220
	_film_progress.offset_top = -18
	_film_progress.offset_bottom = -10
	_film_t = 0.0
	_film_position = -1.0
	_film_stall = 0.0
	film.play()
	return true


func _retry_lower_film() -> bool:
	if not is_instance_valid(film): return false
	var path := OPENING.lower_stream(_film_stream_path)
	while not path.is_empty():
		var stream := load(path) as VideoStream
		if stream != null:
			_film_switching = true
			film.stop()
			_film_stream_path = path
			film.stream = stream
			_film_position = -1.0
			_film_stall = 0.0
			film.play()
			_film_switching = false
			return true
		path = OPENING.lower_stream(path)
	return false


func _on_film_finished() -> void:
	if not _film_switching: _end_film()


# Bounded: minimized windows/slow decoders must never delay the resource request indefinitely.
func first_film_frame() -> void:
	var deadline := Time.get_ticks_msec() + 900
	while is_instance_valid(film) and film.stream_position < 0.05 and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	if is_instance_valid(film):
		await get_tree().process_frame


func film_over() -> void:
	if film_active():
		await film_done


func _input(e: InputEvent) -> void:
	if film == null or _film_t < 0.6:                                      # (not the press that started the game)
		return
	var pressed: bool = (e is InputEventKey or e is InputEventMouseButton or e is InputEventJoypadButton or e is InputEventScreenTouch) and e.is_pressed()
	if pressed and not e.is_echo():
		get_viewport().set_input_as_handled()
		_end_film()


func _end_film() -> void:
	if film == null:
		return
	film.stop()
	var dark := get_node("Film") as Control
	film = null
	_film_fading = true
	var out := create_tween()
	out.tween_property(dark, "modulate:a", 0.0, 0.35)
	await out.finished
	dark.queue_free()
	_film_status = null
	_film_progress = null
	_film_fading = false
	film_done.emit()


func draw_material_sample(world_view: Viewport, materials: Array[Material]) -> bool:
	if materials.is_empty():
		return false
	var observer := SubViewport.new()
	observer.name = "StartupGraphicsSample"
	observer.size = Vector2i(126, 54)
	observer.own_world_3d = true
	observer.msaa_3d = world_view.msaa_3d
	observer.use_taa = world_view.use_taa
	observer.screen_space_aa = world_view.screen_space_aa
	observer.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(observer)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 2.5, 4.0)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = maxf(1.6, materials.size() * 0.72)
	observer.add_child(camera)
	camera.look_at(Vector3.ZERO)
	camera.make_current()
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42.0, -26.0, 0.0)
	observer.add_child(sun)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(1.12, 0.30, 0.90)
	for i in materials.size():
		var patch := MeshInstance3D.new()
		patch.position.x = (i - (materials.size() - 1) * 0.5) * 1.20
		patch.mesh = mesh
		patch.material_override = materials[i]
		observer.add_child(patch)
	_drew = false
	RenderingServer.frame_post_draw.connect(_sample_frame, CONNECT_ONE_SHOT)
	observer.render_target_update_mode = SubViewport.UPDATE_ONCE
	for i in range(4):
		await get_tree().process_frame
		if _drew:
			break
	var completed := _drew
	observer.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if RenderingServer.frame_post_draw.is_connected(_sample_frame):
		RenderingServer.frame_post_draw.disconnect(_sample_frame)
	observer.queue_free()
	return completed


func _sample_frame() -> void:
	_drew = true
