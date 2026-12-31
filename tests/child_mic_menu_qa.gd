extends SceneTree
## Executes the actual Settings page builder from the native PauseMenu,
## shared by title and gameplay. Requires complete current game source.
## Run with disposable user:// settings.
var MENU
var SAVE
class Board extends Node:
	var players:Array=[]
	var narrator=null
	func player(_slot:int):return null
	func local_split_menu_mode()->bool:return false
var failures:=0
var checks:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1
	print("CHILD MIC MENU ","PASS " if ok else "FAIL ",label)
func compact_layout(board:Board, title_mode:bool)->void:
	# Same actual layout function shared by Title and Pause, using a
	# small landscape viewport like a phone. No real Main world needed.
	var menu=MENU.new();menu.main=board;board.add_child(menu);menu.set_process(false)
	menu.title_settings=title_mode
	menu.root_box=Control.new()
	menu.root_box.theme=UiTheme.make()
	menu.root_box.clip_contents=true
	menu.root_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.add_child(menu.root_box)
	var panel:Control=menu._settings_page(true)
	menu.root_box.add_child(panel)
	menu.pages.settings=panel
	menu.page="settings"
	await process_frame;await process_frame
	menu._fit_to_player()
	await process_frame;await process_frame
	menu._fit_to_player()
	await process_frame;await process_frame
	var viewport:Rect2=menu.root_box.get_viewport_rect()
	var toggle_rect:Rect2=menu.child_mic_toggle.get_global_rect()
	var permission_rect:Rect2=menu.child_mic_permission_button.get_global_rect()
	var mode:="title" if title_mode else "pause"
	check(viewport.encloses(toggle_rect) and toggle_rect.size.y>=30.,"compact %s settings microphone fully visible (%.1fpx)"%[mode,toggle_rect.size.y])
	check(viewport.encloses(permission_rect) and permission_rect.size.y>=30.,"compact %s settings Android permission target fully visible (%.1fpx)"%[mode,permission_rect.size.y])
	# Native pointer route, the same Control pressed by touch emulation.
	# Verify the user's preference changes, not only a visible label.
	if OS.get_name()!="Android":
		var press:=InputEventMouseButton.new()
		press.button_index=MOUSE_BUTTON_LEFT
		press.position=toggle_rect.get_center()
		press.global_position=press.position
		press.pressed=true
		root.push_input(press,true)
		var release:=press.duplicate() as InputEventMouseButton
		release.pressed=false
		root.push_input(release,true)
		await process_frame
		check(not bool(SAVE.get_setting("child_voice_conversation")) and menu.child_mic_toggle.text.ends_with("OFF"),"compact %s actual native pointer reaches microphone toggle"%mode)
		menu.child_mic_toggle.button_pressed=true
	var scroll:=panel as ScrollContainer
	var scrollbar:=scroll.get_v_scroll_bar()
	check(scrollbar.max_value>scrollbar.page,"compact %s settings retain vertical scrolling for other options"%mode)
	scroll.scroll_vertical=ceili(scrollbar.max_value)
	await process_frame;await process_frame
	var col:=panel.find_child("List",true,false) as VBoxContainer
	var back:=col.get_child(col.get_child_count()-1) as Button
	check(viewport.encloses(back.get_global_rect()),"compact %s Back remains reachable by scroll"%mode)
	menu.queue_free();await process_frame

func run()->void:
	MENU=load("res://scripts/pause_menu.gd")
	SAVE=load("res://scripts/save_game.gd")
	SAVE.settings=SAVE.DEFAULTS.duplicate()
	var board:=Board.new();root.add_child(board)
	var menu=MENU.new();menu.main=board;board.add_child(menu);menu.set_process(false)
	var setting_page:Control=menu._settings_page(OS.get_name()=="Android")
	menu.add_child(setting_page)
	await process_frame
	var col:=setting_page.find_child("List",true,false) as VBoxContainer
	var toggle:=setting_page.find_child("SettingToggle_child_voice_conversation",true,false) as CheckButton
	check(is_instance_valid(toggle) and col.get_child(1)==toggle,"actual mic toggle immediately below Settings heading")
	check(toggle.button_pressed and toggle.text=="Child microphone: ON","actual Settings default on and explicit ON state")
	check(toggle.focus_mode==Control.FOCUS_ALL and not toggle.disabled,"actual accessible native toggle")
	toggle.button_pressed=false
	check(not bool(SAVE.get_setting("child_voice_conversation")) and toggle.text=="Child microphone: OFF","actual Settings tap persists global OFF and updates label")
	toggle.button_pressed=true
	check(bool(SAVE.get_setting("child_voice_conversation")) and toggle.text=="Child microphone: ON","actual Settings tap persists global ON")
	SAVE.settings["child_voice_conversation"]=false
	menu._refresh_child_mic_controls()
	check(not toggle.button_pressed and toggle.text=="Child microphone: OFF","external setting sync without another toggle signal")
	check(is_instance_valid(setting_page.find_child("SettingToggle_narrator",true,false)),"separate narrator voice toggle remains")
	var ai_toggle:CheckButton=setting_page.find_child("SettingToggle_child_ai_experimental",true,false)
	check(is_instance_valid(ai_toggle) and not ai_toggle.button_pressed,"local AI is explicit experimental opt-in")
	var service:OptionButton=setting_page.find_child("ChildAIProvider",true,false)
	var port:LineEdit=setting_page.find_child("ChildAIPort",true,false)
	var model:LineEdit=setting_page.find_child("ChildAIModel",true,false)
	if OS.get_name()!="Android":
		check(is_instance_valid(service) and is_instance_valid(port) and is_instance_valid(model),"actual desktop service, port and installed model fields")
		ai_toggle.button_pressed=true
		check(bool(SAVE.get_setting("child_ai_experimental")) and service.get_parent().visible,"enabling experiment reveals provider controls")
		service.select(2);service.item_selected.emit(2)
		model.text="child-local";model.text_submitted.emit(model.text)
		check(SAVE.get_setting("child_ai_provider")=="llama_cpp" and SAVE.get_setting("child_ai_port")==9931 and SAVE.get_setting("child_ai_model")=="child-local","explicit loopback preference saved")
		ai_toggle.button_pressed=false
		check(not service.get_parent().visible,"disabling hides configuration")

	check(toggle.get_index()<menu.menu_buttons.graphics.get_index(),"microphone visible before graphics and sliders")
	# Desktop intentionally has no Android system permission button.
	if OS.get_name()!="Android":check(setting_page.find_child("ChildMicAndroidPermission",true,false)==null,"non-Android UI does not pretend Android permission exists")
	# Build the Android-specific controls in a second, isolated native
	# menu; on Linux permission is intentionally not granted. This tests
	# actual row layout and state only, not a device/OS grant.
	var android_menu=MENU.new();android_menu.main=board;board.add_child(android_menu);android_menu.set_process(false)
	SAVE.settings["child_voice_conversation"]=true
	var android_page:Control=android_menu._settings_page(true)
	android_menu.add_child(android_page)
	await process_frame
	var permission:=android_page.find_child("ChildMicAndroidPermission",true,false) as Button
	check(is_instance_valid(permission) and permission.get_index()==2,"Android control immediately below game microphone toggle")
	if OS.get_name()!="Android":
		check(permission.text=="Android mic: Allow access" and not permission.disabled,"Android permission-denied UI has a separate touch target")
		check(android_menu.child_mic_help.text.contains("Permissions → Microphone → Allow"),"Android app settings fallback is visible, not hidden in tooltip")
		android_menu.child_mic_toggle.button_pressed=false
		check(permission.disabled and permission.text=="Android mic: Not allowed","game toggle OFF and OS permission denied are distinct")
	# Both title and pause use the same actual native settings builder.
	menu.queue_free()
	android_menu.queue_free()
	await process_frame
	SAVE.settings["child_voice_conversation"]=true
	root.size=Vector2i(800,364)
	await process_frame
	await compact_layout(board,true)
	await compact_layout(board,false)
	board.queue_free();await process_frame
	print("CHILD MIC MENU QA ",checks-failures,"/",checks)
	quit(1 if failures else 0)
