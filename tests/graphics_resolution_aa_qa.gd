extends SceneTree
## Supply isolated XDG_DATA_HOME. Without a real display the monitor-resize
## checks skip, while real game menus, save file and split seats are tested.

func _initialize() -> void:
	call_deferred("run")


func require(ok: bool, reason: String) -> bool:
	if not ok:
		printerr("GRAPHICS_RESOLUTION_AA_FAIL ", reason)
		quit(1)
	return ok


func wait(n: int) -> void:
	for i in n:
		await process_frame


func run() -> void:
	var graphics: Script = load("res://scripts/game_graphics.gd")
	var saves: Script = load("res://scripts/save_game.gd")
	if not require(graphics.aa_choices(&"gl_compatibility") == [0, 1, 2] \
			and graphics.aa_choices(&"mobile", true) == [0, 1, 3, 4] \
			and graphics.aa_choices(&"forward_plus").has(graphics.AA.TAA) \
			and graphics.output_choices(Vector2i(1280, 800)) == [0, 1, 2, 3],
			"renderer and handheld capability matrix"): return
	var display: bool = graphics.can_set_window_resolution()
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	for i in 480:
		if game.is_processing() and game.pause != null:
			break
		await process_frame
	if not require(game.is_processing() and game.pause != null, "Main did not start"): return
	if not require(saves.get_setting("anti_aliasing") == graphics.AA.OFF \
			and saves.get_setting("output_resolution") == 0 and saves.get_setting("render_scale") == 100,
			"desktop defaults are not auto/native/off"): return
	game.start(0, 0)
	var p1 = game.player(1)
	var p2 = game.join(2, 1)
	await wait(36)
	if not require(p1 != null and p2 != null, "two real player viewports"): return
	game.open_menu(1)
	var one = game.menu_for(1)
	one._show("settings")
	one.menu_buttons.graphics.pressed.emit()
	var turn_deadline := Time.get_ticks_msec()+1500
	while one.page_flipping and Time.get_ticks_msec()<turn_deadline: await process_frame
	if not require(not one.page_flipping and one.page == "graphics", "Graphics not reachable from Settings"): return
	game.open_menu(2)
	var two = game.menu_for(2)
	two._show("graphics")
	await wait(5)
	var aa := one.graphics_buttons.anti_aliasing as Button
	var scale_button := one.graphics_buttons.render_scale as Button
	var output_button := one.graphics_buttons.output_resolution as Button
	if not require(aa.focus_mode == Control.FOCUS_ALL and scale_button.focus_mode == Control.FOCUS_ALL,
			"controller cannot focus the 3D quality controls"): return
	if not require(one._split_focus_valid(aa, one.pages.graphics) and one._split_focus_valid(scale_button, one.pages.graphics),
			"split focus rejected controls on active page"): return
	one.remembered_focus = scale_button
	one._split_move(scale_button, Vector2i.DOWN)
	print("GRAPHICS_QA_FOCUS ", one.remembered_focus.text if one.remembered_focus is Button else "none")
	if not require(one.remembered_focus == aa, "D-pad down from 3D scale should focus AA"): return
	one._split_move(aa, Vector2i.RIGHT)
	await wait(3)
	if not require(saves.get_setting("anti_aliasing") == graphics.AA.MSAA_2X \
			and [root.msaa_3d, p1.vp.msaa_3d, p2.vp.msaa_3d] == [Viewport.MSAA_2X, Viewport.MSAA_2X, Viewport.MSAA_2X],
			"AA not propagated to title and both viewports"): return
	one._split_move(scale_button, Vector2i.LEFT)
	if not require(saves.get_setting("render_scale") == 85 and is_equal_approx(p1.vp.scaling_3d_scale, .85) \
			and is_equal_approx(p2.vp.scaling_3d_scale, .85), "3D scale not applied independently of output"): return
	two._refresh_graphics()
	if not require(two.graphics_buttons.anti_aliasing.text.contains("MSAA 2×") \
			and one.graphics_help.text.contains("P1 3D") and two.graphics_help.text.contains("P2 3D"),
			"both seats do not report effective 3D size and current shared AA"): return
	if display and graphics.available_output().has(1):
		var prior := root.size
		if not require(output_button.focus_mode == Control.FOCUS_ALL and one._split_focus_valid(output_button, one.pages.graphics),
				"desktop output mode cannot be selected on controller"): return
		one._split_move(scale_button, Vector2i.UP)
		if not require(one.remembered_focus == output_button, "D-pad up from 3D scale cannot reach output"): return
		one._split_move(output_button, Vector2i.RIGHT)
		await wait(12)
		if not require(root.size == Vector2i(960, 540), "desktop window did not resize to 960 × 540"): return
		one._split_move(output_button, Vector2i.LEFT)
		await wait(12)
		if not require(root.size == prior, "auto did not restore the prior window size"): return
	else:
		if not require(output_button.disabled and output_button.text.contains("Display managed"), "non-windowed output was advertised as configurable"): return
		print("GRAPHICS_RESOLUTION_AA_NOTE monitor resize skipped (no real window)")
	var saved := int(saves.get_setting("output_resolution"))
	saves.set_setting("output_resolution", 3)
	saves.set_setting("fluid_refraction", 0)
	saves.load_settings()
	if not require(saves.get_setting("output_resolution") == 3 and saves.get_setting("anti_aliasing") == 1 \
			and saves.get_setting("render_scale") == 85 and saves.get_setting("fluid_refraction") == 0,
			"failed save-file roundtrip"): return
	saves.set_setting("output_resolution", saved)
	var want := Vector2i((p1.view.size * root.get_stretch_transform().get_scale()).round())
	if not require(p1.vp.size == want and p1.vp.size == p2.vp.size,
			"seat backbuffers do not match the window-scaled seat rect"): return
	game.cast.test_sink = []
	if not require(game.cast.start(p2) and p2.vp.size == Vector2i(960, 540) and not p2.view.visible,
			"cast viewport no longer has its owned dimensions"): return
	game.cast.stop(p2)
	await wait(36)
	if not require(p2.view.visible and p2.vp.size == p1.vp.size,
			"returning a cast view did not restore seat dimensions"): return
	print("GRAPHICS_RESOLUTION_AA_PASS ", graphics.renderer_label(), " output=", root.size, " seat=", p1.vp.size, " scale=", p1.vp.scaling_3d_scale)
	quit()
