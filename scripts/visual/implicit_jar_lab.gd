extends Control
## Standalone experimental renderer. NO original source meshes instantiated.
signal close_requested
const DATA=preload("res://scripts/visual/implicit_jar_data.gd")
const FIELD_SHADER=preload("res://shaders/implicit_jar_field.gdshader")
const PATH="res://assets/neural_implicit_jar/"
const MODES=["Reference card (normal 2D)","Learned 3D shape (clay)","Learned depth","Single photo + learned 3D"]
const FORMATS={"RH":Image.FORMAT_RH,"R8":Image.FORMAT_R8,"RGBA8":Image.FORMAT_RGBA8,"RGBF":Image.FORMAT_RGBF}
var mode:int=0
var azimuth:float=0.0
var elevation:float=15.0
var light_angle:float=-120.0
var active_base:ImageTexture3D
var active_residual:ImageTexture3D
var active_photo:ImageTexture
var active_fallback:ImageTexture
var render_rect:ColorRect
var render_material:ShaderMaterial
var status:Label
var selector:OptionButton
var mode_button:Button
var close_button:Button
var rotate_button:CheckButton
var az_slider:HSlider
var el_slider:HSlider
var light_slider:HSlider
var error_text:String=""
var auto_rotate:bool=false
var ready_for_field:bool=false
func _ready()->void:
	custom_minimum_size=Vector2(530,560)
	if not get_parent() is Container:set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	size_flags_horizontal=Control.SIZE_EXPAND_FILL
	process_mode=Node.PROCESS_MODE_ALWAYS
	var backdrop:=ColorRect.new()
	backdrop.color=Color("#131c26");backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(backdrop)
	var outer:=VBoxContainer.new();outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outer.offset_left=18;outer.offset_right=-18;outer.offset_top=12;outer.offset_bottom=-12;outer.add_theme_constant_override("separation",5);add_child(outer)
	var topline:=HBoxContainer.new();outer.add_child(topline)
	var title:=Label.new();title.text="Implicit Honey Jar • Experimental";title.add_theme_font_size_override("font_size",22);title.size_flags_horizontal=Control.SIZE_EXPAND_FILL;topline.add_child(title)
	close_button=Button.new();close_button.name="ImplicitClose";close_button.text="Close";close_button.add_theme_font_size_override("font_size",18);close_button.pressed.connect(_request_close)
	var info:=Label.new();info.text="One real photo + fitted 3D distance field; no original render triangles.";info.add_theme_font_size_override("font_size",16);info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;info.custom_minimum_size.x=440.;outer.add_child(info)
	# Keep the original dropdown for pointer users. Split-seat controller
	# navigation uses a normal Button rather than a modal focus-stealing popup.
	var mode_row:=HBoxContainer.new();outer.add_child(mode_row)
	selector=OptionButton.new();selector.name="ImplicitDropdown";selector.focus_mode=Control.FOCUS_NONE
	for name in MODES:selector.add_item(name)
	selector.size_flags_horizontal=Control.SIZE_EXPAND_FILL;selector.add_theme_font_size_override("font_size",18)
	selector.item_selected.connect(set_mode);mode_row.add_child(selector)
	mode_button=Button.new();mode_button.name="ImplicitNextMode";mode_button.text="Next mode ›";mode_button.add_theme_font_size_override("font_size",18)
	mode_button.pressed.connect(func():set_mode((mode+1)%MODES.size()));mode_row.add_child(mode_button);mode_row.add_child(close_button)
	render_rect=ColorRect.new();render_rect.color=Color(.10,.14,.18);render_rect.custom_minimum_size=Vector2(200,180);render_rect.size_flags_vertical=Control.SIZE_EXPAND_FILL
	render_material=ShaderMaterial.new();render_material.shader=FIELD_SHADER;render_rect.material=render_material;outer.add_child(render_rect)
	render_rect.resized.connect(_update_aspect)
	az_slider=_make_slider(outer,"Camera azimuth",0.,360.,azimuth,_set_azimuth);az_slider.name="ImplicitAzimuth"
	el_slider=_make_slider(outer,"Elevation",5.,75.,elevation,_set_elevation);el_slider.name="ImplicitElevation"
	light_slider=_make_slider(outer,"Clay light direction",-180.,180.,light_angle,_set_light);light_slider.name="ImplicitLight"
	rotate_button=CheckButton.new();rotate_button.name="ImplicitRotate";rotate_button.text="Rotate live";rotate_button.add_theme_font_size_override("font_size",18);rotate_button.toggled.connect(func(value:bool):auto_rotate=value);outer.add_child(rotate_button)
	status=Label.new();status.add_theme_font_size_override("font_size",16);status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;status.custom_minimum_size.x=440.;outer.add_child(status)
	var photo:=_load_image("photo",384,384,Image.FORMAT_RGBA8)
	if photo!=null:
		active_photo=ImageTexture.create_from_image(photo)
		render_material.set_shader_parameter("reference_photo",active_photo)
		ready_for_field=true
	else:error_text="Reference photo failed shape/hash verification. Experimental renderer unavailable.";render_rect.material=null
	render_material.set_shader_parameter("residual_scale",DATA.RESIDUAL_SCALE)
	render_material.set_shader_parameter("field_lo",DATA.LO);render_material.set_shader_parameter("field_hi",DATA.HI)
	mode_button.disabled=not ready_for_field;selector.disabled=not ready_for_field
	set_mode(0);_set_light(light_angle);_update_aspect()
func _make_slider(parent:VBoxContainer,title:String,lo:float,hi:float,initial:float,on_change:Callable)->HSlider:
	var line:=HBoxContainer.new();parent.add_child(line)
	var label:=Label.new();label.text=title;label.add_theme_font_size_override("font_size",16);label.custom_minimum_size.x=156;line.add_child(label)
	var slider:=HSlider.new();slider.min_value=lo;slider.max_value=hi;slider.step=1.;slider.value=initial;slider.size_flags_horizontal=Control.SIZE_EXPAND_FILL;line.add_child(slider)
	slider.value_changed.connect(on_change);return slider
static func _digest(bytes:PackedByteArray)->String:
	var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(bytes);return h.finish().hex_encode()
static func _load_bytes(name:String)->PackedByteArray:
	var result:=PackedByteArray();var tensor:Dictionary=DATA.TENSORS[name]
	for key:String in tensor["chunks"]:
		var info:Dictionary=DATA.CHUNKS[key]
		var im:=ResourceLoader.load(PATH+key+".res","Image",ResourceLoader.CACHE_MODE_IGNORE) as Image
		if im==null or im.get_width()!=int(info["width"]) or im.get_height()!=int(info["height"]) or im.get_format()!=int(FORMATS[info["format"]]):return PackedByteArray()
		var bytes:=im.get_data()
		if bytes.size()!=int(info["bytes"]) or _digest(bytes)!=info["sha256"]:return PackedByteArray()
		result.append_array(bytes)
	if result.size()!=int(tensor["bytes"]) or _digest(result)!=tensor["sha256"]:return PackedByteArray()
	return result
static func _load_image(name:String,width:int,height:int,format:Image.Format)->Image:
	var bytes:=_load_bytes(name)
	return null if bytes.is_empty() else Image.create_from_data(width,height,false,format,bytes)
static func _load_volume(name:String,size:int,format:Image.Format,bpp:int)->ImageTexture3D:
	var bytes:=_load_bytes(name)
	if bytes.size()!=size*size*size*bpp:return null
	var images:Array[Image]=[]
	var slice_bytes:=size*size*bpp
	for i in size:
		images.append(Image.create_from_data(size,size,false,format,bytes.slice(i*slice_bytes,(i+1)*slice_bytes)))
	var volume:=ImageTexture3D.new()
	if volume.create(format,size,size,size,false,images)!=OK:return null
	return volume
func _load_field()->bool:
	if active_base!=null and active_residual!=null and active_fallback!=null:return true
	active_base=_load_volume("base",28,Image.FORMAT_RH,2)
	active_residual=_load_volume("residual",112,Image.FORMAT_R8,1)
	var strip:=_load_image("fallback",1,384,Image.FORMAT_RGBF)
	if strip!=null:active_fallback=ImageTexture.create_from_image(strip)
	if active_base==null or active_residual==null or active_fallback==null:
		_release_field();error_text="Learned field arrays unavailable or changed. Reference card retained.";return false
	render_material.set_shader_parameter("base_field",active_base)
	render_material.set_shader_parameter("residual_field",active_residual)
	render_material.set_shader_parameter("fallback_rows",active_fallback)
	return true
func _release_field()->void:
	if render_material!=null:
		render_material.set_shader_parameter("base_field",null)
		render_material.set_shader_parameter("residual_field",null)
		render_material.set_shader_parameter("fallback_rows",null)
	active_base=null;active_residual=null;active_fallback=null
func set_mode(which:int)->void:
	if which<0 or which>=MODES.size():return
	if which>0 and (not ready_for_field or not _load_field()):which=0
	if which==0:_release_field()
	mode=which;selector.select(mode)
	if render_material!=null:render_material.set_shader_parameter("display_mode",mode)
	if status!=null:
		status.text=error_text if not error_text.is_empty() else ["Fixed source photograph. Camera rotation intentionally does not turn the picture.","Independent 3D field surface / live directional clay shading.","Independent geometric distance to first reconstructed surface.","One picture projected onto the same learned field. Unseen surfaces use approximate color; no second photo."][mode]
func _set_azimuth(value:float)->void:
	azimuth=value;render_material.set_shader_parameter("azimuth",azimuth)
func _set_elevation(value:float)->void:
	elevation=value;render_material.set_shader_parameter("elevation",elevation)
func _set_light(value:float)->void:
	light_angle=value;var angle:=deg_to_rad(value);render_material.set_shader_parameter("field_light",Vector3(cos(angle),sin(angle),1.35))
func _update_aspect()->void:
	if render_rect!=null and render_rect.size.y>0:
		render_material.set_shader_parameter("panel_aspect",render_rect.size.x/render_rect.size.y)
func _process(delta:float)->void:
	if is_visible_in_tree() and auto_rotate and mode!=0:
		az_slider.set_value_no_signal(fposmod(azimuth+18.*delta,360.));_set_azimuth(az_slider.value)
func _request_close()->void:
	auto_rotate=false;_release_field()
	close_requested.emit()
func _exit_tree()->void:
	auto_rotate=false;_release_field()
	if render_material!=null:render_material.set_shader_parameter("reference_photo",null)
	active_photo=null;render_material=null
