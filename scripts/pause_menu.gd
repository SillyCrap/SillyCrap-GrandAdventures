extends CanvasLayer
class_name PauseMenu
## The pause menu (Start on a controller; Enter or a quick tap of Esc on the keyboard). The world stops
## while it's up. Resume, the wanted posters, settings, save, new game, back to the title, quit.
## Works with a controller (d-pad/stick + A/B), the keyboard (arrows, Enter, Esc) or the mouse.

signal closed

var main
var root_box: Control
var pages := {}
var page := ""
var poster: WantedPoster
var poster_i := 0
var poster_holder: Control
var toast: Label
var opened := 0


func setup(main_) -> PauseMenu:
	main = main_
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	name = "PauseMenu"
	root_box = Control.new()
	root_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root_box)
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.04, 0.09, 0.82)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_box.add_child(dim)
	pages.main = _main_page()
	pages.settings = _settings_page()
	pages.posters = _posters_page()
	for p in pages.values():
		root_box.add_child(p)
	toast = Label.new()
	toast.add_theme_font_size_override("font_size", 26)
	toast.add_theme_color_override("font_color", Color(1, 0.92, 0.7))
	toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toast.offset_top = -80
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root_box.add_child(toast)
	visible = false
	return self


func is_open() -> bool:
	return visible


var by_slot := 1                    # the player who opened it (their view is the one "Send my view" moves)

func open(slot := 1) -> void:
	if visible:
		return
	by_slot = slot
	opened += 1
	visible = true
	get_tree().paused = true
	toast.text = ""
	_show("main")
	_ui_sound("pop", -8.0, 0.8)


func close() -> void:
	if not visible:
		return
	visible = false
	get_tree().paused = false
	closed.emit()


func _show(which: String) -> void:
	page = which
	for k in pages:
		pages[k].visible = k == which
	match which:
		"main", "settings":
			if which == "main":
				_cast_label()
				_play_as_label()
			_first_focus(pages[which].get_node("List")).grab_focus.call_deferred()
		"posters": _poster(poster_i, 0)


func _first_focus(n: Node) -> Control:
	for c in n.get_children():
		if c is Control and (c as Control).focus_mode == Control.FOCUS_ALL:
			return c
		var inner := _first_focus(c)
		if inner:
			return inner
	return null


## A menu sound (not in the 3D world: the world's paused).
var ui_audio: AudioStreamPlayer
func _ui_sound(name_: String, db := -10.0, pitch := 1.0) -> void:
	var s = get_node_or_null("/root/Sfx")
	if s == null:
		return
	if ui_audio == null:
		ui_audio = AudioStreamPlayer.new()
		ui_audio.bus = "SFX"
		add_child(ui_audio)
	ui_audio.stream = s._pick(name_)
	ui_audio.volume_db = db
	ui_audio.pitch_scale = pitch
	ui_audio.play()


func _unhandled_input(e: InputEvent) -> void:
	if not visible:
		return
	if e.is_action_pressed("ui_cancel"):
		if page == "main":
			close()
		else:
			_show("main")
		get_viewport().set_input_as_handled()
	elif _is_start(e):
		close()
		get_viewport().set_input_as_handled()
	elif page == "posters":
		if e.is_action_pressed("ui_right"):
			_poster(poster_i + 1, 1); get_viewport().set_input_as_handled()
		elif e.is_action_pressed("ui_left"):
			_poster(poster_i - 1, -1); get_viewport().set_input_as_handled()


func _is_start(e: InputEvent) -> bool:
	for s in range(1, 6):
		if InputMap.has_action("p%d_start" % s) and e.is_action_pressed("p%d_start" % s) and not e.is_action_pressed("ui_accept"):
			return true
	return false


# ------------------------------------------------------------------ pages

func _panel(title: String) -> Control:
	var page_ := CenterContainer.new()
	page_.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var col := VBoxContainer.new()
	col.name = "List"
	col.add_theme_constant_override("separation", 10)
	col.custom_minimum_size = Vector2(420, 0)
	page_.add_child(col)
	var t := Label.new()
	t.text = title
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 56)
	t.add_theme_color_override("font_color", Color(1.0, 0.85, 0.45))
	t.add_theme_color_override("font_outline_color", Color(0.25, 0.08, 0.05))
	t.add_theme_constant_override("outline_size", 10)
	page_.set_meta("title", t)
	return page_


func _button(text: String, into: Control, f: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 30)
	b.custom_minimum_size = Vector2(420, 58)
	b.pressed.connect(f)
	b.focus_entered.connect(func(): if visible: _ui_sound("pop", -18.0, 1.6))
	into.add_child(b)
	return b


func _main_page() -> Control:
	var p := _panel("PAUSED")
	var col: VBoxContainer = p.get_node("List")
	col.add_child(p.get_meta("title"))
	_button("Resume", col, close)
	var pb := _button("Play as: Stiffles", col, func(): _play_as(1))
	pb.name = "PlayAsButton"
	pb.gui_input.connect(_play_as_input)
	_button("Wanted Posters", col, func(): _show("posters"))
	_button("Settings", col, func(): _show("settings"))
	var cb := _button("Send my view to my phone / Deck", col, _cast_toggle)
	cb.name = "CastButton"
	_button("Save Game", col, _save)
	_button("New Game", col, _new_game)
	_button("Back to Title", col, func(): close(); main.get_tree().reload_current_scene())
	if not OS.has_feature("web"):
		_button("Quit Game", col, func(): main.get_tree().quit())
	return p


func _cast_toggle() -> void:
	var pl = main.player(by_slot)
	if pl == null or main.cast == null:
		return
	var was: bool = main.cast.is_cast(by_slot)
	main.cast.toggle(pl)
	if main.cast.is_cast(by_slot) != was:
		close()
	else:
		toast.text = "Run SillyPad Bridge on this PC (and connect your phone / Deck) first."


## "Play as": press (or push right) for the next character nobody else is playing, left for the one before.
func _play_as(step: int) -> void:
	var pl = main.player(by_slot)
	if pl == null:
		return
	var d := Characters.next_free(pl.pet.char_name, main.taken(), step)
	if not d.is_empty() and main.play_as(pl, d.name):
		_ui_sound("select", -8.0, 1.1)
	_play_as_label()


func _play_as_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_right"):
		_play_as(1); get_viewport().set_input_as_handled()
	elif e.is_action_pressed("ui_left"):
		_play_as(-1); get_viewport().set_input_as_handled()


func _play_as_label() -> void:
	var b := pages.main.find_child("PlayAsButton", true, false) as Button
	var pl = main.player(by_slot)
	if b and pl:
		b.text = "◀  P%d plays as: %s  ▶" % [by_slot, pl.pet.char_name]


func _cast_label() -> void:
	var b := pages.main.find_child("CastButton", true, false) as Button
	if b and main.cast:
		b.text = ("Bring P%d's view back to the big screen" if main.cast.is_cast(by_slot) else "Send P%d's view to their phone / Deck") % by_slot


func _save() -> void:
	var ok := SaveGame.save(main)
	toast.text = "Saved! Your honey's safe." if ok else "Couldn't save, sorry."


func _new_game() -> void:
	SaveGame.wipe()
	close()
	main.get_tree().reload_current_scene()


func _settings_page() -> Control:
	var p := _panel("SETTINGS")
	var col: VBoxContainer = p.get_node("List")
	col.add_child(p.get_meta("title"))
	for e in [["Volume", "master"], ["Sound effects", "effects"], ["Voices", "voices"]]:
		var row := HBoxContainer.new()
		var l := Label.new(); l.text = e[0]; l.custom_minimum_size = Vector2(200, 0)
		l.add_theme_font_size_override("font_size", 26)
		row.add_child(l)
		var s := HSlider.new()
		s.min_value = 0.0; s.max_value = 1.0; s.step = 0.05
		s.custom_minimum_size = Vector2(240, 40)
		s.value = SaveGame.get_setting(e[1])
		var key: String = e[1]
		s.value_changed.connect(func(v): SaveGame.set_setting(key, v))
		row.add_child(s)
		col.add_child(row)
	for e in [["Narrator's voice", "narrator"], ["Controller rumble", "rumble"], ["Fullscreen", "fullscreen"]]:
		var c := CheckButton.new()
		c.text = e[0]
		c.add_theme_font_size_override("font_size", 26)
		c.button_pressed = SaveGame.get_setting(e[1])
		var key2: String = e[1]
		c.toggled.connect(func(on):
			SaveGame.set_setting(key2, on)
			if key2 == "narrator" and main.narrator:
				main.narrator.speak = on)
		col.add_child(c)
	_button("Back", col, func(): _show("main"))
	return p


func _posters_page() -> Control:
	var p := Control.new()
	p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	poster_holder = Control.new()
	poster_holder.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	p.add_child(poster_holder)
	var hint := Label.new()
	hint.text = "<  Left / Right: flip through the posters  >        B / Esc: back"
	hint.add_theme_font_size_override("font_size", 22)
	hint.add_theme_color_override("font_color", Color(1, 0.92, 0.75))
	hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hint.offset_top = -44
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(hint)
	for side in [-1, 1]:                                              # big arrows (for the mouse / touch)
		var b := Button.new()
		b.text = "<" if side < 0 else ">"
		b.add_theme_font_size_override("font_size", 48)
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT if side < 0 else Control.PRESET_CENTER_RIGHT)
		b.offset_left = 30 if side < 0 else -90
		b.offset_right = b.offset_left + 60
		var sd: int = side
		b.pressed.connect(func(): _poster(poster_i + sd, sd))
		p.add_child(b)
	return p


## Show poster [i] (sliding in from [dir]).
func _poster(i: int, dir: int) -> void:
	poster_i = posmod(i, WantedPoster.CAST.size())
	if poster:
		var old := poster
		var tw := old.create_tween()
		tw.tween_property(old, "position:x", old.position.x - dir * 900.0, 0.22)
		tw.tween_callback(old.queue_free)
	poster = WantedPoster.new().build(poster_i)
	poster_holder.add_child(poster)
	poster.position = Vector2(-220 + dir * 900.0, -320)
	var tw2 := poster.create_tween()
	tw2.tween_property(poster, "position:x", -220.0, 0.25 if dir != 0 else 0.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	poster.show_up()
	if dir != 0:
		_ui_sound("whoosh", -10.0, 1.4)
