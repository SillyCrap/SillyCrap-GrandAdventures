extends RefCounted
## Android's rendering/physics scene creation is deliberately main-thread
## only. Keep a tiny crash breadcrumb across process deaths, without any
## save-game, account or device-identifying data.
const PATH := "user://android_adventure_startup.txt"
const QA_ARG := "--mobile-main-thread-build"
static var _active := false
static var _last := ""
static func enabled() -> bool:
	return OS.has_feature("android") or (DisplayServer.get_name()=="headless" and QA_ARG in OS.get_cmdline_user_args())
static func previous_stage() -> String:
	if not enabled() or not FileAccess.file_exists(PATH): return ""
	var f := FileAccess.open(PATH,FileAccess.READ)
	if f == null or f.get_length() > 512: return ""
	var s := f.get_as_text().strip_edges()
	return "" if s=="Ready" else s
static func begin() -> void:
	if not enabled():return
	_active=true
	_last=""
	mark("Beginning adventure")
static func mark(phase:String) -> void:
	if not _active or phase==_last:return
	_last=phase
	var temporary:=PATH+".part"
	var f:=FileAccess.open(temporary,FileAccess.WRITE)
	if f:
		f.store_string(phase)
		f.flush()
		f.close()
		DirAccess.rename_absolute(ProjectSettings.globalize_path(temporary),ProjectSettings.globalize_path(PATH))
	print("ANDROID STARTUP ",phase," engine_static_bytes=",OS.get_static_memory_usage())
static func complete() -> void:
	mark("Ready")
	_active=false
