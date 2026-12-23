extends SceneTree
var passes:=0
var failures:=0
func _initialize(): call_deferred("run")
func check(ok:bool,label:String):
	if ok:
		passes+=1
		print("PASS ",label)
	else:
		failures+=1
		push_error(label)
func frames(n:=3):
	for i in n: await process_frame
func tap(device:int,button:int):
	var e:=InputEventJoypadButton.new()
	e.device=device;e.button_index=button;e.pressed=true
	Input.parse_input_event(e)
func shot(n:String):
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://"+n+".png")
func run():
	root.size=Vector2i(1280,720)
	for slot in [1,2]:
		for action in ["leave","left","right","up","down"]:
			var k:="p%d_%s"%[slot,action]
			if not InputMap.has_action(k):InputMap.add_action(k)
	for pair in [["ui_accept",JOY_BUTTON_A],["ui_cancel",JOY_BUTTON_B]]:
		var ev:=InputEventJoypadButton.new();ev.device=-1;ev.button_index=pair[1];InputMap.action_add_event(pair[0],ev)
	var saves:Script=load("res://scripts/save_game.gd");saves.load_settings()
	var host=load("res://scripts/host_scope.gd").new();root.add_child(host)
	var slot=host.add_player(1,Rect2(0,0,1280,720));host.apply_graphics_settings()
	var script:Script=load("res://scripts/pause_scope.gd")
	var one=script.new();root.add_child(one);host.menus[1]=one;one.setup_scope(host,1,slot.area)
	one._show("inventory");await frames(8)
	var list=one.pages.inventory.find_child("List",true,false)
	var a=one.tarot_album
	check(list.get_child(1)==a,"Tarot actual first embedded row")
	check(not one.pages.has("tarot"),"no dedicated Tarot page")
	check(one.remembered_focus==a.primary_card,"center card first controller focus")
	check(a.cards.size()==25 and a.card_frames.size()==5,"complete deck one virtual row")
	check(a.caption.text.contains("Locked"),"all cards locked by default")
	await shot("carousel-inventory-locked")
	tap(0,JOY_BUTTON_DPAD_RIGHT);await frames(14)
	check(a.selected_index==1 and one.page=="inventory" and one.remembered_focus==a.primary_card,"native right cycles in place")
	tap(0,JOY_BUTTON_DPAD_LEFT);await frames(14)
	check(a.selected_index==0,"native left reverses card cycle")
	one._scope_cheat=true;one._refresh_tarot();await frames(2)
	check(a.preview.texture!=null and a.caption.text.contains("Feral Stiffles"),"cheat reveals current face")
	await shot("carousel-inventory-revealed")
	var start:Vector2=a.primary_card.get_global_rect().get_center()
	var touch:=InputEventScreenTouch.new();touch.index=0;touch.position=start;touch.pressed=true;Input.parse_input_event(touch)
	var drag:=InputEventScreenDrag.new();drag.index=0;drag.position=start-Vector2(42,0);drag.relative=Vector2(-42,0);Input.parse_input_event(drag)
	var release:=InputEventScreenTouch.new();release.index=0;release.position=drag.position;release.pressed=false;Input.parse_input_event(release)
	await frames(14)
	check(a.selected_index>0 and not a.showing_back,"native touch swipe cycles without inadvertent flip")
	a.cycle(-a.selected_index);await frames(14)
	a.back_button.pressed.emit();await frames(15)
	check(a.showing_back,"shared back in same row")
	await shot("carousel-inventory-back")
	# Actual compact per-seat layout, independent control.
	slot.area=Rect2(0,0,640,720);one._fit_to_player()
	var p2=host.add_player(2,Rect2(640,0,640,720))
	var two=script.new();root.add_child(two);host.menus[2]=two;two.setup_scope(host,2,p2.area)
	two._show("inventory");await frames(8)
	check(two.tarot_album.caption.text.contains("Locked") and one.tarot_album.showing_back,"second player private reveal and selection")
	two.remembered_focus=two.tarot_album.primary_card
	tap(1,JOY_BUTTON_DPAD_RIGHT);await frames(14)
	check(two.tarot_album.selected_index==1 and one.tarot_album.selected_index==0,"P2 input cycles only its row")
	check(two.root_box.scale.x>.35,"compact row minimum fit")
	await shot("carousel-inventory-split")
	print("Embedded carousel integration: ",passes,"/",passes+failures)
	quit(failures)
