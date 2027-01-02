extends Node
## Plays the existing narrator voice for a cutscene beat and reports when the line is done.
## Missing recordings stay silent and leave the subtitle on screen.

signal line_finished(beat: String)

var player: AudioStreamPlayer
var current := ""
var _hold := 0.0

func _ready() -> void:
	player = AudioStreamPlayer.new()
	player.bus = &"Voice" if AudioServer.get_bus_index(&"Voice") >= 0 else &"Master"
	add_child(player)
	player.finished.connect(_on_finished)

func speak(beat: String, minimum := 2.4) -> float:
	stop()
	current = beat
	var text := CinematicLines.text_for(beat)
	if text.is_empty():
		_hold = 0.0
		return 0.0
	var voices_on := true
	if Engine.get_main_loop() is SceneTree:
		var save = load("res://scripts/save_game.gd")
		if save:
			voices_on = float(save.get_setting("voices")) > 0.01 and bool(save.get_setting("narrator"))
	var duration := minimum
	if voices_on and CinematicLines.has_recording(beat):
		var stream := load(CinematicLines.clip_path(beat)) as AudioStream
		if stream:
			player.stream = stream
			player.play()
			duration = maxf(minimum, stream.get_length() + 0.25)
	_hold = duration
	return duration

func stop() -> void:
	current = ""
	_hold = 0.0
	if player:
		player.stop()
		player.stream = null

func busy() -> bool:
	return _hold > 0.0 or (player != null and player.playing)

func _process(dt: float) -> void:
	if _hold <= 0.0:
		return
	_hold -= dt
	if _hold <= 0.0 and current != "":
		var done := current
		current = ""
		line_finished.emit(done)

func _on_finished() -> void:
	if current != "" and _hold <= 0.35:
		var done := current
		current = ""
		_hold = 0.0
		line_finished.emit(done)

const CinematicLines := preload("res://scripts/story/cinematic_lines.gd")
