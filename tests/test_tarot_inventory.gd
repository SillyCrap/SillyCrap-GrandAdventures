extends SceneTree
## Load after the actual Game singleton is registered (SceneTree script entry).

class TestMenu extends Control:
	func _button(text_: String, into: Control, action: Callable) -> Button:
		var b := Button.new()
		b.text = text_
		b.pressed.connect(action)
		into.add_child(b)
		return b

var failures := 0
var count := 0
func _initialize() -> void: call_deferred("_run")
func check(condition: bool, description: String) -> void:
	count += 1
	if not condition:
		failures += 1
		push_error("FAIL: " + description)

func _run() -> void:
	var album_script: Script = load("res://scripts/tarot_inventory.gd")
	if not album_script: quit(1); return
	var first:=TestMenu.new()
	root.add_child(first)
	var second:=TestMenu.new()
	root.add_child(second)
	var a=album_script.new()
	first.add_child(a)
	a.populate(first)
	var b=album_script.new()
	second.add_child(b)
	b.populate(second)
	await process_frame
	await process_frame
	check(a.cards.size()==26,"26 authentic current faces")
	# Verify actual displayed source canvases are 3:4, not just equal UI buttons.
	for entry in a.cards:
		for side in ["face","thumb"]:
			var texture:=load(entry[side]) as Texture2D
			check(texture!=null and texture.get_width()*4==texture.get_height()*3,"uniform authentic %s %s canvas"%[entry.id,side])
	for path in [a.back_path,"res://assets/ui/tarot/thumb_back.jpg"]:
		var texture:=load(path) as Texture2D
		check(texture!=null and texture.get_width()*4==texture.get_height()*3,"uniform shared reverse canvas")
	check(a.card_buttons.size()==5,"one virtual shelf has five equal slots")
	check(a.edge_fade!=null and a.edge_fade.material is ShaderMaterial,"single lightweight edge fade shader")
	check(a.edge_fade.get_parent()==a.shelf_stage and a.shelf_stage.clip_contents,"fade clipped to shelf")
	check(a.edge_fade.get_global_rect().is_equal_approx(a.shelf_stage.get_global_rect()),"fade exactly fits shelf geometry")
	check(a.edge_fade.mouse_filter==Control.MOUSE_FILTER_IGNORE and a.edge_fade.focus_mode==Control.FOCUS_NONE,"fade cannot receive touch, clicks or focus")
	var left: Rect2=a.card_buttons[0].get_global_rect()
	var right: Rect2=a.card_buttons[4].get_global_rect()
	var inner_left: Rect2=a.card_buttons[1].get_global_rect()
	var center_rect: Rect2=a.card_buttons[2].get_global_rect()
	check(a._slot_at(left.position+Vector2(8,60))==0 and a._slot_at(right.end-Vector2(8,60))==4,"exposed outer card touch targets remain intact")
	check(left.intersects(inner_left) and inner_left.intersects(center_rect),"progressive physical stacking")
	check(left.intersection(inner_left).size.x>inner_left.intersection(center_rect).size.x,"outer overlap stronger than inner")
	check(a._slot_at(left.intersection(inner_left).get_center())==1,"overlapped outer section goes to visible adjacent card")
	check(a._slot_at(inner_left.intersection(center_rect).get_center())==2,"center foreground receives overlapping hit")
	check(a.shelf.get_child(a.shelf.get_child_count()-1)==a.primary_card,"center added last for GUI foreground")
	check(a.is_card_control(a.primary_card),"controller focus belongs to deck center")
	var hit_before: Rect2=a.primary_card.get_global_rect()
	var float_before: float=a.card_frames[2].position.y
	await create_timer(.23,true).timeout
	await process_frame
	var float_after: float=a.card_frames[2].position.y
	check(absf(float_after)<=1.21 and absf(float_before)<=1.21 and not is_equal_approx(float_after,float_before),"selected visual gently breathes within 1.2 px")
	check(a.primary_card.get_global_rect().is_equal_approx(hit_before),"breathing never moves physical hit targets")
	for i in a.card_buttons.size():
		var tile: Button=a.card_buttons[i]
		check(tile.custom_minimum_size==Vector2(108,144),"uniform tall 3:4 card slot")
		check(tile.size.is_equal_approx(Vector2(108,144)),"actual rendered card slot same dimensions")
		check(tile.focus_mode==(Control.FOCUS_ALL if i==2 else Control.FOCUS_NONE),"one independent carousel focus")
	var ids: Array=[]
	var locked: Texture2D=a.preview.texture
	check(locked!=null,"generic lock artwork")
	for i in a.cards.size():
		var entry: Dictionary=a.cards[i]
		ids.append(entry.id)
		check(a.selected_index==i,"ordered carousel visits each index")
		check(a.preview.texture==locked and a.caption.text.begins_with("Card %s • Locked"%entry.id),"locked face numbered only")
		check(a.primary_card.tooltip_text=="Card %s • Locked"%entry.id,"no locked title tooltip")
		a.next_button.pressed.emit()
	check(ids==[-1,0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24],"correct current deck IDs")
	check(a.selected_index==0,"next wraps to first")
	a.previous_button.pressed.emit()
	check(a.selected_index==a.cards.size()-1,"previous wraps to final")
	a.set_access([0],false)
	a.cycle(2)
	check(a.selected_index==1 and a.preview.texture!=locked and a.caption.text==a.cards[1].title,"owned face visible")
	check(b.preview.texture==locked and b.selected_index==0,"player state private")
	a.cycle(-1)
	check(a.preview.texture==locked,"unobtained neighbor locked")
	# #16 is authentic owner art now, but never unlocked merely by catalog inclusion.
	a._select(ids.find(16))
	check(a.preview.texture==locked and a.caption.text.begins_with("Card 16 • Locked"),"new #16 stays locked")
	check(a.primary_card.tooltip_text=="Card 16 • Locked" and a.obtained_ids==[0],"#16 locked title and inventory remain private")
	a.set_access([],true)
	check(a.preview.texture!=locked and a.caption.text=="The Ruin" and a.obtained_ids.is_empty(),"TAROTALL reveals #16 art without awarding")
	a.set_access([],false)
	check(a.preview.texture==locked and not a._is_revealed(a.selected_index),"revoke cheat relocks #16")
	a.set_access([16],false)
	check(a.preview.texture!=locked and a.caption.text=="The Ruin" and b.obtained_ids.is_empty(),"earned #16 is seat-private")
	a._select(0)
	a.set_access([],true)
	for i in a.cards.size():
		check(a.preview.texture!=null and a.preview.texture!=locked,"full face art %d"%i)
		check(a.caption.text==a.cards[i].title,"authentic face title")
		a.cycle(1)
	check(a.selected_index==0,"full deck cycles back")
	a.card_buttons[4].pressed.emit()
	check(a.selected_index==2,"pointer selects second adjacent slot")
	a.card_buttons[0].pressed.emit()
	check(a.selected_index==0,"pointer selects left adjacent slot")
	await create_timer(.35,true).timeout
	await process_frame
	check(a.shelf.position.is_equal_approx(Vector2(4,4)) and is_equal_approx(a.card_frames[2].rotation,0.0) and a.card_frames[2].scale.is_equal_approx(Vector2.ONE),"rapid shuffle settles shelf")
	var face: Texture2D=a.preview.texture
	a.back_button.pressed.emit()
	await create_timer(.30,true).timeout
	check(a.showing_back and a.preview.texture!=face and a.preview.texture!=null,"dedicated back turns selected frame")
	check(a.card_frames[2].scale.is_equal_approx(Vector2.ONE),"turn settles physical card")
	check(not b.showing_back,"flip is private")
	a.flip_button.pressed.emit()
	await create_timer(.30,true).timeout
	check(not a.showing_back and a.preview.texture==face,"turn restores selected face")
	a.set_access([],false)
	check(a.preview.texture==locked and a.caption.text.begins_with("Card -1 • Locked"),"relock clears artwork")
	for art in a.card_images:
		check(art.texture==locked,"all visible neighbor art cleared after cheat revoke")
	paused=true
	a.flip_button.pressed.emit()
	await create_timer(.30,true).timeout
	check(a.showing_back and a.preview.texture!=locked,"locked card turns to common back while paused")
	a.cycle(1)
	await create_timer(.30,true).timeout
	check(a.selected_index==1 and not a.showing_back and a.preview.texture==locked,"cycle from back returns to next locked face")
	paused=false
	var point: Vector2=a.primary_card.get_global_rect().get_center()
	var old_index: int=a.selected_index
	var wheel:=InputEventMouseButton.new()
	wheel.position=point
	wheel.button_index=MOUSE_BUTTON_WHEEL_RIGHT
	wheel.pressed=true
	check(a.handle_pointer(wheel) and a.selected_index==posmod(old_index+1,a.cards.size()),"horizontal wheel moves one card")
	wheel.position=Vector2(-50,-50)
	check(not a.handle_pointer(wheel),"wheel outside deck unhandled")
	await create_timer(.30,true).timeout
	var touch:=InputEventScreenTouch.new()
	touch.index=2
	touch.position=point
	touch.pressed=true
	check(a.handle_pointer(touch),"touch starts on card")
	var other_seat_event:=InputEventMouseButton.new()
	other_seat_event.device=InputEvent.DEVICE_ID_EMULATION
	other_seat_event.position=point+Vector2(2000,0)
	other_seat_event.button_index=MOUSE_BUTTON_LEFT
	other_seat_event.pressed=true
	check(not a.handle_pointer(other_seat_event),"other seat emulated touch not swallowed")
	var drag:=InputEventScreenDrag.new()
	drag.index=2
	drag.position=point-Vector2(40,0)
	old_index=a.selected_index
	check(a.handle_pointer(drag) and a.selected_index==posmod(old_index+1,a.cards.size()),"left drag moves to next card")
	touch.pressed=false
	touch.position=drag.position
	check(a.handle_pointer(touch) and not a.showing_back,"swipe release cannot flip card")
	var selected: int=a.selected_index
	a.primary_card.pressed.emit()
	check(not a.showing_back and a.selected_index==selected,"emulated click suppressed after swipe")
	await create_timer(.32,true).timeout
	touch.pressed=true
	touch.position=a.primary_card.get_global_rect().get_center()
	check(a.handle_pointer(touch),"touch starts for tap")
	touch.pressed=false
	check(a.handle_pointer(touch),"touch tap consumed once")
	await create_timer(.3,true).timeout
	check(a.showing_back,"actual tap turns card")
	touch.pressed=true
	check(a.handle_pointer(touch) and a.touch_index==2,"tracked touch")
	a.hide()
	await process_frame
	check(a.touch_index==-1,"hidden inventory cancels touch")
	check(is_zero_approx(a.card_frames[2].position.y) and not a.is_processing(),"hidden shelf stops breathing and resets")
	a.show()
	touch.index=3
	check(a.handle_pointer(touch),"next gesture starts after reopening")
	a.cancel_pointer()
	check(a.touch_index==-1,"explicit cancel_pointer clears gesture")
	print("Embedded Tarot carousel: %d/%d checks passed"%[count-failures,count])
	quit(1 if failures else 0)

