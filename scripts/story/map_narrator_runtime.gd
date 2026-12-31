extends Node
## Dedicated optional narrator model/voice owner. Reuses the existing local
## transport contract without accepting child personality, voice, or history.
const CONTEXT:=preload("res://scripts/story/map_narrator_context.gd")
const DESKTOP:=preload("res://scripts/story/narrator_ai_desktop.gd")
const VOICE:=preload("res://scripts/story/narrator_voice_provider.gd")
signal generated(serial:int,reply:Dictionary)
signal voice_ready(serial:int,stream:AudioStreamWAV)
signal failed(serial:int,why:String)
signal voice_unavailable(serial:int)
# Separate high signed-Java range so child dialogue cannot ingest our signals.
static var _serial_seed:=1500000000
var serial:=-1
var _text
var _voice
var _android:=false
var _checking:=false
var _awaiting_text:=false
var _awaiting_voice:=false
var _want_voice:=false
var _context:Dictionary={}
var _history:Array[Dictionary]=[]
var _retry:=false
var _retry_id:=""
var _reply:Dictionary={}
var _clock:=0.
var _deadline:=0.
var _voice_paths:PackedStringArray=[]

func _ready()->void:process_mode=Node.PROCESS_MODE_ALWAYS

func configure_test_voice(paths:PackedStringArray)->void:
	# Developer fixture entry point. The game never accepts paths from prompts.
	_voice_paths=paths

func begin(context:Dictionary,provider:String,port:int,model:String,want_voice:bool)->int:
	cancel(false)
	if context.is_empty() or context.get("system","").is_empty():return -1
	_serial_seed=1500000000+((_serial_seed-1500000000+1)%500000000)
	serial=_serial_seed;_context=context.duplicate(true);_retry=false;_retry_id="";_want_voice=want_voice;_awaiting_text=true;_deadline=_clock+55.
	if OS.get_name()=="Android":
		if not Engine.has_singleton("ChildLocalAI"):cancel(false);return -1
		_text=Engine.get_singleton("ChildLocalAI");_android=true;_checking=true
		_text.status_result.connect(_android_checked);_text.reply_result.connect(_text_done)
		_text.check_status(serial)
	else:
		_text=DESKTOP.new();add_child(_text)
		_text.result.connect(_text_done)
		if not _text.configure(provider,port,model) or not _request_text(_context.system,_context.question,true):cancel(false);return -1
	return serial

func _android_checked(id:int,state:String,_why:String)->void:
	if id!=serial or not _awaiting_text or not _checking:return
	_checking=false
	if state!="available":_fail("Local model unavailable");return
	if not _request_text(_context.system,_context.question,true):_fail("Local model did not start")

func _request_text(system:String,question:String,use_history:bool)->bool:
	var prior:Array=_history.duplicate(true) if use_history else CONTEXT.style_history(_context)
	if _android:
		_text.request(serial,system,JSON.stringify(prior),question)
		return true
	prior.append({"role":"user","content":question})
	_text.narrator_grammar=CONTEXT.grammar(_context,not use_history)
	return _text.request(serial,system,prior)

func _text_done(id:int,raw:String,problem:String)->void:
	if id!=serial or not _awaiting_text:return
	_awaiting_text=false;_checking=false
	if not problem.is_empty():_fail("Local model did not answer");return
	var validated:=CONTEXT.accept_retry(raw,_retry_id,_context) if _retry else CONTEXT.accept(raw,_context)
	if validated.is_empty() and not _retry:
		# Small local models sometimes select the right ID but invent an
		# unverified instruction instead of a joke. One constrained retry
		# requests only a new original aside, never the incorrect words.
		_retry=true;_retry_id=CONTEXT.choose(raw,_context)
		var prompt:=CONTEXT.retry_prompt(_context,_retry_id)
		_awaiting_text=true;_deadline=_clock+55.
		if _request_text(prompt.system,prompt.question,false):return
		_fail("Local model retry did not start");return
	if validated.is_empty():_fail("Local AI response was not grounded");return
	# A completed turn is retained only in this open narrator panel.
	# Its previous facts cannot override fresh current evidence.
	_history=[{"role":"user","content":String(_context.get("original",""))},{"role":"assistant","content":validated.text}]
	_context.clear()
	_reply=validated
	generated.emit(id,validated)
	if id!=serial:return # UI may have been closed in the signal callback.
	if not _want_voice:
		_deadline=0.;return
	if not is_instance_valid(_voice):
		_voice=VOICE.new();add_child(_voice);_voice.completed.connect(_voice_done)
		if _voice_paths.size()==4:_voice.configure(_voice_paths[0],_voice_paths[1],_voice_paths[2],_voice_paths[3])
	_awaiting_voice=true;_deadline=_clock+35.
	_check_voice()

func _check_voice()->void:
	if not _awaiting_voice:return
	var state:=String(_voice.check_status()) if is_instance_valid(_voice) else "unavailable"
	if state=="starting":return
	if state!="ready" or not _voice.request(serial,"narrator",_reply.text):
		_voice_failed();return
	# A requested worker is busy until its serial-tagged completion. Do not
	# call request again while waiting at the process tick.
	_awaiting_voice=false;_deadline=_clock+35.

func _voice_done(id:int,wav:PackedByteArray,problem:String)->void:
	if id!=serial or _reply.is_empty() or not _want_voice:return
	_deadline=0.
	if not problem.is_empty() or wav.size()<44 or wav.size()>2200000:_voice_failed();return
	var stream:=AudioStreamWAV.load_from_buffer(wav)
	if stream==null or stream.get_length()<.08 or stream.get_length()>24.:_voice_failed();return
	voice_ready.emit(id,stream)

func _voice_failed()->void:
	_awaiting_voice=false;_deadline=0.
	if is_instance_valid(_voice):_voice.cancel()
	voice_unavailable.emit(serial)

func _fail(why:String)->void:
	var id:=serial
	cancel(false);failed.emit(id,why)

func cancel(shutdown_voice:=false)->void:
	var old:=serial;serial=-1
	if is_instance_valid(_text):
		if _android:
			if old>=0:_text.cancel(old)
			if _text.status_result.is_connected(_android_checked):_text.status_result.disconnect(_android_checked)
			if _text.reply_result.is_connected(_text_done):_text.reply_result.disconnect(_text_done)
		else:
			_text.cancel();_text.queue_free()
	_text=null;_android=false;_checking=false
	if is_instance_valid(_voice):
		_voice.cancel()
		if shutdown_voice:
			_voice.queue_free();_voice=null
	if shutdown_voice:_history.clear()
	_awaiting_text=false;_awaiting_voice=false;_want_voice=false;_retry=false;_retry_id="";_deadline=0.;_context.clear();_reply.clear()

func _process(dt:float)->void:
	_clock+=dt
	if _deadline>0. and _clock>=_deadline:
		if _awaiting_text:_fail("Local model timed out")
		elif not _reply.is_empty():_voice_failed()
		return
	if _awaiting_voice:_check_voice()

func _exit_tree()->void:cancel(true)
