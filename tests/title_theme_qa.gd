extends SceneTree
## Run with a disposable XDG_DATA_HOME. This verifies the actual Godot
## controller title-to-game lifetime and the settings bus, not headphones.
func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, reason: String) -> bool:
	if not ok:
		push_error(reason)
		quit(1)
	return ok


func run() -> void:
	if not check(not OS.get_environment("XDG_DATA_HOME").is_empty() and not FileAccess.file_exists("user://settings.cfg"),
			"Use a clean, disposable data directory"):
		return
	var g = load("res://scenes/main.tscn").instantiate()
	g.force_mobile_budget = true
	root.add_child(g)
	current_scene = g
	while g.pause == null or not g.is_processing():
		await process_frame
	await process_frame
	var player: AudioStreamPlayer = g._title_front.get_node_or_null("RidgelineTitleTheme")
	var track := player.stream as AudioStreamOggVorbis if player else null
	var music_bus := AudioServer.get_bus_index(&"Music")
	if not check(player!=null and player.playing and track!=null and track.loop and track.loop_offset==0.0
			and absf(track.get_length()-21.8182)<.03 and music_bus>=0 and player.bus==&"Music"
			and player.volume_db <= -10. and track.resource_path.is_empty(),
			"Title did not start its complete loop on the dedicated music bus"):
		return
	g._open_title_settings()
	await process_frame
	if not check(paused and player.playing and player.can_process(),"Opening title Settings interrupted the song"):
		return
	var saves = load("res://scripts/save_game.gd")
	saves.set_setting("music",0.0)
	if not check(AudioServer.is_bus_mute(music_bus) and not AudioServer.is_bus_mute(AudioServer.get_bus_index(&"SFX")),
			"Music volume changed unrelated sound effects"):
		return
	saves.set_setting("music",.8)
	if not check(not AudioServer.is_bus_mute(music_bus),"Music slider did not restore the bus"):
		return
	g.pause._back()
	g.start(0,-1)
	if not check(not player.playing,"Song did not stop on the gameplay transition"):
		return
	for i in 3:
		await process_frame
	if not check(not is_instance_valid(player) and g._title_front==null,"Music player remained in the gameplay scene"):
		return
	print("TITLE THEME PASS: 21.82-second loop, settings independence, music mute, gameplay stop and disposal")
	g.queue_free()
	await process_frame
	quit()
