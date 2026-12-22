extends PanelContainer
## A playful, read-only corner roster. Never capture input or display in solo.
const COLORS := [Color("#ffd27a"),Color("#8ee4cf"),Color("#dda8ff"),Color("#8bcaff"),Color("#ffaab3")]
var _title: Label
var _chips: HBoxContainer
var _key := ""
var _count := 0
var _pop: Tween
var seat_text := ""
var _seats_by_actor: Dictionary = {}

func _ready() -> void:
	name="OnlinePresence"
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	grow_horizontal=Control.GROW_DIRECTION_BEGIN
	offset_top=48
	offset_right=-18
	var plate := StyleBoxFlat.new()
	plate.bg_color=Color(.072,.095,.107,.89)
	plate.border_color=Color("#81d9c8")
	plate.border_width_left=2
	plate.set_corner_radius_all(10)
	plate.content_margin_left=10
	plate.content_margin_right=10
	plate.content_margin_top=6
	plate.content_margin_bottom=7
	add_theme_stylebox_override("panel",plate)
	var rows := VBoxContainer.new()
	rows.mouse_filter=Control.MOUSE_FILTER_IGNORE
	rows.add_theme_constant_override("separation",3)
	add_child(rows)
	_title=Label.new()
	_title.add_theme_font_size_override("font_size",14)
	_title.add_theme_color_override("font_color",Color("#b5eee1"))
	_title.mouse_filter=Control.MOUSE_FILTER_IGNORE
	rows.add_child(_title)
	_chips=HBoxContainer.new()
	_chips.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_chips.add_theme_constant_override("separation",7)
	rows.add_child(_chips)
	hide()


func seat_for_actor(actor:String) -> int:
	return int(_seats_by_actor.get(actor,0))


func update_party(rows: Array, local_slot: int) -> void:
	var valid: Array=[]
	var actual: Dictionary = {}
	var repeated: Dictionary = {}
	var used_seats: Dictionary = {}
	var keys:=PackedStringArray()
	for row in rows.slice(0,5):
		if not row is Array or row.size()!=2 or not row[0] is int or not row[1] is String:
			continue
		var seat: int=row[0]
		if seat<1 or seat>5:
			continue
		var actor_id: String=row[1]
		var actor: String=actor_id.left(18)
		if not actor_id.is_empty() and actor_id.length()<=64:
			if actual.has(actor_id):
				repeated[actor_id]=true
			elif used_seats.has(seat):
				repeated[used_seats[seat]]=true
				repeated[actor_id]=true
			else:
				actual[actor_id]=seat
				used_seats[seat]=actor_id
		valid.append([seat,actor])
		keys.append("%d:%s" % [seat,actor])
	for ambiguous in repeated:
		actual.erase(ambiguous)
	_seats_by_actor = actual
	if valid.size()<2:
		if _pop and _pop.is_valid(): _pop.kill()
		scale=Vector2.ONE
		_count=0
		_key=""
		seat_text=""
		hide()
		return
	var key:= "|".join(keys)+"@"+str(local_slot)
	if key==_key:
		return
	_key=key
	var newcomer:=valid.size()>_count
	_count=valid.size()
	_title.text="●  ONLINE HERD  %d" % _count
	for old in _chips.get_children():
		_chips.remove_child(old)
		old.queue_free()
	var first: Array=valid.slice(0,2)
	if local_slot>2:
		for row in valid:
			if row[0]==local_slot:
				first[1]=row
				break
	var texts:=PackedStringArray()
	for row in first:
		var text := "P%d %s%s" % [row[0],row[1]," (you)" if row[0]==local_slot else ""]
		texts.append(text)
		_chip(text,COLORS[row[0]-1])
	if _count>2:
		_chip("+%d" % (_count-2),Color("#c8d4d1"))
	seat_text=" · ".join(texts)
	show()
	if newcomer and not DisplayServer.get_name()=="headless":
		if _pop and _pop.is_valid(): _pop.kill()
		pivot_offset=Vector2(size.x,0.0)
		scale=Vector2.ONE*.97
		_pop=create_tween()
		_pop.tween_property(self,"scale",Vector2.ONE*1.025,.105).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_pop.tween_property(self,"scale",Vector2.ONE,.145).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _chip(text: String, tint: Color) -> void:
	var badge := Label.new()
	badge.text=text
	badge.mouse_filter=Control.MOUSE_FILTER_IGNORE
	badge.add_theme_font_size_override("font_size",13)
	badge.add_theme_color_override("font_color",tint)
	var fill:=StyleBoxFlat.new()
	fill.bg_color=Color(tint.r*.22,tint.g*.22,tint.b*.22,.85)
	fill.set_corner_radius_all(6)
	fill.content_margin_left=5
	fill.content_margin_right=5
	fill.content_margin_top=2
	fill.content_margin_bottom=2
	badge.add_theme_stylebox_override("normal",fill)
	_chips.add_child(badge)
