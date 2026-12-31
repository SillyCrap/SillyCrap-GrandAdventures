extends RefCounted
## Shared strict metadata contract for Settings discovery and conversation requests.
## An ID is usable only if the loopback service proves an actual local LLM.
const SUGGESTIONS:=[{"id":"qwen2.5:1.5b","size":"986 MB","label":"Light • low-memory PCs"},{"id":"qwen2.5:3b","size":"1.9 GB","label":"Balanced • moderate memory"},{"id":"qwen2.5:7b","size":"4.7 GB","label":"Desktop • recommended on capable GPU"}]
const MAX_MODELS:=64
const INSTALL_OLLAMA:="https://ollama.com/download"
const LM_SERVER_HELP:="https://lmstudio.ai/docs/developer/core/server"

static func valid_port(port:int)->bool:return port>=1024 and port<=65535
static func safe_name(value:Variant,variant_id:=false)->bool:
	if not value is String or value.is_empty() or value.length()>128:return false
	var lower:String=value.to_lower()
	if lower.begins_with("/") or lower.contains("..") or lower.contains("://") or lower.contains("cloud") or lower.contains("remote") or lower.contains("proxy"):return false
	var syntax:=RegEx.new()
	syntax.compile("^[A-Za-z0-9_./:+@-]+$" if variant_id else "^[A-Za-z0-9_./:+-]+$")
	return syntax.search(value)!=null

static func remote_fields(value:Variant,depth:=0)->bool:
	if depth>12:return true
	if value is Dictionary:
		for key in value:
			var field:=str(key).to_lower()
			if field in ["remote_model","remote_host","remote","cloud","is_cloud","provider_url","proxy_url","remote_url","is_remote","llm_provider","endpoint_url","server_url"] and value[key] not in [null,"",false]:return true
			if value[key] is Dictionary or value[key] is Array:
				if remote_fields(value[key],depth+1):return true
	elif value is Array:
		for row in value:
			if row is Array or row is Dictionary:
				if remote_fields(row,depth+1):return true
	return false

static func positive_size(value:Variant)->bool:return typeof(value) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(value)) and float(value)>0.0

static func ollama_tags(value:Variant)->Array[Dictionary]:
	var out:Array[Dictionary]=[]
	if not value is Dictionary or not value.get("models") is Array:return out
	for row in value.models:
		if out.size()>=MAX_MODELS:break
		if not row is Dictionary or remote_fields(row) or not safe_name(row.get("model")):continue
		var details:Variant=row.get("details")
		var digest:Variant=row.get("digest")
		if not positive_size(row.get("size")) or not digest is String or digest.length()<32 or not details is Dictionary or details.get("format")!="gguf":continue
		var id:String=row.model
		if not out.any(func(item):return item.id==id):out.append({"id":id,"bytes":int(row.size),"digest":digest,"loaded":false})
	return out

static func ollama_show(value:Variant,expected:String)->bool:
	if not value is Dictionary or remote_fields(value) or not value.get("model_info") is Dictionary:return false
	if value.has("model") and value.model!=expected:return false
	var info:Dictionary=value.model_info
	var format_:Variant=value.get("details",{})
	if format_ is Dictionary and format_.has("format") and format_.format!="gguf":return false
	return str(info.get("general.architecture",""))!="" and value.get("capabilities") is Array and "completion" in value.capabilities

static func lm_discovered(value:Variant)->Array[Dictionary]:
	var out:Array[Dictionary]=[]
	if not value is Dictionary or not value.get("models") is Array:return out
	for row in value.models:
		if out.size()>=MAX_MODELS:break
		if not row is Dictionary or remote_fields(row) or row.get("type")!="llm" or row.get("format")!="gguf" or not positive_size(row.get("size_bytes")) or not safe_name(row.get("key"),true):continue
		if not row.get("loaded_instances") is Array:continue
		for instance in row.loaded_instances:
			if out.size()>=MAX_MODELS:break
			if instance is Dictionary and safe_name(instance.get("id"),true):
				var id:String=instance.id
				if not out.any(func(item):return item.id==id):out.append({"id":id,"bytes":int(row.size_bytes),"loaded":true})
		var id:String=row.key
		if out.size()<MAX_MODELS and not out.any(func(item):return item.id==id):out.append({"id":id,"bytes":int(row.size_bytes),"loaded":false})
	return out

static func lm_visible(discovered:Array[Dictionary],value:Variant)->Array[Dictionary]:
	var out:Array[Dictionary]=[]
	if not value is Dictionary or not value.get("data") is Array:return out
	for row in value.data:
		if not row is Dictionary or remote_fields(row) or not safe_name(row.get("id"),true):continue
		for candidate in discovered:
			if candidate.id==row.id and not out.any(func(item):return item.id==candidate.id):out.append(candidate)
	return out

static func suggested_model(available_bytes:int)->String:
	# Advisory headroom for simultaneous gameplay; not an installed VRAM test.
	if available_bytes>=16*1073741824:return "qwen2.5:7b"
	if available_bytes>=8*1073741824:return "qwen2.5:3b"
	return "qwen2.5:1.5b"

static func voice_files_status(exe_dir:String,user_dir:String,windows:bool)->String:
	var interpreter:="python.exe" if windows else "python"
	for base in [exe_dir,user_dir]:
		var python_ok:=FileAccess.file_exists(base.path_join(interpreter)) or FileAccess.file_exists(base.path_join("venv/Scripts/python.exe" if windows else "venv/bin/python"))
		if python_ok and FileAccess.file_exists(base.path_join("worker.py")) and FileAccess.file_exists(base.path_join("kokoro-v1.0.onnx")) and FileAccess.file_exists(base.path_join("voices-v1.0.bin")):
			var expected:={"worker.py":"71cfeebecabb8e5a254ebf31805d2f5e2f37e9c1e4037748a8c76751686bd59c","narrator_worker.py":"8c8e58fb3d132c00d38fe307d73aa52b5bd5b5b7e506f0647ff2e3653e12348c","local_voice_guard.py":"f7c97f60d77815207221675387d07d3426d6b9a1f4e5332b5a4506785458cec4"}
			for file in expected:
				if not FileAccess.file_exists(base.path_join(file)) or FileAccess.get_sha256(base.path_join(file))!=expected[file]:
					return "Update guarded local voice pack • playback not tested"
			return "Voice pack files present • playback not tested"
	return "Voice pack missing • fixed character replies available"


# Process-local leases prevent a simultaneous game conversation from
# acquiring a model while the owner is explicitly removing its disk tag.
# External application activity is checked separately through /api/ps.
static var _using:Dictionary={}
static var _removing:Dictionary={}

static func _key(port:int,model:String)->String:return "%d:%s"%[port,model]

static func _live_owners(rows:Dictionary)->Dictionary:
	for id in rows.keys():
		if not is_instance_valid(rows[id].get_ref()):rows.erase(id)
	return rows

static func begin_use(owner:Object,port:int,model:String)->bool:
	var key:=_key(port,model)
	if removal_in_progress(port,model):return false
	var rows:Dictionary=_using.get(key,{})
	_live_owners(rows);rows[owner.get_instance_id()]=weakref(owner);_using[key]=rows
	return true

static func end_use(owner:Object)->void:
	for key in _using.keys():
		var rows:Dictionary=_live_owners(_using[key])
		rows.erase(owner.get_instance_id())
		if rows.is_empty():_using.erase(key)

static func model_in_use(port:int,model:String)->bool:
	var key:=_key(port,model)
	if not _using.has(key):return false
	var rows:Dictionary=_live_owners(_using[key])
	if rows.is_empty():_using.erase(key);return false
	return true

static func removal_in_progress(port:int,model:String)->bool:
	var key:=_key(port,model)
	if not _removing.has(key):return false
	if not is_instance_valid(_removing[key].get_ref()):_removing.erase(key);return false
	return true

static func begin_removal(owner:Object,port:int,model:String)->bool:
	if model_in_use(port,model) or removal_in_progress(port,model):return false
	_removing[_key(port,model)]=weakref(owner)
	return true

static func end_removal(owner:Object)->void:
	for key in _removing.keys():
		var current:Variant=_removing[key].get_ref()
		if not is_instance_valid(current) or current==owner:_removing.erase(key)

# Validating /api/ps is mandatory. Unknown rows/metadata must not be treated
# as evidence of an idle engine. Alias tags with identical digest may share data.
static func removal_idle(value:Variant,model:String,digest:String)->bool:
	if not value is Dictionary or not value.get("models") is Array:return false
	for row in value.models:
		if not row is Dictionary:return false
		var name:Variant=row.get("model",row.get("name"))
		var fingerprint:Variant=row.get("digest")
		if not name is String or name.is_empty() or not fingerprint is String or fingerprint.length()<32:return false
		if name==model or row.get("name")==model or fingerprint==digest:return false
	return true

static func raw_tag_absent(value:Variant,model:String)->bool:
	if not value is Dictionary or not value.get("models") is Array:return false
	for row in value.models:
		if not row is Dictionary:return false
		var name:Variant=row.get("model",row.get("name"))
		if not name is String or name.is_empty():return false
		if name==model or row.get("name")==model:return false
	return true
