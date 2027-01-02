extends SceneTree
## The owner retired the prerecorded idle reel. The existing native title
## theatre and its input remain live throughout inactivity.
var passed := 0
var failed := 0
var actions: Array[String] = []
func _initialize() -> void: run.call_deferred()
func check(ok: bool, label: String) -> void:
	passed += int(ok); failed += int(not ok)
	print(("PASS " if ok else "FAIL ") + label)
func run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	check(main.get_node_or_null("TitleAttract") == null, "actual Main no longer mounts prerecorded idle layer")
	main.free()
	var title = load("res://scripts/cliffside_title.gd").new()
	title.configure(func(): actions.append("new"), func(): actions.append("load"), func(): actions.append("settings"), func(): actions.append("online"))
	root.add_child(title)
	await process_frame
	title.skip_intro()
	await process_frame
	var clock: float = title._shot_clock
	var start_camera: Vector3 = title._camera.position
	var start_goat: Vector3 = title._stiffles.position
	# Advance the actual theatre, not a separate fabricated reel.
	title.set_process(false)
	for i in 630: title._process(0.1)
	check(title._shot_clock - clock >= 62.9, "actual native theatre runs beyond former idle timeout")
	check(title._stage.render_target_update_mode == SubViewport.UPDATE_ALWAYS and title._menu.visible, "live 3D viewport and menu remain available")
	check(title._camera.position.distance_to(start_camera) > 0.01 or title._stiffles.position.distance_to(start_goat) > 0.01, "real camera or hero motion continues")
	check(title.find_children("*", "VideoStreamPlayer", true, false).is_empty(), "no video replaces the title")
	check(title._theme.playing and not title._theme.stream_paused, "original title music stays active")
	check(actions.is_empty(), "idle cannot perform a menu action")
	title.activate_focused()
	check(actions == ["new"], "first normal menu action works without an idle wake press")
	title.queue_free()
	await process_frame
	print("LIVE TITLE IDLE QA ", passed, "/", passed + failed)
	quit(1 if failed else 0)
