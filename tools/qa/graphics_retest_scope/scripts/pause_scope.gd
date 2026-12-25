extends CanvasLayer
const ADVENTURE := preload("res://scripts/pause_adventure_scope.gd")
const FIELD_BOOK := preload("res://scripts/pause_fieldbook.gd")
var main
var root_box: Control
var pages := {}
var page := ""
var by_slot := 1
var title_settings := false
var menu_buttons := {}
var remembered_focus: Control
var frame_test_button: Button
var _dev_settings_button: Button
var _dev_version_button: Button
var live_atlas: Control
var _plate_open := false
var char_i := 0
var poster_i := 0
var map_pan: Button
var split_stick := Vector2i.ZERO
var _graphics_refresh_time := 0.0
const PAGE_PARENT := {"track_quest":"inventory","posters": "journal", "confirm": "game", "discard": "game", "graphics": "settings", "graphics_advanced": "graphics", "dev_enable": "settings", "dev_cheats": "game"}
const GRAPHICS_CHOICES := {
	"output_resolution": ["Output Resolution"],
	"render_scale": ["3D Render Scale", [50, 65, 75, 85, 100, 125, 150, 200], ["50%", "65%", "75%", "85%", "100%", "125%", "150%", "200%"]],
	"anti_aliasing": ["Anti-Aliasing"],
	"material_quality": ["Materials", [0, 1, 2], ["Auto", "Lightweight", "Full"]],
	"texture_detail": ["Texture Detail", [0, 1, 2], ["Standard", "High", "Ultra"]],
	"shadow_quality": ["Shadows", [0, 1, 2], ["Off", "Low", "High"]],
	"reflections": ["Screen Reflections", [0, 1], ["Off", "On"]],
	"fluid_refraction": ["Fluid Refraction", [0, 1], ["Off", "Subtle"]],
	"frame_limit": ["Frame Limit", [0, 30, 40, 45, 60, 90, 120, 144, 165, 240], ["Unlimited", "30 FPS", "40 FPS", "45 FPS", "60 FPS", "90 FPS", "120 FPS", "144 FPS", "165 FPS", "240 FPS"]],
	"vsync": ["VSync", [0, 1], ["Off", "On"]],
	"scaling_filter": ["Upscaling", [0, 1, 2], ["Bilinear", "FSR 1", "FSR 2.2"]],
	"anisotropy": ["Texture Filtering", [0, 1, 2, 3, 4], ["Off", "2×", "4×", "8×", "16×"]],
	"mesh_detail": ["Mesh Detail (LOD)", [0, 1, 2, 4], ["Full", "Standard", "Reduced", "Low"]],
	"bloom": ["Bloom / Glow", [0, 1], ["Off", "On"]],
	"ambient_occlusion": ["Ambient Occlusion", [0, 1], ["Off", "On"]],
	"indirect_light": ["Indirect Light (SSIL)", [0, 1], ["Off", "On"]],
	"debanding": ["Debanding", [0, 1], ["Off", "On"]],
	"asset_physics": ["Asset Physics", [0, 1], ["Off", "On"]],
	"snow_footprints": ["Snow Footprints", [0, 1], ["Off", "On"]],
}
const GRAPHICS_ADVANCED := ["frame_limit", "vsync", "scaling_filter", "anisotropy", "mesh_detail", "bloom", "ambient_occlusion", "indirect_light", "debanding", "asset_physics", "snow_footprints"]
const GRAPHICS_PAGES := ["graphics", "graphics_advanced"]

var graphics_buttons := {}
var graphics_help: Label
var graphics_advanced_help: Label
var settings_sliders := {}
var slider_marked: HSlider
var slider_normal_box: StyleBoxFlat
var slider_selected_box: StyleBoxFlat
var slider_normal_thumb: Texture2D
var slider_selected_thumb: Texture2D
var slider_track: StyleBoxFlat
var slider_fill: StyleBoxFlat
var slider_selected_fill: StyleBoxFlat

var graphics_marked: Button
var graphics_arrow: Label
var graphics_selected_fill: StyleBoxFlat
var graphics_selected_focus: StyleBoxFlat
var graphics_original_styles := {}



func setup_scope(host, slot: int, area: Rect2) -> void:
	main = host
	by_slot = slot
	process_mode = Node.PROCESS_MODE_ALWAYS
	root_box = Control.new()
	root_box.position = area.position
	root_box.size = area.size
	root_box.theme = UiTheme.make()
	FIELD_BOOK.game_theme(root_box.theme)
	add_child(root_box)
	root_box.add_child(FIELD_BOOK.backdrop())
	pages.settings = _settings_page()
	pages.graphics = _graphics_page(false)
	pages.graphics_advanced = _graphics_page(true)
	for panel in pages.values():
		root_box.add_child(panel)
		_track_focus(panel)
	_show("graphics_advanced")

func _show(which: String) -> void:
	page = which
	for k in pages:
		pages[k].visible = k == which
	_fit_to_player()
	_refresh_graphics()
	_refresh_settings_sliders()
	remembered_focus = _first_focus(pages[page].find_child("List", true, false))

func _fit_to_player() -> void:
	var area: Rect2 = main.player(by_slot).area
	var list := pages[page].find_child("List", true, false) as Control
	var needed := list.get_combined_minimum_size()
	var k := minf(1.0,minf(area.size.y / (needed.y + 82.0), area.size.x / (needed.x + 74.0)))
	root_box.position = area.position
	root_box.scale = Vector2(k,k)
	root_box.size = area.size / k

func _process(_dt: float) -> void:
	_slider_highlight()
	_graphics_highlight()

func _input(e: InputEvent) -> void:
	if visible:
		_split_input(e)

func _back() -> void: pass
func _back_from_event(_e: InputEvent) -> void: pass
func _ui_sound(_n: String, _d := -10.0, _p := 1.0) -> void: pass
func _cycle_plate(_d: int) -> void: pass
func _char(_i: int, _d: int) -> void: pass
func _poster(_i: int, _d: int) -> void: pass
func _run_frame_test() -> void: pass
func _open_cheat_codes() -> void: pass
func _tap_dev_version() -> void: pass
func close() -> void: hide()

func is_open() -> bool:
	return visible

func _panel(title: String) -> Control:
	# a scrolling page (on a small screen everything's still reachable; it follows the highlighted button)
	var page_ := ScrollContainer.new()
	page_.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page_.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page_.follow_focus = true
	var center := CenterContainer.new(); center.name = "Center"
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page_.add_child(center)
	var col := VBoxContainer.new()
	col.name = "List"
	col.add_theme_constant_override("separation", 8)
	col.custom_minimum_size = Vector2(420, 0)
	var shell := PanelContainer.new()
	shell.add_theme_stylebox_override("panel", ADVENTURE.carved_frame())
	center.add_child(shell)
	shell.add_child(col)
	var t := Label.new()
	t.text = title
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	FIELD_BOOK.heading(t,44)
	t.add_theme_color_override("font_color", Color("#f6d397"))
	t.add_theme_color_override("font_outline_color", Color("#0B1020"))
	t.add_theme_constant_override("outline_size", 0)
	page_.set_meta("title", t)
	return page_

func _track_focus(node: Node) -> void:
	if node is Control and node.focus_mode == Control.FOCUS_ALL:
		node.focus_entered.connect(func(): remembered_focus = node)
	for child in node.get_children():
		_track_focus(child)

func _button(text: String, into: Control, f: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 26)
	b.custom_minimum_size = Vector2(420, 48)
	b.pressed.connect(f)
	b.focus_entered.connect(func():
		remembered_focus = b
		if visible and not title_settings:
			_ui_sound("pop", -18.0, 1.6))
	into.add_child(b)
	return b

func _page_button(text: String, into: Control, target: String) -> Button:
	var b := _button(text, into, func(): _show(target))
	menu_buttons[target] = b
	return b

func _settings_page() -> Control:
	var p := _panel("SETTINGS")
	var col: VBoxContainer = p.find_child("List", true, false)
	col.add_child(p.get_meta("title"))
	_page_button("Graphics", col, "graphics")
	_init_slider_styles()
	for e in [["Volume", "master"], ["Music", "music"], ["Sound effects", "effects"], ["Voices", "voices"]]:
		var slider := HSlider.new()
		slider.min_value = 0.0; slider.max_value = 1.0; slider.step = 0.05
		slider.value = SaveGame.get_setting(e[1])
		var key: String = e[1]
		slider.name = "SettingSlider_" + key
		var value_label := _settings_slider_row(col, slider, e[0], key)
		value_label.text = "%d%%" % roundi(slider.value * 100.0)
		slider.value_changed.connect(func(v):
			SaveGame.set_setting(key, v)
			value_label.text = "%d%%" % roundi(v * 100.0)
			_sync_audio_slider(key))
	var cs := HSlider.new()
	cs.min_value = 0; cs.max_value = PetCamera.VIEWS.size() - 1; cs.step = 1
	cs.tick_count = PetCamera.VIEWS.size(); cs.ticks_on_borders = true
	cs.value = int(SaveGame.get_setting("camera"))
	cs.name = "CameraPick"
	var cname := _settings_slider_row(col, cs, "Camera", "camera")
	cname.text = PetCamera.VIEWS[int(cs.value)][0]
	cs.value_changed.connect(_camera_pick.bind(cname))
	var adjust_hint := ADVENTURE.note("↑ / ↓ Choose setting   •   ← / → Adjust   •   Tap or drag on touch", 18, Color("#BFE9F8"))
	adjust_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	adjust_hint.custom_minimum_size.x = 440
	col.add_child(adjust_hint)
	for e in [["Narrator's voice", "narrator"], ["Opening film", "intro_film"], ["Controller rumble", "rumble"], ["Fullscreen", "fullscreen"]]:
		var c := CheckButton.new()
		c.text = e[0]
		c.add_theme_font_size_override("font_size", 26)
		c.button_pressed = SaveGame.get_setting(e[1])
		var normal := ADVENTURE.box(Color("#202630"), Color("#46566B"), 10, 8)
		var hovered := ADVENTURE.box(Color("#2C3945"), Color("#6E91A4"), 10, 8)
		var focussed := ADVENTURE.box(Color.TRANSPARENT, Color("#A1E8FF"), 10, 8)
		focussed.draw_center = false
		focussed.set_border_width_all(4)
		# Button.pressed is the checked state for CheckButton. Do not
		# make every enabled switch look like the selected controller row.
		for state in ["normal","pressed"]:
			c.add_theme_stylebox_override(state,normal)
		for state in ["hover","hover_pressed"]:
			c.add_theme_stylebox_override(state,hovered)
		c.add_theme_stylebox_override("focus",focussed)
		for color_name in ["font_color","font_pressed_color","font_hover_pressed_color","font_hover_color","font_focus_color"]:
			c.add_theme_color_override(color_name,Color("#E8EAF0"))
		var key2: String = e[1]
		if key2 == "fullscreen" and not GameGraphics.can_set_window_resolution():
			c.text = "Fullscreen (managed by display)"
			c.disabled = true
			c.focus_mode = Control.FOCUS_NONE
		c.toggled.connect(func(on):
			SaveGame.set_setting(key2, on)
			if key2 == "narrator" and main.narrator:
				main.narrator.speak = on)
		col.add_child(c)
	_dev_settings_button = _button("Cheat Codes",col,_open_cheat_codes)
	_dev_settings_button.name = "CheatCodesButton"
	_dev_settings_button.tooltip_text = "Temporary offline cheat codes. The primary player must enable them for this session."
	_dev_settings_button.hide()
	var build_version:=str(ProjectSettings.get_setting("application/config/version",""))
	_dev_version_button = _button("Game Version "+build_version,col,_tap_dev_version)
	_dev_version_button.name = "GameVersion"
	_button("Back", col, _back)
	return p

func _init_slider_styles() -> void:
	slider_normal_box = ADVENTURE.box(Color("#202630"), Color("#46566B"), 8, 8)
	slider_selected_box = ADVENTURE.box(Color("#285885"), Color("#A1E8FF"), 8, 8)
	slider_selected_box.set_border_width_all(4)
	# Same content margins in both states: highlighting never changes layout.
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		slider_selected_box.set_content_margin(side, slider_normal_box.get_content_margin(side))
	slider_track = ADVENTURE.box(Color("#121418"), Color("#8799AD"), 0, 6)
	slider_track.content_margin_top = 6
	slider_track.content_margin_bottom = 6
	slider_fill = ADVENTURE.box(Color("#4798BE"), Color("#83CBDD"), 0, 6)
	slider_fill.content_margin_top = 6
	slider_fill.content_margin_bottom = 6
	slider_selected_fill = slider_fill.duplicate() as StyleBoxFlat
	slider_selected_fill.bg_color = Color("#FFD23F")
	slider_selected_fill.border_color = Color("#FFF4B5")
	slider_normal_thumb = _slider_jewel(false)
	slider_selected_thumb = _slider_jewel(true)

func _slider_jewel(selected: bool) -> Texture2D:
	# Small native vector jewel, no external textures/font icon dependencies.
	var edge := "#ECFAFF" if selected else "#CDE9F2"
	var center := "#FFD23F" if selected else "#72BFCE"
	var outer := "#B5F5FF" if selected else "#506878"
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="34" height="34" viewBox="0 0 34 34"><circle cx="17" cy="17" r="15" fill="%s" opacity=".70"/><circle cx="17" cy="17" r="11.5" fill="%s" stroke="%s" stroke-width="3"/><path d="M17 10l6 7-6 7-6-7z" fill="#f9ffff" opacity=".90"/></svg>' % [outer, center, edge]
	var im := Image.new()
	im.load_svg_from_string(svg)
	return ImageTexture.create_from_image(im)

func _settings_slider_row(parent: Control, slider: HSlider, title: String, key: String) -> Label:
	var panel := PanelContainer.new()
	panel.name = "SliderRow_" + key
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", slider_normal_box)
	parent.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(row)
	var label := Label.new()
	label.text = title
	label.custom_minimum_size.x = 198
	label.add_theme_font_size_override("font_size", 24)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(label)
	slider.custom_minimum_size = Vector2(205, 42)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.add_theme_stylebox_override("slider", slider_track)
	slider.add_theme_stylebox_override("grabber_area", slider_fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", slider_fill)
	slider.add_theme_icon_override("grabber", slider_normal_thumb)
	slider.add_theme_icon_override("grabber_highlight", slider_normal_thumb)
	slider.focus_mode = Control.FOCUS_ALL
	row.add_child(slider)
	var value := Label.new()
	value.name = "Value"
	value.custom_minimum_size.x = 100
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.add_theme_font_size_override("font_size", 21)
	value.add_theme_color_override("font_color", Color("#D9F1F8"))
	value.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(value)
	settings_sliders[slider] = {"panel": panel, "label": label, "value": value, "title": title, "key": key}
	return value

func _sync_audio_slider(key: String) -> void:
	for pl in main.players:
		var other = main.menu_for(pl.slot)
		if not is_instance_valid(other) or other == self or not other.is_open() or other.page != "settings":
			continue
		for slider: HSlider in other.settings_sliders:
			var data: Dictionary = other.settings_sliders[slider]
			if data.key == key:
				slider.set_value_no_signal(float(SaveGame.get_setting(key)))
				data.value.text = "%d%%" % roundi(slider.value * 100.0)

func _refresh_settings_sliders() -> void:
	for slider: HSlider in settings_sliders:
		var data: Dictionary = settings_sliders[slider]
		if data.key == "camera":
			var pl = main.player(by_slot)
			var v: int = pl.cam.view if pl and is_instance_valid(pl.cam) else int(SaveGame.get_setting("camera_p%d" % by_slot))
			if v < 0:
				v = int(SaveGame.get_setting("camera"))
			slider.set_value_no_signal(v)
			data.value.text = PetCamera.VIEWS[int(slider.value)][0]
		else:
			slider.set_value_no_signal(float(SaveGame.get_setting(data.key)))
			data.value.text = "%d%%" % roundi(slider.value * 100.0)

func _slider_highlight() -> void:
	var next: HSlider
	if visible and page == "settings":
		var selection := _split_selection()
		if not main.local_split_menu_mode():
			var native := get_viewport().gui_get_focus_owner()
			if _split_focus_valid(native, pages.settings):
				selection = native
		if selection is HSlider and settings_sliders.has(selection):
			next = selection as HSlider
	if next == slider_marked:
		return
	if is_instance_valid(slider_marked):
		_style_slider(slider_marked, false)
	slider_marked = next
	if is_instance_valid(next):
		_style_slider(next, true)

func _style_slider(slider: HSlider, selected: bool) -> void:
	var data: Dictionary = settings_sliders[slider]
	data.panel.add_theme_stylebox_override("panel", slider_selected_box if selected else slider_normal_box)
	data.label.text = "› " + data.title if selected else data.title
	data.label.add_theme_color_override("font_color", Color("#FFFFFF") if selected else Color("#E8EAF0"))
	data.value.add_theme_color_override("font_color", Color("#FFF1A4") if selected else Color("#D9F1F8"))
	var fill := slider_selected_fill if selected else slider_fill
	var thumb := slider_selected_thumb if selected else slider_normal_thumb
	slider.add_theme_stylebox_override("grabber_area", fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill)
	slider.add_theme_icon_override("grabber", thumb)
	slider.add_theme_icon_override("grabber_highlight", thumb)

func _camera_pick(v: float, cname: Label) -> void:
	var i := int(v)
	cname.text = PetCamera.VIEWS[i][0]
	SaveGame.set_setting("camera_p%d" % by_slot, i)
	var pl = main.player(by_slot)
	if pl and pl.cam:
		pl.cam.set_view(i)

func _graphics_page(advanced := false) -> Control:
	var p := _panel("ADVANCED GRAPHICS" if advanced else "GRAPHICS")
	var col: VBoxContainer = p.find_child("List", true, false)
	col.add_theme_constant_override("separation", 6)
	col.custom_minimum_size.x = 510
	col.add_child(p.get_meta("title"))
	for key: String in GRAPHICS_CHOICES:
		if (key in GRAPHICS_ADVANCED) != advanced:
			continue
		if advanced and key in ["frame_limit", "bloom"]:
			col.add_child(ADVENTURE.section("DISPLAY & PERFORMANCE" if key == "frame_limit" else "LIGHTING & IMAGE FINISH", ADVENTURE.TEAL))
		var button := _button("", col, _cycle_graphic.bind(key, 1))
		button.name = "Graphics_" + key
		button.custom_minimum_size.y = 52
		button.add_theme_font_size_override("font_size", 24)
		match key:
			"output_resolution": button.tooltip_text = "Window size in pixels. Fullscreen and Gaming Mode use the display's current size."
			"render_scale": button.tooltip_text = "3D buffer scale; 125–200% supersamples on desktop at high GPU cost. Menus stay native."
			"anti_aliasing": button.tooltip_text = "Smooths 3D edges. FSR 2.2 uses its own temporal AA; other choices resume when it is off."
			"texture_detail": button.tooltip_text = "High and Ultra sharpen select textures."
			"shadow_quality": button.tooltip_text = "Only High shadows include dynamic snow."
			"frame_limit": button.tooltip_text = "Limits how many frames the game renders per second. Unlimited leaves the cap off."
			"vsync": button.tooltip_text = "Synchronize to the display to reduce screen tearing. The driver or compositor may override this."
			"scaling_filter": button.tooltip_text = "Forward+: FSR 1 spatial below 100%; FSR 2.2 temporal below 100% or native AA at 100%. Above 100% uses bilinear SSAA."
			"anisotropy": button.tooltip_text = "Sharpen angled ground and building textures that use anisotropic sampling."
			"mesh_detail": button.tooltip_text = "Controls imported mesh LOD. Full always renders the original mesh; distance culling is unchanged."
			"bloom": button.tooltip_text = "Soft light around bright lamps, honey and jade highlights."
			"ambient_occlusion": button.tooltip_text = "Adds shading in contact creases and corners. Screen-space, not a gameplay change."
			"indirect_light": button.tooltip_text = "Forward+ screen-space bounce light. More realistic lighting at increased GPU cost."
			"debanding": button.tooltip_text = "Reduces visible steps in color gradients; Forward+ / Mobile renderer."
			"asset_physics": button.tooltip_text = "Decorative tree and grass bending. Collision, attacks and player physics are unchanged."
			"snow_footprints": button.tooltip_text = "Show lasting hoof marks, scoot grooves and ground prints. Snow contact and traction are unchanged."
		button.gui_input.connect(func(event: InputEvent):
			var dir := int(event.is_action_pressed("ui_right")) - int(event.is_action_pressed("ui_left"))
			if dir != 0 and not button.disabled:
				_cycle_graphic(key, dir)
				button.accept_event())
		graphics_buttons[key] = button
	var help := Label.new()
	help.custom_minimum_size.x = 510
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.add_theme_font_size_override("font_size", 18)
	help.add_theme_color_override("font_color", Color("#F6D397"))
	col.add_child(help)
	if advanced:
		graphics_advanced_help = help
		_button("Back to Graphics", col, _back)
	else:
		graphics_help = help
		var more := _page_button("Advanced Graphics  ›", col, "graphics_advanced")
		ADVENTURE.button_style(more, ADVENTURE.BLUE)
		frame_test_button = _button("Run Frame Test", col, _run_frame_test)
		_button("Back to Settings", col, _back)
	return p



func _graphics_highlight() -> void:
	var next: Button
	if visible and page in GRAPHICS_PAGES:
		var selection := _split_selection()
		if not main.local_split_menu_mode():
			var native := get_viewport().gui_get_focus_owner()
			if _split_focus_valid(native,pages[page]):
				selection = native
		next = selection as Button
	if next == graphics_marked:
		return
	if is_instance_valid(graphics_marked):
		for state: String in ["normal","hover","pressed","focus"]:
			if graphics_original_styles.has(state):
				graphics_marked.add_theme_stylebox_override(state, graphics_original_styles[state])
			else:
				graphics_marked.remove_theme_stylebox_override(state)
	graphics_original_styles.clear()
	if is_instance_valid(graphics_arrow):
		graphics_arrow.queue_free()
		graphics_arrow = null
	graphics_marked = next
	if not is_instance_valid(next):
		return
	# The fieldbook theme uses StyleBoxTexture, not StyleBoxFlat. Make
	# a deliberate high-contrast fill instead of casting the textured
	# plaque to the wrong style class, which silently broke selection.
	var normal := next.get_theme_stylebox("normal")
	for state: String in ["normal", "hover", "pressed", "focus"]:
		if next.has_theme_stylebox_override(state):
			graphics_original_styles[state] = next.get_theme_stylebox(state)
	graphics_selected_fill = ADVENTURE.box(Color("#285885"), Color("#A1E8FF"), 12, 8)
	graphics_selected_fill.set_border_width_all(4)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		graphics_selected_fill.set_content_margin(side, normal.get_content_margin(side))
	graphics_selected_focus = graphics_selected_fill.duplicate() as StyleBoxFlat
	graphics_selected_focus.draw_center = false
	graphics_selected_focus.shadow_size = 0
	for state: String in ["normal","hover","pressed"]:
		next.add_theme_stylebox_override(state,graphics_selected_fill)
	next.add_theme_stylebox_override("focus",graphics_selected_focus)
	# A solid fill and a shape remain distinguishable on small split views
	# and are not dependent on noticing a thin, colored border.
	graphics_arrow = Label.new()
	graphics_arrow.name = "GraphicsSelectionArrow"
	graphics_arrow.text = "›"
	graphics_arrow.add_theme_font_size_override("font_size",32)
	graphics_arrow.add_theme_color_override("font_color",Color("#F5FCFF"))
	graphics_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	next.add_child(graphics_arrow)
	graphics_arrow.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	graphics_arrow.position.x = 12

func _available_graphics_values(key: String) -> Array:
	match key:
		"output_resolution": return GameGraphics.available_output()
		"render_scale": return GameGraphics.available_render_scales()
		"anti_aliasing": return GameGraphics.available_aa()
		"vsync": return GRAPHICS_CHOICES[key][1] if GameGraphics.can_set_vsync() else [0]
		"scaling_filter": return GameGraphics.available_scaling_filter()
		"reflections", "bloom", "ambient_occlusion", "indirect_light", "debanding":
			return GRAPHICS_CHOICES[key][1] if GameGraphics.supports_effect(key, RenderingServer.get_current_rendering_method()) else [0]
		_: return GRAPHICS_CHOICES[key][1]


func _refresh_graphics() -> void:
	if is_instance_valid(frame_test_button):
		frame_test_button.visible = not title_settings
	var player = main.player(by_slot)
	frame_test_button.disabled = player == null
	frame_test_button.focus_mode = Control.FOCUS_NONE if frame_test_button.disabled else Control.FOCUS_ALL
	var output := Vector2i(get_window().size)
	for key: String in GRAPHICS_CHOICES:
		var options: Array = GRAPHICS_CHOICES[key]
		var values := _available_graphics_values(key)
		var chosen := int(SaveGame.get_setting(key))
		var idx := values.find(chosen)
		var b := graphics_buttons[key] as Button
		b.disabled = values.size() < 2
		b.focus_mode = Control.FOCUS_NONE if b.disabled else Control.FOCUS_ALL
		var setting := ""
		match key:
			"output_resolution":
				if not GameGraphics.can_set_window_resolution():
					setting = "Display managed"
				elif GameGraphics.is_fullscreen():
					setting = "Desktop size (fullscreen)"
				elif b.disabled:
					setting = "Auto (no presets fit)"
				elif chosen == 0:
					setting = "Auto"
				elif idx < 0:
					setting = "Auto (saved size won't fit)"
				else:
					setting = GameGraphics.pixel_label(GameGraphics.OUTPUT_MODES[chosen])
			"anti_aliasing":
				if GameGraphics.temporal_aa_active():
					setting = "FSR 2.2 (built-in AA)"
				elif b.disabled:
					setting = "Unavailable"
				elif idx < 0:
					setting = "Off (%s unavailable)" % GameGraphics.AA_LABELS[chosen]
				else:
					setting = GameGraphics.AA_LABELS[chosen]
			"render_scale":
				setting = "%d%%" % GameGraphics.effective_render_scale(chosen)
				if idx < 0: setting += " (handheld cap)"
			"vsync":
				if b.disabled:
					setting = "Display managed"
				else:
					var on := DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED
					setting = "On" if on else "Off"
					if on != (chosen != 0): setting += " (driver managed)"
			"scaling_filter":
				# At native resolution the choices are [0,2], not consecutive
				# IDs. Label the actual effective filter rather than list index.
				setting = GameGraphics.scaling_filter_label(RenderingServer.get_current_rendering_method(),
					GameGraphics.effective_render_scale(SaveGame.get_setting("render_scale")), chosen)
			_: setting = "Unavailable" if b.disabled else options[2][maxi(0, idx)]
		b.text = "%s: %s" % [options[0], setting]
	var vp: Viewport = player.vp if player != null and is_instance_valid(player.vp) else get_viewport()
	var seat_px: Vector2i = vp.size if vp is SubViewport else output
	var internal := Vector2i((Vector2(seat_px) * vp.scaling_3d_scale).round())
	graphics_help.text = "%s · Output %s\n%s3D ≈ %s" % [
		GameGraphics.renderer_label(), GameGraphics.pixel_label(output),
		"P%d " % by_slot if vp is SubViewport else "", GameGraphics.pixel_label(internal),
	]
	if not GameGraphics.supports_screen_reflections():
		graphics_help.text += " · Screen reflections require Forward+"
	graphics_advanced_help.text = "%s · Device-wide settings\n← / → Adjust  •  Higher settings can reduce FPS." % GameGraphics.renderer_label()
	if visible and page in GRAPHICS_PAGES and not main.local_split_menu_mode():
		var current := get_viewport().gui_get_focus_owner()
		if is_instance_valid(current) and pages[page].is_ancestor_of(current) and not _split_focus_valid(current, pages[page]):
			var next := _first_focus(pages[page].find_child("List", true, false))
			if next:
				remembered_focus = next
				next.grab_focus()


func _cycle_graphic(key: String, direction: int) -> void:
	var values := _available_graphics_values(key)
	if values.size() < 2:
		return
	var current := maxi(0, values.find(int(SaveGame.get_setting(key))))
	SaveGame.set_setting(key, values[posmod(current + direction, values.size())])
	_refresh_graphics()
	# Render options are device-wide. Other open split menus update
	# immediately without stealing their controller's logical selection.
	for pl in main.players:
		var other = main.menu_for(pl.slot)
		if is_instance_valid(other) and other != self and other.is_open() and other.page in GRAPHICS_PAGES:
			other._refresh_graphics()


func _first_focus(n: Node) -> Control:
	if n == null:
		return null
	for c in n.get_children():
		if c is Control:
			if not c.is_visible_in_tree():
				continue
			if c.focus_mode == Control.FOCUS_ALL and not (c is BaseButton and c.disabled):
				return c
		var inner := _first_focus(c)
		if inner:
			return inner
	return null

func _split_selection() -> Control:
	var pane := pages[page] as Control
	if _split_focus_valid(remembered_focus, pane):
		return remembered_focus
	return _first_focus(pane.find_child("List", true, false))

func _split_focus_valid(control: Control, pane: Control) -> bool:
	return is_instance_valid(control) and pane.is_ancestor_of(control) and control.is_visible_in_tree() \
		and control.focus_mode != Control.FOCUS_NONE and not (control is BaseButton and control.disabled)

func _split_move(control: Control, dir: Vector2i) -> void:
	if control==live_atlas and page=="map":
		live_atlas.pan(Vector2(dir)); return
	if dir.x:
		if page == "map" and _plate_open:
			_cycle_plate(dir.x)
			return
		if page == "chars":
			_char(char_i + dir.x, dir.x)
			return
		if page == "posters":
			_poster(poster_i + dir.x, dir.x)
			return
		if control is HSlider:
			control.value += dir.x * control.step
			return
		if page in GRAPHICS_PAGES:
			for key: String in graphics_buttons:
				if graphics_buttons[key] == control and not control.disabled:
					_cycle_graphic(key, dir.x)
					return
	if not control:
		return
	var side := SIDE_LEFT if dir.x < 0 else SIDE_RIGHT if dir.x > 0 else SIDE_TOP if dir.y < 0 else SIDE_BOTTOM
	var next := control.find_valid_focus_neighbor(side)
	var pane := pages[page] as Control
	if not _split_focus_valid(next, pane):
		# Native focus can search past this pane. Keep the fallback local.
		var origin := control.get_global_rect().get_center()
		var direction := Vector2(dir)
		var best := INF
		for item: Control in pane.find_children("*", "Control", true, false):
			if item == control or item.focus_mode != Control.FOCUS_ALL or not _split_focus_valid(item, pane):
				continue
			var offset := item.get_global_rect().get_center() - origin
			var ahead := offset.dot(direction)
			if ahead < 1.0:
				continue
			var cost := ahead + 3.0 * absf(offset.cross(direction))
			if cost < best:
				best = cost
				next = item
	if _split_focus_valid(next, pane):
		remembered_focus = next
		_ui_sound("pop", -18.0, 1.6)
		var scroll := pages[page] as ScrollContainer
		if scroll:
			scroll.ensure_control_visible(next)

func _split_input(e: InputEvent) -> void:
	var pad := e is InputEventJoypadButton or e is InputEventJoypadMotion
	if not pad and not e is InputEventKey:
		return
	var owner := _split_event_owner(e)
	if owner != by_slot:
		if owner == 0 and e is InputEventJoypadButton and e.pressed 				and e.button_index in [JOY_BUTTON_A, JOY_BUTTON_START] and main.free_slot() > 0:
			return # the main game handles joining a controller that has no seat
		if owner > 0 and main.menu_for(owner):
			return # the other open menu gets its own copy of this event
		if owner > 0 and e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_START:
			main.open_menu(owner)
		get_viewport().set_input_as_handled()
		return

	var control := _split_selection()
	# Only the seat that owns keyboard typing may use native text editing.
	if e is InputEventKey and control is LineEdit and control.has_focus() \
			and not e.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	if e.is_echo():
		return
	if e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_START:
		# Main also polls Start to open menus. Ignore this closing press there.
		main.menu_start_guard[by_slot] = Engine.get_process_frames() + 1
		close()
		return
	if e.is_action_pressed("ui_cancel") or e.is_action_pressed("p%d_leave" % by_slot):
		_back_from_event(e)
		return

	var dir := Vector2i.ZERO
	if e is InputEventJoypadMotion:
		# Use the left stick as discrete direction taps, never as continuous
		# movement or accidental right-stick menu input.
		if e.axis != JOY_AXIS_LEFT_X and e.axis != JOY_AXIS_LEFT_Y:
			return
		var axis := 0 if e.axis == JOY_AXIS_LEFT_X else 1
		if absf(e.axis_value) < .38:
			split_stick[axis] = 0
		elif absf(e.axis_value) > .57 and int(signf(e.axis_value)) != split_stick[axis]:
			split_stick[axis] = int(signf(e.axis_value))
			dir[axis] = split_stick[axis]
	elif e.is_pressed():
		for row: Array in [["left", Vector2i.LEFT], ["right", Vector2i.RIGHT],
				["up", Vector2i.UP], ["down", Vector2i.DOWN]]:
			if e.is_action_pressed("ui_" + str(row[0])) or e.is_action_pressed("p%d_%s" % [by_slot, row[0]]):
				dir = row[1]
				break
	if dir != Vector2i.ZERO:
		_split_move(control, dir)
		return
	if not e.is_action_pressed("ui_accept") and not e.is_action_pressed("p%d_jump" % by_slot):
		return
	if control==live_atlas and page=="map":
		remembered_focus=map_pan
		return
	if control is BaseButton and not control.disabled:
		if control.toggle_mode:
			control.set_pressed_no_signal(not control.button_pressed)
			control.toggled.emit(control.button_pressed)
		control.pressed.emit()
	elif control is LineEdit and e is InputEventKey:
		control.grab_focus()

func _split_event_owner(e: InputEvent) -> int:
	if not e is InputEventKey:
		for pl in main.players:
			if not pl.remote and not pl.leaving and pl.device >= 0 and pl.device == e.device:
				return pl.slot
		return 0
	var keyboard_two = main.player(2)
	if keyboard_two and keyboard_two.device < 0 and not keyboard_two.remote and not keyboard_two.leaving:
		for action: String in Game.ACTIONS:
			if e.is_action("p2_" + action):
				return 2
	var keyboard_one = main.player(1)
	return 1 if keyboard_one and not keyboard_one.remote and not keyboard_one.leaving else 0

