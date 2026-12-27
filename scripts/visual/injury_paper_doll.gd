extends Node3D
## Exact original SillyPad articulated full-body WebP artwork and pivots
## from title_menu_mascot.gd. Per-joint damped secondary motion, no
## rigidbodies, SubViewport, new generated images or character substitutions.
const TITLES := preload("res://scripts/title_menu_mascot.gd")
const BILLBOARD := preload("res://shaders/injury_paper_doll.gdshader")
const CENTER := Vector2(190,184)
const WIDTH := .53
static var _art: Dictionary = {}
var larry := false
var joints: Dictionary = {}
var order: Array[String] = []
var _quad: QuadMesh
var _roll := 0.0
var _roll_velocity := 0.0

static func _load_art(path: String) -> Texture2D:
	if _art.has(path):return _art[path]
	var tex: Texture2D
	if ResourceLoader.exists(path):
		var item=load(path)
		if item is Texture2D:tex=item
	if tex==null and FileAccess.file_exists(path):
		var image:=Image.load_from_file(path)
		if image!=null and not image.is_empty():tex=ImageTexture.create_from_image(image)
	if tex!=null:_art[path]=tex
	return tex

func setup(is_larry: bool) -> void:
	larry=is_larry
	name="LarrySillyPad" if larry else "StifflesSillyPad"
	var prefix:=TITLES.LLAMA if larry else TITLES.GOAT
	var rows: Array=TITLES.LARRY if larry else TITLES.STIFFLES
	_quad=QuadMesh.new();_quad.size=Vector2.ONE
	for index in rows.size():
		var row: Array=rows[index]
		var part:=str(row[0]);order.append(part)
		var tex:=_load_art(prefix+part+".webp")
		if tex==null:continue
		var m:=ShaderMaterial.new();m.shader=BILLBOARD;m.render_priority=index
		m.set_shader_parameter("art",tex)
		m.set_shader_parameter("art_size_px",Vector2(tex.get_size()))
		m.set_shader_parameter("layer",float(index))
		var piece:=MeshInstance3D.new()
		piece.name=part
		piece.mesh=_quad;piece.material_override=m
		piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.visibility_range_end=26.0
		piece.visibility_range_end_margin=3.0
		piece.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		add_child(piece)
		joints[part]={"pos":row[1],"pivot":row[2],"angle":0.0,"speed":0.0,"material":m,"piece":piece}
	pose(0.0,0.0,Vector3.ZERO,0.0,1.0,1.0)

func _spring(part: String,target: float,dt: float,stiffness: float,damping: float) -> void:
	if not joints.has(part):return
	var j: Dictionary=joints[part]
	var diff:=target-float(j.angle)
	j.speed=clampf(float(j.speed)+(diff*stiffness-float(j.speed)*damping)*dt,-8.0,8.0)
	j.angle=clampf(float(j.angle)+float(j.speed)*dt,-.72,.72)

func pose(dt: float,phase: float,head_velocity: Vector3,turn_rate: float,fade: float,amount: float) -> void:
	# Rigged springs lag the moving head, whole-doll orbit and actual hero
	# travel/turning; limbs flop independently without solving rigid bodies.
	var step:=clampf(dt,0.0,.033)
	var sway:=clampf(head_velocity.x*.045+head_velocity.z*.035+turn_rate*.037,-.33,.33)
	var head_target:=clampf(sin(phase+.35)*.27+sway,-.48,.48)
	_spring("head",head_target,step,24.0,7.8)
	var head_angle:=float(joints.get("head",{}).get("angle",0.0))
	var head_speed:=float(joints.get("head",{}).get("speed",0.0))
	_spring("body",head_angle*.18-sway*.15,step,18.0,8.0)
	_spring("legs_back",clampf(-head_angle*.68-head_speed*.13+sin(phase+1.0)*.23,-.62,.62),step,20.0,6.3)
	_spring("legs_front",clampf(-head_angle*.52-head_speed*.11+sin(phase-1.1)*.29,-.65,.65),step,16.0,5.9)
	_spring("tail",clampf(-head_angle*.72-head_speed*.14+sin(phase-.8)*.24,-.62,.62),step,12.0,4.4)
	_spring("scarf",clampf(-head_angle*.75-head_speed*.12-sway*.43,-.68,.68),step,14.0,4.5)
	_spring("bell",clampf(-head_angle*.73-head_speed*.15+sin(phase*1.45)*.24,-.65,.65),step,13.0,4.3)
	var roll_target:=sin(phase-.45)*.13+sway*.25
	_roll_velocity=clampf(_roll_velocity+((roll_target-_roll)*16.0-_roll_velocity*6.4)*step,-3.0,3.0)
	_roll=clampf(_roll+_roll_velocity*step,-.31,.31)
	var wobble:=Transform2D(_roll,Vector2.ZERO)
	for part in order:
		if not joints.has(part):continue
		var j: Dictionary=joints[part]
		var pivot: Vector2=j.pivot
		var pos: Vector2=j.pos
		var xf: Transform2D
		if part=="bell" and joints.has("head"):
			var head: Dictionary=joints["head"]
			var head_pivot: Vector2=head.pivot
			xf=Transform2D(float(head.angle),head_pivot-CENTER)*Transform2D(float(j.angle),pivot-head_pivot)*Transform2D(0.0,pos-pivot)
		else:
			xf=Transform2D(float(j.angle),pivot-CENTER)*Transform2D(0.0,pos-pivot)
		xf=wobble*xf
		var mat: ShaderMaterial=j.material
		mat.set_shader_parameter("top_left_px",xf.origin)
		mat.set_shader_parameter("axis_x",xf.x)
		mat.set_shader_parameter("axis_y",xf.y)
		mat.set_shader_parameter("pixel_world",WIDTH/394.0*maxf(.04,amount))
		mat.set_shader_parameter("alpha_fade",clampf(fade,0.0,1.0))
