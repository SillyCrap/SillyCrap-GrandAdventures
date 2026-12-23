extends VBoxContainer
## Read-only Tarot artwork album. The campaign has not granted any of these keys.
## The pause menu owns input routing, shell and page navigation; each instance
## has private visual selection/flip state and never touches Game or save data.
const ADVENTURE := preload("res://scripts/pause_adventure.gd")
const DECK_SCRIPT := "res://assets/ui/tarot/deck.gd"
const DECK_JSON := "res://assets/ui/tarot/cards.json"
const HALF_FLIP := 0.09
const SHUFFLE_TIME := 0.16

var selected_index := 0
var showing_back := false
var cards: Array[Dictionary] = []
var back_path: Variant
var back_thumb: Texture2D
var card_buttons: Array[Button] = []
var back_button: Button
var flip_button: Button
var preview: TextureRect
var outgoing: TextureRect
var shuffle_tween: Tween
var previous_button: Button
var next_button: Button
var caption: Label
var status: Label
var flip_tween: Tween
var _build_complete := false
var obtained_ids: Array = []
var preview_cheat := false
static var _locked_texture: Texture2D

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

func populate(menu: Node, data: Dictionary = {}, owned_ids: Array = [], developer_preview := false) -> void:
	if _build_complete:
		return
	_build_complete = true
	obtained_ids = owned_ids.duplicate()
	preview_cheat = developer_preview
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
		cards.append({"id":row["id"],"title":str(row.get("title","Card %s" % row["id"])), "face":row.get("face"), "thumb":row.get("thumb",row.get("face"))})
	add_child(ADVENTURE.note("Medusa’s deck • Earn cards through her quests to reveal their faces.", 18, ADVENTURE.DIM))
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
		var visible_face := _is_revealed(i)
		var b := _tile(menu,grid,str(item.id),str(item.title) if visible_face else "Card %s • Locked" % item.id,_texture(item.thumb) if visible_face else _lock_art(),_select.bind(i))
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
	var stage := Control.new()
	stage.custom_minimum_size = Vector2(196,300)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mount.add_child(stage)
	outgoing = _card_surface(stage,"TarotOutgoing")
	outgoing.hide()
	preview = _card_surface(stage,"TarotCardPreview")
	var cycle := HBoxContainer.new()
	cycle.add_theme_constant_override("separation", 4)
	details.add_child(cycle)
	previous_button = _small_button(menu,cycle,"‹ Prev",_cycle.bind(-1))
	previous_button.name = "TarotPrevious"
	previous_button.custom_minimum_size.x = 98
	next_button = _small_button(menu,cycle,"Next ›",_cycle.bind(1))
	next_button.name = "TarotNext"
	next_button.custom_minimum_size.x = 98
	flip_button = _small_button(menu,details,"Turn over",_flip)
	flip_button.name = "TarotFlip"
	status = ADVENTURE.note("", 16, ADVENTURE.DIM)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	details.add_child(status)
	_update_preview()

func _card_surface(stage: Control, surface_name: String) -> TextureRect:
	var surface := TextureRect.new()
	surface.name = surface_name
	surface.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	surface.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(surface)
	surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	surface.resized.connect(func(): surface.pivot_offset = surface.size * 0.5)
	return surface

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
	image.name = "CardArtwork"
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

func _cancel_shuffle() -> void:
	if shuffle_tween and shuffle_tween.is_valid():
		shuffle_tween.kill()
	shuffle_tween = null
	preview.position = Vector2.ZERO
	preview.rotation = 0.0
	preview.scale = Vector2.ONE
	outgoing.hide()
	outgoing.texture = null
	outgoing.position = Vector2.ZERO
	outgoing.rotation = 0.0
	outgoing.scale = Vector2.ONE
	outgoing.modulate = Color.WHITE

func _select(index: int, direction: int = 0) -> void:
	if index < 0 or index >= cards.size():
		return
	_cancel_flip()
	_cancel_shuffle()
	var old_art := preview.texture
	var old_index := selected_index
	var was_back := showing_back
	selected_index = index
	showing_back = false
	_update_preview()
	# The actual selected face and text take effect immediately. The flourish
	# never queues input and is cancelled cleanly by a subsequent selection.
	if index != old_index or was_back:
		var delta := direction if direction != 0 else (1 if index >= old_index else -1)
		_shuffle(old_art,delta)

func _cycle(direction: int) -> void:
	_select(posmod(selected_index+direction,cards.size()),direction)

func _shuffle(old_art: Texture2D, direction: int) -> void:
	if not old_art or not preview.texture:
		return
	preview.pivot_offset = preview.size*0.5
	outgoing.pivot_offset = outgoing.size*0.5
	outgoing.texture = old_art
	outgoing.show()
	preview.position.x = float(direction)*12.0
	preview.rotation = float(direction)*0.075
	preview.scale = Vector2(0.92,0.92)
	shuffle_tween = create_tween()
	shuffle_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	shuffle_tween.set_parallel(true)
	shuffle_tween.tween_property(preview,"position:x",0.0,SHUFFLE_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	shuffle_tween.tween_property(preview,"rotation",0.0,SHUFFLE_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	shuffle_tween.tween_property(preview,"scale",Vector2.ONE,SHUFFLE_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	shuffle_tween.tween_property(outgoing,"position:x",float(-direction)*23.0,SHUFFLE_TIME)
	shuffle_tween.tween_property(outgoing,"rotation",float(-direction)*0.12,SHUFFLE_TIME)
	shuffle_tween.tween_property(outgoing,"scale",Vector2(0.92,0.92),SHUFFLE_TIME)
	shuffle_tween.tween_property(outgoing,"modulate:a",0.0,SHUFFLE_TIME)
	shuffle_tween.chain().tween_callback(_finish_shuffle)

func _finish_shuffle() -> void:
	# Called by the running tween; do not cancel it from its callback.
	preview.position = Vector2.ZERO
	preview.rotation = 0.0
	preview.scale = Vector2.ONE
	outgoing.hide()
	outgoing.texture = null
	outgoing.position = Vector2.ZERO
	outgoing.rotation = 0.0
	outgoing.scale = Vector2.ONE
	outgoing.modulate = Color.WHITE
	shuffle_tween = null

func _show_dedicated_back() -> void:
	_cancel_flip()
	_cancel_shuffle()
	showing_back = true
	_update_preview()

static func _lock_art() -> Texture2D:
	if _locked_texture == null:
		# Generic UI-only grey card and padlock. No owner's face art or title
		# is embedded or exposed before the corresponding card is obtained.
		var shape := '<svg xmlns="http://www.w3.org/2000/svg" width="192" height="256" viewBox="0 0 192 256"><rect x="4" y="4" width="184" height="248" rx="10" fill="#30313A" stroke="#777985" stroke-width="3"/><rect x="15" y="15" width="162" height="226" rx="7" fill="none" stroke="#565863" stroke-width="2"/><path d="M43 22H22v21m127-21h21v21M22 213v21h21m127-21v21h-21" stroke="#858792" stroke-width="2" fill="none"/><path d="M74 122V104a22 22 0 0144 0v18" stroke="#9B9EA9" stroke-width="7" fill="none"/><rect x="62" y="119" width="68" height="55" rx="10" fill="#9B9EA9"/><circle cx="96" cy="139" r="7" fill="#30313A"/><path d="M96 144v13" stroke="#30313A" stroke-width="5"/></svg>'
		var img := Image.new()
		img.load_svg_from_string(shape)
		_locked_texture = ImageTexture.create_from_image(img)
	return _locked_texture

func _is_revealed(index: int) -> bool:
	return preview_cheat or obtained_ids.has(cards[index].id)

func set_access(owned_ids: Array, developer_preview: bool) -> void:
	if obtained_ids == owned_ids and preview_cheat == developer_preview:
		return
	obtained_ids = owned_ids.duplicate()
	preview_cheat = developer_preview
	if not _build_complete or cards.is_empty():
		return
	_cancel_flip()
	_cancel_shuffle()
	for i in card_buttons.size():
		var b := card_buttons[i]
		var item := cards[i]
		var shown := _is_revealed(i)
		var description := str(item.title) if shown else "Card %s • Locked" % item.id
		b.tooltip_text = description
		b.set_meta("deck_label",description)
		(b.get_node("CardArtwork") as TextureRect).texture = _texture(item.thumb) if shown else _lock_art()
	_update_preview()

func _update_preview() -> void:
	for i in card_buttons.size():
		_style_tile(card_buttons[i],i == selected_index and not showing_back)
	_style_tile(back_button,showing_back)
	var selected := cards[selected_index]
	var revealed := _is_revealed(selected_index)
	var art: Texture2D = _texture(back_path) if showing_back else (_texture(selected.face) if revealed else _lock_art())
	caption.text = "Shared back" if showing_back else (str(selected.title) if revealed else "Card %s • Locked" % selected.id)
	preview.texture = art
	flip_button.text = "Return to face" if showing_back else "Turn over"
	flip_button.disabled = (revealed and not _has_texture(selected.face)) or not _has_texture(back_path)
	if showing_back:
		status.text = "All cards use this reverse." if art else "Artwork unavailable"
	elif not revealed:
		status.text = "Earn this card through Medusa’s quests."
	elif art:
		status.text = ("Developer preview • " if preview_cheat and not obtained_ids.has(selected.id) else "") + "Face %d of %d" % [selected_index+1,cards.size()]
	else:
		status.text = "Artwork unavailable"

func _flip() -> void:
	if flip_button.disabled or (flip_tween and flip_tween.is_running()):
		return
	_cancel_shuffle()
	preview.pivot_offset = preview.size * 0.5
	flip_tween = create_tween()
	flip_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	flip_tween.tween_property(preview,"scale:x",0.01,HALF_FLIP).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	flip_tween.tween_callback(func(): showing_back = not showing_back; _update_preview())
	flip_tween.tween_property(preview,"scale:x",1.0,HALF_FLIP).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


