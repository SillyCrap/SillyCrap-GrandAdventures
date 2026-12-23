extends VBoxContainer
## Read-only Tarot artwork album. The campaign has not granted any of these keys.
## The pause menu owns input routing, shell and page navigation; each instance
## has private visual selection/flip state and never touches Game or save data.
const ADVENTURE := preload("res://scripts/pause_adventure.gd")
const DECK_SCRIPT := "res://assets/ui/tarot/deck.gd"
const DECK_JSON := "res://assets/ui/tarot/cards.json"
const HALF_FLIP := 0.09

var selected_index := 0
var showing_back := false
var cards: Array[Dictionary] = []
var back_path: Variant
var back_thumb: Texture2D
var card_buttons: Array[Button] = []
var back_button: Button
var flip_button: Button
var preview: TextureRect
var caption: Label
var status: Label
var flip_tween: Tween
var _build_complete := false

func _texture(value: Variant) -> Texture2D:
	if value is Texture2D:
		return value
	if value is String and ResourceLoader.exists(value, "Texture2D"):
		return load(value) as Texture2D
	return null

func _has_texture(value: Variant) -> bool:
	return value is Texture2D or (value is String and ResourceLoader.exists(value,"Texture2D"))

func _read_catalog() -> Dictionary:
	if ResourceLoader.exists(DECK_SCRIPT):
		var deck := load(DECK_SCRIPT) as Script
		if deck:
			var constants := deck.get_script_constant_map()
			return {"back":constants.get("BACK_PATH",constants.get("BACK")), "back_thumb":constants.get("BACK_THUMB_PATH",constants.get("BACK_THUMB","res://assets/ui/tarot/thumb_back.jpg")), "cards":constants.get("CARDS",[])}
	if FileAccess.file_exists(DECK_JSON):
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(DECK_JSON))
		if data is Dictionary:
			return data
	return {}

func populate(menu: Node, data: Dictionary = {}) -> void:
	if _build_complete:
		return
	_build_complete = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	name = "TarotAlbum"
	custom_minimum_size.x = 590.0
	add_theme_constant_override("separation", 6)
	if data.is_empty():
		data = _read_catalog()
	back_path = data.get("back")
	back_thumb = _texture(data.get("back_thumb",data.get("back")))
	for row: Variant in data.get("cards", []):
		if not row is Dictionary or not row.has("id"):
			continue
		cards.append({"id":row["id"],"title":str(row.get("title","Card %s" % row["id"])), "face":row.get("face"), "thumb":_texture(row.get("thumb",row.get("face")))})
	add_child(ADVENTURE.note("Medusa’s deck • Artwork preview only. Cards are not earned or usable yet.", 18, ADVENTURE.DIM))
	if cards.is_empty():
		add_child(ADVENTURE.note("The deck artwork is not installed.",20,ADVENTURE.VIOLET))
		return

	var spread := HBoxContainer.new()
	spread.add_theme_constant_override("separation", 14)
	add_child(spread)
	var collection := VBoxContainer.new()
	collection.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	collection.add_theme_constant_override("separation", 5)
	spread.add_child(collection)
	collection.add_child(ADVENTURE.section("THE DECK  •  %d FACES" % cards.size(), ADVENTURE.VIOLET))
	var grid := GridContainer.new()
	grid.name = "TarotGrid"
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 5)
	grid.add_theme_constant_override("v_separation", 5)
	collection.add_child(grid)

	for i in cards.size():
		var item := cards[i]
		var b := _tile(menu,grid,str(item.id),str(item.title),item.thumb,_select.bind(i))
		b.name = "TarotCard%d" % i
		card_buttons.append(b)
	back_button = _tile(menu,grid,"Back","Shared card back",back_thumb,_show_dedicated_back)
	back_button.name = "TarotSharedBack"

	var details := VBoxContainer.new()
	details.custom_minimum_size.x = 210
	details.add_theme_constant_override("separation", 6)
	details.alignment = BoxContainer.ALIGNMENT_CENTER
	spread.add_child(details)
	details.add_child(ADVENTURE.section("INSPECT CARD", ADVENTURE.VIOLET))
	caption = ADVENTURE.note("", 21, ADVENTURE.HONEY)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	details.add_child(caption)

	var mount := PanelContainer.new()
	mount.add_theme_stylebox_override("panel", ADVENTURE.box(Color("#15121D"),Color("#8265AE"),7,9))
	details.add_child(mount)
	preview = TextureRect.new()
	preview.name = "TarotCardPreview"
	preview.custom_minimum_size = Vector2(196,300)
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview.resized.connect(func(): preview.pivot_offset = preview.size * 0.5)
	mount.add_child(preview)

	flip_button = _small_button(menu,details,"Turn over",_flip)
	flip_button.name = "TarotFlip"
	status = ADVENTURE.note("", 16, ADVENTURE.DIM)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	details.add_child(status)
	_update_preview()

func _small_button(menu: Node, parent: Control, label: String, action: Callable) -> Button:
	var button: Button = menu.call("_button", label, parent, action)
	button.custom_minimum_size = Vector2(196,42)
	button.add_theme_font_size_override("font_size", 20)
	ADVENTURE.button_style(button,ADVENTURE.VIOLET,true)
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	return button

func _tile(menu: Node, parent: Control, label: String, description: String, art: Texture2D, action: Callable) -> Button:
	# Standard BaseButtons keep native mouse/touch and the parent seat-specific
	# D-pad focus path. The decorative artwork never intercepts pointer input.
	var button: Button = menu.call("_button", "", parent, action)
	button.custom_minimum_size = Vector2(63,73)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.tooltip_text = description
	button.set_meta("deck_label",description)
	_style_tile(button,false)
	var image := TextureRect.new()
	image.texture = art
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(image)
	image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	image.offset_left = 5
	image.offset_right = -5
	image.offset_top = 4
	image.offset_bottom = -20
	var text_ := Label.new()
	text_.text = label if art else label + " !"
	text_.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text_.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	text_.add_theme_font_size_override("font_size",15)
	text_.add_theme_color_override("font_color",Color("#E8E0F1"))
	button.add_child(text_)
	text_.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	text_.offset_top = -19
	text_.offset_bottom = -2
	return button

func _style_tile(button: Button, active: bool) -> void:
	var normal := ADVENTURE.box(Color("#2C2239") if active else Color("#191922"), Color("#F6D397") if active else Color("#58466F"), 1, 6)
	normal.set_border_width_all(2 if active else 1)
	button.add_theme_stylebox_override("normal",normal)
	var focus := ADVENTURE.box(Color("#322947"), ADVENTURE.BLUE,1,6)
	focus.set_border_width_all(3)
	var ring := focus.duplicate() as StyleBoxFlat
	ring.draw_center = false
	button.add_theme_stylebox_override("focus",ring)
	button.add_theme_stylebox_override("hover",focus)
	button.add_theme_stylebox_override("pressed",focus)

func _cancel_flip() -> void:
	if flip_tween and flip_tween.is_valid():
		flip_tween.kill()
	flip_tween = null
	preview.scale = Vector2.ONE

func _select(index: int) -> void:
	if index < 0 or index >= cards.size():
		return
	_cancel_flip()
	selected_index = index
	showing_back = false
	_update_preview()

func _show_dedicated_back() -> void:
	_cancel_flip()
	showing_back = true
	_update_preview()

func _update_preview() -> void:
	for i in card_buttons.size():
		_style_tile(card_buttons[i],i == selected_index and not showing_back)
	_style_tile(back_button,showing_back)
	var selected := cards[selected_index]
	var art: Texture2D = _texture(back_path if showing_back else selected.face)
	caption.text = "Shared back" if showing_back else str(selected.title)
	preview.texture = art
	flip_button.text = "Return to face" if showing_back else "Turn over"
	flip_button.disabled = not _has_texture(selected.face) or not _has_texture(back_path)
	status.text = ("All cards use this reverse." if showing_back else "Face %d of %d" % [selected_index+1,cards.size()]) if art else "Artwork unavailable"

func _flip() -> void:
	if flip_button.disabled or (flip_tween and flip_tween.is_running()):
		return
	preview.pivot_offset = preview.size * 0.5
	flip_tween = create_tween()
	flip_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	flip_tween.tween_property(preview,"scale:x",0.01,HALF_FLIP).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	flip_tween.tween_callback(func(): showing_back = not showing_back; _update_preview())
	flip_tween.tween_property(preview,"scale:x",1.0,HALF_FLIP).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

