extends RefCounted
## Optional main-to-main wall time. One summary per second that contains
## a slow interval. The gap includes all other scene callbacks, presentation,
## throttling, physics and OS waits. It is not a GPU or physics duration.
const SLOW_US:=33000
const REPORT_US:=1000000
var _start:=-1
var _start_physics:=0
var _window:=0
var _frames:=0
var _slow:=0
var _over50:=0
var _over100:=0
var _worst:={}
var _peak_us:=0
var _stream_at:=0
var _rest_at:=0
var _rest_end:=0
var _end:=0
var _mounted:=0
var _released:=0
var _pending:=0
var _worker_batches:=0
var _last_threads:=0
var _worker_fallbacks:=0
var _state:=0
var _at:=Vector3.ZERO
var _measure_views:=false
var _views:={}

static func enabled()->bool:
	var args:=OS.get_cmdline_user_args()
	return "--hitch-profile" in args or "--hitch-viewport-times" in args

func _init():
	_measure_views="--hitch-viewport-times" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"

func _watch(vp:Viewport)->void:
	if not is_instance_valid(vp) or not vp.is_inside_tree():return
	var id:=vp.get_instance_id()
	if _views.has(id):return
	_views[id]=weakref(vp)
	RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(),true)

func _render_samples()->Array:
	var rows:=[]
	for id in _views.keys():
		var vp=_views[id].get_ref() as Viewport
		if not is_instance_valid(vp):
			_views.erase(id)
			continue
		if not vp.is_inside_tree():continue
		var rid:=vp.get_viewport_rid()
		# Renderer counters can lag the main thread by multiple frames.
		# Keep each viewport separate. Zero is not evidence of GPU idleness.
		rows.append({"view":id,"cpu_ms":RenderingServer.viewport_get_measured_render_time_cpu(rid),
			"gpu_ms":RenderingServer.viewport_get_measured_render_time_gpu(rid)})
	return rows

func begin(host,stream)->void:
	var now:=Time.get_ticks_usec()
	var physics:=Engine.get_physics_frames()
	if _start>=0:
		_record(now,physics)
		if now-_window>=REPORT_US:flush()
	if _frames==0:_window=now
	if _measure_views:_watch(host.get_viewport())
	_at=Vector3.ZERO
	var first:=true
	for seat in host.players:
		if _measure_views and "vp" in seat and is_instance_valid(seat.vp):_watch(seat.vp)
		if first and is_instance_valid(seat.pet) and seat.pet.is_inside_tree():
			_at=seat.pet.global_position.round()
			first=false
	_state=host.state
	_mounted=stream.mounted
	_released=stream.released
	_start_physics=physics
	# Exclude diagnostic output and renderer queries from the next sample.
	_start=Time.get_ticks_usec()

func before_stream()->void:_stream_at=Time.get_ticks_usec()
func before_rest()->void:_rest_at=Time.get_ticks_usec()
func after_rest()->void:_rest_end=Time.get_ticks_usec()

func finish(stream)->void:
	_end=Time.get_ticks_usec()
	_mounted=stream.mounted-_mounted
	_released=stream.released-_released
	_pending=stream.requests.size()
	if "worker_batches" in stream:
		_worker_batches=stream.worker_batches
		_last_threads=stream.worker_threads
		_worker_fallbacks=stream.worker_fallbacks

func _record(now:int,physics:int)->void:
	if _end<_start:return
	_frames+=1
	var elapsed:=now-_start
	if elapsed<SLOW_US:return
	_slow+=1
	if elapsed>=50000:_over50+=1
	if elapsed>=100000:_over100+=1
	if elapsed<=_peak_us:return
	_peak_us=elapsed
	_worst={"interval_ms":elapsed*.001,"state":_state,"at":str(_at),
		"main_other_ms":(_stream_at-_start+_end-_rest_end)*.001,
		"stream_ms":(_rest_at-_stream_at)*.001,"rest_ms":(_rest_end-_rest_at)*.001,
		"outside_main_process_ms":(now-_end)*.001,"physics_ticks":physics-_start_physics,
		"mounted":_mounted,"released":_released,"pending":_pending,
		"npc_batches_total":_worker_batches,"last_npc_worker_threads":_last_threads,"npc_fallbacks_total":_worker_fallbacks}
	if _measure_views:_worst["latest_view_samples"]=_render_samples()

func flush()->void:
	if _slow>0:
		print("WORLD HITCH ",JSON.stringify({"frames":_frames,"ge33":_slow,
			"ge50":_over50,"ge100":_over100,"worst":_worst}))
	_frames=0
	_slow=0
	_over50=0
	_over100=0
	_peak_us=0
	_worst={}

func close()->void:
	flush()
	for ref:WeakRef in _views.values():
		var vp=ref.get_ref() as Viewport
		if is_instance_valid(vp):
			RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(),false)
	_views.clear()
