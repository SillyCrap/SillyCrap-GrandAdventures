extends SceneTree
const ALBUM := preload("res://scripts/tarot_inventory.gd")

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
	var first:=TestMenu.new()
	root.add_child(first)
	var second:=TestMenu.new()
	root.add_child(second)
	var a:=ALBUM.new()
	first.add_child(a)
	a.populate(first)
	var b:=ALBUM.new()
	second.add_child(b)
	b.populate(second)
	await process_frame
	await process_frame
	check(a.cards.size()==25,"25 authentic current faces")
	check(a.card_buttons.size()==5,"one virtual shelf has five equal slots")
	check(a.is_card_control(a.primary_card),"controller focus belongs to deck center")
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
	check(ids==[-1,0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,17,18,19,20,21,22,23,24],"correct current deck IDs")
	check(a.selected_index==0,"next wraps to first")
	a.previous_button.pressed.emit()
	check(a.selected_index==24,"previous wraps to final")
	a.set_access([0],false)
	a.cycle(2)
	check(a.selected_index==1 and a.preview.texture!=locked and a.caption.text==a.cards[1].title,"owned face visible")
	check(b.preview.texture==locked and b.selected_index==0,"player state private")
	a.cycle(-1)
	check(a.preview.texture==locked,"unobtained neighbor locked")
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
	print("Embedded Tarot carousel: %d/%d checks passed"%[count-failures,count])
	quit(1 if failures else 0)
