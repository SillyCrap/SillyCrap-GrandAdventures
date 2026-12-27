extends Control
## Experimental analytic 3-box × single-photo reconstruction. No game world or settings state.
signal close_requested
const PATH := "res://assets/neural_cardboard/"
const SHADER := "res://shaders/cardboard/cardboard.gdshader"
const RAW_SIZE := Vector2i(192,120)
const TARGET := Vector3(0.0,.15,.72)
const MODES := ["Original cards","Learned","Neutral picture","Compare"]
const LAYERS := ["g0","g1","g2","g3","c0","c1","c2"]
const SHAPES := {
	"g0": [Vector2i(42,128),Image.FORMAT_RGBAF],
	"g1": [Vector2i(33,128),Image.FORMAT_RGBAF],
	"g2": [Vector2i(33,96),Image.FORMAT_RGBAF],
	"g3": [Vector2i(25,34),Image.FORMAT_RGBAF],
	"c0": [Vector2i(12,96),Image.FORMAT_RGBAF],
	"c1": [Vector2i(25,96),Image.FORMAT_RGBAF],
	"c2": [Vector2i(25,3),Image.FORMAT_RGBAF],
	"card_1": [Vector2i(192,192),Image.FORMAT_RGBA8],
	"card_2": [Vector2i(192,192),Image.FORMAT_RGBA8],
	"card_3": [Vector2i(192,192),Image.FORMAT_RGBA8],
	"descriptor": [Vector2i(4,12),Image.FORMAT_RGBA8],
}
const HASHES := {
	"g0": "caa2f1ecf4ab4a0ef7ff04c3cbd29c152f6802698f2a143268bd5e9d7ae8a391",
	"g1": "56d05081860c716151219f4586060a8d145027c88c1826134bc06e3a7b1c83f0",
	"g2": "f241c9605df42bac9bb8635792ccef0bdaef8fc51afd9524fd5c7cc05e9104cc",
	"g3": "8318403bcaa7e0fa06cb093fcbf6036420aaa02993fda5268a1544c91aea5ca6",
	"c0": "385e94c0c50d6704176dd70b2113f19da6db0059446876ae1d7b48bce83aa05b",
	"c1": "5bac6ae7cc43f677288597e70b8ac74b99933ea55b779c98d2951a0705b4fa8c",
	"c2": "c7b48599d0418640308e01ce494214d9838892c4c8636d2e8dcac38aa81da27d",
	"card_1": "d332f99c0b5ea0820d59b67fa7cf32ac7bcf6ca3253c862cade20ceb6ad9c59b",
	"card_2": "b6968846264f896669f292bc0cfdb56e043a5ecf14fe1fa083487d3156883927",
	"card_3": "db0feb7b506977aead239a2b63941e90bca299207066dd5f8f41b5b1eb135a92",
	"descriptor": "2920e8785504157cc3c4891c720c968ee585894c2d7650455a58fc432687c78a",
}
const CAMERAS := [Vector3(4.53276205,.14244778,2.27426314),Vector3(-3.1654036,-3.08815074,2.76170301),Vector3(.24207826,4.30893373,2.77649498),Vector3(2.67398834,-3.26968622,2.29930997)]
const LIGHTS := [Vector3(-.65287554,-.31799075,.6874848),Vector3(-.39798397,-.64767647,.64971071),Vector3(.01402647,-.90159303,.43235776),Vector3(.3643657,-.55358803,.74885106)]
var mode:=0
var camera_index:=0
var light_index:=0
var angle:=0.0
var ready_lab:=false
var error_text:=""
var cards:ImageTexture
var descriptor:ImageTexture
var tensors:Dictionary={}
var raw_view:SubViewport
var learned_view:SubViewport
var raw_mat:ShaderMaterial
var learned_mat:ShaderMaterial
var raw_panel:VBoxContainer
var learned_panel:VBoxContainer
var raw_image:TextureRect
var learned_image:TextureRect
var learned_label:Label
var status:Label
var mode_button:Button

func _ready()->void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	custom_minimum_size=Vector2(530,420)
	size_flags_horizontal=SIZE_EXPAND_FILL
	_make_ui()
	ready_lab=_load_cards()
	mode_button.disabled=not ready_lab
	if ready_lab:
		set_mode(0)
	else:
		error_text="Exact source photos or descriptors unavailable."
		_update_status()
	visibility_changed.connect(_visibility)

static func digest(bytes:PackedByteArray)->String:
	var ctx:=HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(bytes)
	return ctx.finish().hex_encode()

static func load_image(key:String)->Image:
	if not SHAPES.has(key):
		return null
	var im:=ResourceLoader.load(PATH+key+".res","Image",ResourceLoader.CACHE_MODE_IGNORE) as Image
	if im==null or im.get_size()!=SHAPES[key][0] or im.get_format()!=SHAPES[key][1] or digest(im.get_data())!=HASHES[key]:
		return null
	return im

func _load_cards()->bool:
	var bytes:=PackedByteArray()
	for k in range(1,4):
		var im:=load_image("card_%d"%k)
		if im==null:
			return false
		bytes.append_array(im.get_data())
	var d:=load_image("descriptor")
	if d==null:
		return false
	cards=ImageTexture.create_from_image(Image.create_from_data(192,576,false,Image.FORMAT_RGBA8,bytes))
	descriptor=ImageTexture.create_from_image(d)
	return true

func _load_tensors()->bool:
	if tensors.size()==LAYERS.size():
		return true
	tensors.clear()
	for key:String in LAYERS:
		var im:=load_image(key)
		if im==null:
			tensors.clear()
			error_text="Exact learned model unavailable; raw picture cards retained."
			return false
		tensors[key]=ImageTexture.create_from_image(im)
	return true

func _viewport(shader_mode:int)->Dictionary:
	var vp:=SubViewport.new()
	vp.disable_3d=true
	vp.world_2d=World2D.new()
	vp.size=RAW_SIZE
	vp.use_hdr_2d=false
	vp.transparent_bg=false
	vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(vp)
	var drawing:=ColorRect.new()
	drawing.size=Vector2(RAW_SIZE)
	drawing.mouse_filter=MOUSE_FILTER_IGNORE
	var mat:=ShaderMaterial.new()
	mat.shader=load(SHADER) as Shader
	mat.set_shader_parameter("images",cards)
	mat.set_shader_parameter("descriptor_tex",descriptor)
	mat.set_shader_parameter("resolution",Vector2(RAW_SIZE))
	mat.set_shader_parameter("mode",shader_mode)
	if shader_mode!=0:
		for key:String in LAYERS:
			mat.set_shader_parameter(key,tensors[key])
	drawing.material=mat
	vp.add_child(drawing)
	return {"view":vp,"mat":mat}

func _drop_raw()->void:
	raw_image.texture=null
	if is_instance_valid(raw_view):
		raw_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
		remove_child(raw_view)
		raw_view.queue_free()
	raw_view=null
	raw_mat=null

func _drop_learned()->void:
	learned_image.texture=null
	if is_instance_valid(learned_mat):
		for key:String in LAYERS:
			learned_mat.set_shader_parameter(key,null)
	if is_instance_valid(learned_view):
		learned_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
		remove_child(learned_view)
		learned_view.queue_free()
	learned_view=null
	learned_mat=null
	tensors.clear()

func set_mode(value:int)->void:
	if not ready_lab or value<0 or value>3:
		return
	error_text=""
	var use_learned:=value!=0
	if use_learned and not _load_tensors():
		value=0
		use_learned=false
	var use_raw:=value==0 or value==3
	if not use_learned:
		_drop_learned()
	if not use_raw:
		_drop_raw()
	if use_raw and not is_instance_valid(raw_view):
		var raw:=_viewport(0)
		raw_view=raw.view
		raw_mat=raw.mat
		raw_image.texture=raw_view.get_texture()
	if use_learned and not is_instance_valid(learned_view):
		var learned:=_viewport(2 if value==2 else 1)
		learned_view=learned.view
		learned_mat=learned.mat
		learned_image.texture=learned_view.get_texture()
	if is_instance_valid(learned_mat):
		learned_mat.set_shader_parameter("mode",2 if value==2 else 1)
	mode=value
	raw_panel.visible=use_raw
	learned_panel.visible=use_learned
	learned_label.text="Same weights • picture values zeroed" if value==2 else "Learned single-picture reconstruction"
	_update_view()

func cycle_mode()->void:
	set_mode((mode+1)%4)

func camera_position()->Vector3:
	return TARGET+(CAMERAS[camera_index]-TARGET).rotated(Vector3(0.0,0.0,1.0),angle)

func rotate_view(delta:float)->void:
	angle=wrapf(angle+delta,-PI,PI)
	_update_view()

func next_view()->void:
	camera_index=(camera_index+1)%CAMERAS.size()
	angle=0.0
	_update_view()

func next_light()->void:
	light_index=(light_index+1)%LIGHTS.size()
	_update_view()

func _update_view()->void:
	for mat:ShaderMaterial in [raw_mat,learned_mat]:
		if is_instance_valid(mat):
			mat.set_shader_parameter("camera",camera_position())
			mat.set_shader_parameter("light",LIGHTS[light_index])
	_visibility()
	_update_status()

func _visibility()->void:
	for vp:SubViewport in [raw_view,learned_view]:
		if is_instance_valid(vp):
			# Camera/light are explicit interactive controls, not every-frame
			# GPU work. Every change triggers one genuine new shader render.
			vp.render_target_update_mode=SubViewport.UPDATE_ONCE if is_visible_in_tree() else SubViewport.UPDATE_DISABLED

func _update_status()->void:
	status.text="CARDBOARD • "+MODES[mode]+" • view "+str(camera_index+1)+" • light "+str(light_index+1)
	if error_text.is_empty():
		status.text+="\nThree single photos + 3 collision boxes. Rough research only; no game rendering changes."
	else:
		status.text+="\n"+error_text
	mode_button.text=MODES[mode]

func _make_ui()->void:
	var backing:=ColorRect.new()
	backing.color=Color("#131d29")
	backing.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	backing.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(backing)
	var column:=VBoxContainer.new()
	column.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	column.add_theme_constant_override("separation",5)
	add_child(column)
	status=Label.new()
	status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	column.add_child(status)
	var panels:=HBoxContainer.new()
	panels.size_flags_vertical=SIZE_EXPAND_FILL
	panels.add_theme_constant_override("separation",8)
	column.add_child(panels)
	var plain:=_panel(panels,"Original one-picture cards")
	raw_panel=plain.panel
	raw_image=plain.image
	var learned:=_panel(panels,"Learned single-picture reconstruction")
	learned_panel=learned.panel
	learned_image=learned.image
	learned_label=learned.label
	learned_panel.hide()
	var row:=HBoxContainer.new()
	row.alignment=BoxContainer.ALIGNMENT_CENTER
	column.add_child(row)
	mode_button=_button(row,"Original cards",cycle_mode)
	mode_button.name="CardboardMode"
	mode_button.custom_minimum_size.x=155
	_button(row,"Next view",next_view).name="CardboardNextView"
	_button(row,"Next light",next_light).name="CardboardNextLight"
	_button(row,"Close",func():close_requested.emit()).name="CardboardClose"
	var row2:=HBoxContainer.new()
	row2.alignment=BoxContainer.ALIGNMENT_CENTER
	column.add_child(row2)
	_button(row2,"Rotate ←",func():rotate_view(-.25)).name="CardboardRotateLeft"
	_button(row2,"Rotate →",func():rotate_view(.25)).name="CardboardRotateRight"

func _panel(parent:HBoxContainer,title_text:String)->Dictionary:
	var col:=VBoxContainer.new()
	col.size_flags_horizontal=SIZE_EXPAND_FILL
	parent.add_child(col)
	var title:=Label.new()
	title.text=title_text
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size",18)
	col.add_child(title)
	var aspect:=AspectRatioContainer.new()
	aspect.ratio=1.6
	aspect.stretch_mode=AspectRatioContainer.STRETCH_FIT
	aspect.size_flags_vertical=SIZE_EXPAND_FILL
	col.add_child(aspect)
	var img:=TextureRect.new()
	img.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode=TextureRect.STRETCH_SCALE
	img.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	img.custom_minimum_size=Vector2(144,90)
	img.mouse_filter=MOUSE_FILTER_IGNORE
	aspect.add_child(img)
	return {"panel":col,"image":img,"label":title}

func _button(row:Control,text:String,callback:Callable)->Button:
	var btn:=Button.new()
	btn.text=text
	btn.custom_minimum_size=Vector2(100,38)
	btn.pressed.connect(callback)
	row.add_child(btn)
	return btn

func _exit_tree()->void:
	for vp:SubViewport in [raw_view,learned_view]:
		if is_instance_valid(vp):
			vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
	raw_image.texture=null
	learned_image.texture=null
	raw_view=null
	learned_view=null
	raw_mat=null
	learned_mat=null
	tensors.clear()
	cards=null
	descriptor=null
	ready_lab=false
