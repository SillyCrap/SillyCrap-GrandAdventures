extends SceneTree
## XDG_DATA_HOME=$(mktemp -d -t named-save-qa.XXXXXX) godot --headless --path . --script res://tests/title_save_spatial_qa.gd
var checks:=0
var failures:=0
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failures+=1
		push_error(label)
func _initialize()->void:
	run.call_deferred()
func run()->void:
	var saves=load("res://scripts/save_game.gd")
	var picker_script=load("res://scripts/title_save_picker.gd")
	if not OS.get_user_data_dir().contains("named-save-qa.") or not saves.list_slots().is_empty():
		push_error("Use a fresh named-save-qa.XXXXXX XDG_DATA_HOME.")
		quit(1)
		return
	var a:Dictionary=saves.create_slot("First")
	var b:Dictionary=saves.create_slot("Second")
	if not a.has("id") or not b.has("id"):
		quit(1)
		return
	var viewport:=SubViewport.new()
	viewport.size=Vector2i(800,450)
	root.add_child(viewport)
	var picker=picker_script.new()
	viewport.add_child(picker)
	picker.open_load()
	for i in 4:await process_frame
	var rows:Array=picker._focus_rows
	check(rows.size()==3,"two records plus Back")
	check(viewport.gui_get_focus_owner()==rows[0][0],"first entry focused")
	check(rows[0][2].global_position.x>rows[0][1].global_position.x and rows[0][1].global_position.x>rows[0][0].global_position.x,"real horizontal positions")
	picker.navigate_direction(Vector2i.RIGHT)
	check(viewport.gui_get_focus_owner()==rows[0][1],"right Rename")
	picker.navigate_direction(Vector2i.RIGHT)
	check(viewport.gui_get_focus_owner()==rows[0][2],"right Delete")
	picker.navigate_direction(Vector2i.DOWN)
	check(viewport.gui_get_focus_owner()==rows[1][2],"down retains Delete column")
	picker.navigate_direction(Vector2i.LEFT)
	check(viewport.gui_get_focus_owner()==rows[1][1],"left Rename")
	picker.navigate_direction(Vector2i.RIGHT)
	picker.activate_focused()
	check(viewport.gui_get_focus_owner()==picker._choices[0] and picker._choices[0].text=="Cancel","delete defaults to Cancel")
	picker.activate_focused()
	await process_frame
	check(saves.list_slots().size()==2,"cancel preserves both saves")
	picker.open_new()
	for i in 4:await process_frame
	check(picker_script.keyboard_inset(180,450,270,270)==0,"already-resized window")
	check(picker_script.keyboard_inset(180,450,450,450)==180,"unresized window")
	picker._keyboard_base_px=450
	for i in 12:
		picker._fit_keyboard(265,450)
		await process_frame
	check(picker._name_box.get_global_rect().end.y<=185.0,"new name stays above keyboard")
	var y:float=picker._name_box.global_position.y
	for i in 6:
		picker._fit_keyboard(265,450)
		await process_frame
	check(absf(picker._name_box.global_position.y-y)<.1,"stable keyboard position")
	picker._fit_keyboard(0,450)
	await process_frame
	check(picker._center.offset_top==0 and picker._center.offset_bottom==0,"normal offsets restored")
	picker._open_rename(a.id,"First")
	for i in 4:await process_frame
	picker._keyboard_base_px=450
	for i in 12:
		picker._fit_keyboard(265,450)
		await process_frame
	check(picker._name_box.get_global_rect().end.y<=185.0,"rename stays above keyboard")
	viewport.queue_free()
	await process_frame
	print("TITLE SPATIAL QA ",checks-failures,"/",checks)
	quit(0 if failures==0 else 1)
