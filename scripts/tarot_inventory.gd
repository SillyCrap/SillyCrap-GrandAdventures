extends VBoxContainer
## Read-only Tarot shelf embedded directly at the top of a player's inventory.
## Five recyclable physical card slots expose all current faces, in deck order.
## This UI never grants keys or changes progression. Each seat owns its own
## selected index, obtained IDs, reveal permission and visual tween.
signal selection_updated

const ADVENTURE := preload("res://scripts/pause_adventure.gd")
const DECK_SCRIPT := "res://assets/ui/tarot/deck.gd"
const DECK_JSON := "res://assets/ui/tarot/cards.json"
const HALF_FLIP := 0.09
const SHUFFLE_TIME := 0.16
const VISIBLE_SLOTS := 5
const CENTER_SLOT := 2
const CARD_SIZE := Vector2(108,144)
const ART_SIZE := Vector2(100,128)
const INNER_STEP := 86.0
const OUTER_STEP := 50.0
const DRAW_ORDER := [0,4,1,3,2]
const HIT_ORDER := [2,3,1,4,0]

var selected_index := 0
var showing_back := false
var cards: Array[Dictionary] = []
var back_path: Variant
var back_thumb: Texture2D
var card_buttons: Array[Button] = []
var card_frames: Array[Control] = []
var card_images: Array[TextureRect] = []
var card_labels: Array[Label] = []
var back_button: Button
var flip_button: Button
var previous_button: Button
var next_button: Button
var preview: TextureRect
var caption: Label
var status: Label
var shelf: Control
var shelf_stage: Control
var primary_card: Button
var holo: ColorRect
var edge_fade: ColorRect
var shuffle_tween: Tween
var flip_tween: Tween
var _build_complete := false
var obtained_ids: Array = []
var preview_cheat := false
static var _locked_texture: Texture2D
static var _holo_shader: Shader
static var _edge_shader: Shader
var touch_index := -1
var touch_origin := Vector2.ZERO
var touch_anchor := Vector2.ZERO
var touch_last := Vector2.ZERO
var touch_slot := -1
var touch_dragged := false
var _ignore_emulated_until := 0
var _ignore_tap_until := 0
var _breath_clock := 0.0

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
	visibility_changed.connect(_visibility_changed)
	name = "TarotAlbum"
	custom_minimum_size.x = 570.0
	add_theme_constant_override("separation",4)
	if data.is_empty():
		data = _read_catalog()
	back_path = data.get("back")
	back_thumb = _texture(data.get("back_thumb",data.get("back")))
	for row: Variant in data.get("cards", []):
		if not row is Dictionary or not row.has("id"):
			continue
		cards.append({"id":row["id"],"title":str(row.get("title","Card %s" % row["id"])), "face":row.get("face"), "thumb":row.get("thumb",row.get("face"))})
	var heading := HBoxContainer.new()
	add_child(heading)
	var section := ADVENTURE.section("TAROT CARDS", ADVENTURE.VIOLET)
	section.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(section)
	status = ADVENTURE.note("", 17, ADVENTURE.DIM)
	status.autowrap_mode = TextServer.AUTOWRAP_OFF
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	heading.add_child(status)
	if cards.is_empty():
		add_child(ADVENTURE.note("Deck artwork unavailable.",18,ADVENTURE.VIOLET))
		return

	var center := CenterContainer.new()
	add_child(center)
	shelf_stage = Control.new()
	shelf_stage.name = "TarotShelfStage"
	var shelf_width:=CARD_SIZE.x+2.0*(INNER_STEP+OUTER_STEP)
	shelf_stage.custom_minimum_size = Vector2(shelf_width+8.0,CARD_SIZE.y+8.0)
	shelf_stage.clip_contents = true
	center.add_child(shelf_stage)
	shelf = Control.new()
	shelf.name = "TarotShelf"
	shelf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shelf_stage.add_child(shelf)
	shelf.position = Vector2(4,4)
	shelf.size=Vector2(shelf_width,CARD_SIZE.y)
	card_buttons.resize(VISIBLE_SLOTS)
	card_frames.resize(VISIBLE_SLOTS)
	card_images.resize(VISIBLE_SLOTS)
	card_labels.resize(VISIBLE_SLOTS)
	# Draw far cards first. The adjacent cards partially cover them, and
	# the selected center is added last (foreground, also GUI hit priority).
	for i: int in DRAW_ORDER:
		var button: Button = menu.call("_button","",shelf,_choose_slot.bind(i))
		button.name = "TarotShelfCard%d" % i
		button.custom_minimum_size = CARD_SIZE
		button.size=CARD_SIZE
		button.position=Vector2(_slot_x(i),0.0)
		button.focus_mode = Control.FOCUS_ALL if i == CENTER_SLOT else Control.FOCUS_NONE
		button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		# The outer button handles pointer and seat-specific selection, while
		# the uniform card frame is what visibly turns over.
		button.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
		button.add_theme_stylebox_override("hover",StyleBoxEmpty.new())
		button.add_theme_stylebox_override("pressed",StyleBoxEmpty.new())
		var focus := ADVENTURE.box(Color.TRANSPARENT,ADVENTURE.BLUE,1,8)
		focus.set_border_width_all(3)
		button.add_theme_stylebox_override("focus",focus)
		card_buttons[i]=button
		var frame := Panel.new()
		frame.name = "PhysicalCard"
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(frame)
		frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		frame.resized.connect(func(): frame.pivot_offset=frame.size*0.5)
		var skin := ADVENTURE.box(Color("#191726"),Color("#56466F"),1,7)
		skin.set_border_width_all(2 if i == CENTER_SLOT else 1)
		if i == CENTER_SLOT:
			skin.border_color=Color("#BD94FF")
			skin.shadow_color=Color(0.58,0.33,1.0,0.50)
			skin.shadow_size=4
		frame.add_theme_stylebox_override("panel",skin)
		card_frames[i]=frame
		var art := TextureRect.new()
		art.name = "CardArtwork"
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(art)
		art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		art.offset_left = 4
		art.offset_right = -4
		art.offset_top = 4
		art.offset_bottom = -12
		card_images[i]=art
		var number := Label.new()
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if i==0 else (HORIZONTAL_ALIGNMENT_RIGHT if i==4 else HORIZONTAL_ALIGNMENT_CENTER)
		number.add_theme_font_size_override("font_size",15)
		number.add_theme_color_override("font_color",Color("#E8E0F1"))
		number.mouse_filter=Control.MOUSE_FILTER_IGNORE
		frame.add_child(number)
		number.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		number.offset_top=-18
		number.offset_bottom=-2
		number.offset_left=8
		number.offset_right=-8
		card_labels[i]=number
		if i == CENTER_SLOT:
			primary_card=button
			preview=art
			holo=_hologram(frame)
			primary_card.gui_input.connect(_card_input)
	edge_fade=_edge_vignette(shelf_stage)
	var actions := HBoxContainer.new()
	actions.alignment=BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation",5)
	add_child(actions)
	previous_button = _small_button(menu,actions,"‹ Prev",cycle.bind(-1),96.0)
	previous_button.name="TarotPrevious"
	flip_button = _small_button(menu,actions,"Turn over",_flip,132.0)
	flip_button.name="TarotFlip"
	back_button = _small_button(menu,actions,"Deck back",_show_dedicated_back,132.0)
	back_button.name="TarotSharedBack"
	next_button = _small_button(menu,actions,"Next ›",cycle.bind(1),96.0)
	next_button.name="TarotNext"
	caption=ADVENTURE.note("",18,ADVENTURE.HONEY)
	caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	add_child(caption)
	_update_preview()
	set_process(is_visible_in_tree())

func _visibility_changed() -> void:
	var shown:=is_visible_in_tree()
	set_process(shown)
	if not shown:
		cancel_pointer()
		_breath_clock=0.0
		if card_frames.size()>CENTER_SLOT and is_instance_valid(card_frames[CENTER_SLOT]):
			card_frames[CENTER_SLOT].position.y=0.0

func _process(delta: float) -> void:
	if not is_visible_in_tree() or card_frames.size()<=CENTER_SLOT: return
	var frame:=card_frames[CENTER_SLOT]
	if not is_instance_valid(frame): return
	# The selected visual breathes by just over a pixel. Its Button and
	# overlap hit targets never move. Yield fully to flip and shuffle.
	if (flip_tween and flip_tween.is_running()) or (shuffle_tween and shuffle_tween.is_running()):
		frame.position.y=0.0
		return
	_breath_clock=fmod(_breath_clock+delta,TAU/1.8)
	frame.position.y=sin(_breath_clock*1.8)*1.2

func _slot_x(i: int) -> float:
	match i:
		0: return 0.0
		1: return OUTER_STEP
		2: return OUTER_STEP+INNER_STEP
		3: return OUTER_STEP+2.0*INNER_STEP
		4: return 2.0*(OUTER_STEP+INNER_STEP)
	return 0.0

func _small_button(menu: Node, parent: Control, label: String, action: Callable, width: float) -> Button:
	var b: Button=menu.call("_button",label,parent,action)
	b.custom_minimum_size=Vector2(width,36)
	b.add_theme_font_size_override("font_size",18)
	ADVENTURE.button_style(b,ADVENTURE.VIOLET,true)
	b.alignment=HORIZONTAL_ALIGNMENT_CENTER
	return b

func _edge_vignette(stage: Control) -> ColorRect:
	if _edge_shader == null:
		_edge_shader=Shader.new()
		_edge_shader.code="""shader_type canvas_item;
render_mode unshaded;
void fragment() {
	float distance_to_edge=min(UV.x,1.0-UV.x);
	float fade=1.0-smoothstep(0.0,0.19,distance_to_edge);
	// Leave card numbers brighter than the faded outer illustration.
	float label_protection=1.0-0.50*smoothstep(0.86,1.0,UV.y);
	float vertical_feather=smoothstep(0.0,0.055,UV.y)*smoothstep(0.0,0.055,1.0-UV.y);
	COLOR=vec4(0.035,0.055,0.075,fade*label_protection*vertical_feather*0.68);
}"""
	var vignette:=ColorRect.new()
	vignette.name="TarotEdgeFade"
	vignette.mouse_filter=Control.MOUSE_FILTER_IGNORE
	vignette.focus_mode=Control.FOCUS_NONE
	var material:=ShaderMaterial.new()
	material.shader=_edge_shader
	vignette.material=material
	stage.add_child(vignette)
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return vignette

func _hologram(frame: Control) -> ColorRect:
	if _holo_shader == null:
		_holo_shader=Shader.new()
		_holo_shader.code="""shader_type canvas_item;
render_mode unshaded;
void fragment() {
	vec2 p=abs(UV-.5);
	float edge=smoothstep(.45,.49,max(p.x,p.y));
	float wave=pow(max(0.0,1.0-abs(fract(UV.x+UV.y-TIME*.20)-.5)*5.0),3.0);
	vec3 violet=mix(vec3(.35,.85,1.0),vec3(.82,.37,1.0),.5+.5*sin((UV.y+TIME*.12)*6.283));
	COLOR=vec4(violet,edge*.34+wave*.075);
}"""
	var sheen:=ColorRect.new()
	sheen.name="TarotHologram"
	sheen.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var material:=ShaderMaterial.new()
	material.shader=_holo_shader
	sheen.material=material
	frame.add_child(sheen)
	sheen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return sheen

func is_card_control(control: Control) -> bool:
	return control == primary_card

func _card_input(event: InputEvent) -> void:
	if event.is_echo(): return
	if event.is_action_pressed("ui_left"):
		cycle(-1)
		primary_card.accept_event()
	elif event.is_action_pressed("ui_right"):
		cycle(1)
		primary_card.accept_event()

func _choose_slot(i: int) -> void:
	# Suppress a release generated by mobile mouse emulation after our swipe.
	if Time.get_ticks_msec() < _ignore_tap_until:
		return
	_activate_slot(i)

func _activate_slot(i: int) -> void:
	if i == CENTER_SLOT:
		_flip()
	else:
		cycle(i-CENTER_SLOT)

func _slot_at(point: Vector2) -> int:
	# Same front-to-back priority as GUI drawing, so a covered portion
	# is never treated as an invisible click target for the card behind.
	for i: int in HIT_ORDER:
		if card_buttons[i].get_global_rect().has_point(point):
			return i
	return -1

func cancel_pointer() -> void:
	touch_index=-1
	touch_slot=-1
	touch_dragged=false
	_ignore_emulated_until=0
	_ignore_tap_until=0

func handle_pointer(event: InputEvent) -> bool:
	# PauseMenu invokes this after the modal page-turn guard. No global
	# pointer handler can consume gestures belonging to another seat.
	if not is_visible_in_tree() or not is_instance_valid(shelf_stage):
		return false
	var rect:=shelf_stage.get_global_rect()
	var threshold:=maxf(18.0,rect.size.x*.055)
	if event is InputEventMouseButton:
		if event.device==InputEvent.DEVICE_ID_EMULATION and ((touch_index>=0 and (rect.has_point(event.position) or event.position.distance_to(touch_last)<threshold*2.0)) or (Time.get_ticks_msec()<_ignore_emulated_until and event.position.distance_to(touch_last)<threshold*2.0)):
			return true
		if event.pressed and rect.has_point(event.position):
			if event.button_index==MOUSE_BUTTON_WHEEL_LEFT:
				cycle(-1)
				return true
			if event.button_index==MOUSE_BUTTON_WHEEL_RIGHT:
				cycle(1)
				return true
		return false
	if event is InputEventScreenTouch:
		if event.pressed:
			if touch_index>=0 or not rect.has_point(event.position):
				return false
			touch_index=event.index
			touch_origin=event.position
			touch_anchor=event.position
			touch_last=event.position
			touch_slot=_slot_at(event.position)
			touch_dragged=false
			return true
		if event.index!=touch_index: return false
		touch_last=event.position
		var tap: bool=not touch_dragged and not event.canceled and event.position.distance_to(touch_origin)<threshold and touch_slot>=0 and touch_slot==_slot_at(event.position)
		_ignore_emulated_until=Time.get_ticks_msec()+180
		_ignore_tap_until=_ignore_emulated_until
		var slot:=touch_slot
		touch_index=-1
		touch_slot=-1
		if tap: _activate_slot(slot)
		return true
	if event is InputEventScreenDrag and event.index==touch_index:
		touch_last=event.position
		var delta: Vector2=event.position-touch_anchor
		if absf(delta.x)>=threshold and absf(delta.x)>absf(delta.y):
			touch_dragged=true
			var steps:=maxi(1,floori(absf(delta.x)/threshold))
			cycle(-int(signf(delta.x))*steps)
			touch_anchor=event.position
		elif event.position.distance_to(touch_origin)>=threshold:
			touch_dragged=true
		return true
	return false

func _cancel_flip() -> void:
	if flip_tween and flip_tween.is_valid(): flip_tween.kill()
	flip_tween=null
	card_frames[CENTER_SLOT].scale=Vector2.ONE
	card_frames[CENTER_SLOT].position.y=0.0

func _cancel_shuffle() -> void:
	if shuffle_tween and shuffle_tween.is_valid(): shuffle_tween.kill()
	shuffle_tween=null
	_finish_shuffle()

func _finish_shuffle() -> void:
	shelf.position=Vector2(4,4)
	card_frames[CENTER_SLOT].rotation=0.0
	card_frames[CENTER_SLOT].scale=Vector2.ONE
	card_frames[CENTER_SLOT].position.y=0.0
	shuffle_tween=null

func _select(index: int, direction: int = 0) -> void:
	if index<0 or index>=cards.size(): return
	_cancel_flip()
	_cancel_shuffle()
	var old_index:=selected_index
	var was_back:=showing_back
	selected_index=index
	showing_back=false
	_update_preview()
	if old_index!=index or was_back:
		_shuffle(direction if direction!=0 else (1 if index>=old_index else -1))

func cycle(direction: int) -> void:
	if cards.is_empty() or direction==0: return
	_select(posmod(selected_index+direction,cards.size()),direction)

func _shuffle(direction: int) -> void:
	# Use a brief physical lateral shift plus card tilt, not hidden content
	# delays. Only the selected/adjacent visual slots exist at any time.
	var sign_:=float(signi(direction))
	var center:=card_frames[CENTER_SLOT]
	center.pivot_offset=center.size*.5
	shelf.position.x=4.0+sign_*26.0
	center.rotation=sign_*.055
	center.scale=Vector2(.95,.95)
	shuffle_tween=create_tween()
	shuffle_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	shuffle_tween.set_parallel(true)
	shuffle_tween.tween_property(shelf,"position:x",4.0,SHUFFLE_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	shuffle_tween.tween_property(center,"rotation",0.0,SHUFFLE_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	shuffle_tween.tween_property(center,"scale",Vector2.ONE,SHUFFLE_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	shuffle_tween.chain().tween_callback(_finish_shuffle)

func _show_dedicated_back() -> void:
	if not showing_back: _flip()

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
	if obtained_ids == owned_ids and preview_cheat == developer_preview: return
	obtained_ids=owned_ids.duplicate()
	preview_cheat=developer_preview
	if not _build_complete or cards.is_empty(): return
	_cancel_flip()
	_cancel_shuffle()
	_update_preview()

func _update_preview() -> void:
	var owned:=0
	for card in cards:
		if obtained_ids.has(card.id): owned+=1
	status.text="%d / %d earned"%[owned,cards.size()]
	if preview_cheat: status.text+="  •  DEV"
	for i in VISIBLE_SLOTS:
		var index:=posmod(selected_index+i-CENTER_SLOT,cards.size())
		var item:=cards[index]
		var revealed:=_is_revealed(index)
		var is_back:=showing_back and i==CENTER_SLOT
		var visual: Texture2D = _texture(back_path) if is_back else (_texture(item.face if i==CENTER_SLOT else item.thumb) if revealed else _lock_art())
		card_images[i].texture=visual
		if i!=CENTER_SLOT:
			# Inactive cards use a restrained, static iridescent frame. The
			# selected card alone pays for the animated hologram shader.
			var skin:=card_frames[i].get_theme_stylebox("panel") as StyleBoxFlat
			skin.border_color=Color("#7589B5") if revealed else Color("#555E7D")
			skin.shadow_color=Color(0.32,0.52,0.9,0.22)
			skin.shadow_size=2 if revealed else 0
		card_labels[i].text="Back" if is_back else str(item.id)
		var desc: String="Shared back" if is_back else (str(item.title) if revealed else "Card %s • Locked"%item.id)
		card_buttons[i].tooltip_text=desc
		card_buttons[i].set_meta("deck_label",desc)
		if i==CENTER_SLOT:
			caption.text=desc + ("  •  Earn through Medusa’s quests" if not revealed and not is_back else "")
	flip_button.text="Return to face" if showing_back else "Turn over"
	back_button.disabled=showing_back or not _has_texture(back_path)
	flip_button.disabled=not _has_texture(back_path) or (_is_revealed(selected_index) and not _has_texture(cards[selected_index].face))
	holo.visible=true
	selection_updated.emit()

func selected_card_id() -> int:
	return int(cards[selected_index].id) if not cards.is_empty() else 0

func _flip() -> void:
	if flip_button.disabled or (flip_tween and flip_tween.is_running()): return
	_cancel_shuffle()
	var center:=card_frames[CENTER_SLOT]
	center.pivot_offset=center.size*.5
	flip_tween=create_tween()
	flip_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	flip_tween.tween_property(center,"scale:x",0.01,HALF_FLIP).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	flip_tween.tween_callback(func(): showing_back=not showing_back; _update_preview())
	flip_tween.tween_property(center,"scale:x",1.0,HALF_FLIP).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

