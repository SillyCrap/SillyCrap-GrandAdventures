extends Node
## A small first scene gives the opening movie a chance to decode and draw
## before the main scene's script and resources are loaded. Never move or
## recreate the live movie player during handoff: keep this cover alive until
## Main has completed its last startup stage, even on a fast device.
const COVER := preload("res://scripts/startup_progress.gd")
const MAIN_SCENE := "res://scenes/main.tscn"
var cover: COVER

func _ready() -> void:
	call_deferred("_start")

func _start() -> void:
	if get_tree().current_scene != self:
		return
	if DisplayServer.get_name() == "headless" or "--no-thread" in OS.get_cmdline_user_args():
		_handoff(load(MAIN_SCENE) as PackedScene)
		return
	SaveGame.load_settings()
	SaveGame.apply_settings(false)
	cover = COVER.new()
	add_child(cover)
	cover.roll_film()
	await cover.show_phase(0, "Loading the adventure…")
	# Let the real decoder present a first frame before competing for CPU/renderer resources.
	# A disabled/unsupported movie is a bounded no-op, never a startup prerequisite.
	await cover.first_film_frame()
	var request := ResourceLoader.load_threaded_request(MAIN_SCENE, "PackedScene", false)
	if request == OK:
		while ResourceLoader.load_threaded_get_status(MAIN_SCENE) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await get_tree().process_frame
		if ResourceLoader.load_threaded_get_status(MAIN_SCENE) == ResourceLoader.THREAD_LOAD_LOADED:
			_handoff(ResourceLoader.load_threaded_get(MAIN_SCENE) as PackedScene)
			return
	# A failed background resource request is recoverable on some devices. A
	# synchronous fallback must not freeze the still-playing movie in place.
	if cover.film_active():
		await cover.show_phase(0, "Preparing the adventure…")
		await cover.film_over()
	_handoff(load(MAIN_SCENE) as PackedScene)

func _handoff(packed: PackedScene) -> void:
	if packed == null:
		if cover != null:
			cover._end_film()
			await cover.show_phase(0, "The adventure couldn't load. Please restart the game.")
		else:
			get_tree().quit(1)
		return
	var main := packed.instantiate()
	if cover != null:
		main.set("_inherited_startup_cover", cover)
		cover.tree_exited.connect(func():
			if not is_queued_for_deletion(): queue_free(), CONNECT_ONE_SHOT)
	var tree := get_tree()
	tree.root.add_child(main)
	tree.current_scene = main
	if cover == null:
		queue_free()
