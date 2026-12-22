extends SceneTree
## XDG_DATA_HOME="$(mktemp -d)" godot --headless --fixed-fps 60 --script tests/title_adventure_flow_qa.gd
## Test through the actual launch scene, controller input and title buttons.
func _initialize() -> void:
	run.call_deferred()


func send_pad(id: int, which: JoyButton) -> void:
	for down in [true,false]:
		var event := InputEventJoypadButton.new()
		event.device=id; event.button_index=which; event.pressed=down
		root.push_input(event,true)


func check(ok: bool, reason: String) -> bool:
	if not ok:
		push_error(reason)
		quit(1)
	return ok


func game_after(old: int = 0) -> Node:
	while true:
		await process_frame
		var g := current_scene
		if is_instance_valid(g) and g.get_instance_id()!=old and is_instance_valid(g.pause) and g.is_processing():
			return g
	return null


func run() -> void:
	if not check(not OS.get_environment("XDG_DATA_HOME").is_empty() and not FileAccess.file_exists("user://save.json"),
			"Use a fresh disposable data directory"):
		return
	var saves = load("res://scripts/save_game.gd")
	var legacy := FileAccess.open("user://save.json",FileAccess.WRITE)
	legacy.store_string('{"gold":17,"honey":3,"checkpoint":[4,0,2]}')
	legacy.close()
	var original := FileAccess.get_file_as_bytes("user://save.json")
	change_scene_to_file("res://scenes/main.tscn")
	var g = await game_after()
	await process_frame
	if not check(not g.is_playing() and g.players.is_empty(),"Game bypassed title"):
		return
	for id in range(1,6):
		send_pad(id,JOY_BUTTON_A)
	send_pad(6,JOY_BUTTON_A)
	if not check(g._title_devices==[1,2,3,4,5] and g.players.is_empty() and not g._title_picker.visible,
			"Joining should stop at five and must not start the game"):
		return
	var title: Control = g._title_front
	title.settings_button.grab_focus()
	send_pad(3,JOY_BUTTON_A)
	if not check(not g.pause.is_open(),"Guest pad opened host settings"):
		return
	send_pad(1,JOY_BUTTON_A)
	if not check(g.pause.is_open() and g.pause.page=="settings","Title settings did not open"):
		return
	send_pad(1,JOY_BUTTON_B)
	if not check(not g.pause.is_open() and not paused and not g.is_playing(),"Settings Back did not return to title"):
		return
	title.play_button.pressed.emit()
	await process_frame
	var entry := g._title_picker.find_child("AdventureName",true,false) as LineEdit
	if not check(entry!=null and g._title_picker.visible,"New Game did not show a name field"):
		return
	entry.text="Cloud Picnic"
	var old: int = g.get_instance_id()
	send_pad(1,JOY_BUTTON_A)
	for i in 6:
		await process_frame
	if not check(g.get_instance_id()==old,"Title selection incorrectly rebuilt the campaign"):return
	if not check(g.is_playing() and g.players.size()==5 and [g.player(1).device,g.player(5).device]==[1,5],
			"Starting the named adventure did not seat the lobby"):
		return
	if not check(g._title_front==null and g._title_picker==null,"The title theater stays resident in gameplay"):
		return
	var named: String = saves.active_slot()
	if not check(named!="legacy" and saves.exists() and root.get_node("Game").gold==0,
			"Named adventure inherited legacy state or missed its first save"):
		return
	root.get_node("Game").gold=91
	if not check(saves.save(g),"Could not make a named save"):
		return
	old=g.get_instance_id()
	g.open_menu(2)
	g.menu_for(2)._show("game")
	if not check(not g.menu_for(2).return_to_title_button.visible,"Guest seat can end the host's lobby"):
		return
	g.menu_for(2).close()
	g.open_menu(1)
	g.menu_for(1)._show("game")
	g.menu_for(1).return_to_title_button.pressed.emit()
	g=await game_after(old)
	await process_frame
	g._title_front.load_button.pressed.emit()
	await process_frame
	var picker: Control = g._title_picker
	if not check(picker.visible and picker._choices.any(func(c): return c is Button and c.text=="Cloud Picnic"),
			"Load does not show the new named adventure"):
		return
	var rename_button: Button
	for candidate in picker._choices:
		if candidate is Button and candidate.text=="Rename":
			rename_button=candidate
	if not check(is_instance_valid(rename_button),"Named adventure did not offer Rename"):
		return
	rename_button.pressed.emit()
	await process_frame
	entry=picker.find_child("AdventureName",true,false)
	if not check(entry!=null and entry.text=="Cloud Picnic","Rename did not keep the original name"):
		return
	entry.text="Cliff Picnic"
	entry.text_submitted.emit(entry.text)
	await process_frame
	if not check(picker._choices.any(func(c):return c is Button and c.text=="Cliff Picnic"),"Renamed slot did not refresh"):
		return
	var legacy_button: Button
	for candidate in picker._choices:
		if candidate is Button and candidate.text=="Legacy Adventure":
			legacy_button=candidate
	if not check(is_instance_valid(legacy_button),"Legacy save was missing from Load"):
		return
	old=g.get_instance_id()
	legacy_button.grab_focus()
	send_pad(1,JOY_BUTTON_A)
	for i in 6:
		await process_frame
	if not check(g.get_instance_id()==old,"Title selection incorrectly rebuilt the campaign"):return
	if not check(g.is_playing() and saves.active_slot()=="legacy" and root.get_node("Game").gold==17
			and FileAccess.get_file_as_bytes("user://save.json")==original,
			"Loading the original save changed it or restored the wrong profile"):
		return
	print("TITLE ADVENTURE PASS: five local controllers, host-only Settings, named New and Rename, safe return to title, separate initial save, explicit Load, original bytes preserved")
	g.queue_free()
	await process_frame
	quit()
