extends SceneTree
## Native actual PauseMenu page builders and page flip, title and gameplay,
## Android-specific controls through Linux fixture, without recording.
var MENU
var SAVE
class Board extends Node:
	var players:Array=[]
	var narrator=null
	var in_cutscene:=false
	func player(_slot:int):return null
	func local_split_menu_mode()->bool:return false
	func menu_for(_slot:int):return null
var failures:=0
var checks:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1
	print("SETTINGS QA ", "PASS " if ok else "FAIL ",label)
func settle(menu)->void:
	for i in 3:
		await process_frame
		menu._fit_to_player()
	for i in 3:await process_frame
func button_by_text(p:Control, label:String)->Button:
	for b:Node in p.find_children("*","Button",true,false):
		if b is Button and b.text==label:return b
	return null
func whole_page(menu,pane:Control,label:String)->void:
	var v:Rect2=menu.root_box.get_global_rect().grow(1.)
	var clipped:Array[String]=[]
	var seen:=0
	for n:Node in pane.find_children("*","Control",true,false):
		if n is Control and n.is_visible_in_tree() and (n is BaseButton or n is HSlider or n is LineEdit):
			seen+=1
			if not v.encloses(n.get_global_rect()):clipped.append(n.name)
	check(seen>=3 and clipped.is_empty(),"%s every visible setting and Back inside seat (%d controls, clipped=%s)"%[label,seen,str(clipped)])
func tap(control:Control)->void:
	var press:=InputEventMouseButton.new()
	press.button_index=MOUSE_BUTTON_LEFT
	press.position=control.get_global_rect().get_center()
	press.global_position=press.position
	press.pressed=true
	root.push_input(press,true)
	var release:=press.duplicate() as InputEventMouseButton
	release.pressed=false
	root.push_input(release,true)
	await process_frame
func run_profile(board:Board,dims:Vector2i,title_mode:bool,android_ui:bool)->void:
	root.size=dims
	SAVE.settings["child_voice_conversation"]=true
	SAVE.settings["child_ai_experimental"]=false
	var menu=MENU.new();menu.main=board;board.add_child(menu);menu.set_process(false)
	menu.set_process_input(false);menu.set_process_unhandled_input(false)
	menu.title_settings=title_mode
	menu.root_box=Control.new()
	menu.root_box.theme=UiTheme.make()
	menu.root_box.clip_contents=true
	menu.root_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.add_child(menu.root_box)
	var settings:Control=menu._settings_page()
	var audio:Control=menu._settings_audio_page()
	var gameplay:Control=menu._settings_gameplay_page()
	var voice:Control=menu._voice_conversation_page(android_ui)
	menu.pages.settings=settings;menu.pages.settings_audio=audio;menu.pages.settings_gameplay=gameplay;menu.pages.voice_conversation=voice
	for panel in [settings,audio,gameplay,voice]:menu.root_box.add_child(panel)
	menu.page="settings"
	voice.hide();audio.hide();gameplay.hide()
	await process_frame
	menu._show("settings","",false)
	await settle(menu)
	print("FRAME: requested ",dims," actual ",menu.fit_rect," viewport ",root.get_visible_rect()," scale ",menu.root_box.scale)
	var name:="%s %s %s"%[str(dims),"title" if title_mode else "pause","Android controls" if android_ui else "desktop"]
	whole_page(menu,settings,name)
	check(settings.find_child("SettingToggle_child_voice_conversation",true,false)==null,"main settings has dedicated, not embedded conversation switches")
	var entry=menu.menu_buttons.voice_conversation
	check(is_instance_valid(entry) and entry.text=="Voice Conversation" and entry.get_global_rect().size.y>=24.0,"%s prominent voice conversation entry (%.1f px)"%[name,entry.get_global_rect().size.y])
	check(menu._extras_button.visible==not title_mode,"extras still adventure-only")
	check(is_instance_valid(gameplay.find_child("CameraPick",true,false)) and is_instance_valid(settings.find_child("GameVersion",true,false)),"camera and version preserved")
	check(settings.find_child("CameraPick",true,false)==null and settings.find_child("SettingSlider_master",true,false)==null,"root settings lists categories rather than all options")
	var audio_entry=menu.menu_buttons.settings_audio
	await tap(audio_entry)
	menu._advance_page_flip(1.0);await settle(menu)
	check(menu.page=="settings_audio" and audio.visible,"real Audio category opens")
	whole_page(menu,audio,name+" audio")
	var volume=audio.find_child("SettingSlider_master",true,false)
	var old=float(volume.value)
	volume.value=0.5 if old>0.6 else 0.9
	check(is_equal_approx(float(SAVE.get_setting("master")),float(volume.value)),"audio slider still persists and applies through actual callback")
	await tap(button_by_text(audio,"Back"));menu._advance_page_flip(1.0);await settle(menu)
	check(menu.page=="settings" and menu.remembered_focus==audio_entry,"Audio Back restores category focus")
	var gameplay_entry=menu.menu_buttons.settings_gameplay
	await tap(gameplay_entry);menu._advance_page_flip(1.0);await settle(menu)
	check(menu.page=="settings_gameplay" and gameplay.visible,"real Gameplay category opens")
	whole_page(menu,gameplay,name+" gameplay")
	var camera=gameplay.find_child("CameraPick",true,false)
	camera.value=(int(camera.value)+1)%(int(camera.max_value)+1)
	check(int(SAVE.get_setting("camera_p1"))==int(camera.value),"camera setting remains per-seat")
	await tap(button_by_text(gameplay,"Back"));menu._advance_page_flip(1.0);await settle(menu)
	check(menu.page=="settings" and menu.remembered_focus==gameplay_entry,"Gameplay Back restores category focus")
	if not OS.has_feature("headless") and DisplayServer.get_name()!="headless" and dims==Vector2i(800,364) and not title_mode and android_ui:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/settings-fixed-main.png")
	await tap(entry)
	check(menu.page_flipping,"real pointer opens normal card page transition")
	menu._advance_page_flip(1.0);await settle(menu)
	check(menu.page=="voice_conversation" and voice.visible and not settings.visible,"voice page selected, settings hidden")
	whole_page(menu,voice,name+" voice")
	var toggle=menu.child_mic_toggle
	check(toggle.button_pressed and toggle.text=="Character voice conversation: ON","clear character voice toggle, default enabled")
	await tap(toggle)
	check(not bool(SAVE.get_setting("child_voice_conversation")) and toggle.text.ends_with("OFF"),"actual pointer changes persisted feature preference")
	toggle.button_pressed=true
	if android_ui:
		var permission=menu.child_mic_permission_button
		check(is_instance_valid(permission) and not permission.disabled and permission.text=="Microphone access: Allow access","Android grant distinct from game preference")
		check(menu.child_mic_help.text.contains("Permissions → Microphone → Allow"),"Android app permission fallback shown")
		toggle.button_pressed=false
		check(permission.disabled and permission.text=="Microphone access: Not allowed","feature OFF disables direct Android request only")
		toggle.button_pressed=true
	else:
		check(voice.find_child("ChildMicAndroidPermission",true,false)==null,"desktop no Android grant row")
		var ai=voice.find_child("SettingToggle_child_ai_experimental",true,false)
		var service=voice.find_child("ChildAIProvider",true,false)
		check(not ai.button_pressed and not service.get_parent().visible,"optional AI and provider default off")
		ai.button_pressed=true
		await settle(menu)
		whole_page(menu,voice,name+" AI enabled")
		var port=voice.find_child("ChildAIPort",true,false)
		var model=voice.find_child("ChildAIModel",true,false)
		service.select(2);service.item_selected.emit(2)
		model.text="test-local";model.text_submitted.emit(model.text)
		check(SAVE.get_setting("child_ai_provider")=="llama_cpp" and SAVE.get_setting("child_ai_port")==9931 and SAVE.get_setting("child_ai_model")=="test-local","local provider config preserved")
		ai.button_pressed=false
		await settle(menu)
	if DisplayServer.get_name()!="headless" and dims==Vector2i(800,364) and not title_mode and android_ui:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/settings-fixed-voice.png")
	var back=button_by_text(voice,"Back")
	await tap(back)
	menu._advance_page_flip(1.0)
	await settle(menu)
	check(menu.page=="settings" and menu.remembered_focus==entry,"return restores voice entry focus on settings")
	whole_page(menu,settings,name+" returned")
	menu.queue_free();await process_frame
func run()->void:
	MENU=load("res://scripts/pause_menu.gd")
	SAVE=load("res://scripts/save_game.gd")
	SAVE.load_settings()
	SAVE.settings.merge(SAVE.DEFAULTS.duplicate(),true)
	var board=Board.new();root.add_child(board)
	await run_profile(board,Vector2i(800,364),false,true)
	await run_profile(board,Vector2i(800,364),true,true)
	await run_profile(board,Vector2i(1280,720),false,false)
	board.queue_free();await process_frame
	print("SETTINGS QA ",checks-failures,"/",checks)
	quit(1 if failures else 0)
