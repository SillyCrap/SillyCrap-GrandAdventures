extends SceneTree
## Native save-deletion tests using the real title picker. Always use a fresh
## disposable XDG_DATA_HOME; all test saves are synthetic fixtures.
var failures := 0
var chosen := 0
var dismissed := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, caption: String) -> void:
	print("DELETE QA ", "PASS " if ok else "FAIL ", caption)
	if not ok:
		failures += 1

func button(picker: Node, label: String, index := 0) -> Button:
	var matches: Array = picker._choices.filter(func(c): return c is Button and c.text == label)
	return matches[index] if matches.size() > index else null

func write(path: String, content: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	assert(f != null)
	f.store_string(content)
	f.close()

func run() -> void:
	var saves = load("res://scripts/save_game.gd")
	if not OS.get_user_data_dir().contains("save-delete-qa.") or FileAccess.file_exists(saves.SAVE) or not saves.list_slots().is_empty():
		push_error("Use a new save-delete-qa.XXXXXX XDG_DATA_HOME.")
		quit(2)
		return
	var a: Dictionary = saves.create_slot("Alpine Adventure")
	var b: Dictionary = saves.create_slot("Honey Trail")
	var a_path: String = saves.SLOT_DIR.path_join(a.id+".json")
	var b_path: String = saves.SLOT_DIR.path_join(b.id+".json")
	write(a_path,JSON.stringify({"schema":1,"name":a.name,"progress":{"gold":45,"checkpoint":[3,2,1]}}))
	write(b_path,JSON.stringify({"schema":1,"name":b.name,"progress":{"gold":92,"checkpoint":[1,2,3]}}))
	write(saves.SAVE,'{"gold":7,"honey":10}')
	if "--main" in OS.get_cmdline_user_args():
		await main_router(saves,a.id)
		return
	var legacy := FileAccess.get_file_as_bytes(saves.SAVE)
	var b_bytes := FileAccess.get_file_as_bytes(b_path)
	check(saves.activate_slot(a.id) and saves.exists(),"select active named save")
	var picker: Control = load("res://scripts/title_save_picker.gd").new()
	root.add_child(picker)
	picker.chosen.connect(func(_id,_fresh): chosen += 1)
	picker.dismissed.connect(func(): dismissed += 1)
	picker.open_load()
	await process_frame
	check(picker._choices.size() == 9,"legacy and both named saves list Delete actions")
	var delete := button(picker,"Delete",1)
	check(is_instance_valid(delete),"delete action visible for named slot")
	delete.pressed.emit()
	check(picker._status.text.contains("Alpine Adventure") and picker._status.text.contains("Permanently"),"confirmation names exact save and danger")
	check(root.gui_get_focus_owner() == button(picker,"Cancel"),"default focus is safe Cancel")
	check(FileAccess.file_exists(a_path),"opening confirmation does not delete")
	picker.activate_focused()
	await process_frame
	check(picker.visible and picker._deleting_id.is_empty() and FileAccess.file_exists(a_path),"accepting default Cancel returns to saves without deletion")
	button(picker,"Delete",1).pressed.emit()
	picker.dismiss() # the live Main routes controller B and Escape here
	await process_frame
	check(picker.visible and picker._deleting_id.is_empty() and FileAccess.file_exists(a_path) and dismissed == 0,"B/Escape cancel returns to list without dismissing or deletion")
	button(picker,"Delete",1).pressed.emit()
	picker.navigate(1)
	check(root.gui_get_focus_owner() == button(picker,"Delete Permanently"),"controller navigation reaches explicit confirmation")
	picker.activate_focused()
	await process_frame
	check(not FileAccess.file_exists(a_path) and saves.list_slots().size() == 2 and picker.visible,"confirmed deletion removes only named save and refreshes list")
	check(saves.active_slot().is_empty() and not saves.exists() and not saves.wipe() and not saves.save(null),"deleted active slot unbound; cannot reset unrelated legacy")
	check(FileAccess.get_file_as_bytes(b_path) == b_bytes and FileAccess.get_file_as_bytes(saves.SAVE) == legacy and chosen == 0,"other progress unchanged and no accidental adventure load")
	check(saves.delete_slot("../save").has("error") and saves.delete_slot(a.id).has("error"),"backend rejects traversal and already-deleted ID")
	check(saves.activate_slot(b.id) and saves.exists(),"surviving named save can be selected")
	button(picker,"Delete",0).pressed.emit()
	check(picker._status.text.contains("Legacy Adventure") and root.gui_get_focus_owner() == button(picker,"Cancel"),"legacy offered only with explicit confirmation")
	picker.navigate(1)
	picker.activate_focused()
	await process_frame
	check(not FileAccess.file_exists(saves.SAVE) and FileAccess.get_file_as_bytes(b_path) == b_bytes and saves.active_slot() == b.id,"legacy deletion preserves surviving selected adventure")
	button(picker,"Delete",0).pressed.emit()
	picker.navigate(1)
	picker.activate_focused()
	await process_frame
	check(saves.list_slots().is_empty() and picker._status.text.contains("No saved adventures remain") and root.gui_get_focus_owner() == button(picker,"Back"),"deleting last save leaves accessible empty view")
	picker.activate_focused()
	check(not picker.visible and dismissed == 1,"Back returns to title")
	picker.queue_free()
	await process_frame
	print("TITLE SAVE DELETE FAILURES=",failures)
	quit(int(failures > 0))

func pad(id: int, which: JoyButton) -> void:
	for down in [true,false]:
		var e := InputEventJoypadButton.new()
		e.device = id
		e.button_index = which
		e.pressed = down
		e.pressure = float(down)
		root.push_input(e,true)

func key(code: Key) -> void:
	for down in [true,false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		root.push_input(e,true)

func main_router(saves, id: String) -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget = true
	root.add_child(game)
	current_scene = game
	while game.pause == null or not game.is_processing():
		await process_frame
	pad(3,JOY_BUTTON_DPAD_DOWN) # reveal / bind primary gamepad
	game._title_front.load_button.pressed.emit()
	await process_frame
	var picker: Control = game._title_picker
	check(picker.visible and root.gui_get_focus_owner() is Button,"actual Main opens load and focuses first row")
	button(picker,"Delete",1).grab_focus()
	pad(3,JOY_BUTTON_A)
	check(picker._deleting_id == id and root.gui_get_focus_owner() == button(picker,"Cancel"),"actual controller A opens confirmation with safe Cancel")
	pad(3,JOY_BUTTON_B)
	await process_frame
	check(picker.visible and picker._deleting_id.is_empty() and saves.list_slots().size()==3,"actual controller B cancels confirmation")
	button(picker,"Delete",1).grab_focus()
	pad(3,JOY_BUTTON_A)
	key(KEY_ESCAPE)
	await process_frame
	check(picker.visible and picker._deleting_id.is_empty() and saves.list_slots().size()==3,"actual keyboard Escape cancels confirmation")
	button(picker,"Delete",1).grab_focus()
	pad(3,JOY_BUTTON_A)
	pad(3,JOY_BUTTON_DPAD_DOWN)
	check(root.gui_get_focus_owner() == button(picker,"Delete Permanently"),"actual D-pad reaches destructive confirmation")
	pad(3,JOY_BUTTON_A)
	await process_frame
	check(not saves.list_slots().any(func(slot): return slot.id == id) and saves.list_slots().size()==2 and picker.visible and not game.is_playing(),"actual A confirms only selected deletion; remains on title")
	pad(3,JOY_BUTTON_B)
	await process_frame
	check(not picker.visible and game._title_front.visible,"actual B returns to title")
	game.queue_free()
	await process_frame
	print("TITLE SAVE DELETE MAIN ROUTER FAILURES=",failures)
	quit(int(failures > 0))
