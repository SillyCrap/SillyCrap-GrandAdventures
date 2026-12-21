extends Control
## The actual SillyPad paper-doll pieces, at the authored pivots.
## Follows native GUI focus, never intercepts input or triggers a choice.
const GOAT := "res://assets/ui/loading_stiffles/stiffles_"
const LLAMA := "res://assets/ui/title_larry/larry_"
const STIFFLES := [
	["legs_back",Vector2(-12,241),Vector2(92,276)],
	["tail",Vector2(26,156),Vector2(72,215)],
	["body",Vector2(37,126),Vector2(149,218)],
	["legs_front",Vector2(189,233),Vector2(261,261)],
	["head",Vector2(103,-12),Vector2(244,189)],
	["bell",Vector2(119,61),Vector2(172,75)],
]
const LARRY := [
	["legs_back",Vector2(177,258),Vector2(200,312)],
	["tail",Vector2(-6,280),Vector2(55,318)],
	["scarf",Vector2(-12,125),Vector2(159,160)],
	["body",Vector2(-12,96),Vector2(154,239)],
	["legs_front",Vector2(208,89),Vector2(248,191)],
	["head",Vector2(110,-12),Vector2(222,130)],
]
const GOAT_SOUNDS := [preload("res://assets/ui/loading_stiffles/stiffles_tap.wav"),preload("res://assets/ui/loading_stiffles/stiffles_hey.wav"),preload("res://assets/ui/loading_stiffles/stiffles_happy.wav")]
const LLAMA_SOUNDS := [preload("res://assets/sounds/larry_tap.wav"),preload("res://assets/sounds/larry_hey.wav"),preload("res://assets/sounds/larry_happy.wav")]

var scope: Control
var _larry := false
var _doll := Node2D.new()
var _joints := {}
var _voice := AudioStreamPlayer.new()
var _prior: Control
var _pulse := 0.0
var _quiet := 0.0
var _clock := 0.0
var _notes := 0
var _active := true

func setup(focus_scope: Control, larry: bool) -> Control:
	name = "LarrySelectionMascot" if larry else "StifflesSelectionMascot"
	scope=focus_scope
	_larry=larry
	return self

func _ready() -> void:
	mouse_filter=MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	process_mode=Node.PROCESS_MODE_ALWAYS
	add_child(_doll)
	_doll.visible=false
	var prefix := LLAMA if _larry else GOAT
	var art_origin := Vector2(190,230) if _larry else Vector2(190,220)
	for row in (LARRY if _larry else STIFFLES):
		var part := str(row[0])
		var joint := Node2D.new()
		var sprite := Sprite2D.new()
		sprite.texture=load(prefix+part+".webp") as Texture2D
		sprite.centered=false
		sprite.position=row[1]-row[2]
		joint.add_child(sprite)
		var pivot: Vector2=row[2]
		if part=="bell":
			(_joints["head"] as Node2D).add_child(joint)
			joint.position=pivot-STIFFLES[4][2]
		else:
			_doll.add_child(joint)
			joint.position=pivot-art_origin
		_joints[part]=joint
	_voice.bus=&"Voice"
	_voice.volume_db=-18.0
	add_child(_voice)
	get_viewport().gui_focus_changed.connect(_focus_changed)

func set_active(value: bool) -> void:
	_active=value
	if not value:
		_doll.hide()
		_prior=null
		_pulse=0.0

func _process(dt: float) -> void:
	if not _active or not is_visible_in_tree() or not is_instance_valid(scope) or not scope.is_visible_in_tree():
		_doll.hide()
		_prior=null
		return
	var focus := get_viewport().gui_get_focus_owner()
	if not is_instance_valid(focus) or not focus.is_visible_in_tree() or not scope.is_ancestor_of(focus):
		_doll.hide()
		_prior=null
		return
	_clock+=dt
	_quiet=maxf(0.0,_quiet-dt)
	_focus_changed(focus)
	_doll.show()
	var rect := focus.get_global_rect()
	var scale_screen := get_global_transform().get_scale()
	var s := clampf(rect.size.y*.015,.36,.98)
	if not (focus is Button):
		s*=.72
	var pos := rect.get_center()
	pos.x=rect.end.x-24.0*s
	global_position=pos
	_doll.scale=Vector2(s*.135/scale_screen.x,s*.135/scale_screen.y)
	var beat := sin((.36-_pulse)*28.0)*(_pulse/.36)
	var flop := sin((.36-_pulse)*25.0-.4)*(_pulse/.36)
	_doll.rotation=beat*.16
	_doll.position.y=-absf(beat)*5.0
	(_joints["head"] as Node2D).rotation=beat*.25+sin(_clock*4.3)*.027
	(_joints["tail"] as Node2D).rotation=-flop*.32+sin(_clock*6.3)*.043
	(_joints["legs_front"] as Node2D).rotation=flop*.14
	(_joints["legs_back"] as Node2D).rotation=-flop*.14
	(_joints["scarf" if _larry else "bell"] as Node2D).rotation=-beat*(.31 if _larry else .46)
	_pulse=maxf(0.0,_pulse-dt)

func _focus_changed(focus: Control) -> void:
	if not _active or not is_visible_in_tree() or not is_instance_valid(scope) or not scope.is_visible_in_tree():
		return
	if not is_instance_valid(focus) or not focus.is_visible_in_tree() or not scope.is_ancestor_of(focus):
		return
	if focus!=_prior:
		if is_instance_valid(_prior):
			_pulse=.36
			if _quiet<=0.0:
				var clips := LLAMA_SOUNDS if _larry else GOAT_SOUNDS
				_voice.stream=clips[_notes%clips.size()]
				_voice.play()
				_notes+=1
				_quiet=.165
		_prior=focus
