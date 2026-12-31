extends Node
## Optional, explicitly installed local voice helper. Never downloads models.
signal completed(serial: int, wav: PackedByteArray, problem: String)
signal status_changed(status: String)

var _worker: Thread
var _lock := Mutex.new()
var _wake := Semaphore.new()
var _queue: Array[Dictionary] = []
var _state := "unavailable"
var _epoch := 0
var _pid := -1
var _busy := false
var _stopping := false
var _started := false
var _android: Object
var _paths: PackedStringArray

func configure(python_path: String, worker_path: String, model_path: String, voices_path: String) -> void:
	if _started:
		return
	_paths = PackedStringArray([python_path, worker_path, model_path, voices_path])

func _package_paths() -> PackedStringArray:
	# Preserve the old portable-root launcher convention. A user-created
	# Windows venv has Scripts/python.exe (Linux venv/bin/python); accept
	# that actual interpreter rather than copying a broken executable.
	var windows:=OS.get_name()=="Windows"
	var executable:="python.exe" if windows else "python"
	var venv_path:="venv/Scripts/python.exe" if windows else "venv/bin/python"
	var roots:=[OS.get_executable_path().get_base_dir().path_join("child_voice"),ProjectSettings.globalize_path("user://child_voice")]
	for base:String in roots:
		for name in [executable,venv_path]:
			var paths:=PackedStringArray([base.path_join(name),base.path_join("worker.py"),base.path_join("kokoro-v1.0.onnx"),base.path_join("voices-v1.0.bin")])
			var complete:=true
			for path in paths:
				if not FileAccess.file_exists(path):complete=false;break
			if complete:return paths
	var base:String=roots.back()
	return PackedStringArray([base.path_join(executable),base.path_join("worker.py"),base.path_join("kokoro-v1.0.onnx"),base.path_join("voices-v1.0.bin")])

func _approved_worker_hash()->String:
	return "71cfeebecabb8e5a254ebf31805d2f5e2f37e9c1e4037748a8c76751686bd59c"

func _offline_worker_verified()->bool:
	# The legacy unguarded worker must never be launched just to check
	# readiness. Exact source preflight keeps accidental outdated packs
	# from starting ORT before the offline guard is active.
	if _paths.size()!=4:return false
	var worker:=String(_paths[1])
	var guard:=worker.get_base_dir().path_join("local_voice_guard.py")
	return FileAccess.file_exists(worker) and FileAccess.file_exists(guard) and FileAccess.get_sha256(worker)==_approved_worker_hash() and FileAccess.get_sha256(guard)=="f7c97f60d77815207221675387d07d3426d6b9a1f4e5332b5a4506785458cec4"

func check_status() -> String:
	if OS.get_name() == "Android":
		if _android == null and Engine.has_singleton("ChildLocalVoice"):
			_android = Engine.get_singleton("ChildLocalVoice")
			if _android.has_signal("completed"):
				_android.connect("completed", _android_complete)
		if _android != null and _android.has_method("check_status"):
			return str(_android.call("check_status"))
		return "unavailable"
	if OS.get_name() not in ["Windows", "Linux", "FreeBSD", "NetBSD", "OpenBSD", "BSD"]:
		return "unavailable"
	if not _started:
		_started = true
		if _paths.is_empty():
			_paths = _package_paths()
		for path in _paths:
			if not FileAccess.file_exists(path):
				return "unavailable"
		if not _offline_worker_verified():return "unavailable"
		_worker = Thread.new()
		_state = "starting"
		status_changed.emit(_state)
		if _worker.start(_run) != OK:
			_state = "unavailable"
			_worker = null
	return _state

func request(serial: int, form: String, text: String) -> bool:
	if form not in ["daughter", "son"] or text.strip_edges().is_empty() or text.length() > 280:
		return false
	if check_status() != "ready":
		return false
	if _android != null:
		return bool(_android.call("request",serial,form,text))
	if _busy:
		return false
	_busy = true
	_lock.lock()
	_queue.append({"serial":serial,"form":form,"text":text,"epoch":_epoch})
	_lock.unlock()
	_wake.post()
	return true

func cancel() -> void:
	_epoch += 1
	_lock.lock()
	_queue.clear()
	_lock.unlock()
	_busy = false
	if _android != null and _android.has_method("cancel"):
		_android.call("cancel")
	# No stale queued speech is published. In-flight inference drains without
	# killing the warm model. A replacement request may queue while it drains.

func _android_complete(serial: int, wav: PackedByteArray, problem: String) -> void:
	completed.emit(serial,wav,problem)

func _run() -> void:
	var pipe := OS.execute_with_pipe(_paths[0], _paths.slice(1), true)
	if pipe.is_empty():
		_set_state.call_deferred("unavailable")
		return
	_lock.lock()
	_pid = int(pipe.get("pid",-1))
	var stop_now := _stopping
	_lock.unlock()
	if stop_now:
		if _pid > 0:
			OS.kill(_pid)
		return
	var stdio: FileAccess = pipe["stdio"]
	var hello_line := stdio.get_line()
	var hello = JSON.parse_string(hello_line) if not hello_line.is_empty() else null
	if not hello is Dictionary or hello.get("status","") != "ready" or hello.get("offline_guard")!=true:
		_set_state.call_deferred("unavailable")
		if _pid > 0:
			OS.kill(_pid)
		return
	_set_state.call_deferred("ready")
	while true:
		_wake.wait()
		_lock.lock()
		var stopping := _stopping
		var job: Dictionary = _queue.pop_front() if not _queue.is_empty() else {}
		_lock.unlock()
		if stopping:
			break
		if job.is_empty():
			continue
		stdio.store_line(JSON.stringify({"serial":job.serial,"form":job.form,"text":job.text}))
		stdio.flush()
		var line := stdio.get_line()
		var result = JSON.parse_string(line) if not line.is_empty() and line.length() <= 1700000 else null
		var bytes := PackedByteArray()
		var problem := "Local voice helper ended or sent an invalid result."
		if line.length() <= 1700000 and result is Dictionary and int(result.get("serial",-1)) == int(job.serial):
			problem = str(result.get("problem",""))
			bytes = Marshalls.base64_to_raw(str(result.get("wav",""))) if problem.is_empty() else PackedByteArray()
		_finish.call_deferred(int(job.serial), int(job.epoch), bytes, problem)
		if line.is_empty():
			_set_state.call_deferred("unavailable")
			break

func _set_state(value: String) -> void:
	if not _stopping and _state != value:
		_state = value
		status_changed.emit(value)

func _finish(serial: int, epoch: int, wav: PackedByteArray, problem: String) -> void:
	if not _stopping and epoch == _epoch:
		_busy = false
		completed.emit(serial,wav,problem)

func release() -> void:
	cancel()
	if _android != null:
		if _android.has_signal("completed") and _android.is_connected("completed",_android_complete):
			_android.disconnect("completed",_android_complete)
		if _android.has_method("release"):
			_android.call("release")
		_android = null

func _exit_tree() -> void:
	release()
	_lock.lock()
	_stopping = true
	var pid := _pid
	_lock.unlock()
	_wake.post()
	if pid > 0:
		OS.kill(pid)
	if _worker != null:
		_worker.wait_to_finish()
