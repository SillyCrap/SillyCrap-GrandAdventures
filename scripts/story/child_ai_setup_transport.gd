extends Node
## Local metadata discovery and explicitly initiated Ollama model pull.
## No chat requests, no process startup, no automatic downloads/removal.
signal changed
signal selection_ready(provider:String,port:int,model:String)
signal model_removed(provider:String,port:int,model:String)
const MODELS=preload("res://scripts/story/child_ai_local_models.gd")
const HTTP_LIMIT:=1048576
const LINE_LIMIT:=65536
const READ_TIMEOUT:=8.0
const PULL_IDLE_TIMEOUT:=60.0
var provider:=""
var port:=0
var status:="Choose a local service"
var busy:=false
var pulling:=false
var removing:=false
var _removal_sent:=false
var _remove_model:Dictionary={}
var _last_removed:=""
var connected:=false
var candidates:Array[Dictionary]=[]
var progress:=0.0
var progress_known:=false
var _http:HTTPClient
var _path:=""
var _payload:=""
var _phase:=""
var _submitted:=false
var _headers_read:=false
var _body_length:=-1
var _received:=0
var _body:=PackedByteArray()
var _wait:=0.0
var _queue:Array[Dictionary]=[]
var _current:Dictionary={}
var _pull_model:=""
var _pull_success:=false
var _select_model:=""
var _lm_metadata:Array[Dictionary]=[]
var _layer_bytes:Dictionary={}
var _deadline_ms:=0

func _ready()->void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	set_process(false)

func detect(service:String,local_port:int)->bool:
	if _removal_sent:return false
	_last_removed=""
	cancel(false)
	candidates.clear()
	connected=false
	provider=service;port=local_port
	if service not in ["ollama","lm_studio"] or not MODELS.valid_port(port):
		_status("Invalid local port (1024–65535)");return false
	busy=true
	_status("Checking local service…")
	_begin("/api/tags" if provider=="ollama" else "/api/v1/models",{},"tags" if provider=="ollama" else "lm_metadata")
	return true

func choose(model:String)->bool:
	if busy or not connected or not candidates.any(func(row):return row.id==model):return false
	# A selection is revalidated from the current server, not an old list.
	_select_model=model
	busy=true
	_status("Verifying selected local model…")
	_begin("/api/tags" if provider=="ollama" else "/api/v1/models",{},"select_tags" if provider=="ollama" else "select_lm")
	return true

func download(model:String)->bool:
	if provider!="ollama" or busy or not connected or not MODELS.SUGGESTIONS.any(func(row):return row.id==model):return false
	if candidates.any(func(row):return row.id==model):return false
	_pull_model=model;_pull_success=false;_layer_bytes.clear()
	busy=true;pulling=true;progress=0.;progress_known=false
	_status("Ollama is preparing the download…")
	_begin("/api/pull",{"model":model,"stream":true,"insecure":false},"pull")
	return true

# This method is called ONLY from the UI's distinct confirmation action.
# The snapshot binds the displayed exact tag, digest and size; never accept
# a different/changed target on the same name from stale selection.
func remove_confirmed(snapshot:Dictionary)->bool:
	if provider!="ollama" or busy or not connected or not snapshot.has_all(["id","digest","bytes"]):return false
	var model:Variant=snapshot.id
	if not MODELS.safe_name(model) or not candidates.any(func(row):return row.id==model and row.digest==snapshot.digest and row.bytes==snapshot.bytes):return false
	if not MODELS.begin_removal(self,port,model):
		_status("Model is in use by a game conversation; wait until it finishes.");return false
	_remove_model=snapshot.duplicate()
	removing=true;busy=true;_removal_sent=false
	_status("Verifying model and activity before removal…")
	_begin("/api/tags",{},"remove_tags")
	return true

func removal_committed()->bool:return removing and _removal_sent

func _clear_removal()->void:
	MODELS.end_removal(self)
	removing=false;_removal_sent=false;_remove_model.clear()

func _status(message:String)->void:
	status=message;changed.emit()

func _begin(path:String,payload:Dictionary,phase:String)->void:
	_close()
	_path=path;_payload="" if payload.is_empty() else JSON.stringify(payload)
	_phase=phase;_submitted=false;_headers_read=false;_body_length=-1;_received=0;_body.clear();_wait=0.
	_deadline_ms=Time.get_ticks_msec()+int((PULL_IDLE_TIMEOUT if phase=="pull" else READ_TIMEOUT)*1000.)
	_http=HTTPClient.new()
	_http.blocking_mode_enabled=false
	_http.read_chunk_size=16384
	if _http.connect_to_host("127.0.0.1",port)!=OK:
		_fail("Could not connect to local service");return
	set_process(true)

func _close()->void:
	if _http!=null:_http.close()
	_http=null
	set_process(false)

func cancel(notice:=true)->void:
	if removal_committed():return # leave verification running even if menu closes
	var was_pulling:=pulling
	_clear_removal()
	_close()
	busy=false;pulling=false;_select_model="";_queue.clear();_body.clear()
	_layer_bytes.clear();progress_known=false
	if notice:_status("Download request canceled; check Ollama for remaining transfer" if was_pulling else "Check canceled")

func _exit_tree()->void:
	_clear_removal()
	_close()
	cancel(false)

func _process(_dt:float)->void:
	if _http==null:return
	if Time.get_ticks_msec()>_deadline_ms:
		_fail("Local service timed out");return
	var err:=_http.poll()
	if err!=OK:
		# A closed connection after the complete HTTP body is normal.
		if _headers_read and _http.get_status()==HTTPClient.STATUS_DISCONNECTED:_finish_response();return
		_fail("Local service connection failed");return
	var state:=_http.get_status()
	if state in [HTTPClient.STATUS_RESOLVING,HTTPClient.STATUS_CONNECTING,HTTPClient.STATUS_REQUESTING]:return
	if state in [HTTPClient.STATUS_CANT_RESOLVE,HTTPClient.STATUS_CANT_CONNECT,HTTPClient.STATUS_CONNECTION_ERROR,HTTPClient.STATUS_TLS_HANDSHAKE_ERROR]:
		_fail("Local service not reachable");return
	if state==HTTPClient.STATUS_CONNECTED and not _submitted:
		_submitted=true
		var headers:=PackedStringArray(["Accept: application/json","Content-Type: application/json"])
		var method:=HTTPClient.METHOD_DELETE if _phase=="remove" else (HTTPClient.METHOD_GET if _payload.is_empty() else HTTPClient.METHOD_POST)
		if _phase=="remove":
			_removal_sent=true
			_status("Removal requested • checking result…")
		if _http.request(method,_path,headers,_payload)!=OK:_fail("Local request failed")
		return
	if not _headers_read and _http.has_response():
		_headers_read=true
		_body_length=_http.get_response_body_length()
		var code:=_http.get_response_code()
		if code!=200 and not (_phase=="remove" and code==204):
			if _phase=="show" and code==404:
				_scan_next();return
			_fail("Local service requires authentication" if code in [401,403] else "Local HTTP error %d"%code);return
	if state==HTTPClient.STATUS_BODY:
		var chunk:=_http.read_response_body_chunk()
		if not chunk.is_empty():
			_deadline_ms=Time.get_ticks_msec()+int((PULL_IDLE_TIMEOUT if _phase=="pull" else READ_TIMEOUT)*1000.)
			_received+=chunk.size()
			_body.append_array(chunk)
			if _phase=="pull":
				_parse_progress()
				if _http==null:return
				if _pull_success:_finish_response();return
			elif _body.size()>HTTP_LIMIT:
				_fail("Local model metadata too large");return
			if _body_length>=0 and _received==_body_length:_finish_response();return
		return
	if _headers_read and state in [HTTPClient.STATUS_CONNECTED,HTTPClient.STATUS_DISCONNECTED]:_finish_response()

func _parse_progress()->void:
	# Consume only bounded complete NDJSON lines, preserving split UTF8 bytes.
	while true:
		var end:=_body.find(10)
		if end<0:break
		if end>LINE_LIMIT:_fail("Download progress line too large");return
		var line:=_body.slice(0,end).get_string_from_utf8().strip_edges()
		_body=_body.slice(end+1)
		if not line.is_empty():_pull_line(line)
		if _http==null:return
	if _body.size()>LINE_LIMIT:_fail("Download progress line too large")

func _pull_line(line:String)->void:
	var parser:=JSON.new()
	if parser.parse(line)!=OK or not parser.data is Dictionary:
		_fail("Invalid download progress from local service");return
	var row:Dictionary=parser.data
	if MODELS.remote_fields(row) or row.has("error"):
		_fail("Local service refused download");return
	if not row.get("status") is String:
		_fail("Invalid download progress");return
	var step:String=row.status
	if row.has("model") and row.model!=_pull_model:
		_fail("Unexpected download model");return
	if MODELS.positive_size(row.get("total")) and typeof(row.get("completed")) in [TYPE_INT,TYPE_FLOAT]:
		var digest:String=str(row.get("digest","layer")).left(128)
		if _layer_bytes.has(digest) or _layer_bytes.size()<128:
			_layer_bytes[digest]=Vector2(float(row.total),clampf(float(row.completed),0.,float(row.total)))
		var total:=0.;var completed:=0.
		for layer:Vector2 in _layer_bytes.values():total+=layer.x;completed+=layer.y
		if total>0:progress=completed/total;progress_known=true
		_status("Downloading model • layer progress %d%%"%int(progress*100))
	elif step=="success":
		_pull_success=true;progress=1.;progress_known=true;_status("Download finished • checking installation…")
	else:_status("Ollama: "+step.left(70))

func _finish_response()->void:
	var phase:=_phase
	if phase=="remove":
		# Ollama responds HTTP 200 with an empty body. The authoritative
		# postcondition is a new complete /api/tags census.
		if not _body.is_empty():
			var response:=JSON.new()
			if response.parse(_body.get_string_from_utf8())==OK and response.data is Dictionary and response.data.has("error"):
				_fail("Ollama refused model removal");return
		_begin("/api/tags",{},"remove_verify")
		return
	if phase=="pull":
		if not _body.is_empty():_pull_line(_body.get_string_from_utf8().strip_edges())
		if _http==null:return
		if not _pull_success:_fail("Download did not report success");return
		pulling=false;_select_model=_pull_model
		_begin("/api/tags",{},"select_tags")
		return
	var parser:=JSON.new()
	if parser.parse(_body.get_string_from_utf8())!=OK:_fail("Invalid local model metadata");return
	var value:Variant=parser.data
	_close()
	match phase:
		"tags":
			if not value is Dictionary or not value.get("models") is Array:_fail("Unexpected Ollama metadata");return
			connected=true
			_queue=MODELS.ollama_tags(value)
			_scan_next()
		"show":
			if MODELS.ollama_show(value,_current.id):candidates.append(_current)
			_scan_next()
		"select_tags":
			var rows:=MODELS.ollama_tags(value)
			if not rows.any(func(row):return row.id==_select_model):_fail("Selected model is not installed locally");return
			for row in rows:
				if row.id==_select_model:_current=row;break
			_begin("/api/show",{"model":_select_model},"select_show")
		"select_show":
			if not MODELS.ollama_show(value,_select_model):_fail("Selected model is not a local completion model");return
			if not candidates.any(func(row):return row.id==_select_model):candidates.append(_current)
			_selected()
		"remove_tags":
			var rows:=MODELS.ollama_tags(value)
			if not rows.any(func(row):return row.id==_remove_model.id and row.digest==_remove_model.digest and row.bytes==_remove_model.bytes):
				_fail("Model changed or no longer verified; refresh before removing");return
			_begin("/api/show",{"model":_remove_model.id},"remove_show")
		"remove_show":
			if not MODELS.ollama_show(value,_remove_model.id):_fail("Model no longer verifies as local completion model");return
			_begin("/api/ps",{},"remove_idle")
		"remove_idle":
			if not MODELS.removal_idle(value,_remove_model.id,_remove_model.digest) or MODELS.model_in_use(port,_remove_model.id):
				_fail("Model is loaded or activity is unknown; wait for Ollama to unload it.");return
			_begin("/api/delete",{"model":_remove_model.id},"remove")
		"remove_verify":
			if not MODELS.raw_tag_absent(value,_remove_model.id):
				_fail("Could not verify model disappearance");return
			var removed_model:String=_remove_model.id
			_last_removed=removed_model
			_clear_removal()
			candidates=candidates.filter(func(row):return row.id!=removed_model)
			busy=false
			_status("Model removed • exact tag no longer listed")
			model_removed.emit(provider,port,removed_model)
			# Refresh every remaining model; never pull or remove anything else.
			_queue=MODELS.ollama_tags(value);candidates.clear();busy=true
			_scan_next()
		"lm_metadata","select_lm":
			if not value is Dictionary or not value.get("models") is Array:_fail("Unexpected LM Studio metadata");return
			connected=true
			_lm_metadata=MODELS.lm_discovered(value)
			_begin("/v1/models",{},"lm_visible" if phase=="lm_metadata" else "select_lm_visible")
		"lm_visible","select_lm_visible":
			var rows:=MODELS.lm_visible(_lm_metadata,value)
			if phase=="select_lm_visible":
				if not rows.any(func(row):return row.id==_select_model):_fail("Model not visible to LM Studio server");return
				_selected()
			else:
				candidates=rows
				_list_done()

func _scan_next()->void:
	if _queue.is_empty():_list_done();return
	_current=_queue.pop_front()
	_begin("/api/show",{"model":_current.id},"show")

func _list_done()->void:
	busy=false
	var message:="%d verified local model%s"%[candidates.size(),"" if candidates.size()==1 else "s"] if not candidates.is_empty() else ("No usable local models. Load one in LM Studio, then check again." if provider=="lm_studio" else "No installed local completion models. Choose a model to download.")
	if not _last_removed.is_empty():message="Removed "+_last_removed+" • "+message;_last_removed=""
	_status(message)

func _selected()->void:
	var model:=_select_model
	busy=false;_select_model=""
	_selection_done(model)

func _selection_done(model:String)->void:
	_status("Verified local model • "+model)
	selection_ready.emit(provider,port,model)

func _fail(message:String)->void:
	var uncertain:=_removal_sent
	_clear_removal()
	if uncertain:message+="; refresh Ollama to confirm disk state"
	var was_selecting:=not _select_model.is_empty()
	_close()
	busy=false;pulling=false;_select_model="";_queue.clear();_body.clear();progress_known=false
	if not was_selecting and candidates.is_empty():connected=false
	_status(message)
