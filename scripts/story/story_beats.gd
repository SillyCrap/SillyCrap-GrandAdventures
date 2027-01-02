extends Node
## Short, skippable story beats on the real mountain. They never grant progress,
## move a player, or replace the opening-chapter authority.

const Overlay := preload("res://scripts/story/cinematic_overlay.gd")
const Voice := preload("res://scripts/story/cinematic_voice.gd")
const Lines := preload("res://scripts/story/cinematic_lines.gd")

var main
var _seen := {}
var _overlay: CanvasLayer
var _voice: Node
var _busy := false
var _restore: Camera3D
var _cam: Camera3D
var _left := 0.0

func setup(main_) -> Node:
	main = main_
	if main.story and not main.story.map_changed.is_connected(_on_map):
		main.story.map_changed.connect(_on_map)
	return self

func _process(dt: float) -> void:
	if main == null or main.state != main.State.PLAYING:
		return
	_watch_world()
	if not _busy:
		return
	_left -= dt
	if _left <= 0.0:
		_end()

func _watch_world() -> void:
	if main.weather and String(main.weather.kind) == "blizzard":
		_try("blizzard", "cine_beat_blizzard", "storm1")
	if main.level and main.players.size() > 0:
		var pet: Node3D = main.players[0].pet
		if pet and main.level.campfires.size() > 0:
			var fire = main.level.campfires[0]
			if pet.global_position.distance_to(fire.global_position) < 4.5:
				_try("camp", "cine_beat_camp", "fire1")
		if pet and pet.global_position.z < -180.0:
			_try("climb", "cine_beat_climb", "terrace")
		if pet and main.level.summit and pet.global_position.distance_to(main.level.summit.global_position) < 18.0:
			_try("summit", "cine_beat_summit", "summit_way")
	if main.day_cycle and float(main.day_cycle.get("light")) < 0.45 and _seen.has("summit"):
		_try("sunset", "cine_beat_sunset", "night1")

func _on_map(count: int) -> void:
	if count == 1:
		_try("map", "cine_intro_map", "map1")
	elif count >= 3:
		_try("map_done", "map3", "map3")

func _try(id: String, fresh: String, recorded: String) -> void:
	if _busy or _seen.has(id):
		return
	if main.story and main.get("_opening_cinematics") and false:
		return
	_seen[id] = true
	_play(fresh if Lines.text_for(fresh) != "" else recorded, recorded)

func _play(line: String, recorded: String) -> void:
	_busy = true
	_overlay = Overlay.new().setup()
	main.add_child(_overlay)
	_overlay.set_letterbox(1.0)
	_overlay.fade.modulate.a = 0.0
	_voice = Voice.new()
	main.add_child(_voice)
	var beat := recorded if Lines.has_recording(recorded) else line
	_overlay.show_line("Narrator", Lines.text_for(beat if Lines.text_for(beat) != "" else line))
	_left = _voice.speak(beat, 3.4)

func _borrow_camera() -> void:
	if main.players.is_empty():
		return
	var pl = main.players[0]
	if pl.cam == null or pl.cam.cam == null:
		return
	_restore = pl.cam.cam
	_cam = Camera3D.new()
	_cam.fov = 38.0
	main.add_child(_cam)
	var pet: Node3D = pl.pet
	_cam.global_position = pet.global_position + Vector3(2.4, 1.8, 3.2)
	_cam.look_at(pet.global_position + Vector3(0, 1.1, 0))
	_cam.current = true

func _end() -> void:
	_busy = false
	if _voice:
		_voice.stop()
		_voice.queue_free()
	if _overlay:
		_overlay.queue_free()
	if is_instance_valid(_cam):
		_cam.queue_free()
	if is_instance_valid(_restore):
		_restore.current = true
	_cam = null
	_restore = null

func _unhandled_input(event: InputEvent) -> void:
	if not _busy:
		return
	if (event is InputEventKey or event is InputEventJoypadButton or event is InputEventScreenTouch) and event.is_pressed():
		_end()
