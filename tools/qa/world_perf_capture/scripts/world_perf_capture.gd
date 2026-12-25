extends Node
## Optional local CSV for physical device A/B measurements. Disabled unless
## explicitly launched with --profile-world; no UI or project settings changed.
const INTERVAL_MS := 1000
const MAX_FRAMES := 1000
const MONITORS := [
	["fps", Performance.TIME_FPS],
	["process_ms", Performance.TIME_PROCESS],
	["physics_ms", Performance.TIME_PHYSICS_PROCESS],
	["static_mem_bytes", Performance.MEMORY_STATIC],
	["static_mem_peak_bytes", Performance.MEMORY_STATIC_MAX],
	["nodes", Performance.OBJECT_NODE_COUNT],
	["resources", Performance.OBJECT_RESOURCE_COUNT],
	["orphans", Performance.OBJECT_ORPHAN_NODE_COUNT],
	["rendered_objects", Performance.RENDER_TOTAL_OBJECTS_IN_FRAME],
	["rendered_primitives", Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME],
	["rendered_draw_calls", Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME],
	["vram_bytes", Performance.RENDER_VIDEO_MEM_USED],
	["texture_bytes", Performance.RENDER_TEXTURE_MEM_USED],
	["buffer_bytes", Performance.RENDER_BUFFER_MEM_USED]
]
var _file: FileAccess
var _t0 := 0
var _last := 0
var _last_frame := 0
var _frame_ms: Array[float] = []
var _written := 0
var _path := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	if "--profile-world" not in OS.get_cmdline_user_args():
		return
	_t0 = Time.get_ticks_msec()
	_last = _t0
	_last_frame = Time.get_ticks_usec()
	_path = "user://world_perf_%d_%d.csv" % [int(Time.get_unix_time_from_system()), OS.get_process_id()]
	_file = FileAccess.open(_path, FileAccess.WRITE)
	if _file == null:
		push_warning("World performance capture could not open local CSV.")
		return
	var header := PackedStringArray(["elapsed_ms","phase","seat_count","frame_samples","frame_p50_ms","frame_p95_ms","frame_max_ms"])
	for m: Array in MONITORS:
		header.append(m[0])
	header.append_array(PackedStringArray(["renderer","driver"]))
	_file.store_csv_line(header)
	_file.flush()
	print("WORLD_PERF_CSV ", ProjectSettings.globalize_path(_path))
	set_process(true)

func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	var frame_us := Time.get_ticks_usec()
	if _frame_ms.size() < MAX_FRAMES:
		_frame_ms.append(float(frame_us - _last_frame) / 1000.0)
	_last_frame = frame_us
	if now - _last < INTERVAL_MS:
		return
	_sample(now)
	_last = now
	_frame_ms.clear()

func _context() -> Array:
	var main := get_tree().get_first_node_in_group("stiffles_graphics_host")
	if not is_instance_valid(main):
		var scene := get_tree().current_scene
		if not is_instance_valid(scene) or scene.scene_file_path != "res://scenes/main.tscn":
			return ["boot",0]
		main = scene
	# Optional, dynamic reads because direct tests or other scenes may
	# provide a small host without a campaign. No deep tree walk.
	var seats = main.get("players")
	var count: int = seats.size() if seats is Array else 0
	var level = main.get("level")
	var state = main.get("state")
	if not is_instance_valid(level) or not level.is_inside_tree():
		return ["building",count]
	if state == 1:
		return ["playing",count]
	return ["title_or_transition",count]

func _sample(now: int) -> void:
	if _file == null:
		return
	var ctx := _context()
	var samples := _frame_ms.size()
	_frame_ms.sort()
	var p50 := _frame_ms[int(floor((samples - 1) * 0.5))] if samples else 0.0
	var p95 := _frame_ms[int(ceil((samples - 1) * 0.95))] if samples else 0.0
	var peak := _frame_ms[-1] if samples else 0.0
	var row := PackedStringArray([str(now - _t0),str(ctx[0]),str(ctx[1]),str(samples),str(p50),str(p95),str(peak)])
	for entry: Array in MONITORS:
		var value := Performance.get_monitor(entry[1])
		if entry[0] in ["process_ms","physics_ms"]:
			value *= 1000.0
		row.append(str(value))
	row.append(RenderingServer.get_current_rendering_method())
	row.append(RenderingServer.get_current_rendering_driver_name())
	_file.store_csv_line(row)
	_written += 1
	if _written % 5 == 0:
		_file.flush()

func _exit_tree() -> void:
	if _file != null:
		_file.flush()
		_file = null
