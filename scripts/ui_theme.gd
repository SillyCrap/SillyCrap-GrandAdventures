extends RefCounted
class_name UiTheme
## One look for every menu and panel, the same as the SillyPad Bridge's: charcoal panels with rounded corners and
## a soft shadow, the Bridge's blue for what's selected (controller focus shows clearly), near-white text.

const PANEL := Color("#121418", 0.94)
const BUTTON := Color("#1E2128", 0.96)
const HOVER := Color("#2C3039")
const GOLD := Color("#5A9CFF")                  # (the accent: the Bridge's blue)
const TEXT := Color("#E8EAF0")
const DIM := Color(0.62, 0.65, 0.72)


static func make() -> Theme:
	var t := Theme.new()
	t.default_font_size = 24
	var normal := _box(BUTTON, 14, Color(1, 1, 1, 0.06), 1)
	var hover := _box(HOVER, 14, Color(GOLD, 0.5), 2)
	var focus := _box(HOVER, 14, GOLD, 3)                              # (a controller's focus: unmistakable)
	var pressed := _box(GOLD.darkened(0.35), 14, GOLD, 3)
	var disabled := _box(Color(BUTTON, 0.5), 14, Color(1, 1, 1, 0.03), 1)
	for cls in ["Button", "CheckButton", "OptionButton"]:
		t.set_stylebox("normal", cls, normal)
		t.set_stylebox("hover", cls, hover)
		t.set_stylebox("focus", cls, focus)
		t.set_stylebox("pressed", cls, pressed)
		t.set_stylebox("hover_pressed", cls, pressed)
		t.set_stylebox("disabled", cls, disabled)
		t.set_color("font_color", cls, TEXT)
		t.set_color("font_hover_color", cls, Color(1, 1, 1))
		t.set_color("font_focus_color", cls, Color(1, 1, 1))
		t.set_color("font_pressed_color", cls, Color("#0B1020"))
		t.set_color("font_disabled_color", cls, Color(DIM, 0.5))
		t.set_constant("h_separation", cls, 12)
	t.set_stylebox("panel", "PanelContainer", _box(PANEL, 20, Color(GOLD, 0.25), 1, 18))
	t.set_stylebox("panel", "Panel", _box(PANEL, 20, Color(GOLD, 0.25), 1, 18))
	t.set_color("font_color", "Label", TEXT)
	t.set_color("font_outline_color", "Label", Color(0.05, 0.03, 0.04, 0.85))
	t.set_constant("outline_size", "Label", 4)
	t.set_constant("separation", "VBoxContainer", 10)
	t.set_constant("separation", "HBoxContainer", 12)
	# sliders: a slim track, a gold fill, a round grabber
	t.set_stylebox("slider", "HSlider", _box(Color(1, 1, 1, 0.12), 6, Color(0, 0, 0, 0), 0, 0, 6))
	t.set_stylebox("grabber_area", "HSlider", _box(GOLD.darkened(0.1), 6, Color(0, 0, 0, 0), 0, 0, 6))
	t.set_stylebox("grabber_area_highlight", "HSlider", _box(GOLD, 6, Color(0, 0, 0, 0), 0, 0, 6))
	# scrolling: a thin, quiet bar
	for cls in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", cls, _box(Color(1, 1, 1, 0.05), 6, Color(0, 0, 0, 0), 0, 0, 3))
		t.set_stylebox("grabber", cls, _box(Color(GOLD, 0.45), 6, Color(0, 0, 0, 0), 0, 0, 3))
		t.set_stylebox("grabber_highlight", cls, _box(GOLD, 6, Color(0, 0, 0, 0), 0, 0, 3))
		t.set_stylebox("grabber_pressed", cls, _box(GOLD, 6, Color(0, 0, 0, 0), 0, 0, 3))
	return t


static func _box(bg: Color, radius: int, border: Color, border_w: int, pad := 14, vpad := -1) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = bg
	b.set_corner_radius_all(radius)
	b.border_color = border
	b.set_border_width_all(border_w)
	b.content_margin_left = pad; b.content_margin_right = pad
	b.content_margin_top = (vpad if vpad >= 0 else int(pad * 0.6)); b.content_margin_bottom = b.content_margin_top
	if bg.a > 0.5 and radius >= 14:
		b.shadow_color = Color(0, 0, 0, 0.35); b.shadow_size = 6; b.shadow_offset = Vector2(0, 3)
	b.anti_aliasing = true
	return b
