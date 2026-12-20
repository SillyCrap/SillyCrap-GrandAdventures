extends SceneTree
## godot --headless --fixed-fps 60 --script tests/graphics_selection_qa.gd
## To capture the actual 2D menus without rendering the full mountain, run
## in Compatibility with GRAPHICS_SHOT_DIR set to an existing folder.

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, reason: String) -> bool:
	if not ok:
		push_error(reason)
		quit(1)
	return ok

func tap(device: int, mapping: int) -> void:
	for pressed: bool in [true,false]:
		var e := InputEventJoypadButton.new()
		e.device = device
		e.button_index = mapping
		e.pressed = pressed
		root.push_input(e,true)

func frames() -> void:
	for i in 4:
		await process_frame

func has_marker(menu) -> bool:
	var button: Button = menu.graphics_marked
	if not is_instance_valid(button) or not button.has_theme_stylebox_override("normal"):
		return false
	var state := button.get_theme_stylebox("normal") as StyleBoxFlat
	var arrow := button.get_node_or_null("GraphicsSelectionArrow") as Label
	return is_instance_valid(arrow) and arrow.visible and state.border_width_top >= 4 \
		and state.bg_color.b > .45 and state.bg_color.a == 1.0


func shot(name_: String) -> void:
	var output := OS.get_environment("GRAPHICS_SHOT_DIR")
	if output.is_empty():
		return
	RenderingServer.render_loop_enabled = true
	for i in 2:
		await process_frame
		await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image:
		image.save_png(output.path_join(name_+".png"))
	RenderingServer.render_loop_enabled = false


func run() -> void:
	root.disable_3d = true
	RenderingServer.render_loop_enabled = false
	var game = load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget = true
	root.add_child(game)
	current_scene = game
	while game.pause == null or not game.is_processing():
		await process_frame
	game.start(0,0)
	game.player(1).vp.disable_3d = true
	game.open_menu(1)
	var one = game.menu_for(1)
	one._show("graphics")
	await frames()
	if not check(has_marker(one) and one.graphics_marked == root.gui_get_focus_owner(), "Solo native focus has no visible Graphics marker"):
		return
	var old = one.graphics_marked
	tap(0,JOY_BUTTON_DPAD_DOWN)
	await frames()
	if not check(has_marker(one) and one.graphics_marked != old and not old.has_theme_stylebox_override("normal"),
			"Solo controller focus did not move the Graphics marker"):
		return
	await shot("solo-graphics")
	one.close()
	game.join(2,1).vp.disable_3d = true
	game.open_menu(1)
	game.open_menu(2)
	one = game.menu_for(1)
	var two = game.menu_for(2)
	one._show("graphics")
	two._show("graphics")
	await frames()
	old = one.graphics_marked
	var other_old = two.graphics_marked
	tap(1,JOY_BUTTON_DPAD_DOWN)
	await frames()
	if not check(has_marker(one) and has_marker(two) and one.graphics_marked == old and two.graphics_marked != other_old,
			"Split Graphics marker did not stay with the separate seat"):
		return
	if not check(not other_old.has_theme_stylebox_override("normal"),"Previous selection stayed highlighted"):
		return
	var selected := str(two.graphics_buttons.find_key(two.graphics_marked))
	var save = load("res://scripts/save_game.gd")
	var started = save.get_setting(selected)
	tap(1,JOY_BUTTON_DPAD_RIGHT)
	await frames()
	if not check(save.get_setting(selected)!=started and two.graphics_marked == two.graphics_buttons[selected],
			"Controller right did not change the highlighted setting"):
		return
	await shot("split-graphics")
	print("GRAPHICS SELECTION PASS: solo native focus, two simultaneous markers, controller change on owned row")
	game.queue_free()
	await process_frame
	quit()
