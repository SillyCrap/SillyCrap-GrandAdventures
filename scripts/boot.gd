extends Node
## A small first scene gives the opening movie a chance to decode and draw
## before the main scene's script and resources are loaded. Never move or
## recreate the live movie player during handoff: keep this cover alive until
## Main has completed its last startup stage, even on a fast device.
const COVER := preload("res://scripts/startup_progress.gd")
const MAIN_SCENE := "res://scenes/main.tscn"
# The exported raw shaders exist in the PCK, but a threaded GDScript compile
# can fail to preload them. Acquire the actual resources on the main thread.
const MAIN_SHADER_WARMUP := [
	"res://shaders/rider_waite_boundary.gdshader",
	"res://shaders/niu_mirror_boundary.gdshader",
	"res://shaders/xianhe_reverse_water_review.gdshader",
	"res://shaders/xianhe_bridge_membrane_review.gdshader",
	"res://scripts/story/opening_queen_anime.gdshader",
	"res://scripts/story/opening_archive_print.gdshader",
]
var cover: COVER
var _main_shader_refs: Array[Shader] = []

func _ready() -> void:
	print("HARDWARE WORKER BUDGET ",preload("res://scripts/performance/hardware_worker_budget.gd").report())
	call_deferred("_start")

## If a packaged raw file is visible through FileAccess but the resource
## loader failed to register it, register a Shader from those exact bytes.
## Never substitute a different shader or invent a missing effect.
func _recover_raw_shader(path: String) -> Shader:
	if not FileAccess.file_exists(path):
		return null
	var code := FileAccess.get_file_as_string(path)
	if code.strip_edges().is_empty():
		return null
	var shader := Shader.new()
	shader.code = code
	shader.take_over_path(path)
	return shader if ResourceLoader.load(path, "Shader") == shader else null

func _warm_main_shaders() -> bool:
	assert(OS.get_thread_caller_id()==OS.get_main_thread_id())
	if _main_shader_refs.size() == MAIN_SHADER_WARMUP.size():
		return true
	_main_shader_refs.clear()
	for path: String in MAIN_SHADER_WARMUP:
		var shader := ResourceLoader.load(path, "Shader") as Shader
		if shader == null:
			shader = _recover_raw_shader(path)
		if shader == null:
			push_error("Startup could not load required shader: "+path)
			_main_shader_refs.clear()
			return false
		_main_shader_refs.append(shader)
	return true

func _start() -> void:
	if get_tree().current_scene != self:
		return
	# Android GLES-specific shader variants are selected before any world or
	# title terrain enters the live tree. Desktop keeps the original shaders.
	preload("res://scripts/visual/android_land_shader_safety.gd").install(get_tree())
	if DisplayServer.get_name() == "headless" or "--no-thread" in OS.get_cmdline_user_args():
		_handoff(load(MAIN_SCENE) as PackedScene if _warm_main_shaders() else null)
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
	# Keep strong references through the worker's GDScript preload resolution.
	if not _warm_main_shaders():
		_handoff(null)
		return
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
