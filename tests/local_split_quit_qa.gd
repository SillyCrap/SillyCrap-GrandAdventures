extends SceneTree
## Player 2 or later selecting Quit from their own actual Game menu must
## remove only their local slot, even while the primary player's panel is open.
func _initialize() -> void:
	run.call_deferred()

func require(ok: bool, msg: String) -> bool:
	print("LOCAL QUIT ", "PASS " if ok else "FAIL ", msg)
	if not ok:
		quit(1)
	return ok

func pad(device: int, index: JoyButton) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.device = device
		e.button_index = index
		e.pressed = down
		e.pressure = float(down)
		root.push_input(e, true)

func wait_for_leave(game: Node, slot: int) -> bool:
	for i in 600:
		await process_frame
		if not is_instance_valid(game) or current_scene != game:
			return false
		if game.player(slot) == null:
			return true
	return false

func run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget = true
	root.add_child(game)
	current_scene = game
	while game.pause == null or not game.is_processing():
		await process_frame
	game.start(0, 0)
	var p1 = game.player(1)
	var p2 = game.join(2, 1)
	var p3 = game.join(3, 2)
	if not require(p1 != null and p2 != null and p3 != null, "three local seats joined"): return
	game.open_menu(1)
	var m1 = game.menu_for(1)
	m1._show("game")
	if not require(m1.quit_game_button.visible and m1.quit_game_button.text == "Save & Quit Game" and m1.back_to_title_button.visible and m1.return_to_title_button.visible and m1.reset_game_button.visible, "primary still owns Quit Game, title and reset controls"): return
	game.open_menu(2)
	var m2 = game.menu_for(2)
	m2._show("game")
	if not require(m2.quit_game_button.is_visible_in_tree() and m2.quit_game_button.text == "Quit Player 2", "secondary Game page exposes Quit Player 2"): return
	if not require(not m2.back_to_title_button.visible and not m2.return_to_title_button.visible and not m2.reset_game_button.visible, "secondary cannot end or erase the shared session"): return
	# Even if a stale hidden control were activated, it must not exit or reset.
	m2.back_to_title_button.pressed.emit()
	m2.return_to_title_button.pressed.emit()
	m2.reset_game_button.pressed.emit()
	if not require(m2.is_open() and m2.page == "game" and current_scene == game and game.heist == null, "stale whole-game actions cannot affect P2's host"): return
	m2.remembered_focus = m2.quit_game_button
	pad(1, JOY_BUTTON_A) # physical P2 accept route, not a direct leave() call
	if not require(p2.leaving and not p1.leaving and not p3.leaving and game.menu_for(2) == null and game.menu_for(1) == m1, "P2 quit initiates only its departure and closes only its menu"): return
	if not require(await wait_for_leave(game, 2), "P2 fully removed without restarting or closing game"): return
	if not require(game.players.size() == 2 and game.player(1) == p1 and game.player(3) == p3 and game.menu_for(1) == m1, "P1 and P3 remain in original game"): return
	m1.close()
	game.open_menu(3)
	var m3 = game.menu_for(3)
	m3._show("game")
	if not require(m3.quit_game_button.text == "Quit Player 3", "same reusable menu updates seat-specific quit label"): return
	m3.remembered_focus = m3.quit_game_button
	pad(2, JOY_BUTTON_A)
	if not require(await wait_for_leave(game, 3), "P3 fully removed via own Quit control"): return
	if not require(game.players.size() == 1 and game.player(1) == p1 and game.is_playing() and not paused and current_scene == game, "P1 keeps playing in original campaign"): return
	game.open_menu(1)
	m1 = game.menu_for(1)
	m1._show("game")
	if not require(m1.quit_game_button.text == "Save & Quit Game" and m1.back_to_title_button.visible, "menu reused by P1 restores host actions"): return
	print("LOCAL SPLIT QUIT PASS")
	game.queue_free()
	await process_frame
	quit()
