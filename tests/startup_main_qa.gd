extends SceneTree

func _initialize() -> void:
	call_deferred("_go")

func _go() -> void:
	if DisplayServer.get_name() == "headless":
		quit(1)
		return
	change_scene_to_file("res://scenes/main.tscn")
	var stages := PackedInt32Array()
	var started := Time.get_ticks_msec()
	while Time.get_ticks_msec() - started < 120000:
		await process_frame
		var main := current_scene
		if not is_instance_valid(main):
			continue
		var cover = main.get_node_or_null("StartupProgress")
		if cover:
			var n := int(cover.bar.value)
			if not stages.has(n):
				if main.is_processing() or main.is_processing_input() or not root.disable_3d:
					push_error("Main accepted input during startup.")
					quit(1)
					return
				stages.append(n)
				print("phase ", n, ": ", cover.status.text)
		elif main.get("_title_front") != null:
			var title = main.get("_title_front")
			if not main.is_processing() or not main.is_processing_input() or not title.is_processing() or title._intro_done or not root.disable_3d or title._stage.disable_3d:
				push_error("Startup failed to preserve title animation or input.")
				quit(1)
				return
			if stages != PackedInt32Array([0, 1, 2, 3, 4, 5]) or not root.get_node("Game").has_meta(&"startup_spawn_sample_drawn"):
				push_error("Not every stage and shader warm-up ran: %s" % [stages])
				quit(1)
				return
			print("PASS real startup to title handoff; all six states and GPU sample; title renderer enabled")
			quit()
			return
	push_error("Timed out waiting for Main.")
	quit(1)
