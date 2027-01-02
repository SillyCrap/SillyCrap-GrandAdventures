extends SceneTree
var passed := 0
var failed := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
		print("PASS ", label)
	else:
		failed += 1
		push_error("FAIL " + label)

func _run() -> void:
	var game := root.get_node("Game")
	var cover_script = load("res://scripts/startup_progress.gd")
	var boot_script = load("res://scripts/boot.gd")
	for key in [cover_script.WARMED, cover_script.INTRO_SHOWN]:
		if game.has_meta(key): game.remove_meta(key)
	var save_script = load("res://scripts/save_game.gd")
	save_script.load_settings()
	save_script.settings["intro_film"] = true
	var boot = boot_script.new()
	var cover = cover_script.new()
	root.add_child(cover)
	check(cover.roll_film(), "opening video starts before the world resource request")
	check(cover.film != null and cover.film.is_playing(), "real OGV player active")
	var opening = load("res://scripts/story/video_intro.gd")
	check(cover.film.stream.resource_path == opening.chosen_stream(), "startup plays the new resolution-selected opening rather than legacy loading video")
	check(game.has_meta(opening.INTRO_SHOWN), "title fallback uses the same one-shot guard")
	game.reset()
	check(game.has_meta(opening.INTRO_SHOWN), "world reset cannot replay opening at the title")
	var player = cover.film
	await cover.show_phase(0, "Loading the adventure…")
	check(cover.film == player and cover._film_status.text == "Loading the adventure…", "loading caption is updated during playback")
	var request := ResourceLoader.load_threaded_request("res://scenes/main.tscn", "PackedScene", false)
	check(request == OK, "actual Main resource threaded request accepted")
	var ticks := 0
	while ResourceLoader.load_threaded_get_status("res://scenes/main.tscn") == ResourceLoader.THREAD_LOAD_IN_PROGRESS and ticks < 7200:
		await process_frame
		ticks += 1
	check(ResourceLoader.load_threaded_get_status("res://scenes/main.tscn") == ResourceLoader.THREAD_LOAD_LOADED, "actual Main resource loaded")
	if ResourceLoader.load_threaded_get_status("res://scenes/main.tscn") == ResourceLoader.THREAD_LOAD_LOADED:
		check(ResourceLoader.load_threaded_get("res://scenes/main.tscn") is PackedScene, "loader returns actual Main scene")
	# Test handoff with a lightweight stand-in so no second world is built.
	var fake := Node.new()
	fake.set_script(preload("res://tests/startup_intro_standin.gd"))
	var packed := PackedScene.new()
	packed.pack(fake)
	fake.free()
	root.add_child(boot)
	current_scene = boot
	cover.reparent(boot)
	boot.cover = cover
	boot._handoff(packed)
	check(current_scene != boot, "handoff changes current scene")
	check(cover.get_parent() == boot and is_instance_valid(cover), "same cover stays alive; no movie reparenting")
	check(current_scene.get("_inherited_startup_cover") == cover, "handoff provides the existing cover")
	await cover.show_phase(3, "Checking adventures…")
	await cover.show_phase(5, "Ready")
	check(cover.bar.value == 5.0, "remaining progress reaches ready independently of video")
	if cover.film != null:
		cover._end_film()
		check(cover.film_active(), "fading is still part of the film gate")
	else:
		check(cover._film_position > 0.0, "movie completed before the final stage")
	await cover.film_over()
	check(not cover.film_active(), "title gate opens after video and fade finish")
	check(not cover.roll_film(), "opening plays only once per process")
	cover.queue_free()
	await process_frame
	await process_frame
	check(not is_instance_valid(boot), "temporary boot scene cleans up after cover")
	current_scene.queue_free()
	await process_frame
	print("STARTUP OVERLAP ", passed, " passed / ", failed, " failed")
	quit(0 if failed == 0 else 1)
