extends Node
## One read-only metadata discovery pass on desktop startup, independent of
## opening Settings. Manual selections and explicit AI disable are preserved.
const TRANSPORT=preload("res://scripts/story/child_ai_setup_transport.gd")
const MODELS=preload("res://scripts/story/child_ai_local_models.gd")
signal changed
var _get:Callable
var _save:Callable
var _lm:Node
var _ollama:Node
var _running:=false
var _ready_model:=false
var _deadline:=0
var _started:=false
var status:="Not checked"
var chosen:Dictionary={}
var _manual_generation:=0

func setup(read_setting:Callable,save_setting:Callable)->Node:
	_get=read_setting;_save=save_setting
	name="LocalAISetupAuto"
	process_mode=Node.PROCESS_MODE_ALWAYS
	return self

func _ready()->void:
	set_process(false)
	if OS.get_name() in ["Windows","Linux"] and DisplayServer.get_name()!="headless":start.call_deferred()

func start(lm_port:=1234,ollama_port:=11434,force:=false)->void:
	if _running or (_started and not force) or not _get.is_valid() or not bool(_get.call("child_ai_auto")):return
	_started=true;_running=true;_ready_model=false;chosen.clear()
	if is_instance_valid(_lm):_lm.queue_free()
	if is_instance_valid(_ollama):_ollama.queue_free()
	_lm=TRANSPORT.new();add_child(_lm)
	_ollama=TRANSPORT.new();add_child(_ollama)
	status="Checking existing local models…";changed.emit()
	_deadline=Time.get_ticks_msec()+10000
	_lm.detect("lm_studio",lm_port)
	_ollama.detect("ollama",ollama_port)
	set_process(true)

func _process(_dt:float)->void:
	if not _running:return
	if not bool(_get.call("child_ai_auto")):
		_cancel();return
	if (_lm.busy or _ollama.busy) and Time.get_ticks_msec()<_deadline:return
	if _lm.busy:_lm.cancel(false)
	if _ollama.busy:_ollama.cancel(false)
	_running=false;set_process(false)
	var available:=int(OS.get_memory_info().get("available",0))
	chosen=best(_lm.candidates,_ollama.candidates,available)
	if chosen.is_empty():
		status="No verified ready local model • open setup"
	else:
		var service:String=chosen.provider
		var port:int=_lm.port if service=="lm_studio" else _ollama.port
		# Auto preference is still enabled; never write the explicit AI/mic toggle.
		if bool(_get.call("child_ai_auto")):
			if _get.call("child_ai_provider")!=service:_save.call("child_ai_provider",service)
			if _get.call("child_ai_port")!=port:_save.call("child_ai_port",port)
			if _get.call("child_ai_model")!=chosen.id:_save.call("child_ai_model",chosen.id)
			_ready_model=true
			status="Auto selected "+chosen.id
	changed.emit()

static func best(lm:Array[Dictionary],ollama:Array[Dictionary],available:int)->Dictionary:
	# Prefer already-loaded LM models, no new VRAM allocation merely to inspect.
	var limit:=maxi(1000000000,mini(4700000000,int(maxi(available,0)*0.35)))
	var rows:Array[Dictionary]=[]
	for provider in ["lm_studio","ollama"]:
		for source in (lm if provider=="lm_studio" else ollama):
			var row:=source.duplicate()
			row.provider=provider
			if bool(row.loaded) or int(row.bytes)<=limit:rows.append(row)
	rows.sort_custom(func(a,b):
		if bool(a.loaded)!=bool(b.loaded):return bool(a.loaded)
		if int(a.bytes)!=int(b.bytes):return int(a.bytes)>int(b.bytes)
		return a.provider=="lm_studio" and b.provider!="lm_studio")
	return rows[0] if not rows.is_empty() else {}

func _cancel()->void:
	_running=false;set_process(false)
	if is_instance_valid(_lm):_lm.cancel(false)
	if is_instance_valid(_ollama):_ollama.cancel(false)
	_ready_model=false
	status="Manual model selection";changed.emit()

func selection_ready_now()->bool:
	return _ready_model and _get.is_valid() and bool(_get.call("child_ai_auto")) and _get.call("child_ai_model")==chosen.get("id") and _get.call("child_ai_provider")==chosen.get("provider")

# A deliberate first Ask is the only automatic opt-in point for a new
# installation with both metadata-verified model and guarded voice files.
# Never override a saved explicit OFF selection.
func authorize_first_ask()->bool:
	if not _get.is_valid():return false
	if _get.call("child_ai_experimental")==true:return true
	if _get.call("child_ai_consent")!="unset" or not selection_ready_now() or not voice_files_ready():return false
	_save.call("child_ai_experimental",true)
	return true

func voice_files_ready()->bool:
	return voice_status().begins_with("Voice pack files present")

static func voice_status()->String:
	return MODELS.voice_files_status(OS.get_executable_path().get_base_dir().path_join("child_voice"),ProjectSettings.globalize_path("user://child_voice"),OS.get_name()=="Windows")


func invalidate_deleted(provider:String,port:int,model:String)->void:
	var affected:bool=chosen.get("provider")==provider and chosen.get("id")==model
	if affected:_ready_model=false;chosen.clear()
	if _running:
		affected=true
		# Do not publish a candidate captured before deletion; a new explicit
		# Check or next launch may discover other installed models normally.
		_cancel()
	if affected:
		status="Selected model removed • check for other installed models"
		changed.emit()
