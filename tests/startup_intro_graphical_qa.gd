extends SceneTree
## Real renderer smoke: the same boot scene the exported game starts with.
var _failures := 0
var seen_video := false
var seen_new_movie := false
var seen_second_movie := false
var seen_unapproved_movie := false
var seen_background_load := false
var seen_main := false
var seen_title := false
var capture_done := false
var moving_build_samples := 0
var last_film_position := -1.0
var saw_film_progress := false
var last_movie_poll := 0
var largest_movie_frame_gap := 0
var movie_max_position := 0.0
var boot: Node
var cover: CanvasLayer
func _initialize() -> void:
	call_deferred("_run")
func check(ok: bool, text: String) -> void:
	if ok: print("PASS ",text)
	else: _failures += 1; push_error("FAIL " + text)
func _run() -> void:
	if DisplayServer.get_name() == "headless":
		quit(1)
		return
	boot = load("res://scenes/boot.tscn").instantiate()
	root.add_child(boot)
	current_scene = boot
	var deadline := Time.get_ticks_msec() + 200000
	while Time.get_ticks_msec() < deadline:
		await process_frame
		if is_instance_valid(boot):
			cover = boot.get("cover")
		if is_instance_valid(cover):
			var film = cover.get("film")
			if is_instance_valid(film) and film.is_playing() and film.stream_position > 0.05:
				var now := Time.get_ticks_msec()
				if last_movie_poll > 0: largest_movie_frame_gap = maxi(largest_movie_frame_gap, now - last_movie_poll)
				last_movie_poll = now
				movie_max_position = maxf(movie_max_position, film.stream_position)
				seen_video = true
				var opening = load("res://scripts/story/video_intro.gd")
				seen_new_movie = seen_new_movie or film.stream.resource_path in opening.TIERS
				seen_unapproved_movie = seen_unapproved_movie or not film.stream.resource_path in opening.TIERS
				if current_scene == boot or (is_instance_valid(current_scene) and bool(current_scene.get("_building_apart"))):
					seen_background_load = true
				if is_instance_valid(current_scene) and current_scene.name == "Main" and bool(current_scene.get("_building_apart")) and film.stream_position > last_film_position + 0.015:
					moving_build_samples += 1
				last_film_position = film.stream_position
				var progress = cover.get("_film_progress")
				saw_film_progress = saw_film_progress or (is_instance_valid(progress) and progress.is_visible_in_tree() and is_equal_approx(progress.value, cover.get("bar").value))
				if film.stream_position > 2.0 and not capture_done and not OS.get_environment("INTRO_BOOT_CAPTURE").is_empty():
					capture_done = true
					await RenderingServer.frame_post_draw
					root.get_texture().get_image().save_png(OS.get_environment("INTRO_BOOT_CAPTURE"))
		if is_instance_valid(current_scene) and current_scene.name == "Main":
			seen_main = true
			seen_second_movie = seen_second_movie or is_instance_valid(current_scene.get_node_or_null("GrandOpeningTrailer"))
			var front = current_scene.get("_title_front")
			if is_instance_valid(front) and front.is_visible_in_tree() and not bool(current_scene.get("_title_loading")) and not is_instance_valid(cover):
				seen_title = true
				break
	check(seen_video,"actual OGV advanced on a real renderer")
	check(seen_background_load,"video advanced while Main resource or world was loading")
	if not "--staged-title-startup" in OS.get_cmdline_user_args():
		check(moving_build_samples >= 2,"video continued moving for multiple frames while actual mountain was being built")
	check(saw_film_progress,"real loading progress is visible over the movie")
	check(seen_new_movie and not seen_unapproved_movie,"the new in-engine movie is the first and only boot video")
	check(not seen_second_movie,"no duplicate GrandOpeningTrailer plays before title")
	check(movie_max_position >= 20.5,"new 21-second movie reaches the end rather than a decoder-stall escape")
	check(largest_movie_frame_gap < 1000,"no one-second blocked frame interrupts the actual movie")
	print("MOVIE BUILD advancing samples=", moving_build_samples, "; largest render loop gap=", largest_movie_frame_gap, "ms")
	check(seen_main,"boot handed off into actual Main scene")
	check(seen_title,"title became visible after startup and movie")
	check(not is_instance_valid(boot),"boot scene cleaned up")
	print("STARTUP GRAPHICAL ",_failures," failed")
	if seen_title and not OS.get_environment("INTRO_TITLE_CAPTURE").is_empty():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_environment("INTRO_TITLE_CAPTURE"))
	if is_instance_valid(current_scene): current_scene.queue_free()
	await process_frame
	await process_frame
	quit(1 if _failures else 0)
