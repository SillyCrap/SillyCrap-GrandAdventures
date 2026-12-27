extends Control
## Opt-in native smoke / honey steam reconstruction experiment. The original
## world SmokePlume and game state are deliberately untouched.
signal close_requested
const PATH := "res://assets/neural_volume/"
const SHADER_PATH := "res://shaders/neural_volume/"
const NOISE_SHA := "5420321b5d1b3e6b611fcdaaa26451fdaa13886407dada07683e825aa175860d"
const WEIGHT_SHA := "21747617cde8c95f0b668993d6bb187b1a69816e79c902cf8943635d986bc69b"
enum Mode { RAW, NEURAL, DENSE, COMPARE }
const MODE_LABELS := ["Original / raw", "Learned", "Dense reference", "Compare"]
var mode: int = Mode.RAW
var t := .08
var wind := .20
var seed := 7.0
var camera_base := .12
var light_side := -1
var honey := true
var frozen := false
var accum := 0.0
var all_passes: Array[SubViewport] = []
var coarse: Dictionary = {}
var sparse: Dictionary = {}
var dense: Dictionary = {}
var neural_passes: Array[SubViewport] = []
var noise_tex: ImageTexture3D
var weights_tex: ImageTexture
var neural_mat: ShaderMaterial
var outputs: Array[Control] = []
var pics: Array[ColorRect] = []
var status: Label
var mode_button: Button
var freeze_button: Button
var tint_button: Button
var error_text := ""
var ready_lab := false

func _ready() -> void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	custom_minimum_size=Vector2(530,420)
	size_flags_horizontal=SIZE_EXPAND_FILL
	_make_ui()
	visibility_changed.connect(_refresh_visibility)
	ready_lab=_load_noise()
	mode_button.disabled=not ready_lab
	if ready_lab:
		set_mode(Mode.RAW)
	else:
		error_text="Exact experimental world-noise resource unavailable."
		_update_status()

static func digest(bytes: PackedByteArray) -> String:
	var ctx:=HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(bytes)
	return ctx.finish().hex_encode()

static func image_file(name: String) -> Image:
	return ResourceLoader.load(PATH+name+".res","Image",ResourceLoader.CACHE_MODE_IGNORE) as Image

static func noise_bytes() -> PackedByteArray:
	var bytes:=PackedByteArray()
	for i in range(8):
		var part:=image_file("noise_%d"%i)
		if part==null or part.get_size()!=Vector2i(64,512) or part.get_format()!=Image.FORMAT_RF:
			return PackedByteArray()
		bytes.append_array(part.get_data())
	return bytes if bytes.size()==64*64*64*4 and digest(bytes)==NOISE_SHA else PackedByteArray()

static func weight_image() -> Image:
	var im:=image_file("weights")
	if im==null or im.get_size()!=Vector2i(128,22) or im.get_format()!=Image.FORMAT_RF or digest(im.get_data())!=WEIGHT_SHA:
		return null
	return im

func _load_noise() -> bool:
	var bytes:=noise_bytes()
	if bytes.is_empty():
		return false
	var images: Array[Image]=[]
	for zi in range(64):
		images.append(Image.create_from_data(64,64,false,Image.FORMAT_RF,bytes.slice(zi*16384,(zi+1)*16384)))
	noise_tex=ImageTexture3D.new()
	if noise_tex.create(Image.FORMAT_RF,64,64,64,false,images)!=OK:
		noise_tex=null
		return false
	return true

func _pass(sz: Vector2i, shader_file: String, params: Dictionary) -> Dictionary:
	var sh:=load(SHADER_PATH+shader_file+".gdshader") as Shader
	var vp:=SubViewport.new()
	vp.size=sz
	vp.disable_3d=true
	vp.world_2d=World2D.new()
	vp.transparent_bg=false
	vp.use_hdr_2d=false
	vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
	vp.render_target_clear_mode=SubViewport.CLEAR_MODE_ALWAYS
	vp.canvas_item_default_texture_filter=Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(vp)
	all_passes.append(vp)
	var rect:=ColorRect.new()
	rect.size=Vector2(sz)
	rect.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var mat:=ShaderMaterial.new()
	mat.shader=sh
	for key in params:
		mat.set_shader_parameter(key,params[key])
	rect.material=mat
	vp.add_child(rect)
	return {"vp":vp,"mat":mat}

func _volume(grid: Vector3i, tiles: int, detail: bool) -> Dictionary:
	var atlas:=Vector2i(grid.x*tiles,grid.y*ceili(float(grid.z)/float(tiles)))
	var first:=_pass(atlas,"density",{"grid":grid,"tiles":tiles,"noise_tex":noise_tex,"detail":detail})
	var materials: Array[ShaderMaterial]=[]
	var passes: Array[SubViewport]=[first.vp]
	var last: SubViewport=first.vp
	var s:=1
	while s<grid.x:
		var pref:=_pass(atlas,"scan",{"grid":grid,"tiles":tiles,"last_tex":last.get_texture(),"step_size":s})
		materials.append(pref.mat)
		passes.append(pref.vp)
		last=pref.vp
		s*=2
	var integ:=_pass(Vector2i(grid.x,grid.y*2),"optics",{"grid":grid,"tiles":tiles,"density_tex":last.get_texture()})
	passes.append(integ.vp)
	return {"density_mat":first.mat,"scan_mats":materials,"passes":passes,"optics":integ.vp}

func _build_neural() -> bool:
	if not neural_passes.is_empty():
		return true
	var im:=weight_image()
	if im==null:
		error_text="Learned weights unavailable or changed; original raw retained."
		return false
	weights_tex=ImageTexture.create_from_image(im)
	coarse=_volume(Vector3i(30,45,16),4,false)
	var blur_x:=_pass(Vector2i(120,180),"gaussian",{"source_tex":coarse.optics.get_texture(),"vertical":false})
	var blur_y:=_pass(Vector2i(120,180),"gaussian",{"source_tex":blur_x.vp.get_texture(),"vertical":true})
	var pred:=_pass(Vector2i(120,180),"learned",{"coarse_tex":coarse.optics.get_texture(),"sparse_tex":sparse.optics.get_texture(),
		"gaussian_tex":blur_y.vp.get_texture(),"weights":weights_tex,"noise_tex":noise_tex})
	neural_passes.assign([blur_x.vp,blur_y.vp,pred.vp])
	neural_mat=pred.mat
	return true

func _drop_passes(passes: Array) -> void:
	for vp:SubViewport in passes:
		if not is_instance_valid(vp):
			continue
		vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
		all_passes.erase(vp)
		if vp.get_parent()==self:
			remove_child(vp)
		vp.queue_free()

func _drop_volume(volume: Dictionary) -> void:
	if not volume.is_empty():
		_drop_passes(volume.passes)
		volume.clear()

func _drop_neural() -> void:
	if is_instance_valid(neural_mat):
		for name in ["coarse_tex","sparse_tex","gaussian_tex","weights","noise_tex"]:
			neural_mat.set_shader_parameter(name,null)
	_drop_passes(neural_passes)
	neural_passes.clear()
	neural_mat=null
	weights_tex=null
	_drop_volume(coarse)

func _clear_display() -> void:
	for pic in pics:
		(pic.material as ShaderMaterial).set_shader_parameter("optical_tex",null)

func set_mode(value: int) -> void:
	if not ready_lab or value<Mode.RAW or value>Mode.COMPARE:
		return
	# Releasing obsolete chains before starting a new one keeps the dense
	# reference and original/learned resources out of gameplay and other labs.
	_clear_display()
	error_text=""
	var need_sparse:=value!=Mode.DENSE
	var need_neural:=value==Mode.NEURAL or value==Mode.COMPARE
	var need_dense:=value==Mode.DENSE or value==Mode.COMPARE
	if not need_neural:
		_drop_neural()
	if not need_dense:
		_drop_volume(dense)
	if not need_sparse:
		_drop_volume(sparse)
	if need_sparse and sparse.is_empty():
		sparse=_volume(Vector3i(120,180,8),4,true)
	if need_neural and not _build_neural():
		value=Mode.RAW
		need_dense=false
		need_neural=false
		_drop_neural()
		_drop_volume(dense)
	if need_dense and dense.is_empty():
		dense=_volume(Vector3i(120,180,64),8,true)
	mode=value
	for i in range(3):
		outputs[i].visible=(mode==Mode.COMPARE or i==mode)
	if not sparse.is_empty():
		(pics[0].material as ShaderMaterial).set_shader_parameter("optical_tex",sparse.optics.get_texture())
	if not neural_passes.is_empty():
		(pics[1].material as ShaderMaterial).set_shader_parameter("optical_tex",neural_passes[-1].get_texture())
	if not dense.is_empty():
		(pics[2].material as ShaderMaterial).set_shader_parameter("optical_tex",dense.optics.get_texture())
	_refresh_visibility()
	_update_uniforms()

func cycle_mode() -> void:
	set_mode((mode+1)%4)

func _refresh_visibility() -> void:
	var visible_now:=is_visible_in_tree()
	for vp in all_passes:
		vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS if visible_now else SubViewport.UPDATE_DISABLED
	set_process(visible_now and ready_lab)

func _make_ui() -> void:
	var backing:=ColorRect.new()
	backing.color=Color("#101923")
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
	var labels:=["Original / raw 8-step","Learned reconstruction","Dense 64-step reference"]
	for i in range(3):
		var panel:=VBoxContainer.new()
		panel.size_flags_horizontal=SIZE_EXPAND_FILL
		panel.custom_minimum_size=Vector2(150,200)
		panels.add_child(panel)
		var title:=Label.new()
		title.text=labels[i]
		title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		title.add_theme_font_size_override("font_size",18)
		panel.add_child(title)
		var aspect:=AspectRatioContainer.new()
		aspect.ratio=2.0/3.0
		aspect.stretch_mode=AspectRatioContainer.STRETCH_FIT
		aspect.size_flags_vertical=SIZE_EXPAND_FILL
		panel.add_child(aspect)
		var pic:=ColorRect.new()
		pic.custom_minimum_size=Vector2(100,150)
		pic.mouse_filter=MOUSE_FILTER_IGNORE
		var mat:=ShaderMaterial.new()
		mat.shader=load(SHADER_PATH+"show.gdshader") as Shader
		mat.set_shader_parameter("honey",honey)
		pic.material=mat
		aspect.add_child(pic)
		pics.append(pic)
		outputs.append(panel)
		panel.visible=i==0
	var row:=HBoxContainer.new()
	row.alignment=BoxContainer.ALIGNMENT_CENTER
	column.add_child(row)
	mode_button=_button(row,"Original / raw",cycle_mode)
	mode_button.name="VolumeMode"
	mode_button.custom_minimum_size.x=175
	freeze_button=_button(row,"Freeze",toggle_freeze)
	tint_button=_button(row,"Honey → Cold",toggle_honey)
	_button(row,"Close",func(): close_requested.emit()).name="VolumeClose"
	var row2:=HBoxContainer.new()
	row2.alignment=BoxContainer.ALIGNMENT_CENTER
	column.add_child(row2)
	_button(row2,"Wind −",func(): change_wind(-.08)).name="VolumeWindMinus"
	_button(row2,"Wind +",func(): change_wind(.08)).name="VolumeWindPlus"
	_button(row2,"Rotate ←",func(): rotate_view(-.12)).name="VolumeRotateLeft"
	_button(row2,"Rotate →",func(): rotate_view(.12)).name="VolumeRotateRight"
	_button(row2,"Next light",next_light).name="VolumeLight"

func _button(row: Control, label: String, cb: Callable) -> Button:
	var b:=Button.new()
	b.text=label
	b.custom_minimum_size=Vector2(86,38)
	b.pressed.connect(cb)
	row.add_child(b)
	return b

func _update_status() -> void:
	status.text="%s Smoke / Honey Steam • %s • wind %.2f" % [MODE_LABELS[mode],"honey" if honey else "cold smoke",wind]
	if not error_text.is_empty():
		status.text+="\n"+error_text
	elif mode==Mode.DENSE or mode==Mode.COMPARE:
		status.text+="\nDense reference is deliberately expensive; experimental numerical field."
	else:
		status.text+="\nIsolated numerical smoke; actual game smoke unchanged."
	mode_button.text=MODE_LABELS[mode]
	freeze_button.text="Resume" if frozen else "Freeze"
	tint_button.text="Honey → Cold" if honey else "Cold → Honey"

func _update_uniforms() -> void:
	var a:=camera_base+.14*sin(t*.42+seed)
	for volume in [coarse,sparse,dense]:
		if volume.is_empty():
			continue
		var m:ShaderMaterial=volume.density_mat
		for key in ["t","wind","angle","seed"]:
			m.set_shader_parameter(key,{"t":t,"wind":wind,"angle":a,"seed":seed}[key])
		for sm:ShaderMaterial in volume.scan_mats:
			sm.set_shader_parameter("light_side",light_side)
	if is_instance_valid(neural_mat):
		for key in ["t","wind","angle","seed","light_side","honey"]:
			neural_mat.set_shader_parameter(key,{"t":t,"wind":wind,"angle":a,"seed":seed,"light_side":light_side,"honey":honey}[key])
	for pic in pics:
		(pic.material as ShaderMaterial).set_shader_parameter("honey",honey)
	_update_status()

func _process(delta: float) -> void:
	if not ready_lab or frozen or not is_visible_in_tree():
		return
	accum+=delta
	if accum<1.0/15.0:
		return
	t+=minf(accum,.20)
	accum=0.0
	_update_uniforms()

func toggle_freeze() -> void:
	frozen=not frozen
	_update_uniforms()

func toggle_honey() -> void:
	honey=not honey
	_update_uniforms()

func change_wind(delta: float) -> void:
	wind=clampf(wind+delta,-.65,.65)
	_update_uniforms()

func rotate_view(delta: float) -> void:
	camera_base=clampf(camera_base+delta,-.80,.80)
	_update_uniforms()

func next_light() -> void:
	light_side=-light_side
	_update_uniforms()

func _exit_tree() -> void:
	# Parent menu removes the lab node immediately on switch, or hides the
	# page before deferred free. Rendering stops even during that frame.
	set_process(false)
	for vp in all_passes:
		if is_instance_valid(vp):
			vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
	_clear_display()
	all_passes.clear()
	neural_passes.clear()
	coarse.clear()
	sparse.clear()
	dense.clear()
	neural_mat=null
	weights_tex=null
	noise_tex=null
	ready_lab=false
