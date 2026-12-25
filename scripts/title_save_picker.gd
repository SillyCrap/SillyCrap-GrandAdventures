extends Control
## Modal name entry and explicit save selection. Selecting a file never
## writes it; creation reserves a new profile. Deletion has its own confirmation.
const MASCOT := preload("res://scripts/title_menu_mascot.gd")

signal dismissed
signal chosen(id: String, fresh: bool)

var _shade: ColorRect
var _stack: VBoxContainer
var _scroll: ScrollContainer
var _rows: VBoxContainer
var _name_box: LineEdit
var _status: Label
var _editing_id := ""
var _deleting_id := ""
var _choices: Array[Control] = []


func _ready() -> void:
	name = "TitleSavePicker"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = _trail_save_theme()
	_shade = ColorRect.new()
	_shade.color = Color(.039,.038,.035,.61)
	add_child(_shade)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var margin := MarginContainer.new()
	panel.add_child(margin)
	for side in ["top","bottom","left","right"]:
		margin.add_theme_constant_override("margin_" + side,16)
	_stack = VBoxContainer.new()
	_stack.add_theme_constant_override("separation",10)
	margin.add_child(_stack)
	add_child(MASCOT.new().setup(_stack,true))
	hide()


func _trail_save_theme() -> Theme:
	var t := UiTheme.make()
	var frame := StyleBoxFlat.new()
	frame.bg_color=Color("#28231d")
	frame.border_color=Color("#ae8152")
	frame.set_border_width_all(1)
	frame.set_corner_radius_all(11)
	frame.shadow_color=Color(0,0,0,.40)
	frame.shadow_size=15
	t.set_stylebox("panel","PanelContainer",frame)
	for state in ["normal","hover","focus","pressed","disabled"]:
		var row := StyleBoxFlat.new()
		row.bg_color=Color("#473728") if state in ["hover","focus","pressed"] else Color("#302923")
		row.border_color=Color("#ecc28b") if state=="focus" else Color("#725637")
		row.border_width_left=2 if state=="focus" else 1
		row.border_width_bottom=1
		row.corner_radius_top_right=7
		row.corner_radius_bottom_right=7
		row.content_margin_left=12
		row.content_margin_right=42
		t.set_stylebox(state,"Button",row)
		if state in ["normal","focus"]:
			t.set_stylebox(state,"LineEdit",row)
	return t


func open_new() -> void:
	_reset("NAME YOUR ADVENTURE")
	var names := SaveGame.list_slots()
	var label := Label.new()
	label.text = "This creates a new save. Your other adventures stay put."
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = _width()
	_stack.add_child(label)
	var n := names.size() + 1
	var taken := names.map(func(row): return str(row.get("name","")).to_lower())
	while taken.has(("Adventure %d" % n).to_lower()):
		n += 1
	_name_editor("Adventure %d" % n,_create)
	_button("Begin Adventure", _stack, _create)
	_button("Cancel", _stack, dismiss)
	show()
	_focus_if_current.call_deferred(weakref(_name_box))


func open_load() -> void:
	_reset("LOAD GAME")
	var rows := SaveGame.list_slots()
	if rows.is_empty():
		_status.text = "No saved adventures yet."
	else:
		_scroll = ScrollContainer.new()
		_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		_scroll.follow_focus = true
		_scroll.custom_minimum_size = Vector2(_width(), minf(260, maxf(58,get_viewport_rect().size.y * .37)))
		_stack.add_child(_scroll)
		_rows = VBoxContainer.new()
		_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_scroll.add_child(_rows)
		for row in rows:
			var data: Dictionary = row
			var id := str(data["id"])
			var fresh := not bool(data.get("has_save",false))
			var unavailable := fresh and id == "legacy"
			var suffix := "  ·  Unreadable" if unavailable else ("  ·  New" if fresh else "")
			# Stack a full-width, selectable save name above compact actions.
			# Long names remain readable, and narrow/mobile title screens fit.
			var record := VBoxContainer.new()
			record.add_theme_constant_override("separation",4)
			_rows.add_child(record)
			var entry := _button(str(data["name"]) + suffix,record,func(): _choose(id,fresh))
			entry.tooltip_text = str(data["name"]) + suffix
			entry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			entry.custom_minimum_size.x = 0
			if unavailable:
				entry.disabled = true
				_choices.erase(entry)
			var actions := HBoxContainer.new()
			actions.add_theme_constant_override("separation",8)
			record.add_child(actions)
			if id != "legacy":
				_small_button("Rename",actions,_open_rename.bind(id,str(data["name"])))
			_small_button("Delete",actions,_open_delete.bind(id,str(data["name"])))
	_button("Back", _stack, dismiss)
	show()
	_focus_if_current.call_deferred(weakref(_choices[0]))


func _focus_if_current(target_ref: WeakRef) -> void:
	var target:=target_ref.get_ref() as Control
	if visible and is_instance_valid(target) and _choices.has(target) and target.is_inside_tree() and target.is_visible_in_tree():
		target.grab_focus()


func _open_rename(id: String, current: String) -> void:
	_reset("RENAME ADVENTURE")
	_editing_id = id
	_name_editor(current,_rename)
	_button("Save Name",_stack,_rename)
	_button("Back to Saves",_stack,open_load)
	show()
	_focus_if_current.call_deferred(weakref(_name_box))


func _open_delete(id: String, current: String) -> void:
	_reset("DELETE ADVENTURE?")
	_deleting_id = id
	_status.text = "Permanently delete “%s” and all progress in it? Other adventures will be unchanged." % current
	# No destructive default. A second Accept without changing focus cancels.
	var cancel := _button("Cancel",_stack,open_load)
	_button("Delete Permanently",_stack,_delete)
	show()
	cancel.grab_focus()


func _delete() -> void:
	if not visible or _deleting_id.is_empty():
		return
	var result := SaveGame.delete_slot(_deleting_id)
	if result.has("error"):
		_status.text = str(result["error"])
	else:
		open_load()
		_status.text = "Adventure deleted." if SaveGame.list_slots().size() > 0 else "Adventure deleted. No saved adventures remain."


func _name_editor(initial: String, submit: Callable) -> void:
	_name_box = LineEdit.new()
	_name_box.name = "AdventureName"
	_name_box.max_length = 32
	_name_box.placeholder_text = "Adventure name"
	_name_box.text = initial
	_name_box.select_all_on_focus = true
	_name_box.custom_minimum_size.y = 48
	_stack.add_child(_name_box)
	_choices.append(_name_box)
	_name_box.text_submitted.connect(func(_text): submit.call())


func _rename() -> void:
	if not visible or not is_instance_valid(_name_box):
		return
	var result := SaveGame.rename_slot(_editing_id,_name_box.text)
	if result.has("error"):
		_status.text = str(result["error"])
	else:
		open_load()


func _reset(heading: String) -> void:
	for child in _stack.get_children():
		_stack.remove_child(child)
		child.queue_free()
	_choices.clear()
	_name_box = null
	_editing_id = ""
	_deleting_id = ""
	var title := Label.new()
	title.text = heading
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.custom_minimum_size.x = _width()
	title.add_theme_font_size_override("font_size",30)
	title.add_theme_color_override("font_color",Color("#f0cca0"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stack.add_child(title)
	_status = Label.new()
	_status.custom_minimum_size.x = _width()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stack.add_child(_status)


func _width() -> float:
	return clampf(get_viewport_rect().size.x - 80.0,235.0,420.0)


func _button(text: String, parent: Control, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.custom_minimum_size = Vector2(_width(),46.0)
	button.pressed.connect(callback)
	parent.add_child(button)
	_choices.append(button)
	return button


func _small_button(text: String, parent: Control, callback: Callable) -> Button:
	var button := _button(text,parent,callback)
	button.custom_minimum_size = Vector2(0,42)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size",20)
	for state in ["normal","hover","focus","pressed","disabled"]:
		var compact := theme.get_stylebox(state,"Button").duplicate() as StyleBoxFlat
		compact.content_margin_left = 8
		compact.content_margin_right = 8
		button.add_theme_stylebox_override(state,compact)
	return button


func _create() -> void:
	if not visible or not is_instance_valid(_name_box):
		return
	var result := SaveGame.create_slot(_name_box.text)
	if result.has("error"):
		_status.text = str(result["error"])
		return
	_choose(str(result["id"]),true)


func _choose(id: String, fresh: bool) -> void:
	if visible:
		hide()
		chosen.emit(id,fresh)


func dismiss() -> void:
	if visible and not _deleting_id.is_empty():
		open_load() # B / Escape backs out of the confirmation, not the whole picker.
		return
	if visible:
		hide()
		dismissed.emit()


func navigate(step: int) -> void:
	if not _choices.is_empty():
		var index := _choices.find(get_viewport().gui_get_focus_owner())
		_choices[posmod(index+step,_choices.size())].grab_focus()


func activate_focused() -> void:
	var focus := get_viewport().gui_get_focus_owner()
	if focus is Button and _choices.has(focus) and not focus.disabled:
		focus.pressed.emit()
	elif focus == _name_box and is_instance_valid(_name_box):
		# A gamepad can accept the suggested name without a physical keyboard.
		if _editing_id.is_empty():
			_create()
		else:
			_rename()
