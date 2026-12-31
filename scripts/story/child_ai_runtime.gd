extends Node
## Device-local optional conversational pipeline. No model downloads, network
## fallback, player text logs, or game actions. Backend absence fails closed.
const SESSION:=preload("res://scripts/story/child_ai_session.gd")
const DESKTOP_PATH:="res://scripts/story/child_ai_desktop.gd"
const VOICE_PATH:="res://scripts/story/child_voice_provider.gd"
signal status_changed(text:String)
signal reply_ready(serial:int,text:String,emotion:String,stream:AudioStreamWAV)
signal failed(serial:int,why:String)
var session:=SESSION.new()
var text_backend
var voice_backend
var android_backend:=false
var available:=false
var enabled:=false
var state:="AI off"
var check_serial:=0
var busy:=false
var voice_pending:=false
var expiry:=0.0
var now:=0.0
var configuration:=[]
var _checked:=false
var voice_wait:=false
var check_expiry:=0.0

func _set_state(value:String)->void:
	if state==value:return
	state=value;status_changed.emit(state)

func configure(on:bool, provider:String, port:int, model:String)->void:
	var wanted=[on,provider,port,model]
	if wanted==configuration:return
	configuration=wanted
	cancel(true)
	_dispose()
	enabled=on;available=false;_checked=false;voice_wait=false;check_expiry=0.
	if not enabled:
		_set_state("AI off");return
	if OS.get_name()=="Android" and (not Engine.has_singleton("ChildLocalAI") or not Engine.has_singleton("ChildLocalVoice")):
		_set_state("This Android build has no optional local AI plugins");return
	if ResourceLoader.exists(VOICE_PATH):
		var voice_script=load(VOICE_PATH)
		if voice_script:
			voice_backend=voice_script.new();add_child(voice_backend)
			voice_backend.completed.connect(_voice_finished)
	if not is_instance_valid(voice_backend):
		_set_state("AI voice backend unavailable");return
	var voice_status:=str(voice_backend.check_status())
	if voice_status=="starting":
		voice_wait=true;check_expiry=now+20.
		_set_state("Warming local voice");return
	if voice_status!="ready":
		_set_state("AI voice pack not ready");return
	_configure_text()

func _configure_text()->void:
	if not enabled or configuration.size()!=4 or is_instance_valid(text_backend):return
	voice_wait=false
	check_expiry=now+15.
	var provider:String=configuration[1]
	var port:int=configuration[2]
	var model:String=configuration[3]
	if OS.get_name()=="Android":
		if not Engine.has_singleton("ChildLocalAI"):
			_set_state("Android local model bridge not in this build");return
		text_backend=Engine.get_singleton("ChildLocalAI");android_backend=true
		if not text_backend.status_result.is_connected(_android_checked):text_backend.status_result.connect(_android_checked)
		if not text_backend.reply_result.is_connected(_text_finished):text_backend.reply_result.connect(_text_finished)
		check_serial=int(Time.get_ticks_msec() & 0x7fffffff)
		_set_state("Checking device AI")
		text_backend.check_status(check_serial)
	else:
		if provider.is_empty() or model.is_empty():
			_set_state("Select a local AI model in Settings");return
		if not ResourceLoader.exists(DESKTOP_PATH):
			_set_state("Desktop local AI backend unavailable");return
		var desktop_script=load(DESKTOP_PATH)
		if desktop_script==null:
			_set_state("Desktop local AI backend unavailable");return
		text_backend=desktop_script.new();add_child(text_backend)
		text_backend.checked.connect(_desktop_checked)
		text_backend.result.connect(_text_finished)
		if not text_backend.configure(provider,port,model):
			_set_state("Invalid local AI configuration");return
		_set_state("Checking local AI")
		text_backend.check()

func _android_checked(serial:int,status:String,detail:String)->void:
	if not enabled or not android_backend or serial!=check_serial:return
	_checked=true;check_expiry=0.
	available=status=="available"
	_set_state("Local AI ready" if available else ("Device local AI model not installed" if status in ["downloadable","downloading","model_missing"] else "Device AI unavailable"))

func _desktop_checked(ok:bool,why:String)->void:
	if not enabled or android_backend:return
	_checked=true;check_expiry=0.;available=ok
	_set_state("Local AI ready" if ok else "Local AI unavailable — check Settings")

func bind_owner(slot:int,actor:int)->void:
	if not session.same_owner(slot,actor):
		cancel(true);session.bind_owner(slot,actor)

func begin(words:String,form:String,character:String)->int:
	if not enabled or not available or busy or not is_instance_valid(text_backend) or not is_instance_valid(voice_backend):
		return -1
	var serial:=session.begin(words,form)
	if serial<0:return -1
	busy=true;voice_pending=false;expiry=now+(52.0 if android_backend else 22.0)
	_set_state("Thinking • local AI")
	if android_backend:
		text_backend.request(serial,session.system_for(character),JSON.stringify(session.prior_messages()),session.pending_user)
	else:
		if not text_backend.request(serial,session.system_for(character),session.messages()):
			_fail(serial,"Local AI did not start")
			return -1
	return serial

func _text_finished(serial:int,raw:String,problem:String)->void:
	if not busy or voice_pending or serial!=session.generation:return
	if not problem.is_empty():
		_fail(serial,"Local AI could not answer");return
	var answer:=session.accept_text(serial,raw)
	if answer.is_empty():
		_fail(serial,"Local AI response not usable");return
	voice_pending=true;expiry=now+18.0
	_set_state("Preparing reply • local voice")
	if not voice_backend.request(serial,session.pending_form,answer.reply):
		_fail(serial,"Local voice could not start")

func _voice_finished(serial:int,wav:PackedByteArray,problem:String)->void:
	if not busy or not voice_pending or serial!=session.generation:return
	if not problem.is_empty() or wav.size()<44 or wav.size()>2500000:
		_fail(serial,"Local voice unavailable");return
	var stream:=AudioStreamWAV.load_from_buffer(wav)
	if stream==null or stream.get_length()<.08 or stream.get_length()>18.0:
		_fail(serial,"Local voice returned invalid audio");return
	busy=false;voice_pending=false;expiry=0.
	# The owner controller still checks its live seat/child/focus before
	# playing. Record this turn in history only if actual playback starts.
	reply_ready.emit(serial,session.pending_reply,session.pending_emotion,stream)

func commit(serial:int)->bool:
	if not session.commit(serial):return false
	_set_state("Local AI ready")
	return true

func _fail(serial:int,why:String)->void:
	if serial!=session.generation:return
	cancel(false)
	_set_state(why)
	failed.emit(serial,why)

func cancel(clear_history:=false)->void:
	var old:=session.generation
	if is_instance_valid(text_backend):
		if android_backend:text_backend.cancel(old)
		else:text_backend.cancel()
	if is_instance_valid(voice_backend):voice_backend.cancel()
	busy=false;voice_pending=false;expiry=0.
	if clear_history:session.clear()
	else:session.cancel()
	if available:_set_state("Local AI ready")

func suspend()->void:
	# Outside proximity/focus, unload our own voice helper and disconnect
	# model callbacks. Never leave an optional voice process consuming RAM.
	cancel(true)
	_dispose()
	configuration=[];available=false;enabled=false;voice_wait=false;check_expiry=0.
	_set_state("AI off")

func _dispose()->void:
	if is_instance_valid(text_backend):
		if android_backend:
			if text_backend.has_method("release"):text_backend.release()
			if text_backend.status_result.is_connected(_android_checked):text_backend.status_result.disconnect(_android_checked)
			if text_backend.reply_result.is_connected(_text_finished):text_backend.reply_result.disconnect(_text_finished)
		else:
			if text_backend.checked.is_connected(_desktop_checked):text_backend.checked.disconnect(_desktop_checked)
			if text_backend.result.is_connected(_text_finished):text_backend.result.disconnect(_text_finished)
			text_backend.queue_free()
	if is_instance_valid(voice_backend):
		if voice_backend.has_method("release"):voice_backend.release()
		if voice_backend.completed.is_connected(_voice_finished):voice_backend.completed.disconnect(_voice_finished)
		voice_backend.queue_free()
	text_backend=null;voice_backend=null;android_backend=false

func _process(dt:float)->void:
	now+=dt
	if voice_wait and is_instance_valid(voice_backend):
		var v:=str(voice_backend.check_status())
		if v=="ready":_configure_text()
		elif v!="starting" or now>=check_expiry:
			voice_wait=false;check_expiry=0.;_set_state("AI voice pack not ready")
	if not voice_wait and not _checked and check_expiry>0. and now>=check_expiry:
		check_expiry=0.;_checked=true;available=false;_set_state("Local AI availability check timed out")
	if busy and expiry>0 and now>=expiry:_fail(session.generation,"Local AI reply timed out")

func _exit_tree()->void:
	cancel(true)
	_dispose()
