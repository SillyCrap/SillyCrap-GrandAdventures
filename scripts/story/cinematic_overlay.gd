extends CanvasLayer
## Letterbox, fade, vignette, title card, subtitles, and skip hint.
## Sizes follow the live viewport so text stays sharp on high-DPI and 4K screens.

var fade: ColorRect
var top_bar: ColorRect
var bottom_bar: ColorRect
var title: Label
var subtitle: Label
var speaker: Label
var skip: Label
var vignette: ColorRect
var _bar := 0.0

func setup() -> CanvasLayer:
	layer = 120
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	vignette = ColorRect.new()
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/cinematic_vignette.gdshader")
	vignette.material = mat
	root.add_child(vignette)

	top_bar = _bar_rect()
	bottom_bar = _bar_rect()
	root.add_child(top_bar)
	root.add_child(bottom_bar)

	title = _label(64, Color("#ffe7b0"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	root.add_child(title)

	speaker = _label(22, Color("#ffd27a"))
	root.add_child(speaker)
	subtitle = _label(28, Color("#fff6e4"))
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(subtitle)

	skip = _label(18, Color("#ffe3b0"))
	skip.text = "Any button to skip"
	skip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(skip)

	fade = ColorRect.new()
	fade.color = Color.BLACK
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fade)

	call_deferred("_bind_view")
	set_letterbox(0.0)
	return self

func _bar_rect() -> ColorRect:
	var bar := ColorRect.new()
	bar.color = Color.BLACK
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return bar

func _label(size: int, color: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.02, 0.01, 0.02, 0.85))
	label.add_theme_constant_override("outline_size", 8)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var font := load("res://assets/ui/roster_cards/Caveat_700Bold.ttf") as Font
	if font and size >= 40:
		label.add_theme_font_override("font", font)
	return label

func _bind_view() -> void:
	if get_viewport() == null:
		return
	if not get_viewport().size_changed.is_connected(_fit):
		get_viewport().size_changed.connect(_fit)
	_fit()

func _fit() -> void:
	if get_viewport() == null:
		return
	var size := get_viewport().get_visible_rect().size
	var scale := clampf(size.y / 720.0, 0.85, 2.4)
	title.add_theme_font_size_override("font_size", int(round(62.0 * scale)))
	subtitle.add_theme_font_size_override("font_size", int(round(28.0 * scale)))
	speaker.add_theme_font_size_override("font_size", int(round(20.0 * scale)))
	skip.add_theme_font_size_override("font_size", int(round(18.0 * scale)))
	title.position = Vector2(size.x * 0.08, size.y * 0.58)
	title.size = Vector2(size.x * 0.84, size.y * 0.18)
	speaker.position = Vector2(size.x * 0.08, size.y * 0.78)
	speaker.size = Vector2(size.x * 0.84, 28.0 * scale)
	subtitle.position = Vector2(size.x * 0.08, size.y * 0.82)
	subtitle.size = Vector2(size.x * 0.84, size.y * 0.12)
	skip.position = Vector2(size.x * 0.55, size.y - 42.0 * scale)
	skip.size = Vector2(size.x * 0.40, 28.0 * scale)
	_place_bars(size)

func _place_bars(size: Vector2) -> void:
	var h := size.y * 0.11 * _bar
	top_bar.position = Vector2.ZERO
	top_bar.size = Vector2(size.x, h)
	bottom_bar.position = Vector2(0.0, size.y - h)
	bottom_bar.size = Vector2(size.x, h)

func set_letterbox(amount: float) -> void:
	_bar = clampf(amount, 0.0, 1.0)
	_place_bars(get_viewport().get_visible_rect().size)

func show_line(who: String, text: String) -> void:
	speaker.text = who
	subtitle.text = text
	speaker.visible = not text.is_empty()
	subtitle.visible = not text.is_empty()

func clear_line() -> void:
	show_line("", "")

func show_title(text: String) -> void:
	title.text = text
	title.visible = not text.is_empty()
