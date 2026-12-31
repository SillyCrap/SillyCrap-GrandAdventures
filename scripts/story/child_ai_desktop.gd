extends Node
## Explicit opt-in adapter for trusted local inference services. Never starts,
## downloads, discovers, or configures a model; never contacts a non-loopback host.
signal checked(available: bool, why: String)
signal result(serial: int, text: String, problem: String)

const LOCAL_MODELS=preload("res://scripts/story/child_ai_local_models.gd")
const PROVIDERS := ["llama_cpp", "foundry_local", "ollama", "lm_studio"]
const MAX_REPLY := 512
const MAX_MESSAGE := 768
const MAX_SYSTEM := 4096
const MAX_HISTORY := 9
const MAX_BODY := 65536
const CHECK_SECONDS := 5.0
const REPLY_SECONDS := 48.0

var _provider := ""
var _port := 0
var _model := ""
var _key := ""
var _state := "unconfigured"
var _epoch := 0
var _http: HTTPRequest
var _serial := -1
var _messages: Array = []
var _lm_metadata:Array[Dictionary]=[]

func configure(provider: String, port: int, model: String, api_key: String = "") -> bool:
	cancel()
	_provider = ""
	_model = ""
	_port = 0
	_key = ""
	if OS.has_feature("android") or OS.has_feature("web") or OS.has_feature("ios"):
		_state = "desktop_only"
		return false
	var alias := model.to_lower()
	if provider not in PROVIDERS or port < 1024 or port > 65535 or model.length() > 160 or model.is_empty():
		_state = "invalid_configuration"
		return false
	var rx := RegEx.new()
	rx.compile("^[A-Za-z0-9_./:+@-]+$" if provider=="lm_studio" else "^[A-Za-z0-9_./:+-]+$")
	if (provider=="lm_studio" and not LOCAL_MODELS.safe_name(model,true)) or not rx.search(model) or alias.begins_with("/") or alias.contains("..") or alias.contains("://") or alias.contains("cloud") or alias.contains("remote") or alias.contains("proxy"):
		_state = "invalid_local_model"
		return false
	if api_key.length() > 256 or api_key.contains("\r") or api_key.contains("\n"):
		_state = "invalid_local_key"
		return false
	_provider = provider
	_port = port
	_model = model
	_key = api_key
	_state = "configured"
	return true

func status() -> String:
	return _state

func check() -> void:
	if _http != null:
		checked.emit(false, "busy")
		return
	if _provider.is_empty():
		checked.emit(false, _state)
		return
	_state = "checking"
	_probe()

func request(serial: int, system: String, history: Array) -> bool:
	if _http != null or serial < 0 or _provider.is_empty() or not _valid_history(system, history):
		return false
	if _provider=="ollama" and not LOCAL_MODELS.begin_use(self,_port,_model):return false
	_serial = serial
	_messages = [{"role": "system", "content": system}]
	for row: Dictionary in history:
		_messages.append({"role": row["role"], "content": row["content"]})
	_state = "checking"
	_probe()
	return true

func _valid_history(system: String, history: Array) -> bool:
	if system.strip_edges().is_empty() or system.length() > MAX_SYSTEM or history.is_empty() or history.size() > MAX_HISTORY or history.size() % 2 == 0:
		return false
	for i in range(history.size()):
		var row: Variant = history[i]
		if not row is Dictionary or row.size() != 2:
			return false
		var role := "user" if i % 2 == 0 else "assistant"
		if row.get("role") != role or not row.get("content") is String:
			return false
		var part: String = row["content"]
		if part.strip_edges().is_empty() or part.length() > MAX_MESSAGE:
			return false
	return true

func cancel() -> void:
	LOCAL_MODELS.end_use(self)
	_epoch += 1
	if is_instance_valid(_http):
		_http.cancel_request()
		_http.queue_free()
	_http = null
	_serial = -1
	_messages.clear()
	if not _provider.is_empty():
		_state = "configured"

func _exit_tree() -> void:
	cancel()
	_key = ""

func _probe() -> void:
	var path := "/v1/models"
	if _provider == "foundry_local":
		path = "/openai/loadedmodels"
	elif _provider == "ollama":
		path = "/api/tags"
	elif _provider=="lm_studio":
		path="/api/v1/models"
	_send(path, {}, CHECK_SECONDS, "probe")

func _send(path: String, payload: Dictionary, timeout: float, phase: String) -> void:
	_epoch += 1
	var token := _epoch
	var client := HTTPRequest.new()
	client.max_redirects = 0
	client.body_size_limit = 1048576 if _provider=="lm_studio" and phase in ["probe","lm_visible"] else MAX_BODY
	client.timeout = timeout
	client.use_threads = true
	client.accept_gzip = false
	add_child(client)
	_http = client
	client.request_completed.connect(_completed.bind(token, phase), CONNECT_ONE_SHOT)
	var headers := PackedStringArray(["Content-Type: application/json", "Accept: application/json"])
	if not _key.is_empty():
		headers.append("Authorization: Bearer " + _key)
	var outgoing := "" if payload.is_empty() else JSON.stringify(payload)
	var method := HTTPClient.METHOD_GET if payload.is_empty() else HTTPClient.METHOD_POST
	var error := client.request("http://127.0.0.1:%d%s" % [_port, path], headers, method, outgoing)
	if error != OK:
		_finish_http()
		_fail("local_connection_failed")

func _finish_http() -> void:
	if is_instance_valid(_http):
		_http.queue_free()
	_http = null

func _completed(code: int, response: int, _headers: PackedStringArray, body: PackedByteArray, token: int, phase: String) -> void:
	if token != _epoch or not is_instance_valid(_http):
		return
	_finish_http()
	if code != HTTPRequest.RESULT_SUCCESS:
		_fail("local_timeout" if code == HTTPRequest.RESULT_TIMEOUT else "local_connection_failed")
		return
	if response != 200:
		_fail("local_http_error")
		return
	var value: Variant = JSON.parse_string(body.get_string_from_utf8())
	if phase == "probe":
		if _provider=="lm_studio":
			_lm_metadata=LOCAL_MODELS.lm_discovered(value)
			if not _lm_metadata.any(func(row):return row.id==_model):
				_fail("selected_local_model_unavailable");return
			_send("/v1/models",{},CHECK_SECONDS,"lm_visible")
			return
		if not _matches_model(value):
			_fail("selected_local_model_unavailable")
			return
		if _provider == "ollama":
			_send("/api/show", {"model": _model}, CHECK_SECONDS, "ollama_show")
			return
		_probed()
	elif phase=="lm_visible":
		var candidates:=LOCAL_MODELS.lm_visible(_lm_metadata,value)
		_lm_metadata.clear()
		if not candidates.any(func(row):return row.id==_model):
			_fail("selected_local_model_unavailable");return
		_probed()
	elif phase == "ollama_show":
		if not value is Dictionary or _remote_fields(value) or not value.get("model_info") is Dictionary:
			_fail("selected_local_model_unavailable")
			return
		var info: Dictionary = value["model_info"]
		if str(info.get("general.architecture", "")).is_empty() or "completion" not in value.get("capabilities", []):
			_fail("selected_local_model_unavailable")
			return
		_probed()
	else:
		_parse_reply(value)

func _remote_fields(row: Dictionary) -> bool:
	for key: Variant in row:
		var field := str(key).to_lower()
		if field in ["remote_model", "remote_host", "remote", "cloud", "is_cloud", "provider_url", "proxy_url"] and row[key] not in [null, "", false]:
			return true
		if row[key] is Dictionary and _remote_fields(row[key]):
			return true
	return false

func _matches_model(value: Variant) -> bool:
	if _provider == "foundry_local":
		if not value is Array:
			return false
		return _model in value
	if not value is Dictionary:
		return false
	var entries: Variant = value.get("data" if _provider == "llama_cpp" else "models")
	if not entries is Array:
		return false
	for entry: Variant in entries:
		if not entry is Dictionary or _remote_fields(entry):
			continue
		if _provider == "llama_cpp":
			var meta: Variant = entry.get("meta")
			if entry.get("id") == _model and entry.get("owned_by") == "llamacpp" and meta is Dictionary and float(meta.get("n_params", 0)) > 0 and float(meta.get("size", 0)) > 0:
				return true
		else:
			var detail: Variant = entry.get("details")
			if entry.get("model") == _model and float(entry.get("size", 0)) > 0 and str(entry.get("digest", "")).length() >= 32 and detail is Dictionary and detail.get("format") == "gguf":
				return true
	return false

func _probed() -> void:
	_state = "ready"
	if _serial < 0:
		checked.emit(true, "ready")
		return
	_state = "generating"
	if _provider == "ollama":
		_send("/api/chat", {"model": _model, "messages": _messages, "stream": false, "options": {"num_predict": 96, "temperature": 0.55}}, REPLY_SECONDS, "reply")
	else:
		_send("/v1/chat/completions", {"model": _model, "messages": _messages, "stream": false, "max_tokens": 96, "temperature": 0.55}, REPLY_SECONDS, "reply")

func _parse_reply(value: Variant) -> void:
	if not value is Dictionary or value.get("model") != _model or _remote_fields(value) or (_provider=="lm_studio" and LOCAL_MODELS.remote_fields(value)):
		_fail("wrong_or_invalid_local_model_reply")
		return
	var message: Variant
	if _provider == "ollama":
		if value.get("done") != true or value.get("done_reason") != "stop":
			_fail("incomplete_local_reply")
			return
		message = value.get("message")
	else:
		var choices: Variant = value.get("choices")
		if not choices is Array or choices.size() != 1 or not choices[0] is Dictionary or choices[0].get("finish_reason") != "stop":
			_fail("incomplete_local_reply")
			return
		message = choices[0].get("message")
	if not message is Dictionary or message.get("role") != "assistant" or not message.get("content") is String or message.get("tool_calls") not in [null, []]:
		_fail("invalid_local_reply")
		return
	var reply: String = message["content"].strip_edges()
	if reply.is_empty() or reply.length() > MAX_REPLY or reply.contains("<think>") or reply.contains("</think>"):
		_fail("invalid_local_reply")
		return
	LOCAL_MODELS.end_use(self)
	var serial := _serial
	_serial = -1
	_messages.clear()
	_state = "ready"
	result.emit(serial, reply, "")

func _fail(problem: String) -> void:
	LOCAL_MODELS.end_use(self)
	_state = problem
	var serial := _serial
	_serial = -1
	_messages.clear()
	if serial >= 0:
		result.emit(serial, "", problem)
	else:
		checked.emit(false, problem)
