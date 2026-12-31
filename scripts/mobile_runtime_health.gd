extends RefCounted
## Keep a small, local, diagnostic-only heartbeat after startup has completed.
## This is evidence of interruption, NOT evidence of a crash or its cause.
## No player location/name, input, save content, identity, or network data.
const PATH:="user://android_runtime_health.json"
const SAMPLE_SECONDS:=15.0
const MAX_BYTES:=2048
const QA_ARG:="--mobile-runtime-health-qa"
var _enabled:=false
var _path:=PATH
var _elapsed:=0.0
var _until:=0.0
var _running:=false
var _suspended:=false
var _last:Dictionary={}
var _stage:="First live player frames"
var _pending_stage:=false

static func supported()->bool:
	return OS.has_feature("android") or (DisplayServer.get_name()=="headless" and QA_ARG in OS.get_cmdline_user_args())

func _init(path:=PATH,enabled:=supported())->void:
	_path=path
	_enabled=enabled

func previous_sample()->Dictionary:
	if not _enabled or not FileAccess.file_exists(_path):return {}
	var f:=FileAccess.open(_path,FileAccess.READ)
	if f==null or f.get_length()>MAX_BYTES:return {}
	var parser:=JSON.new()
	if parser.parse(f.get_as_text())!=OK:return {}
	var row=parser.data
	if not row is Dictionary or (row.get("schema")!=1 and row.get("schema")!=2):return {}
	if row.get("status")!="playing":return {}
	for field in ["seconds","static_mb","available_mb","video_mb","nodes","objects","resources","streamed","resident_cells","total_cells"]:
		if typeof(row.get(field)) not in [TYPE_FLOAT,TYPE_INT]:return {}
	if row.get("phase") not in ["play","cutscene","paused"]:return {}
	if row.get("schema")==2 and (not row.get("stage") in ["Creating player views","Player views created","First live player frames","Opening: heroes in bunks","Opening: first live player frames","Opening: Stiffles waking","Opening: Larry waking","Opening complete","Live gameplay"] or typeof(row.get("rss_mb")) not in [TYPE_FLOAT,TYPE_INT] or typeof(row.get("stage_seconds")) not in [TYPE_FLOAT,TYPE_INT]):return {}
	return row

func previous_notice()->String:
	var row:=previous_sample()
	if row.is_empty():return ""
	var stamp:="first sample" if int(row.seconds)==0 else "sample at %ds" % int(row.seconds)
	var stage:String=row.get("stage", "Gameplay")
	if int(row.get("stage_seconds",row.seconds))>int(row.seconds):stage+=" at %ds" % int(row.stage_seconds)
	return "Previous session interrupted • %s (%s)\nEngine %s MB • system available %s MB • process RSS %s MB" % [stage,stamp,_display_mb(row.static_mb),_display_mb(row.available_mb),_display_mb(row.get("rss_mb",-1))]

static func _display_mb(value)->String:return "unknown" if float(value)<0 else str(int(value))

## Called only at meaningful entry / wake transitions; no per-frame disk writes.
func mark_stage(stage:String)->void:
	if not _enabled or stage==_stage:return
	if stage not in ["Creating player views","Player views created","First live player frames","Opening: heroes in bunks","Opening: first live player frames","Opening: Stiffles waking","Opening: Larry waking","Opening complete","Live gameplay"]:return
	_stage=stage
	_pending_stage=true
	# Save the transition before the first render or animation callback can
	# fail. The metrics retain their last-sample timestamp until next tick.
	if _running and not _suspended and not _last.is_empty():
		_last.stage=stage
		_last.stage_seconds=int(_elapsed)
		_write(_last)

static func _parse_proc_kib(data:String,field:String)->int:
	for line in data.split("\n"):
		if not line.begins_with(field+":"):continue
		var parts:=line.substr(field.length()+1).strip_edges().replace("\t"," ").split(" ",false)
		if parts.size()!=2 or parts[1]!="kB" or not parts[0].is_valid_int():return -1
		var kib:=int(parts[0])
		return kib*1024 if kib>=0 and kib<1099511627776 else -1
	return -1

static func _proc_counter(path:String,field:String)->int:
	var f:=FileAccess.open(path,FileAccess.READ)
	if f==null:return -1
	# /proc files can report length zero. Read only bounded bytes, never arbitrary paths.
	return _parse_proc_kib(f.get_buffer(16384).get_string_from_utf8(),field)

func tick(dt:float,playing:bool,phase:String,streamed:bool,stream_host:Node=null)->void:
	if not _enabled:return
	if not playing:
		if _running:finish()
		return
	if _suspended:return
	if not _running:
		_running=true
		_elapsed=0.0
		_until=0.0
	var step:=maxf(0.0,dt)
	_elapsed+=step
	_until-=step
	if _until>0.0 and not _pending_stage:return
	# After the first timed heartbeat, report ordinary play rather than
	# endlessly describing a completed entry transition.
	if _elapsed>=SAMPLE_SECONDS and not _pending_stage:_stage="Live gameplay"
	_pending_stage=false
	_until=SAMPLE_SECONDS
	var available:=int(OS.get_memory_info().get("available",-1))
	var rss:=-1
	if OS.get_name() in ["Android","Linux"]:
		if available<=0:available=_proc_counter("/proc/meminfo","MemAvailable")
		rss=_proc_counter("/proc/self/status","VmRSS")
	var video:=float(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED))
	var cells:=_cells(stream_host)
	_last={"schema":2,"stage":_stage,"stage_seconds":int(_elapsed),"rss_mb":_mb(rss),"status":"playing","seconds":int(_elapsed),"phase":phase if phase in ["play","cutscene","paused"] else "play","static_mb":_mb(OS.get_static_memory_usage()),"available_mb":_mb(available),"video_mb":_mb(video) if video>0 else -1,"nodes":int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),"objects":int(Performance.get_monitor(Performance.OBJECT_COUNT)),"resources":int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),"streamed":int(streamed),"resident_cells":cells.x,"total_cells":cells.y}
	_write(_last)
	print("ANDROID RUNTIME HEALTH ",JSON.stringify(_last))

static func _cells(host:Node)->Vector2i:
	if not is_instance_valid(host) or not "runtimes" in host:return Vector2i(-1,-1)
	var attached:=0
	var total:=0
	for runtime in host.runtimes:
		if not is_instance_valid(runtime) or not runtime.has_method("attached_ids") or not runtime.has_method("ids"):continue
		attached+=runtime.attached_ids().size()
		total+=runtime.ids().size()
	return Vector2i(attached,total)

static func _mb(bytes:float)->int:return int(bytes/1048576.0) if bytes>=0 else -1

func suspend()->void:
	if not _enabled:return
	_suspended=true
	if _running and not _last.is_empty():
		_last.status="background"
		_write(_last)

func resume()->void:
	if not _enabled:return
	_suspended=false
	_until=0.0

func finish()->void:
	if not _enabled or not _running:return
	_running=false
	_stage="First live player frames"
	_pending_stage=false
	_last.status="clean"
	_write(_last)

func _write(row:Dictionary)->void:
	var temp:=_path+".part"
	var f:=FileAccess.open(temp,FileAccess.WRITE)
	if f==null:return
	f.store_string(JSON.stringify(row))
	f.flush()
	f.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(temp),ProjectSettings.globalize_path(_path))
