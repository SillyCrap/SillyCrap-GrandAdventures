extends RefCounted
## Explicit native packaged headless diagnostic only. The actual title
## picker and ordinary queued fresh-adventure flow are used, never a direct
## start, fake provider or gameplay/save override. The launcher must create
## a brand-new disposable XDG profile and an external nonce marker first.
const MODES=preload("res://scripts/world/stream_mode_scope.gd")
const MARKER=".gad_cache_release_smoke"
const SELECT_LOG="user://packaged_cache_smoke_selection.log"
var _log:FileAccess
static func requested()->bool:
	return DisplayServer.get_name()=="headless" and OS.has_feature("template") and not OS.is_debug_build() and "--cache-release-smoke" in OS.get_cmdline_user_args()
static func _nonce_ok(n:String)->bool:
	if n.length()!=32:return false
	for c in n:
		if not c in "0123456789abcdef":return false
	return true
static func _marker_ok()->bool:
	if not requested() or OS.get_name()!="Linux":return false
	var xdg=OS.get_environment("XDG_DATA_HOME").simplify_path().trim_suffix("/")
	var supplied=OS.get_environment("GAD_SMOKE_DISPOSABLE_DATA").simplify_path().trim_suffix("/")
	var nonce=OS.get_environment("GAD_SMOKE_NONCE")
	if not xdg.is_absolute_path() or xdg.is_empty() or xdg!=supplied or xdg.get_file()!="xdg" or not _nonce_ok(nonce):return false
	if not ProjectSettings.globalize_path("user://").simplify_path().begins_with(xdg+"/godot/app_userdata/"):return false
	var marker=FileAccess.open(xdg.path_join(MARKER),FileAccess.READ)
	if marker==null:return false
	var match_=marker.get_length()==32 and marker.get_as_text()==nonce;marker.close()
	return match_
static func disposable_profile()->bool:
	if not _marker_ok():return false
	# Reject even malformed files in an existing adventure directory; never
	# rely on list_slots filtering to infer that a real user profile is empty.
	var save=load("res://scripts/save_game.gd")
	if FileAccess.file_exists(save.SAVE) or not save.list_slots().is_empty():return false
	var dir=DirAccess.open(save.SLOT_DIR)
	return dir==null or (dir.get_files().is_empty() and dir.get_directories().is_empty())
static func guarded_selected_profile()->bool:
	if not _marker_ok() or not FileAccess.file_exists(SELECT_LOG):return false
	var save=load("res://scripts/save_game.gd")
	var rows=save.list_slots()
	if rows.size()!=1 or rows[0].get("name")!="Native Package Smoke" or rows[0].get("id")!=save.active_slot():return false
	return FileAccess.get_file_as_string(SELECT_LOG).contains("SHIPPED_SMOKE_SELECTION_QUEUED ")
func _record(line:String):
	print(line)
	if _log!=null:_log.store_line(line);_log.flush()
func _fail(reason:String)->bool:
	_record("SHIPPED_SMOKE_SELECTION_FAIL "+reason)
	if _log!=null:_log.close();_log=null
	return false
func _pad(tree:SceneTree,device:int):
	for down in [true,false]:
		var event=InputEventJoypadButton.new();event.device=device;event.button_index=JOY_BUTTON_A;event.pressed=down;tree.root.push_input(event,true)
func select(main:Node,package:RefCounted)->bool:
	# Never write even a diagnostic file if the caller is a normal player
	# or any existing profile. Fail closed before actual picker creation.
	if not disposable_profile():return _fail("missing exclusive disposable profile marker")
	if package==null or not package.is_verified_for_stream():return _fail("no exact combined package authority")
	_log=FileAccess.open(SELECT_LOG,FileAccess.WRITE)
	if _log==null:return _fail("unable to record selection")
	var scope:Dictionary=package._scope
	if not "offline_fresh" in scope.get("supported_modes",[]):return _fail("fresh adventure not certified")
	var seats:=0
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--cache-release-smoke-seats="):seats=int(arg.get_slice("=",1))
	if seats==0:seats=2 if MODES.permits(scope,"offline_fresh",2) else 1
	if seats not in [1,2] or not MODES.permits(scope,"offline_fresh",seats):return _fail("requested fresh local roster not certified")
	var tree=main.get_tree();var deadline=Time.get_ticks_msec()+120000
	while not (is_instance_valid(main._title_front) and main._title_front.visible and not main._title_loading):
		if Time.get_ticks_msec()>deadline:return _fail("actual title not visible")
		await tree.process_frame
	if not main.startup_world_pending() or main.level!=null or not main.players.is_empty() or main._startup_gate.has_request():return _fail("actual untouched single-world title not ready")
	main._title_front.skip_intro()
	for device in range(1,seats+1):_pad(tree,device)
	if main._resolved_title_devices().size()!=seats:return _fail("actual title local roster registration failed")
	main._title_front.play_button.pressed.emit()
	await tree.process_frame
	var entry=main._title_picker.find_child("AdventureName",true,false)
	if not entry is LineEdit or not main._title_picker.visible:return _fail("actual adventure name picker unavailable")
	entry.text="Native Package Smoke"
	entry.text_submitted.emit(entry.text)
	var queued=main._startup_gate.peek_request()
	if queued.get("kind")!="adventure" or queued.data.get("fresh")!=true or queued.data.get("host")!=false or queued.data.get("devices",[]).size()!=seats or not main.players.is_empty():return _fail("original title did not queue exact fresh local request")
	var save=load("res://scripts/save_game.gd")
	if save.active_slot()!=queued.data.get("slot_id") or save.list_slots().size()!=1 or save.exists():return _fail("disposable fresh reserve not exact")
	_record("SHIPPED_SMOKE_SELECTION_QUEUED seats=%d slot=%s single_world=true"%[seats,save.active_slot()])
	_log.close();_log=null
	return true
