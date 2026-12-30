extends Control
## Modal name entry and explicit save selection. Selecting a file never
## writes it; creation reserves a new profile. Deletion has its own confirmation.
const UI_FEEDBACK:=preload("res://scripts/ui_feedback.gd")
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
var _focus_rows: Array[Array] = []
var _center: CenterContainer
var _keyboard_base_px := 0
var _keyboard_shift := 0.0
var _keyboard_inset := 0.0


func _ready() -> void:
	name = "TitleSavePicker"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = _trail_save_theme()
	_shade = ColorRect.new()
	_shade.color = Color(.039,.038,.035,.61)
	add_child(_shade)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_center = CenterContainer.new()
	add_child(_center)
	_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	_center.add_child(panel)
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
	var entering:=not visible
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
	if entering:UI_FEEDBACK.play(self,"click")
	_focus_if_current.call_deferred(weakref(_name_box))


func open_load() -> void:
	var entering:=not visible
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
			# Keep actions beside their save, in the same directional focus row.
			var record := HBoxContainer.new()
			record.add_theme_constant_override("separation",6)
			_rows.add_child(record)
			var entry := _button(str(data["name"]) + suffix,record,func(): _choose(id,fresh))
			entry.tooltip_text = str(data["name"]) + suffix
			entry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			entry.custom_minimum_size.x = 0
			if unavailable:
				entry.disabled = true
				_choices.erase(entry)
			var rename: Button = null
			if id != "legacy":
				rename = _small_button("Rename",record,_open_rename.bind(id,str(data["name"])))
			var remove := _small_button("Delete",record,_open_delete.bind(id,str(data["name"])))
			_focus_rows.append([null if unavailable else entry,rename,remove])
	var back := _button("Back", _stack, dismiss)
	_focus_rows.append([back,null,null])
	_link_focus_rows()
	show()
	if entering:UI_FEEDBACK.play(self,"click")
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
	_focus_rows.clear()
	_keyboard_base_px = DisplayServer.window_get_size().y
	_keyboard_inset = 0.0
	_keyboard_shift = 0.0
	_center.offset_top = 0
	_center.offset_bottom = 0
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
	button.custom_minimum_size = Vector2(72,46)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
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
		UI_FEEDBACK.play(self,"click")
		hide()
		chosen.emit(id,fresh)


func dismiss() -> void:
	if visible and not _deleting_id.is_empty():
		open_load() # B / Escape backs out of the confirmation, not the whole picker.
		return
	if visible:
		UI_FEEDBACK.play(self,"click")
		hide()
		dismissed.emit()


func _direction_target(focus: Control, direction: Vector2i) -> Control:
	for row_index in _focus_rows.size():
		var row: Array = _focus_rows[row_index]
		var column := row.find(focus)
		if column < 0: continue
		if direction.x != 0:
			var next_col := column + direction.x
			while next_col >= 0 and next_col < row.size():
				if is_instance_valid(row[next_col]): return row[next_col]
				next_col += direction.x
			return focus
		var next_row := row_index + direction.y
		if next_row < 0 or next_row >= _focus_rows.size(): return focus
		var other: Array = _focus_rows[next_row]
		if is_instance_valid(other[column]): return other[column]
		for delta in range(1,other.size()):
			for next_col in [column-delta,column+delta]:
				if next_col >= 0 and next_col < other.size() and is_instance_valid(other[next_col]):
					return other[next_col]
		return focus
	return focus


func _link_focus_rows() -> void:
	for row in _focus_rows:
		for entry in row:
			if not is_instance_valid(entry): continue
			for pair in [["focus_neighbor_left",Vector2i.LEFT],["focus_neighbor_right",Vector2i.RIGHT],["focus_neighbor_top",Vector2i.UP],["focus_neighbor_bottom",Vector2i.DOWN]]:
				var target := _direction_target(entry,pair[1])
				if is_instance_valid(target): entry.set(pair[0],entry.get_path_to(target))


func navigate_direction(direction: Vector2i) -> void:
	if _choices.is_empty(): return
	var focus := get_viewport().gui_get_focus_owner()
	if not _choices.has(focus):
		_choices[0].grab_focus()
		return
	if not _focus_rows.is_empty():
		var target := _direction_target(focus,direction)
		if is_instance_valid(target): target.grab_focus()
	elif direction.y != 0:
		var index := _choices.find(focus)
		_choices[posmod(index+direction.y,_choices.size())].grab_focus()


func navigate(step: int) -> void:
	navigate_direction(Vector2i(0,step))


# The keyboard reports physical pixels. If the OS already shrinks the window,
# only the portion not accommodated by resizing is subtracted.
static func keyboard_inset(keyboard_px: int, base_px: int, window_px: int, canvas_height: float) -> float:
	if keyboard_px <= 0 or window_px <= 0: return 0.0
	var covered := maxi(0,keyboard_px-maxi(0,base_px-window_px))
	return clampf(float(covered)*canvas_height/float(window_px),0.0,maxf(0.0,canvas_height-56.0))


func _fit_keyboard(keyboard_px: int, window_px: int) -> void:
	if not is_instance_valid(_center): return
	var height := get_viewport_rect().size.y
	if keyboard_px <= 0:
		_keyboard_base_px = window_px
		_keyboard_shift = 0.0
		_keyboard_inset = 0.0
		_center.offset_top = 0
		_center.offset_bottom = 0
		return
	var inset := keyboard_inset(keyboard_px,_keyboard_base_px,window_px,height)
	if not is_equal_approx(inset,_keyboard_inset):
		_keyboard_inset = inset
		_keyboard_shift = 0.0
		_center.offset_bottom = -inset
		_center.offset_top = 0
		return # wait for the container's actual resized layout
	if not is_instance_valid(_name_box): return
	var allowed := height-inset-8.0
	var field_bottom := _name_box.get_global_rect().end.y
	# If the panel's minimum size exceeds the remaining area, shift it above
	# the keyboard anyway; the text field, not the panel centre, is the priority.
	var next_shift := maxf(0.0,_keyboard_shift+field_bottom-allowed)
	if not is_equal_approx(next_shift,_keyboard_shift):
		_keyboard_shift = next_shift
		_center.offset_top = -_keyboard_shift
		_center.offset_bottom = -inset-_keyboard_shift


func _process(_delta: float) -> void:
	if visible and (OS.has_feature("android") or OS.has_feature("ios")):
		_fit_keyboard(DisplayServer.virtual_keyboard_get_height() if is_instance_valid(_name_box) else 0,DisplayServer.window_get_size().y)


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
