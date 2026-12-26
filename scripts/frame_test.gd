extends CanvasLayer
## Opt-in and local only. Measure rendered frame intervals from monotonic
## wall time, not simulation dt (which can be clamped on a long frame).
const WARMUP_USEC := 1_500_000
const SAMPLE_USEC := 8_000_000
const RESULT_USEC := 22_000_000
const RENDER_SAMPLE_USEC := 500_000
var _label: Label
var _slot := 1
var _viewport: WeakRef
var _dead_at := 0
var _sample_from := 0
var _last_draw := 0
var _frames := PackedFloat32Array()
var _physics := PackedFloat32Array()
var _options := ""
var _result: Dictionary = {}
var _render_samples:Array[Dictionary]=[]
var _last_render_sample:=0
var _measured_view:=RID()
var _process_ms:=PackedFloat32Array()


func _ready() -> void:
	layer = 49
	process_mode = Node.PROCESS_MODE_ALWAYS
	var row := CenterContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	row.offset_top = 46
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var background := StyleBoxFlat.new()
	background.bg_color = Color(0.025, 0.045, 0.078, 0.92)
	background.set_corner_radius_all(9)
	background.content_margin_left = 14
	background.content_margin_right = 14
	background.content_margin_top = 7
	background.content_margin_bottom = 7
	panel.add_theme_stylebox_override("panel", background)
	row.add_child(panel)
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_font_size_override("font_size", 19)
	_label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.78))
	panel.add_child(_label)
	RenderingServer.frame_post_draw.connect(_on_draw)


func begin(slot: int, view: Viewport) -> void:
	_stop_measurement()
	_slot = slot
	_viewport = weakref(view)
	_frames.clear()
	_physics.clear()
	_result.clear()
	_render_samples.clear()
	_process_ms.clear()
	_last_render_sample=0
	_measured_view=view.get_viewport_rid()
	if _measured_view.is_valid() and DisplayServer.get_name()!="headless":
		RenderingServer.viewport_set_measure_render_time(_measured_view,true)
	_last_draw = 0
	var now := Time.get_ticks_usec()
	_sample_from = now + WARMUP_USEC
	_dead_at = 0
	var shadows: int = SaveGame.get_setting("shadow_quality")
	_options = "%d%% · Shadows %s · %s" % [
		int(SaveGame.get_setting("render_scale")), ["Off", "Low", "High"][shadows],
		GameGraphics.renderer_label()]
	_label.text = "Frame test · move through the hitch"
	visible = true


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_inside_tree():
		queue_free()


func _on_draw() -> void:
	var now := Time.get_ticks_usec()
	if _dead_at != 0:
		if now >= _dead_at or get_tree().paused:
			queue_free()
		return
	if get_tree().paused or _viewport == null or not is_instance_valid(_viewport.get_ref()):
		queue_free() # Interrupted tests never report menu or background timings.
		return
	if now < _sample_from or _last_draw == 0:
		_last_draw = now
		return
	_frames.append(float(now - _last_draw) / 1000.0)
	_physics.append(1000.0 * Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS))
	_process_ms.append(1000.0*Performance.get_monitor(Performance.TIME_PROCESS))
	if now-_last_render_sample>=RENDER_SAMPLE_USEC:
		_last_render_sample=now
		var view:=_viewport.get_ref() as Viewport
		if view and DisplayServer.get_name()!="headless":_render_samples.append(_render_sample(view))
	_last_draw = now
	var age := now - _sample_from
	if age < SAMPLE_USEC:
		var seconds := ceili((SAMPLE_USEC - age) / 1_000_000.0)
		var status := "Frame test · %ds remaining" % seconds
		if _label.text != status:
			_label.text = status
		return
	_finish(now)


func _finish(now: int) -> void:
	_result = summarize(_frames, _physics)
	_label.text = "P%d · %s\n%.0f FPS · median %.1f ms · p95 %.1f ms · worst %.1f ms\n%d frames over 50 ms · physics p95 %.1f ms" % [
		_slot, _options, _result.fps, _result.median, _result.p95,
		_result.worst, _result.stalls, _result.physics_p95]
	_process_ms.sort()
	_label.text+="\nProcess p95 %.1f ms" % _pct(_process_ms,.95)
	_label.text+=render_summary(_render_samples)
	_stop_measurement()
	_dead_at = now + RESULT_USEC


func _stop_measurement()->void:
	if _measured_view.is_valid() and is_instance_valid(_viewport) and is_instance_valid(_viewport.get_ref()) and DisplayServer.get_name()!="headless":
		RenderingServer.viewport_set_measure_render_time(_measured_view,false)
	_measured_view=RID()


func _exit_tree()->void:
	_stop_measurement()


static func _render_sample(view:Viewport)->Dictionary:
	var rid:=view.get_viewport_rid()
	return {
		"draws":view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
		"tris":view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
		"shadow_draws":view.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
		"shadow_tris":view.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
		"render_cpu":RenderingServer.viewport_get_measured_render_time_cpu(rid),
		"gpu":RenderingServer.viewport_get_measured_render_time_gpu(rid),
		"vram":Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED),
	}


static func render_summary(samples:Array[Dictionary])->String:
	if samples.is_empty():return "\nGPU counters unavailable"
	var keys:=["draws","tris","shadow_draws","shadow_tris","render_cpu","gpu","vram"]
	var med:Dictionary={}
	for key in keys:
		var values:=PackedFloat32Array()
		for sample in samples:values.append(float(sample.get(key,0.)))
		values.sort()
		med[key]=_pct(values,.5)
	if med.draws<=0 and med.tris<=0:return "\nGPU counters unavailable"
	# Zero is perfectly valid for shadows when switched off; unavailable GPU
	# timing is different, particularly on Compatibility and some handhelds.
	var gpu:="%.1f ms"%med.gpu if med.gpu>0. else "N/A"
	var mem:="%.0f MB"%(med.vram/1048576.) if med.vram>0. else "N/A"
	return "\nVisible %.0f draws / %.0fk primitives • shadows %.0f / %.0fk\nRender CPU %.1f ms · GPU %s · VRAM %s"%[med.draws,med.tris/1000.,med.shadow_draws,med.shadow_tris/1000.,med.render_cpu,gpu,mem]


static func summarize(frames: PackedFloat32Array, physics: PackedFloat32Array) -> Dictionary:
	var rendered := frames.duplicate()
	var sim := physics.duplicate()
	rendered.sort()
	sim.sort()
	var elapsed := 0.0
	var stalls := 0
	for ms in rendered:
		elapsed += ms
		if ms > 50.0:
			stalls += 1
	return {
		"fps": 1000.0 * rendered.size() / maxf(elapsed, 1.0),
		"median": _pct(rendered, 0.5),
		"p95": _pct(rendered, 0.95),
		"worst": _pct(rendered, 1.0),
		"stalls": stalls,
		"physics_p95": _pct(sim, 0.95)
	}


static func _pct(samples: PackedFloat32Array, quantile: float) -> float:
	if samples.is_empty():
		return 0.0
	return samples[clampi(ceili(quantile * samples.size()) - 1, 0, samples.size() - 1)]
