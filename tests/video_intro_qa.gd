extends SceneTree
## Exact approved OGV resources using Godot's native VideoStreamPlayer.
## Run with disposable XDG_DATA_HOME; headless playback is not GPU proof.
var passed := 0
var failed := 0
func _initialize() -> void:
	run.call_deferred()
func check(ok: bool, label: String) -> bool:
	passed += int(ok); failed += int(not ok)
	print(("PASS " if ok else "FAIL ") + label)
	return ok
func wait_for(predicate: Callable, seconds: float) -> bool:
	var deadline := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < deadline:
		if predicate.call(): return true
		await process_frame
	return false
func run() -> void:
	var g = load("res://scripts/story/video_intro.gd")
	var save = load("res://scripts/save_game.gd")
	var main_scene = load("res://scenes/main.tscn") as PackedScene
	if not check(g != null and main_scene != null, "actual Main and trailer script compile"):
		quit(1); return
	var main = main_scene.instantiate()
	check(main.get_node_or_null("TitleAttract") == null, "retired idle reel absent from actual Main")
	main.free()
	save.load_settings()
	save.set_setting("material_quality", 0)
	save.set_setting("texture_detail", 0)
	check(g.chosen_stream() == g.LIGHT, "standard textures select 720p")
	save.set_setting("texture_detail", 1)
	check(g.chosen_stream() == (g.LIGHT if OS.has_feature("android") else g.FULL), "high selects platform-appropriate stream")
	save.set_setting("texture_detail", 2)
	check(g.chosen_stream() == (g.LIGHT if OS.has_feature("android") else g.FULL), "ultra chooses platform-appropriate stream")
	save.set_setting("material_quality", 1)
	check(g.chosen_stream() == g.LIGHT, "lightweight selects 720p")
	check(not FileAccess.file_exists(g.CUES), "approved trailer has no narration cues")
	for path in [g.FULL, g.LIGHT]:
		var p = g.new()
		root.add_child(p)
		var finished := [0]
		p.finished.connect(func(): finished[0] += 1)
		var id: int = p.get_instance_id()
		p.play(path)
		var active := await wait_for(func(): return is_instance_valid(p) and p._player.stream_position > 0.10, 6.0)
		check(active, "native decoder advances: " + path)
		if active:
			check(absf(p._player.get_stream_length() - 15.21) < 0.3 and is_equal_approx(p._player.volume_db, -1.0), "real length and sound level: " + path)
			if path == g.FULL:
				var near_end := await wait_for(func(): return is_instance_valid(p) and p._player.stream_position > 14.5, 20.0)
				check(near_end, "1080p film reaches final title")
			else:
				check(await wait_for(func(): return is_instance_valid(p) and p._skip_armed, 2), "720p skip armed after initial input guard")
				var key := InputEventKey.new(); key.keycode = KEY_ENTER; key.pressed = true
				root.push_input(key, true)
		check(await wait_for(func(): return finished[0] == 1 and not is_instance_id_valid(id), 20.0), "exactly one completion and cleanup: " + path)
	for event in [InputEventJoypadButton.new(), InputEventScreenTouch.new()]:
		if event is InputEventJoypadButton: event.button_index = JOY_BUTTON_A
		else: event.position = Vector2(100, 100)
		event.pressed = true
		var p = g.new(); root.add_child(p)
		var finished := [0]
		p.finished.connect(func(): finished[0] += 1)
		var id: int = p.get_instance_id()
		p.play(g.LIGHT)
		check(await wait_for(func(): return is_instance_valid(p) and p._skip_armed, 3), "skip arms: " + event.get_class())
		root.push_input(event, true)
		check(await wait_for(func(): return finished[0] == 1 and not is_instance_id_valid(id), 2), "skip consumes and cleans: " + event.get_class())
	var missing = g.new(); root.add_child(missing)
	var ended := [0]
	missing.finished.connect(func(): ended[0] += 1)
	var missing_id: int = missing.get_instance_id()
	missing.play("res://assets/video/does_not_exist.ogv")
	check(await wait_for(func(): return ended[0] == 1 and not is_instance_id_valid(missing_id), 3.0), "missing stream safely finishes")
	print("APPROVED OPENING QA ", passed, "/", passed + failed)
	quit(1 if failed else 0)
