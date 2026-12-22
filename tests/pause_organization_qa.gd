extends SceneTree
## Real menu order, focus, seat-local checkpoint, discard confirmation and host exit labels.
func _initialize() -> void: run.call_deferred()
func require(ok: bool, label: String) -> bool:
	print("PAUSE LAYOUT ", "PASS " if ok else "FAIL ",label)
	if not ok: quit(1)
	return ok
func visible_buttons(menu: Node, page: String) -> Array[String]:
	var labels: Array[String] = []
	for b: Node in menu.pages[page].find_child("List", true, false).get_children():
		if b is Button and b.is_visible_in_tree():
			labels.append(b.text)
	return labels
func pad(device: int, index: JoyButton) -> void:
	for down in [true,false]:
		var e := InputEventJoypadButton.new()
		e.device=device;e.button_index=index;e.pressed=down;e.pressure=float(down)
		root.push_input(e,true)
func key(code: Key) -> void:
	for down in [true,false]:
		var e:=InputEventKey.new()
		e.keycode=code;e.physical_keycode=code;e.pressed=down
		root.push_input(e,true)
func run() -> void:
	var g=load("res://scenes/main.tscn").instantiate()
	g.force_mobile_budget=true
	root.add_child(g);current_scene=g
	while g.pause==null or not g.is_processing(): await process_frame
	g.start(0,0)
	for i in 8: await physics_frame
	var p1=g.player(1)
	var p2=g.join(2,1)
	var p3=g.join(3,2)
	g.open_menu(1);g.open_menu(2);g.open_menu(3)
	await process_frame
	var m1=g.menu_for(1)
	var m2=g.menu_for(2)
	var m3=g.menu_for(3)
	var want1: Array[String]=["Resume","Return to Checkpoint","World Map","Journal & Wanted", "Character  (P1: %s)"%p1.pet.char_name,"Multiplayer","Settings","Save & Exit"]
	var want2: Array[String]=["Resume","Return to Checkpoint","World Map","Journal & Wanted", "Character  (P2: %s)"%p2.pet.char_name,"Multiplayer","Settings","Save / Leave Player 2"]
	if not require(visible_buttons(m1,"main")==want1 and visible_buttons(m2,"main")==want2,"main pause shows checkpoint second; map/journal/roster grouped; settings and exits last"):return
	var start3: Control=m3.remembered_focus
	pad(1,JOY_BUTTON_DPAD_DOWN)
	if not require(m2.remembered_focus==m2.checkpoint_button and m1.remembered_focus.name=="ResumeButton" and m3.remembered_focus==start3,"P2 one-down selects own checkpoint only"):return
	# Checkpoint is actionable from first page, must close its own panel only.
	var state=root.get_node("Game")
	var checkpoint: Vector3=state.checkpoint_spawn_for(2)
	p2.pet.global_position=checkpoint+Vector3(5.,0.,5.)
	var position1: Vector3=p1.pet.global_position
	var position3: Vector3=p3.pet.global_position
	pad(1,JOY_BUTTON_A)
	if not require(g.menu_for(2)==null and p2.pet.global_position.is_equal_approx(checkpoint) and p1.pet.global_position.is_equal_approx(position1) and p3.pet.global_position.is_equal_approx(position3) and g.menu_for(1)==m1 and g.menu_for(3)==m3,"checkpoint resets P2 alone using actual menu input"):return
	g.open_menu(2);m2=g.menu_for(2)
	p2.pet.set_meta("jade_cart_ride",true)
	m2.remembered_focus=m2.checkpoint_button
	pad(1,JOY_BUTTON_A)
	if not require(g.menu_for(2)==m2 and m2.toast.text.contains("off the ride"),"checkpoint ride guard unchanged"):return
	p2.pet.remove_meta("jade_cart_ride")
	m2._show("game")
	m1._show("game")
	m3._show("game")
	if not require(visible_buttons(m1,"game")==["Save Game","Save & Return to Title","Save & Quit Game","Discard & Return to Title…","Start Adventure Over…","Back"],"P1 Save & Exit groups saving, safe exits, then destructive actions"):return
	if not require(visible_buttons(m2,"game")==["Save Game","Quit Player 2","Back"] and visible_buttons(m3,"game")==["Save Game","Quit Player 3","Back"],"secondary save/leave menus exclude session-wide actions"):return
	m1.remembered_focus=m1.back_to_title_button
	pad(0,JOY_BUTTON_A)
	if not require(m1.page=="discard" and m1.remembered_focus==m1.discard_cancel_button and g.menu_for(2)==m2 and g.menu_for(3)==m3 and current_scene==g,"discard requires confirmation and defaults safe"):return
	pad(0,JOY_BUTTON_A)
	if not require(m1.page=="game" and current_scene==g and g.menu_for(2)==m2 and g.menu_for(3)==m3,"cancel discarding preserves game and other menus"):return
	m2.close();m3.close();m1._show("main")
	p2.device=-1
	g.open_menu(2);m2=g.menu_for(2)
	key(KEY_DOWN)
	if not require(m2.remembered_focus==m2.checkpoint_button and m1.remembered_focus.name=="ResumeButton","P2 keyboard arrow selects checkpoint without moving P1 focus"):return
	m2.close();m1.close()
	print("PAUSE ORGANIZATION PASS")
	g.queue_free();await process_frame;quit()
