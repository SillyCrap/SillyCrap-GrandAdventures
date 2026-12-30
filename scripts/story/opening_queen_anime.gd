extends Control
## Two restrained illustrated beats of the actual validated camera, not a
## second renderer, actor substitute or narrative/gameplay authority.
const INK := preload("res://scripts/story/opening_queen_anime.gdshader")
const RUSTLE := "res://assets/sfx/whoosh.ogg"
const MIN_SIZE := Vector2(320.0, 180.0)
var _source: SubViewport
var _image: TextureRect
var _material: ShaderMaterial
var _cue: AudioStreamPlayer
var _shot := -1
var _heard := false
var _kind := ""
var _strength := 0.0
var cues_played := 0

func setup(source: SubViewport) -> bool:
	if not is_instance_valid(source):return false
	_source=source
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	clip_contents=true
	_image=TextureRect.new()
	_image.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	_image.stretch_mode=TextureRect.STRETCH_SCALE
	_image.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	_image.texture=source.get_texture()
	_material=ShaderMaterial.new();_material.shader=INK
	_image.material=_material
	add_child(_image);_image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()
	return _image.texture!=null

## Derive the accent from existing shot semantics, not a new protocol or
## translated caption. First request and the silent hero response only.
static func kind_for(stage: String, rows: Array, index: int) -> String:
	if stage!="meet_queen" or index<0 or index>=rows.size():return ""
	var row: Array=rows[index]
	if row.size()<5:return ""
	if row[0]=="hero" and row[4]=="reaction" and row[2]=="" and row[3]=="":return "response"
	if row[0]=="presenter" and row[4]=="plea" and row[2]=="Queen Bee":
		for i in index:
			if rows[i].size()>=5 and rows[i][4]=="plea":return ""
		return "plea"
	return ""

## Deliberately short, with no pop or strobe. Preserve the entire voice and
## shot length, even with a longer recording or accessibility resize.
static func envelope(kind: String, age: float, duration: float) -> float:
	if kind not in ["plea","response"] or not is_finite(age) or not is_finite(duration) or age<0. or age>=duration:return 0.
	var end:=minf(duration-.08,1.24)
	if end<=.52 or age>=end:return 0.
	return smoothstep(.14,.39,age)*(1.0-smoothstep(end-.30,end,age))

func present(stage: String, rows: Array, index: int, age: float, duration: float, valid_lens: bool, unobscured: bool) -> void:
	if index!=_shot or stage!="meet_queen":
		_shot=index;_heard=false
		if is_instance_valid(_cue):_cue.stop()
	var kind:=kind_for(stage,rows,index)
	_kind=kind
	_strength=0.
	# A tiny seat or the fifth-seat PiP keeps the original unmodified frame.
	if not is_instance_valid(_source) or not is_instance_valid(_image) or not valid_lens or not unobscured or size.x<MIN_SIZE.x or size.y<MIN_SIZE.y or _source.size.x<MIN_SIZE.x or _source.size.y<MIN_SIZE.y:
		hide()
		if is_instance_valid(_cue):_cue.stop()
		return
	_strength=envelope(kind,age,duration)
	if _strength<=0.001:
		hide();return
	_material.set_shader_parameter("strength",_strength)
	_material.set_shader_parameter("warmth",.85 if kind=="plea" else .45)
	show()
	# One quiet native game whoosh, only during the already silent response
	# shot. Late guest packets expire instead of replaying it from zero.
	if kind=="response" and not _heard and age>=.30:
		_heard=true
		if age<=.48 and ResourceLoader.exists(RUSTLE):
			if not is_instance_valid(_cue):
				_cue=AudioStreamPlayer.new();_cue.name="PaperBreath"
				_cue.bus="SFX" if AudioServer.get_bus_index("SFX")>=0 else "Master"
				_cue.volume_db=-27.;_cue.pitch_scale=.91;add_child(_cue)
				_cue.stream=load(RUSTLE)
			if _cue.stream!=null:
				_cue.play();cues_played+=1

func clear() -> void:
	hide()
	if is_instance_valid(_cue):_cue.stop()

func _exit_tree() -> void:
	clear()
	if is_instance_valid(_cue):_cue.stream=null
	if is_instance_valid(_image):
		_image.texture=null
		_image.material=null
	_material=null
	_source=null
