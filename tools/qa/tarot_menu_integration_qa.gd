extends SceneTree
var count:=0
var failures:=0
func _initialize(): call_deferred("run")
func check(test:bool,label:String):
	count+=1
	if not test:
		failures+=1
		push_error(label)
	else: print("PASS ",label)
func frames(n:=3):
	for i in n: await process_frame
func tap(device:int,button:int):
	var e:=InputEventJoypadButton.new()
	e.device=device;e.button_index=button;e.pressed=true
	Input.parse_input_event(e)
func shot(n:String):
	print("SHOT ",n)
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://"+n+".png")
func run():
	root.size=Vector2i(1280,720)
	for action in ["leave","left","right","up","down"]:
		if not InputMap.has_action("p1_"+action): InputMap.add_action("p1_"+action)
	for pair in [["ui_accept",JOY_BUTTON_A],["ui_cancel",JOY_BUTTON_B]]:
		var ev:=InputEventJoypadButton.new();ev.device=-1;ev.button_index=pair[1];InputMap.action_add_event(pair[0],ev)
	var saves:Script=load("res://scripts/save_game.gd");saves.load_settings()
	var host=load("res://scripts/host_scope.gd").new();root.add_child(host)
	var slot=host.add_player(1,Rect2(0,0,1280,720));host.apply_graphics_settings()
	var script:Script=load("res://scripts/pause_scope.gd")
	var one=script.new();root.add_child(one);host.menus[1]=one;one.setup_scope(host,1,slot.area)
	one._show("inventory");await frames()
	var list=one.pages.inventory.find_child("List",true,false)
	check(list.get_child(1)==one._inventory_tarot,"Tarot is first actual inventory row")
	check(one.remembered_focus==one._inventory_tarot,"top row is first controller focus")
	await shot("inventory-top-row")
	tap(0,JOY_BUTTON_A);await frames()
	check(one.page_flipping and one.page=="inventory","native Select starts single card turn")
	await frames(15)
	check(one.page=="tarot" and not one.page_flipping,"one card opens Tarot at destination")
	print("SIZES ",one.root_box.scale,one.root_box.size,one.pages.tarot.find_child("List",true,false).get_combined_minimum_size(),one.pages.tarot.get_child(0).scale)
	await frames(24)
	check(one.root_box.scale.x>.65,"Tarot full-view card remains readable after layout")
	check(one.tarot_album.cards.size()==25 and one.tarot_album.caption.text.ends_with("Locked"),"actual album shows locked current deck")
	await shot("tarot-locked")
	one._scope_owned=[0];one._refresh_tarot()
	one.tarot_album.card_buttons[1].pressed.emit();await frames(15)
	check(one.tarot_album.caption.text=="The Fool","obtained seat opens its card")
	one._scope_cheat=true;one._refresh_tarot();one.tarot_album.card_buttons[3].pressed.emit();await frames(15)
	check(one.tarot_album.caption.text=="Venom Coil Medusa","preview shows alpha-cropped Medusa")
	await shot("tarot-revealed")
	one.tarot_album.back_button.pressed.emit();await frames()
	check(one.tarot_album.showing_back,"dedicated authentic reverse")
	await shot("tarot-shared-back")
	tap(0,JOY_BUTTON_B);await frames(15)
	check(one.page=="inventory" and one.remembered_focus==one._inventory_tarot,"native Back restores top inventory row")
	print("Tarot inventory integration: ",count-failures,"/",count)
	quit(failures)
