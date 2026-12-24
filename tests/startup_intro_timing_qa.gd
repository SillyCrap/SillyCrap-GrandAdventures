extends SceneTree
## Real imported owner OGV, actual StartupProgress, bounded real-time playback
## alongside a worker. No generated audio, stand-in movie or fixed-fps shortcut.
var failures := 0
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if ok: print("PASS ", label)
	else: failures += 1; push_error("FAIL " + label)

func run() -> void:
	var game := root.get_node("Game")
	var script = load("res://scripts/startup_progress.gd")
	var original_film = SaveGame.get_setting("intro_film")
	SaveGame.settings["intro_film"] = true
	for key in [script.WARMED, script.INTRO_SHOWN]:
		if game.has_meta(key): game.remove_meta(key)
	var cover = script.new()
	root.add_child(cover)
	check(cover.roll_film(), "actual owner intro starts")
	var started := Time.get_ticks_msec()
	await cover.first_film_frame()
	check(is_instance_valid(cover.film) and cover.film.stream_position >= 0.05, "real decoder clock advances before load request")
	check(Time.get_ticks_msec() - started <= 1200, "decoder first-frame deadline is bounded")
	check(is_instance_valid(cover._film_progress) and cover._film_progress.is_visible_in_tree(), "movie includes live loading progress")
	var prior: float = cover.film.stream_position
	cover._film_position = prior
	cover._process(5.0)
	check(is_instance_valid(cover.film) and cover._film_stall <= 0.11, "one blocked frame cannot falsely abandon film")
	var worker := Thread.new()
	worker.start(func(): OS.delay_msec(3500))
	await cover.show_phase(2, "Preparing the adventure…")
	check(cover._film_status.text == "Preparing the adventure…" and is_equal_approx(cover._film_progress.value, 2.0), "loading stage and matching progress move during playback")
	var frames := 0
	var last: float = cover.film.stream_position
	while worker.is_alive() and is_instance_valid(cover.film):
		await process_frame
		if is_instance_valid(cover.film) and cover.film.stream_position > last + 0.015:
			frames += 1
			last = cover.film.stream_position
	worker.wait_to_finish()
	check(is_instance_valid(cover.film) and last >= prior + 2.0 and frames >= 20, "real movie keeps advancing while background worker runs")
	await cover.show_phase(5, "Ready")
	check(is_instance_valid(cover.film) and cover.film_active() and is_equal_approx(cover._film_progress.value, 5.0), "all loading stages may finish while movie stays active")
	var skip := InputEventJoypadButton.new()
	skip.button_index = JOY_BUTTON_B
	skip.pressed = true
	cover._input(skip)
	check(cover.film_active(), "movie's fade remains part of completion gate")
	await cover.film_over()
	check(not cover.film_active() and not is_instance_valid(cover._film_progress), "controller skip/fade safely releases movie gate")
	check(not cover.roll_film(), "same process does not automatically replay")
	SaveGame.settings["intro_film"] = false
	game.remove_meta(script.INTRO_SHOWN)
	check(not cover.roll_film(), "explicit disabled-film preference is respected")
	SaveGame.settings["intro_film"] = original_film
	cover.queue_free()
	await process_frame
	print("STARTUP INTRO CLOCK ", checks - failures, "/", checks, " passed; ", frames, " decoded advancing samples")
	quit(1 if failures else 0)
