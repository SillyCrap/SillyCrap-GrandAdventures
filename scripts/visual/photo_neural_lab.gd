extends Control
## Isolated photographic-reference factorized material/lighting experiment.
## No gameplay/world/settings mutate; actual source props and ordinary sky.
signal close_requested
const DATA=preload("res://scripts/visual/photo_neural_data.gd")
const MODE_KEYS=["original","full","no_atlas","geometry"]
const MODE_LABELS=["Original","Full","No atlas","Geometry"]
const ASSETS=["res://assets/models/props/honey_jar.glb","res://assets/models/kit/boulders.glb","res://assets/models/kit/lantern_post.glb"]
const OFFSETS=[Vector3(-.4,0,-.1),Vector3(1.05,0,-.48),Vector3(-1.15,0,-.75)]
const EXTENTS=[1.05,1.7,2.1]
const CAMERA_TARGET=Vector3(0,.72,-.15)
const CAMERA_FOV=2.0*180.0/PI*atan(36.0/(2.0*42.0)*240.0/384.0)
const PATH="res://assets/neural_photo/"
var viewport:SubViewport
var camera:Camera3D
var sun:DirectionalLight3D
var environment:Environment
var sky_texture:ImageTexture
var status:Label
var mode_button:Button
var albedo_button:Button
var entries:Array[Dictionary]=[]
var fixture_holders:Array[Node3D]=[]
var learned_shader:Shader
var active_weight:ImageTexture
var active_atlases:Dictionary={}
var active_proxy:ImageTexture
var sky_exact:=false
var ready_for_neural:=false
var error_text:=""
var mode:=0
var show_albedo:=false
var preset:=0
var orbit:=0.0
func _ready()->void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	custom_minimum_size=Vector2(530,420)
	size_flags_horizontal=SIZE_EXPAND_FILL
	var backing:=ColorRect.new();backing.color=Color("#101c29");backing.set_anchors_and_offsets_preset(PRESET_FULL_RECT);add_child(backing)
	var column:=VBoxContainer.new();column.set_anchors_and_offsets_preset(PRESET_FULL_RECT);column.add_theme_constant_override("separation",5);add_child(column)
	status=Label.new();status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;column.add_child(status)
	var aspect:=AspectRatioContainer.new();aspect.ratio=1.6;aspect.stretch_mode=AspectRatioContainer.STRETCH_FIT
	aspect.size_flags_vertical=SIZE_EXPAND_FILL;column.add_child(aspect)
	var holder:=SubViewportContainer.new();holder.stretch=true;holder.stretch_shrink=2;holder.custom_minimum_size=Vector2(320,200);aspect.add_child(holder)
	viewport=SubViewport.new();viewport.own_world_3d=true;viewport.size=Vector2i(384,240);viewport.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE;holder.add_child(viewport)
	var world:=Node3D.new();viewport.add_child(world)
	_build_sky(world)
	camera=Camera3D.new();camera.fov=CAMERA_FOV;camera.keep_aspect=Camera3D.KEEP_HEIGHT;camera.current=true;world.add_child(camera)
	sun=DirectionalLight3D.new();sun.light_color=Color(1,.9,.76);sun.light_energy=2.8;sun.shadow_enabled=true;world.add_child(sun)
	learned_shader=load("res://shaders/photo_neural_factorized.gdshader") as Shader
	var built:=_build_fixture(world)
	ready_for_neural=learned_shader!=null and built
	var row:=HBoxContainer.new();row.alignment=BoxContainer.ALIGNMENT_CENTER;column.add_child(row)
	mode_button=_button(row,"Original",cycle_mode)
	albedo_button=_button(row,"Albedo view",toggle_albedo)
	var row2:=HBoxContainer.new();row2.alignment=BoxContainer.ALIGNMENT_CENTER;column.add_child(row2)
	_button(row2,"Rotate ←",func():rotate_view(-.35))
	_button(row2,"Rotate →",func():rotate_view(.35))
	_button(row2,"Next light",next_light)
	_button(row2,"Close",func():close_requested.emit())
	mode_button.disabled=not ready_for_neural
	_update_view();_apply_materials();mode_button.grab_focus()
func _button(row:Control,label:String,callback:Callable)->Button:
	var b:=Button.new();b.text=label;b.custom_minimum_size=Vector2(100,38);row.add_child(b);b.pressed.connect(callback);return b
static func godot_axis(v:Vector3)->Vector3:return Vector3(v.x,v.z,-v.y)
static func blender_axis(v:Vector3)->Vector3:return Vector3(v.x,-v.z,v.y)
static func digest(bytes:PackedByteArray)->String:
	var ctx:=HashingContext.new();ctx.start(HashingContext.HASH_SHA256);ctx.update(bytes);return ctx.finish().hex_encode()
static func image_file(name:String)->Image:
	return ResourceLoader.load(PATH+name+".res","Image",ResourceLoader.CACHE_MODE_IGNORE) as Image
static func load_single(name:String,size:Vector2i)->Image:
	var im:=image_file(name)
	if im==null or im.get_size()!=size or im.get_format()!=Image.FORMAT_RF:return null
	return im if digest(im.get_data())==DATA.TENSOR_SHA.get(name,"") else null
static func load_latent(name:String)->Image:
	var bytes:=PackedByteArray()
	for i in 5:
		var chunk:=image_file("%s_%d"%[name,i])
		if chunk==null or chunk.get_size()!=Vector2i(128,128) or chunk.get_format()!=Image.FORMAT_RGBAF:return null
		bytes.append_array(chunk.get_data())
	if digest(bytes)!=DATA.TENSOR_SHA.get(name,""):return null
	return Image.create_from_data(128,640,false,Image.FORMAT_RGBAF,bytes)
static func load_sky()->Image:
	var bytes:=PackedByteArray()
	for i in 8:
		var chunk:=image_file("sky_%d"%i)
		if chunk==null or chunk.get_size()!=Vector2i(1024,64) or chunk.get_format()!=Image.FORMAT_RGBE9995:return null
		bytes.append_array(chunk.get_data())
	if digest(bytes)!=DATA.SKY_SHA:return null
	return Image.create_from_data(1024,512,false,Image.FORMAT_RGBE9995,bytes)
func _build_sky(world:Node3D)->void:
	var holder:=WorldEnvironment.new();environment=Environment.new()
	environment.background_mode=Environment.BG_SKY;environment.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy=.55/.62
	var sky:=Sky.new();sky.radiance_size=Sky.RADIANCE_SIZE_128;sky.process_mode=Sky.PROCESS_MODE_QUALITY
	var img:=load_sky()
	var shader:=load("res://shaders/photo_neural_shared_sky.gdshader") as Shader
	if img!=null and shader!=null:
		sky_texture=ImageTexture.create_from_image(img)
		var mat:=ShaderMaterial.new();mat.shader=shader;mat.set_shader_parameter("panorama",sky_texture)
		sky.sky_material=mat;sky_exact=true
	else:
		var mat:=ProceduralSkyMaterial.new();mat.sky_top_color=Color(.18,.30,.48);mat.sky_horizon_color=Color(.64,.75,.87);mat.ground_horizon_color=Color(.79,.85,.92);mat.ground_bottom_color=Color(.38,.49,.59);sky.sky_material=mat
		error_text="Derived HDR sky unavailable; conventional winter gradient retained."
	environment.sky=sky;holder.environment=environment;world.add_child(holder)
func _build_fixture(world:Node3D)->bool:
	for i in ASSETS.size():
		var source:=load(ASSETS[i]) as PackedScene
		if source==null:error_text="Source fixture unavailable.";return false
		var holder:=Node3D.new();world.add_child(holder);fixture_holders.append(holder)
		var asset:=source.instantiate() as Node3D;holder.add_child(asset)
		var meshes:Array[MeshInstance3D]=[];_meshes(asset,meshes)
		if meshes.is_empty():error_text="Source mesh data missing.";return false
		var bounds:=AABB();var first:=true
		for mesh in meshes:
			var box: AABB=(holder.global_transform.affine_inverse()*mesh.global_transform)*mesh.get_aabb()
			bounds=box if first else bounds.merge(box);first=false
			_register(mesh,i+1)
		var scale:=float(EXTENTS[i])/maxf(bounds.size.x,maxf(bounds.size.y,bounds.size.z))
		var center:=bounds.get_center();center.y=bounds.position.y
		holder.scale=Vector3.ONE*scale;holder.position=OFFSETS[i]-center*scale
	var floor_mesh:=MeshInstance3D.new();floor_mesh.name="TeacherSnow24m"
	var plane:=PlaneMesh.new();plane.size=Vector2(24,24);floor_mesh.mesh=plane
	# Normal renderer uses existing game snow paint/normal maps, not teacher
	# CC0 photographic surface maps. The 24m fixture plane is identical.
	var snow:=StandardMaterial3D.new()
	snow.albedo_texture=load("res://assets/textures/painted/snow.png") as Texture2D
	snow.normal_texture=load("res://assets/textures/painted/snow_n.png") as Texture2D
	snow.normal_enabled=snow.normal_texture!=null;snow.roughness=.8;snow.uv1_scale=Vector3(12,12,1)
	floor_mesh.material_override=snow
	world.add_child(floor_mesh);_register(floor_mesh,4)
	return true
func _meshes(node:Node,out:Array[MeshInstance3D])->void:
	if node is MeshInstance3D and node.mesh!=null:out.append(node)
	for child in node.get_children():_meshes(child,out)
func _register(mesh:MeshInstance3D,id:int)->void:
	var mat:=ShaderMaterial.new()
	if learned_shader!=null:
		mat.shader=learned_shader;mat.set_shader_parameter("material_id",id)
	entries.append({"mesh":mesh,"id":id,"original":mesh.material_override,"shader":mat,"cast":mesh.cast_shadow})
func cycle_mode()->void:set_mode((mode+1)%MODE_KEYS.size())
func set_mode(which:int)->void:
	if which<0 or which>=MODE_KEYS.size() or (which>0 and not ready_for_neural):return
	_release_inference_inputs()
	show_albedo=false;mode=which
	if which>0:
		var name:String=MODE_KEYS[which]+"_weights"
		var im:=load_single(name,Vector2i(97,395))
		if im==null:_return_fallback("Learned weight tensor changed or missing.");return
		active_weight=ImageTexture.create_from_image(im)
		if which==1:
			for key:String in ["e_a","e_b","f_a","f_b"]:
				var atlas:=load_latent(key)
				if atlas==null:_return_fallback("Full latent tensor changed or missing.");return
				active_atlases[key]=ImageTexture.create_from_image(atlas)
			if not _load_proxy():_return_fallback("Full proxy atlas changed or missing.");return
	_apply_materials()
func _return_fallback(text:String)->void:
	error_text=text;mode=0;show_albedo=false;_release_inference_inputs();_apply_materials()
func _release_inference_inputs()->void:
	for e:Dictionary in entries:
		var mat:ShaderMaterial=e.shader
		mat.set_shader_parameter("weights",null)
		for key in ["e_a","e_b","f_a","f_b","proxy_depth"]:mat.set_shader_parameter(key,null)
	active_weight=null;active_atlases.clear();active_proxy=null
func _load_proxy()->bool:
	var name:String=DATA.PRESETS[preset].proxy
	var im:=load_single(name,Vector2i(96,96))
	if im==null:return false
	active_proxy=ImageTexture.create_from_image(im);return true
func toggle_albedo()->void:
	if mode==0:return
	show_albedo=not show_albedo;_apply_materials()
func rotate_view(delta:float)->void:orbit+=delta;_update_view()
func next_light()->void:
	preset=(preset+1)%DATA.PRESETS.size();orbit=0.0
	if mode==1 and not _load_proxy():_return_fallback("Paired proxy missing.")
	_update_view();_apply_materials()
func _update_view()->void:
	if camera==null or sun==null:return
	var state:Dictionary=DATA.PRESETS[preset]
	var original:=godot_axis(state.camera)
	camera.position=CAMERA_TARGET+(original-CAMERA_TARGET).rotated(Vector3.UP,orbit)
	camera.look_at(CAMERA_TARGET,Vector3.UP)
	var l:=godot_axis(state.light).normalized()
	sun.look_at_from_position(l*5.0,Vector3.ZERO,Vector3.UP)
	_sync_light()
func _sync_light()->void:
	if mode==0:return
	var state:Dictionary=DATA.PRESETS[preset]
	for e:Dictionary in entries:
		var mat:ShaderMaterial=e.shader
		mat.set_shader_parameter("light_blender",state.light)
		mat.set_shader_parameter("proxy_depth",active_proxy)
func _apply_materials()->void:
	for e:Dictionary in entries:
		var mat:ShaderMaterial=e.shader;var mesh:MeshInstance3D=e.mesh
		if mode>0:
			mat.set_shader_parameter("weights",active_weight);mat.set_shader_parameter("model_mode",mode);mat.set_shader_parameter("show_albedo",show_albedo)
			for key in ["e_a","e_b","f_a","f_b"]:mat.set_shader_parameter(key,active_atlases.get(key))
			mat.set_shader_parameter("proxy_depth",active_proxy)
		mesh.material_override=e.original if mode==0 else mat
		mesh.cast_shadow=e.cast if mode==0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sun.visible=mode==0
	if mode_button!=null:mode_button.text=MODE_LABELS[mode]
	if albedo_button!=null:albedo_button.disabled=mode==0;albedo_button.text="Material + light" if show_albedo else "Albedo view"
	var detail:="Original game prop materials + traditional lighting."
	if mode>0:
		var m:Vector2=DATA.METRICS[MODE_KEYS[mode]]
		detail=("Learned albedo only" if show_albedo else "Learned material + lighting")+" • offline held-out %.2f dB RGB / %.2f dB albedo"%[m.x,m.y]
	status.text="Photo Scenery · "+MODE_LABELS[mode]+" · captured light %d/%d\n"%[preset+1,DATA.PRESETS.size()]+detail
	if not error_text.is_empty():status.text+="\n"+error_text
	_sync_light()
