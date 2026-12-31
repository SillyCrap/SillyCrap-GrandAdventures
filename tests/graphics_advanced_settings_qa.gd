extends SceneTree
## Run with isolated XDG_DATA_HOME. Actual Main menus; headless verifies state
## and native focus/input; graphical Compatibility additionally captures UI.
## GRAPHICS_SHOT_DIR points to an existing output folder. No device performance claim.
const PAD := 0
var failures := 0
var passed := 0
var graphics: Script
var saves: Script
var camera_script: Script

func _initialize() -> void:
	run.call_deferred()

func expect(ok: bool, why: String) -> void:
	if ok:
		passed += 1
		print("PASS ", why)
	else:
		failures += 1
		push_error("GRAPHICS_ADVANCED_FAIL " + why)

func frames(n := 5) -> void:
	for i in n:
		await process_frame

func settle_turn(menu) -> void:
	var deadline := Time.get_ticks_msec()+1500
	while is_instance_valid(menu) and menu.page_flipping and Time.get_ticks_msec()<deadline:
		await process_frame
	expect(not menu.page_flipping,"card turn settles without a stuck phase")
	await frames(2)

func tap(device: int, mapping: int) -> void:
	for pressed: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.device = device
		e.button_index = mapping
		e.pressed = pressed
		e.pressure = float(pressed)
		root.push_input(e, true)

func mouse_tap(at: Vector2) -> void:
	# The native pointer path used by touch-emulated mouse and desktop clicks.
	for pressed: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = at
		e.global_position = at
		e.pressed = pressed
		root.push_input(e, true)

func shot(name_: String) -> void:
	var path := OS.get_environment("GRAPHICS_SHOT_DIR")
	if path.is_empty() or DisplayServer.get_name() == "headless":
		return
	RenderingServer.render_loop_enabled = true
	for i in 2:
		await process_frame
		await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img:
		img.save_png(path.path_join(name_ + ".png"))
	RenderingServer.render_loop_enabled = false

func slider_highlight(menu, slider: HSlider) -> bool:
	if slider == null or slider != menu.slider_marked:
		return false
	var d: Dictionary = menu.settings_sliders[slider]
	var style := d.panel.get_theme_stylebox("panel") as StyleBoxFlat
	return style.border_width_top >= 4 and style.border_color.b > .9 \
		and style.bg_color.b > .4 and d.label.text.begins_with("› ") \
		and slider.get_theme_icon("grabber") == menu.slider_selected_thumb \
		and slider.get_theme_stylebox("grabber_area") == menu.slider_selected_fill

func select_native(control: Control) -> void:
	control.grab_focus()
	await frames()

func run() -> void:
	root.disable_3d = true
	RenderingServer.render_loop_enabled = false
	graphics = load("res://scripts/game_graphics.gd")
	saves = load("res://scripts/save_game.gd")
	camera_script = load("res://scripts/pet_camera.gd")
	# Disable cutscene for deterministic graphical startup in the isolated fixture.
	saves.set_setting("intro_film", false)
	expect(graphics.render_scale_choices(false).has(200) and not graphics.render_scale_choices(true).has(125), "desktop SSAA and handheld cap")
	expect(graphics.scaling_filter_choices(&"forward_plus", 75) == [0, 1, 2] and graphics.scaling_filter_choices(&"forward_plus", 100) == [0, 2] and graphics.scaling_filter_choices(&"forward_plus", 125) == [0] and graphics.scaling_filter_choices(&"gl_compatibility", 75) == [0], "FSR1 and FSR2 renderer and scale capability")
	expect(graphics.supports_effect("ambient_occlusion", &"forward_plus") and graphics.supports_effect("ambient_occlusion", &"gl_compatibility") and not graphics.supports_effect("ambient_occlusion", &"mobile") and not graphics.supports_effect("indirect_light", &"gl_compatibility") and graphics.supports_effect("debanding", &"mobile"), "renderer gating for SSAO, SSIL and debanding")
	var g = load("res://scenes/main.tscn").instantiate()
	g.force_mobile_budget = true
	g.force_touch = true
	root.add_child(g)
	current_scene = g
	var deadline := Time.get_ticks_msec() + 240000
	while g.pause == null or not g.is_processing():
		if Time.get_ticks_msec() > deadline:
			push_error("Main did not start")
			quit(2)
			return
		await process_frame
	await frames()
	tap(PAD, JOY_BUTTON_DPAD_DOWN) # reveal title and register controller
	await frames()
	g._open_title_settings()
	await frames()
	var menu = g.pause
	expect(menu.is_open() and menu.title_settings and menu.page == "settings", "actual title modal settings")
	await select_native(menu.menu_buttons.settings_audio)
	tap(PAD, JOY_BUTTON_A)
	await settle_turn(menu)
	expect(menu.page=="settings_audio", "native controller opens Audio")
	var volume := menu.pages.settings_audio.find_child("SettingSlider_master", true, false) as HSlider
	var music := menu.pages.settings_audio.find_child("SettingSlider_music", true, false) as HSlider
	var camera_slider := menu.pages.settings_gameplay.find_child("CameraPick", true, false) as HSlider
	expect(root.gui_get_focus_owner() == volume and slider_highlight(menu, volume), "controller selects high-contrast full volume row")
	var v := volume.value
	tap(PAD, JOY_BUTTON_DPAD_LEFT)
	await frames()
	expect(is_equal_approx(volume.value, v - .05) and menu.settings_sliders[volume].value.text == "%d%%" % roundi(volume.value * 100.0), "left adjusts volume live numeric label")
	await shot("settings-volume-focused")
	tap(PAD, JOY_BUTTON_DPAD_DOWN)
	await frames()
	expect(root.gui_get_focus_owner() == music and slider_highlight(menu, music) and not slider_highlight(menu, volume), "focus moves to next slider, previous row clears")
	tap(PAD, JOY_BUTTON_DPAD_RIGHT)
	await frames()
	expect(menu.settings_sliders[music].value.text == "%d%%" % roundi(music.value * 100.0), "controller moves music slider independently")
	# Native pointer tap updates the slider without a controller event.
	var before := volume.value
	var rect := volume.get_global_rect()
	mouse_tap(Vector2(rect.position.x + rect.size.x * .30, rect.get_center().y))
	await frames()
	expect(absf(volume.value - before) > .10 and root.gui_get_focus_owner() == volume and slider_highlight(menu, volume), "pointer/touch-emulated native slider changes and highlights")
	menu._show("settings_gameplay")
	await frames()
	await select_native(camera_slider)
	tap(PAD, JOY_BUTTON_DPAD_RIGHT)
	await frames()
	expect(slider_highlight(menu, camera_slider) and menu.settings_sliders[camera_slider].value.text == camera_script.VIEWS[int(camera_slider.value)][0], "camera slider has selected row and mode name")
	# Reach graphics through the actual page button.
	menu._show("settings")
	await frames()
	await select_native(menu.menu_buttons.graphics)
	tap(PAD, JOY_BUTTON_A)
	expect(menu.page_flipping and menu.page=="settings","native Select begins the same card turn before changing page")
	tap(PAD, JOY_BUTTON_A) # deliberate repeat during the turn must not queue another selection
	await settle_turn(menu)
	expect(menu.page == "graphics", "native controller opens Graphics")
	var scale_button := menu.graphics_buttons.render_scale as Button
	var aa_button := menu.graphics_buttons.anti_aliasing as Button
	await select_native(scale_button)
	expect(menu.graphics_marked == scale_button and scale_button.get_theme_stylebox("normal") is StyleBoxFlat, "original graphics marker works with textured pause skin")
	tap(PAD, JOY_BUTTON_DPAD_DOWN)
	await frames()
	expect(root.gui_get_focus_owner() == aa_button and menu.graphics_marked == aa_button and not scale_button.has_theme_stylebox_override("normal"), "native Graphics selection moves and restores old plaque")
	tap(PAD, JOY_BUTTON_DPAD_RIGHT)
	await frames()
	expect(root.msaa_3d == Viewport.MSAA_2X and saves.get_setting("anti_aliasing") == 1, "native AA selection still applies to root")
	saves.set_setting("anti_aliasing",0)
	await select_native(menu.menu_buttons.graphics_advanced)
	tap(PAD, JOY_BUTTON_A)
	await settle_turn(menu)
	expect(menu.page == "graphics_advanced" and menu.graphics_marked == menu.graphics_buttons.frame_limit, "native controller opens Advanced Graphics with selected row")
	tap(PAD, JOY_BUTTON_DPAD_RIGHT)
	await frames()
	expect(Engine.max_fps == 30 and saves.get_setting("frame_limit") == 30, "frame cap actually changes engine")
	var r := RenderingServer.get_current_rendering_method()
	expect(menu.graphics_buttons.indirect_light.disabled == not graphics.supports_effect("indirect_light", r) and menu.graphics_buttons.debanding.disabled == not graphics.supports_effect("debanding", r) and menu.graphics_buttons.ambient_occlusion.disabled == not graphics.supports_effect("ambient_occlusion", r), "renderer unsupported controls disabled and skipped")
	expect(menu.graphics_buttons.scaling_filter.disabled == (RenderingServer.get_current_rendering_method() != &"forward_plus"), "native temporal FSR2 available only on Forward+")
	await shot("advanced-graphics")
	tap(PAD, JOY_BUTTON_B)
	expect(menu.page_flipping and menu._flip_direction<0.,"native Back reverses the same card")
	await settle_turn(menu)
	expect(menu.page == "graphics" and root.gui_get_focus_owner() == menu.menu_buttons.graphics_advanced, "Back returns to advanced entry")
	menu.close()
	await frames()
	g.start(0, PAD)
	var p1 = g.player(1)
	p1.vp.disable_3d = true
	for slot in range(2,6):
		var pl = g.join(slot, slot - 1)
		expect(pl != null and is_instance_valid(pl.vp), "created real local seat %d" % slot)
		if pl: pl.vp.disable_3d = true
	await frames(12)
	# Live menu input in two simultaneous seats; other seats are unaffected
	# by control navigation even though renderer settings are intentionally device-wide.
	g.open_menu(1); g.open_menu(2)
	var one = g.menu_for(1)
	var two = g.menu_for(2)
	one._show("settings_audio")
	two._show("settings_audio")
	await frames()
	var s1 := one.pages.settings_audio.find_child("SettingSlider_master", true, false) as HSlider
	var s2 := two.pages.settings_audio.find_child("SettingSlider_music", true, false) as HSlider
	one.remembered_focus = s1
	two.remembered_focus = two.pages.settings_audio.find_child("SettingSlider_master", true, false)
	await frames()
	tap(1, JOY_BUTTON_DPAD_DOWN)
	await frames()
	expect(slider_highlight(one, s1) and slider_highlight(two, s2), "separate split controller slider row markers")
	var other_value := s2.value
	var p1_music := one.pages.settings_audio.find_child("SettingSlider_music", true, false) as HSlider
	var p1_camera := one.pages.settings_gameplay.find_child("CameraPick", true, false) as HSlider
	var p1_camera_before := p1_camera.value
	tap(1, JOY_BUTTON_DPAD_LEFT)
	expect(is_equal_approx(p1_music.value, s2.value) and one.settings_sliders[p1_music].value.text == two.settings_sliders[s2].value.text and p1_camera.value == p1_camera_before, "device-wide audio updates other open menu immediately; per-seat camera stays intact")
	await frames()
	expect(is_equal_approx(s2.value, other_value - .05) and slider_highlight(one, s1) and slider_highlight(two, s2), "P2 adjusts its owned selected row without moving P1 focus")
	await shot("split-slider-focus")
	one._show("graphics"); two._show("graphics")
	await frames()
	one.remembered_focus = one.graphics_buttons.anti_aliasing
	two.remembered_focus = two.graphics_buttons.render_scale
	await frames()
	tap(1, JOY_BUTTON_DPAD_LEFT)
	await frames()
	expect(saves.get_setting("render_scale") == 85 and one.graphics_buttons.render_scale.text.contains("85%") and one.graphics_marked == one.graphics_buttons.anti_aliasing and two.graphics_marked == two.graphics_buttons.render_scale, "original split Graphics scales and marks separate controls")
	tap(0, JOY_BUTTON_DPAD_RIGHT)
	await frames()
	var aa_all := root.msaa_3d == Viewport.MSAA_2X
	for pl in g.players: aa_all = aa_all and pl.vp.msaa_3d == Viewport.MSAA_2X
	expect(aa_all, "original AA updates root and all five seats")
	saves.set_setting("anti_aliasing",0)
	one._show("graphics_advanced"); two._show("graphics_advanced")
	await frames()
	var filter_button := two.graphics_buttons.anisotropy as Button
	two.remembered_focus = filter_button
	await frames()
	tap(1, JOY_BUTTON_DPAD_RIGHT)
	await frames()
	var aniso := int(saves.get_setting("anisotropy"))
	expect(aniso == 3 and one.graphics_buttons.anisotropy.text.contains("8×") and two.graphics_marked == filter_button, "both menus reflect real anisotropy selection")
	var mesh := two.graphics_buttons.mesh_detail as Button
	two.remembered_focus = mesh
	tap(1, JOY_BUTTON_DPAD_LEFT)
	await frames()
	expect(saves.get_setting("mesh_detail") == 0, "select full mesh LOD")
	# Actual render properties on root and all five seats, including an existing
	# region-local Environment. Keep the camera-local weather color intact.
	p1.cam._local_view(1.0, 0.0)
	var regional = p1.cam.cam.environment
	expect(regional != null and regional != g.env, "regional camera has actual isolated environment")
	saves.set_setting("render_scale", 150)
	saves.set_setting("scaling_filter", 1)
	saves.set_setting("bloom", 0)
	saves.set_setting("ambient_occlusion", 1)
	saves.set_setting("indirect_light", 1)
	saves.set_setting("debanding", 1)
	saves.set_setting("frame_limit", 90)
	var viewports: Array = [root]
	for pl in g.players: viewports.append(pl.vp)
	for i in viewports.size():
		var vp: Viewport = viewports[i]
		expect(vp.anisotropic_filtering_level == 3 and is_zero_approx(vp.mesh_lod_threshold) and is_equal_approx(vp.scaling_3d_scale, 1.5) and vp.scaling_3d_mode == Viewport.SCALING_3D_MODE_BILINEAR and vp.use_debanding == graphics.supports_effect("debanding", r), "actual renderer options on viewport %d" % i)
	expect(not g.env.glow_enabled and not regional.glow_enabled and g.env.ssao_enabled == graphics.supports_effect("ambient_occlusion", r) and regional.ssao_enabled == g.env.ssao_enabled and g.env.ssil_enabled == graphics.supports_effect("indirect_light", r), "post effects update shared world plus live regional camera")
	p1.cam._local_view(0.0, 0.0)
	saves.set_setting("bloom", 1)
	p1.cam._local_view(1.0, 0.0)
	expect(p1.cam.cam.environment.glow_enabled == g.env.glow_enabled, "cached dormant regional environment resyncs on re-entry")
	saves.set_setting("render_scale", 75)
	expect(root.scaling_3d_mode == (Viewport.SCALING_3D_MODE_FSR if r == &"forward_plus" else Viewport.SCALING_3D_MODE_BILINEAR), "lowering scale restores valid FSR preference, otherwise stays bilinear")
	saves.set_setting("vsync", 0)
	saves.load_settings()
	expect(saves.get_setting("frame_limit") == 90 and saves.get_setting("vsync") == 0 and saves.get_setting("scaling_filter") == 1 and saves.get_setting("anisotropy") == 3 and saves.get_setting("mesh_detail") == 0 and saves.get_setting("render_scale") == 75 and saves.get_setting("bloom") == 1 and saves.get_setting("ambient_occlusion") == 1 and saves.get_setting("indirect_light") == 1 and saves.get_setting("debanding") == 1, "all advanced settings round-trip via real local settings.cfg")
	expect(Engine.max_fps == 90, "frame cap remains active")
	saves.set_setting("frame_limit", 0)
	g.queue_free()
	await process_frame
	print("GRAPHICS ADVANCED SETTINGS ", passed, " passed / ", failures, " failed")
	quit(0 if failures == 0 else 1)
