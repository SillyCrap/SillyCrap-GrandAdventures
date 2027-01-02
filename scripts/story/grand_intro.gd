extends CanvasLayer
## Skippable in-engine opening. Plays at the device's native resolution in its own viewport.
## Any confirm/cancel/touch skips. Narration uses existing narrator recordings when present.

signal finished

const Stage := preload("res://scripts/story/cinematic_stage.gd")
const Overlay := preload("res://scripts/story/cinematic_overlay.gd")
const Voice := preload("res://scripts/story/cinematic_voice.gd")
const Lines := preload("res://scripts/story/cinematic_lines.gd")

var _viewport: SubViewport
var _stage: Node3D
var _overlay: CanvasLayer
var _voice: Node
var _time := 0.0
var _shot := -1
var _done := false
var _skip_armed := false
var _shots: Array = []

func play() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_view()
	_overlay = Overlay.new()
	add_child(_overlay)
	_overlay.setup()
	_voice = Voice.new()
	add_child(_voice)
	_shots = _timeline()
	_overlay.fade.modulate.a = 1.0
	_overlay.set_letterbox(1.0)
	await get_tree().process_frame
	_skip_armed = true
	_advance(0)

func _build_view() -> void:
	var holder := SubViewportContainer.new()
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.stretch = false
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.handle_input_locally = false
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_viewport.msaa_3d = Viewport.MSAA_4X if not OS.has_feature("android") else Viewport.MSAA_2X
	var screen := DisplayServer.window_get_size()
	if screen.x < 64 or screen.y < 64:
		screen = Vector2i(1920, 1080)
	_viewport.size = screen
	holder.add_child(_viewport)
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var quality := 2
	if OS.has_feature("android"):
		quality = 1
	_stage = Stage.new()
	_viewport.add_child(_stage)
	_stage.build(quality)
	_apply_view_size()
	get_viewport().size_changed.connect(_apply_view_size)

func _apply_view_size() -> void:
	if _viewport == null:
		return
	var screen := get_viewport().get_visible_rect().size
	_viewport.size = Vector2i(maxi(64, int(screen.x)), maxi(64, int(screen.y)))

func _timeline() -> Array:
	return [
		{"t": 0.0, "mood": "sunrise", "line": "cine_intro_ridge", "title": "", "cam": [Vector3(0.4, 5.2, 10.5), Vector3(0.2, 3.6, 1.0)], "heroes": [Vector3(-0.6, 0, 1.2), Vector3(1.0, 0, 1.4)], "anim": [&"idle", &"idle"]},
		{"t": 6.2, "mood": "sunrise", "line": "cine_intro_heroes", "title": "THE GRAND ADVENTURES\nOF STIFFLES & LARRY", "cam": [Vector3(0.15, 3.4, 6.6), Vector3(0.1, 2.8, 1.05)], "heroes": [Vector3(-0.8, 0, 1.0), Vector3(1.0, 0, 1.15)], "anim": [&"happy", &"idle"]},
		{"t": 12.4, "mood": "sunrise", "line": "map1", "title": "", "cam": [Vector3(0.1, 3.3, 4.6), Vector3(0.1, 2.9, 1.5)], "map": true, "heroes": [Vector3(-1.4, 0, 0.4), Vector3(1.5, 0, 0.5)], "anim": [&"sniff", &"idle"]},
		{"t": 18.2, "mood": "summit", "line": "terrace", "title": "", "cam": [Vector3(-6, 6.5, 12), Vector3(0, 4.2, -6)], "heroes": [Vector3(-0.4, 0, -1.5), Vector3(1.1, 0, -2.2)], "anim": [&"walk", &"walk"]},
		{"t": 23.4, "mood": "blizzard", "line": "storm1", "title": "", "cam": [Vector3(4, 4.2, 9), Vector3(0, 3.2, 0)], "heroes": [Vector3(-0.5, 0, 0.2), Vector3(0.9, 0, 0.0)], "anim": [&"brace", &"brace"]},
		{"t": 28.2, "mood": "camp", "line": "fire1", "title": "", "cam": [Vector3(-4.2, 3.1, 11.2), Vector3(-6.2, 2.4, 8.0)], "heroes": [Vector3(-5.4, 0, 7.2), Vector3(-7.2, 0, 7.4)], "anim": [&"sit", &"sit"]},
		{"t": 33.4, "mood": "sunset", "line": "win", "title": "", "cam": [Vector3(0, 5.8, 10), Vector3(0.2, 4.6, -2)], "heroes": [Vector3(-0.7, 0, -3.2), Vector3(1.0, 0, -3.4)], "anim": [&"sit", &"sit"]},
	]

func _process(dt: float) -> void:
	if _done or _shots.is_empty():
		return
	_time += dt
	_overlay.fade.modulate.a = maxf(0.0, _overlay.fade.modulate.a - dt * 0.7)
	if _shot + 1 < _shots.size() and _time >= float(_shots[_shot + 1].t):
		_advance(_shot + 1)
	_drive_camera(dt)
	if _shot == _shots.size() - 1 and _time >= float(_shots[_shot].t) + 5.4:
		_finish()

func _advance(index: int) -> void:
	_shot = index
	var shot: Dictionary = _shots[index]
	_stage.set_mood(String(shot.mood))
	_stage.place_heroes(shot.heroes[0], shot.heroes[1])
	_stage.play(_stage.stiffles, shot.anim[0])
	_stage.play(_stage.larry, shot.anim[1])
	_stage.map_card.visible = bool(shot.get("map", false))
	if _stage.map_card.visible:
		_stage.map_card.position = Vector3(0.1, _stage.ground_height(0.1, 1.5) + 1.5, 1.5)
		_stage.map_card.rotation_degrees = Vector3(-12, 18, 0)
	_overlay.show_title(String(shot.get("title", "")))
	var line := String(shot.line)
	_overlay.show_line("Narrator", Lines.text_for(line))
	_voice.speak(line, 3.2)
	_cam_from = _stage.camera.global_position if _shot > 0 else shot.cam[0]
	_cam_look_from = shot.cam[1]
	_shot_age = 0.0

var _cam_from := Vector3.ZERO
var _cam_look_from := Vector3.ZERO
var _shot_age := 0.0

func _drive_camera(dt: float) -> void:
	if _shot < 0:
		return
	_shot_age += dt
	var shot: Dictionary = _shots[_shot]
	var dest: Vector3 = shot.cam[0]
	var look: Vector3 = shot.cam[1]
	var u := clampf(_shot_age / 2.4, 0.0, 1.0)
	u = u * u * (3.0 - 2.0 * u)
	var from: Vector3 = _cam_from
	_stage.camera.global_position = from.lerp(dest, u) + Vector3(sin(_time * 0.35) * 0.08, sin(_time * 0.5) * 0.04, 0)
	_stage.camera.look_at(look + Vector3(0, 0.8, 0), Vector3.UP)
	_stage.camera.fov = lerpf(46.0, 36.0, u) if _shot in [1, 2, 6] else 42.0

func _input(event: InputEvent) -> void:
	if not _skip_armed or _done:
		return
	var pressed := (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton or event is InputEventScreenTouch) and event.is_pressed()
	if pressed and not event.is_echo():
		get_viewport().set_input_as_handled()
		_finish()

func _finish() -> void:
	if _done:
		return
	_done = true
	_voice.stop()
	var tween := create_tween()
	tween.tween_property(_overlay.fade, "modulate:a", 1.0, 0.35)
	await tween.finished
	finished.emit()
	queue_free()
