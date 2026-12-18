extends CanvasLayer
## A compact card inside one player's SubViewport. No input targets, global UI,
## or quest dialogue. Rendered above the world but below menus/touch controls.

var _panel: PanelContainer
var _name: Label
var _line: Label
var _tween: Tween
var _timer := 0.0
var _closing := false
var _last_size := Vector2.ZERO


func _ready() -> void:
	layer = 7
	_panel = PanelContainer.new()
	_panel.name = "PeripheralBanterCard"
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var skin := StyleBoxFlat.new()
	skin.bg_color = Color(0.080,0.110,0.136,0.92)
	skin.border_color = Color(0.85,0.66,0.36,0.84)
	skin.border_width_left=3
	skin.border_width_top=1
	skin.border_width_bottom=1
	skin.border_width_right=1
	skin.set_corner_radius_all(10)
	skin.shadow_color = Color(0.02,0.03,0.05,0.37)
	skin.shadow_size = 4
	skin.shadow_offset = Vector2(0,3)
	skin.content_margin_left=11.0
	skin.content_margin_right=11.0
	skin.content_margin_top=7.0
	skin.content_margin_bottom=8.0
	_panel.add_theme_stylebox_override("panel",skin)
	add_child(_panel)
	var rows := VBoxContainer.new()
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_theme_constant_override("separation",2)
	_panel.add_child(rows)
	_name = Label.new()
	_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name.add_theme_color_override("font_color",Color(1.0,0.83,0.47))
	_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	rows.add_child(_name)
	_line = Label.new()
	_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line.add_theme_color_override("font_color",Color(0.99,0.97,0.89))
	_line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.max_lines_visible = 2
	rows.add_child(_line)
	_panel.hide()


func pop_line(speaker: String, text: String, pace: float) -> void:
	var message := text.strip_edges().replace("\n"," ")
	if message.length() > 72:
		var words := message.left(71)
		var last := words.rfind(" ")
		message = (words.left(last) if last > 55 else words) + "…"
	if message.is_empty():
		return
	_name.text = speaker.to_upper()
	_line.text = message
	_layout()
	if _tween and _tween.is_running():
		_tween.kill()
	_timer = clampf((1.55+message.length()*0.034)/sqrt(maxf(pace,0.65)),1.6,3.70)
	_closing = false
	_panel.show()
	_panel.modulate.a=0.15
	_panel.scale=Vector2(0.90,0.92)
	_tween = create_tween().set_parallel()
	_tween.tween_property(_panel,"modulate:a",1.0,0.10)
	_tween.tween_property(_panel,"scale",Vector2.ONE,0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _layout() -> void:
	var size := get_viewport().get_visible_rect().size
	_last_size = size
	var desired := minf(288.0,maxf(106.0,size.x*0.30))
	# Keep clear of the thumb area, the upper-right pause target and the centre reticle.
	var ll := clampi(roundi(size.y*0.031),14,21)
	_name.add_theme_font_size_override("font_size",maxi(11,ll-5))
	_line.add_theme_font_size_override("font_size",ll)
	_panel.size = Vector2(desired,0.0)
	_panel.position = Vector2(size.x-desired-maxf(12.0,size.x*0.044),maxf(43.0,size.y*0.17))
	_panel.pivot_offset = Vector2(desired,8.0)


func _process(dt: float) -> void:
	if not _panel.visible:
		return
	if get_viewport().get_visible_rect().size != _last_size:
		_layout()
	if _closing:
		return
	_timer -= dt
	if _timer <= 0.0:
		_closing = true
		if _tween and _tween.is_running():
			_tween.kill()
		_tween = create_tween().set_parallel()
		_tween.tween_property(_panel,"modulate:a",0.0,0.19)
		_tween.tween_property(_panel,"scale",Vector2(0.94,0.94),0.19).set_ease(Tween.EASE_IN)
		_tween.chain().tween_callback(_panel.hide)
