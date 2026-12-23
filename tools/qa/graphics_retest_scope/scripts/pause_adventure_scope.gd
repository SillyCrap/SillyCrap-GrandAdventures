extends RefCounted
## Pause-only presentation helpers and a read-only projection of the live game.
## The shared pouch, story, side jobs, and per-seat powers already live in
## their respective systems; the journal must never create or award items.
const INK := Color("#121418")
const SURFACE := Color("#1E2128")
const KEY := Color("#2C3039")
const TEXT := Color("#E8EAF0")
const BLUE := Color("#5A9CFF")
const HONEY := Color("#FFD23F")
const GREEN := Color("#3DD68C")
const VIOLET := Color("#A47CFF")
const TEAL := Color("#2CCFCF")
const RED := Color("#FF5A5A")
const DIM := Color("#A2ADBE")
static var _icons := {}
const FIELD_BOOK := preload("res://scripts/pause_fieldbook.gd")

static func box(fill: Color, edge: Color, pad := 12, radius := 12) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = fill
	b.border_color = edge
	b.set_border_width_all(1)
	b.set_corner_radius_all(radius)
	b.content_margin_left = pad; b.content_margin_right = pad
	b.content_margin_top = pad*.64; b.content_margin_bottom = pad*.64
	return b

static func carved_frame() -> StyleBoxTexture:
	return FIELD_BOOK.book()

static func section(text: String, color: Color = BLUE) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font",FIELD_BOOK.HAND)
	label.add_theme_font_size_override("font_size", 21)
	label.add_theme_color_override("font_color",color)
	label.add_theme_constant_override("outline_size",0)
	return label

static func note(text: String, size := 19, tint := DIM) -> Label:
	var label := Label.new(); label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size",size)
	label.add_theme_color_override("font_color",tint)
	label.add_theme_constant_override("outline_size",0)
	return label

static func button_style(button: Button, accent: Color, primary := false) -> void:
	button.add_theme_stylebox_override("normal",FIELD_BOOK.plaque(accent,"primary" if primary else "normal"))
	for style in ["hover","pressed","focus","disabled"]:
		button.add_theme_stylebox_override(style,FIELD_BOOK.plaque(accent,style))
	button.add_theme_color_override("font_pressed_color",TEXT)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT

