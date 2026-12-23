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

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, description: String) -> void:
	count += 1
	if not condition:
		failures += 1
		push_error("FAIL: " + description)

func _run() -> void:
	var first := TestMenu.new()
	root.add_child(first)
	var second := TestMenu.new()
	root.add_child(second)
	var a := ALBUM.new()
	first.add_child(a)
	a.populate(first)
	var b := ALBUM.new()
	second.add_child(b)
	b.populate(second)
	await process_frame
	check(a.cards.size() == 25,"25 authentic current faces")
	check(a.card_buttons.size() == 25,"every face has a navigable button")
	check(a.back_button != null,"separate shared card back tile")
	if a.cards.is_empty() or not a.back_button:
		quit(1)
		return
	var ids: Array = []
	var paths: Array = []
	for i in a.cards.size():
		var entry: Dictionary = a.cards[i]
		ids.append(entry.id)
		paths.append(entry.face)
		check(entry.thumb is Texture2D,"thumbnail loads for card %s" % entry.id)
		check(a.card_buttons[i].focus_mode == Control.FOCUS_ALL,"card focusable %s" % entry.id)
		a.card_buttons[i].pressed.emit()
		check(a.selected_index == i and not a.showing_back,"button selects its face %s" % entry.id)
		check(a.preview.texture != null,"full artwork loads for card %s" % entry.id)
	check(ids == [-1,0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,17,18,19,20,21,22,23,24],"current IDs only, card 16 absent")
	check(paths.size() == 25 and paths[0] != paths[24],"distinct path manifest")
	check(b.selected_index == 0 and not b.showing_back,"independent seat preview")
	var face: Texture2D = a.preview.texture
	a.flip_button.pressed.emit()
	await create_timer(.24,true).timeout
	check(a.showing_back and a.preview.texture != null and a.preview.texture != face,"turn displays actual back")
	check(is_equal_approx(a.preview.scale.x,1.0),"turn completes full scale")
	check(not b.showing_back,"flip stays private to seat")
	a.flip_button.pressed.emit()
	await create_timer(.24,true).timeout
	check(not a.showing_back and a.preview.texture == face,"turn back restores selected face")
	a.back_button.pressed.emit()
	check(a.showing_back and a.preview.texture != null,"dedicated back tile")
	a.card_buttons[4].pressed.emit()
	check(not a.showing_back and a.selected_index == 4,"inspect another face from back")
	paused = true
	a.flip_button.pressed.emit()
	await create_timer(.24,true).timeout
	check(a.showing_back,"card animates while game paused")
	paused = false
	print("Tarot preview: %d/%d tests passed" % [count-failures,count])
	quit(1 if failures else 0)
