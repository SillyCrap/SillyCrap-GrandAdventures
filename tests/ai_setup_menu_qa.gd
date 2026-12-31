extends SceneTree
class Board extends Node:
	var players:Array=[]
	var narrator=null
	var in_cutscene:=false
	func player(_slot:int):return null
	func local_split_menu_mode()->bool:return false
	func menu_for(_slot:int):return null
var checks:=0
var bad:=0
func _initialize()->void:_go.call_deferred()
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:bad+=1;printerr("FAIL ",label)
func _go()->void:
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(1280,720)
	var bg:=ColorRect.new();bg.color=Color("#263645");bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);root.add_child(bg)
	var board:=Board.new();root.add_child(board)
	var SAVE=load("res://scripts/save_game.gd")
	SAVE.settings=SAVE.DEFAULTS.duplicate()
	var AUTO=load("res://scripts/story/child_ai_setup_auto.gd")
	var auto=AUTO.new().setup(SAVE.get_setting,SAVE.set_setting);board.add_child(auto)
	var MENU=load("res://scripts/pause_menu.gd")
	var menu=MENU.new();menu.main=board;board.add_child(menu);menu.set_process(false)
	menu.set_process_input(false);menu.set_process_unhandled_input(false)
	menu.title_settings=true;menu.root_box=Control.new();menu.root_box.theme=UiTheme.make()
	menu.root_box.clip_contents=true;menu.root_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);menu.add_child(menu.root_box)
	var voice:=menu._voice_conversation_page(false) as Control
	var local:=menu._local_ai_setup_page() as Control
	menu.pages.voice_conversation=voice;menu.pages.local_ai_setup=local;menu.root_box.add_child(voice);menu.root_box.add_child(local)
	menu.page="voice_conversation"; local.hide();await process_frame
	menu._show("voice_conversation","",false);await process_frame
	check(menu.menu_buttons.has("local_ai_setup"),"desktop Voice Conversation includes Setup action")
	check(menu.show_local_ai_setup(1),"first explicit interaction hook opens actual Setup page")
	for _i in 4:await process_frame;menu._fit_to_player()
	check(menu.page=="local_ai_setup","actual page selected")
	var panel=menu._local_ai_panel
	check(panel._service.visible and panel._enable.visible,"Auto service and inline opt-in visible")
	var port:=int(OS.get_cmdline_user_args()[0])
	panel._service_changed(1);panel._transport.cancel(false)
	panel._port.text=str(port);panel._detect()
	var end:=Time.get_ticks_msec()+10000
	while panel._transport.busy and Time.get_ticks_msec()<end:await process_frame
	for _i in 4:await process_frame;menu._fit_to_player()
	check(panel._model_ids.has("qwen/local@q4"),"LM Studio actual verified model shown")
	var clipped:Array[String]=[]
	var view:Rect2=menu.root_box.get_global_rect().grow(1.0)
	for n:Node in local.find_children("*","Control",true,false):
		if n is Control and n.is_visible_in_tree() and (n is BaseButton or n is LineEdit):
			if not view.encloses(n.get_global_rect()):clipped.append(str(n.name))
	check(clipped.is_empty(),"all visible setup and Back controls inside screen: "+str(clipped))
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_environment("AI_SETUP_SHOT"))
	menu._back();menu._advance_page_flip(1.0)
	for _i in 4:await process_frame
	check(menu.page=="voice_conversation","Back returns to voice page")
	check(not panel._transport.busy,"leaving cancels local requests")
	print("QA ",checks-bad,"/",checks)
	quit(bad)
