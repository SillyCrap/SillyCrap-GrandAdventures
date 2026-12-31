extends "res://scripts/story/child_voice_provider.gd"
## Same private warm pipe machinery, but separate worker, original narrator
## preset, and narrator-specific Android lease. Does not speak child forms.
var _narrator_serial:=-1
func _approved_worker_hash()->String:
	return "8c8e58fb3d132c00d38fe307d73aa52b5bd5b5b7e506f0647ff2e3653e12348c"

func _package_paths()->PackedStringArray:
	var paths:=super._package_paths()
	paths[1]=String(paths[1]).get_base_dir().path_join("narrator_worker.py")
	return paths

func check_status()->String:
	if OS.get_name()!="Android":return super.check_status()
	if _android==null and Engine.has_singleton("ChildLocalVoice"):
		var backend=Engine.get_singleton("ChildLocalVoice")
		if backend.has_method("narrator_status") and backend.has_method("narrator_request") and backend.has_method("narrator_cancel") and backend.has_signal("narrator_completed"):
			_android=backend;_android.connect("narrator_completed",_narrator_complete)
	return str(_android.call("narrator_status")) if _android!=null else "unavailable"

func request(serial:int,form:String,text:String)->bool:
	if form!="narrator" or text.strip_edges().is_empty() or text.length()>280 or check_status()!="ready":return false
	if _android!=null:
		_narrator_serial=serial
		return bool(_android.call("narrator_request",serial,text))
	if _busy:return false
	_busy=true
	_lock.lock();_queue.append({"serial":serial,"form":form,"text":text,"epoch":_epoch});_lock.unlock();_wake.post()
	return true

func cancel()->void:
	if _android!=null:
		if _narrator_serial>=0:_android.call("narrator_cancel",_narrator_serial)
		_narrator_serial=-1
	else:super.cancel()

func release()->void:
	if _android!=null:
		cancel()
		if _android.is_connected("narrator_completed",_narrator_complete):_android.disconnect("narrator_completed",_narrator_complete)
		if _android.has_method("narrator_release"):_android.call("narrator_release")
		_android=null
	else:super.release()

func _narrator_complete(serial:int,wav:PackedByteArray,problem:String)->void:
	if serial!=_narrator_serial:return
	_narrator_serial=-1;completed.emit(serial,wav,problem)

# Original 44.1kHz PCM can be larger than the child's 24kHz response;
# retain a bounded 3MB encoded line, 2.2MB PCM, and exact generation epoch.
func _run()->void:
	var pipe:=OS.execute_with_pipe(_paths[0],_paths.slice(1),true)
	if pipe.is_empty():_set_state.call_deferred("unavailable");return
	_lock.lock();_pid=int(pipe.get("pid",-1));var stop_now:=_stopping;_lock.unlock()
	if stop_now:
		if _pid>0:OS.kill(_pid)
		return
	var stdio:FileAccess=pipe["stdio"]
	var hello_line:=stdio.get_line()
	var hello=JSON.parse_string(hello_line) if not hello_line.is_empty() else null
	if not hello is Dictionary or hello.get("status","")!="ready" or hello.get("offline_guard")!=true:
		_set_state.call_deferred("unavailable")
		if _pid>0:OS.kill(_pid)
		return
	_set_state.call_deferred("ready")
	while true:
		_wake.wait();_lock.lock();var stopping:=_stopping;var job:Dictionary=_queue.pop_front() if not _queue.is_empty() else {};_lock.unlock()
		if stopping:break
		if job.is_empty():continue
		stdio.store_line(JSON.stringify({"serial":job.serial,"form":"narrator","text":job.text}));stdio.flush()
		var line:=stdio.get_line();var parsed=JSON.parse_string(line) if not line.is_empty() and line.length()<=3000000 else null
		var bytes:=PackedByteArray();var problem:="Original narrator voice helper stopped or returned invalid data."
		if parsed is Dictionary and int(parsed.get("serial",-1))==int(job.serial):
			problem=str(parsed.get("problem",""));bytes=Marshalls.base64_to_raw(str(parsed.get("wav",""))) if problem.is_empty() else PackedByteArray()
			if bytes.size()>2200000:bytes.clear();problem="Original narrator audio exceeded limit."
		_finish.call_deferred(int(job.serial),int(job.epoch),bytes,problem)
		if line.is_empty():_set_state.call_deferred("unavailable");break
