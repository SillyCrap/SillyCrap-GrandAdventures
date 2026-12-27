extends Control
## Isolated, opt-in Larry appearance lab. Actual native rig, animation and
## cloth solver stay active. Only lab-instance material and copied mesh
## attribute change. No scene/player/save/setting from actual game is mutated.
signal close_requested
const MODEL_PATH := "res://assets/models/larry.glb"
const CLOTH_PATH := "res://scripts/props/larry_scarf_cloth.gd"
const SHADER_PATH := "res://shaders/larry_neural_appearance.gdshader"
const ROOT_HOOF_LENGTH := .20962125
const TENSOR_SHA := {"full_weights":"812e60227471719790c8a7672e139616493ce7e3436b9b4fb81e16801f98b2f5","bare_weights":"02988af8ef3d1703d3da04b327988c4d65bad8b2935970dc51d2dc46907b803a","latent_a":"1d7acc6906a2d0b670d3f7d3c99459e79b46635ca63379d6aaf1c866208ebd7b","latent_b":"ad9323cb952c91a1dfc4f58f8b4d89baef5d47850319dc6b7d821e233125d7f7"}
const TRAINED_BONES := ["root","hips","chest","neck","head","jaw","tongue","tongue_2","tongue_3","lid_L","brow_L","lid_R","brow_R","ear.L","ear_tip.L","ear.R","ear_tip.R","FL_upper","FL_lower","FL_hoof","FR_upper","FR_lower","FR_hoof","scarf","tail","BL_upper","BL_lower","BL_hoof","BR_upper","BR_lower","BR_hoof","mug"]
const CLASSES := {"Material":1,"Larry neck fur repair":2,"Larry scarf woven red":3,"larry_lid":4,"larry_lash":5,"larry_brow":6}
class LabActor extends Node3D:
	var death_rig = null
var viewport: SubViewport
var actor: Node3D
var model: Node3D
var rig: Skeleton3D
var anim: AnimationPlayer
var scarf: MeshInstance3D
var cloth: Node3D
var camera: Camera3D
var sun: DirectionalLight3D
var status: Label
var mode_button: Button
var animation_button: Button
var freeze_button: Button
var entries: Array[Dictionary] = []
var full_weights: ImageTexture
var bare_weights: ImageTexture
var latent_a: ImageTexture
var latent_b: ImageTexture
var neural_shader: Shader
var mode := 0 # normal, full, bare
var walking := false
var frozen := false
var ready_for_neural := false
var error_text := ""
var orbit := .17
var lighting := 0
var elapsed := 0.0
var source_scale := 1.0
var current_light := Vector3(.62,.58,-.53).normalized()
const LIGHTS := [Vector3(.62,.58,-.53),Vector3(-.72,.44,-.48),Vector3(.42,.31,.85),Vector3(-.17,.69,.70)]
func _ready() -> void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	custom_minimum_size=Vector2(520,420)
	size_flags_horizontal=SIZE_EXPAND_FILL
	var backing:=ColorRect.new()
	backing.color=Color("#141d29")
	backing.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(backing)
	var column:=VBoxContainer.new()
	column.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	column.add_theme_constant_override("separation",5)
	add_child(column)
	status=Label.new()
	status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	column.add_child(status)
	var holder:=SubViewportContainer.new()
	holder.stretch=true
	holder.stretch_shrink=2 # deliberately bounded experiment; not a benchmark
	holder.custom_minimum_size=Vector2(320,240)
	holder.size_flags_vertical=SIZE_EXPAND_FILL
	column.add_child(holder)
	viewport=SubViewport.new()
	viewport.own_world_3d=true
	viewport.size=Vector2i(384,384)
	viewport.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
	holder.add_child(viewport)
	var world:=Node3D.new();viewport.add_child(world)
	var env_node:=WorldEnvironment.new()
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color(.12,.16,.20)
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color(.60,.73,.95)
	env.ambient_light_energy=.40
	env_node.environment=env
	world.add_child(env_node)
	camera=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=2.24
	camera.current=true
	world.add_child(camera)
	sun=DirectionalLight3D.new()
	sun.light_color=Color(1,.91,.78)
	sun.light_energy=2.3
	sun.shadow_enabled=true
	world.add_child(sun)
	_build_actor(world)
	var row:=HBoxContainer.new();row.alignment=BoxContainer.ALIGNMENT_CENTER;column.add_child(row)
	mode_button=_button(row,"Original",cycle_mode)
	animation_button=_button(row,"Idle",toggle_walk)
	freeze_button=_button(row,"Freeze",toggle_freeze)
	var row2:=HBoxContainer.new();row2.alignment=BoxContainer.ALIGNMENT_CENTER;column.add_child(row2)
	_button(row2,"Rotate ←",func(): rotate_view(-.35))
	_button(row2,"Rotate →",func(): rotate_view(.35))
	_button(row2,"Next light",next_light)
	_button(row2,"Close",func(): close_requested.emit())
	mode_button.disabled=not ready_for_neural
	animation_button.disabled=anim==null
	freeze_button.disabled=anim==null
	_update_view()
	_update_mode()
	mode_button.grab_focus()
func _button(row:Control,label:String,callback:Callable)->Button:
	var b:=Button.new();b.text=label;b.custom_minimum_size=Vector2(100,38);row.add_child(b);b.pressed.connect(callback);return b
static func blender_axis(v:Vector3)->Vector3:return Vector3(v.x,-v.z,v.y)
static func rest_feature(v:Vector3, factor:float)->Vector3:return blender_axis(v/factor)*.88
func _fail(message:String)->void:
	error_text=message
	ready_for_neural=false
static func tensor_hash(image:Image)->String:
	if image==null:return ""
	var context:=HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(image.get_data())
	return context.finish().hex_encode()
# Seven original row-group images preserve the full float latent byte
# stream. Split resources are small but runtime tensor is identical.
static func load_latent(name:String)->Image:
	var bytes:=PackedByteArray()
	for i in 7:
		var chunk:=load("res://assets/neural_character/%s_%d.res"%[name,i]) as Image
		if chunk==null or chunk.get_size()!=Vector2i(128,128) or chunk.get_format()!=Image.FORMAT_RGBAF:return null
		bytes.append_array(chunk.get_data())
	var joined:=Image.create_from_data(128,896,false,Image.FORMAT_RGBAF,bytes)
	return joined if tensor_hash(joined)==TENSOR_SHA.get(name,"") else null
func _build_actor(world:Node3D)->void:
	var original:=load(MODEL_PATH) as PackedScene
	if original==null:_fail("Current Larry model unavailable.");return
	actor=LabActor.new()
	model=original.instantiate() as Node3D
	actor.add_child(model);world.add_child(actor)
	var skeletons:=model.find_children("*","Skeleton3D",true,false)
	var animations:=model.find_children("*","AnimationPlayer",true,false)
	if skeletons.is_empty() or animations.is_empty():_fail("Authentic Larry rig or animation unavailable.");return
	rig=skeletons[0] as Skeleton3D;anim=animations[0] as AnimationPlayer
	var hoof:=rig.find_bone("FL_hoof")
	if rig.get_bone_count()!=TRAINED_BONES.size() or hoof<0 or not anim.has_animation("idle") or not anim.has_animation("walk"):
		_fail("Larry rig/animation differs from the trained source.");return
	for bone_name in TRAINED_BONES:
		if rig.find_bone(bone_name)<0:_fail("Larry bone census differs from trained source.");return
	source_scale=rig.get_bone_rest(hoof).origin.length()/ROOT_HOOF_LENGTH
	if source_scale<=.01:_fail("Invalid source scale.");return
	actor.scale=Vector3.ONE/source_scale
	anim.play(&"idle")
	anim.advance(0)
	rig.force_update_all_bone_transforms()
	scarf=model.find_child("LarryDetachedScarf",true,false) as MeshInstance3D
	var solver=load(CLOTH_PATH)
	if scarf==null or solver==null:
		_fail("Native Larry scarf cloth unavailable.");return
	cloth=solver.attach(scarf,actor,rig)
	if cloth==null or cloth.get("_transport")==null:
		_fail("Native scarf transport could not attach.");return
	# Lab never samples game-world Wind autoload or changes global weather.
	cloth.set("_wind",null)
	neural_shader=load(SHADER_PATH) as Shader
	var fw:=load("res://assets/neural_character/full_weights.res") as Image
	var bw:=load("res://assets/neural_character/bare_weights.res") as Image
	var la:=load_latent("latent_a")
	var lb:=load_latent("latent_b")
	if neural_shader==null or fw==null or bw==null or la==null or lb==null:
		_fail("Learned tensor resources unavailable.");return
	if fw.get_size()!=Vector2i(97,195) or bw.get_size()!=Vector2i(97,195) or la.get_size()!=Vector2i(128,896) or lb.get_size()!=Vector2i(128,896) or fw.get_format()!=Image.FORMAT_RF or bw.get_format()!=Image.FORMAT_RF or tensor_hash(fw)!=TENSOR_SHA["full_weights"] or tensor_hash(bw)!=TENSOR_SHA["bare_weights"]:
		_fail("Learned tensor schema mismatch.");return
	full_weights=ImageTexture.create_from_image(fw);bare_weights=ImageTexture.create_from_image(bw)
	latent_a=ImageTexture.create_from_image(la);latent_b=ImageTexture.create_from_image(lb)
	for mesh:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		if mesh.mesh==null:continue
		if not _prepare_mesh(mesh):
			_fail("Source material, geometry or rig changed; normal renderer retained.");return
	var present:Dictionary={}
	for entry:Dictionary in entries:
		for id in entry.ids:present[id]=true
	ready_for_neural=present.size()==CLASSES.size()
	if not ready_for_neural:_fail("Some trained material classes are absent.")
func _prepare_mesh(mesh:MeshInstance3D)->bool:
	var original:=mesh.mesh as ArrayMesh
	if original==null or original.get_blend_shape_count()!=0 or mesh.material_override!=null:return false
	var derived:=ArrayMesh.new()
	var materials:Array[ShaderMaterial]=[]
	var original_overrides:Array[Material]=[]
	var ids:Array[int]=[]
	for i in original.get_surface_count():
		var material:=mesh.get_surface_override_material(i)
		original_overrides.append(material)
		if material==null:material=original.surface_get_material(i)
		if material==null or not CLASSES.has(material.resource_name):return false
		var id:int=CLASSES[material.resource_name]
		ids.append(id)
		var a:=original.surface_get_arrays(i)
		var vertices:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		if vertices.is_empty() or a[Mesh.ARRAY_CUSTOM0]!=null:return false
		var feature:=PackedFloat32Array()
		feature.resize(vertices.size()*3)
		for v in vertices.size():
			var r:=rest_feature(vertices[v],source_scale)
			feature[v*3]=r.x;feature[v*3+1]=r.y;feature[v*3+2]=r.z
		a[Mesh.ARRAY_CUSTOM0]=feature
		var flags:=int(Mesh.ARRAY_CUSTOM_RGB_FLOAT)<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		if a[Mesh.ARRAY_WEIGHTS]!=null and (a[Mesh.ARRAY_WEIGHTS] as PackedFloat32Array).size()==vertices.size()*8:
			flags|=Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		derived.add_surface_from_arrays(original.surface_get_primitive_type(i),a,[],{},flags)
		if derived.get_surface_count()!=i+1:return false
		derived.surface_set_material(i,original.surface_get_material(i))
		derived.surface_set_name(i,original.surface_get_name(i))
		var mat:=ShaderMaterial.new();mat.shader=neural_shader
		mat.set_shader_parameter("material_id",id)
		mat.set_shader_parameter("latent_a",latent_a);mat.set_shader_parameter("latent_b",latent_b)
		materials.append(mat)
	# No source mesh material or data overwritten; copied geometry is only
	# used in neural modes. Conventional fallback switches exact mesh back.
	entries.append({"mesh":mesh,"original":original,"derived":derived,"materials":materials,"overrides":original_overrides,"ids":ids,"cast":mesh.cast_shadow})
	return true
func cycle_mode()->void:
	if ready_for_neural:mode=(mode+1)%3;_update_mode()
func set_mode(value:int)->void:
	if value<0 or value>2:return
	mode=value if ready_for_neural else 0
	_update_mode()
func toggle_walk()->void:
	if anim==null:return
	walking=not walking
	anim.play(&"walk" if walking else &"idle",.12)
	animation_button.text="Walk" if walking else "Idle"
func toggle_freeze()->void:
	if anim==null:return
	frozen=not frozen
	anim.speed_scale=0.0 if frozen else 1.0
	if cloth!=null:cloth.set_physics_process(not frozen)
	freeze_button.text="Resume" if frozen else "Freeze"
func rotate_view(delta:float)->void:orbit+=delta;_update_view()
func next_light()->void:lighting=(lighting+1)%LIGHTS.size();_update_view()
func _update_view()->void:
	if camera==null or sun==null:return
	current_light=LIGHTS[lighting].normalized()
	# Same normalized teacher-space orbit/real orthographic camera.
	var center:=actor.position if actor!=null else Vector3.ZERO
	camera.position=center+Vector3(sin(orbit)*5.0,.85,cos(orbit)*5.0)
	camera.look_at(center,Vector3.UP)
	sun.look_at_from_position(current_light*5.0,Vector3.ZERO,Vector3.UP)
	_sync_parameters()
func _update_mode()->void:
	if sun==null:return
	for entry:Dictionary in entries:
		var mesh:MeshInstance3D=entry.mesh
		mesh.mesh=entry.original if mode==0 else entry.derived
		for i in mesh.mesh.get_surface_count():
			var m:ShaderMaterial=entry.materials[i]
			if mode!=0:
				m.set_shader_parameter("full_model",mode==1)
				m.set_shader_parameter("weights",full_weights if mode==1 else bare_weights)
			mesh.set_surface_override_material(i,entry.overrides[i] if mode==0 else m)
		mesh.cast_shadow=entry.cast if mode==0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sun.visible=mode==0
	if mode_button!=null:mode_button.text=["Original","Full neural","Bare neural"][mode]
	if status!=null:
		status.text=("Larry: original Godot materials and lighting" if mode==0 else "Larry: neural surface RGB over live original animation + cloth")+"
"+("Choose Full/Bare learned appearance; no gameplay changes." if error_text.is_empty() else error_text)
	_sync_parameters()
func _process(delta:float)->void:
	if anim==null or actor==null:return
	if not frozen:
		elapsed+=delta
		if walking:
			actor.position=Vector3(.07*sin(elapsed*4.7),.025*absf(sin(elapsed*5.1)),.045*sin(elapsed*3.0))
			actor.rotation.y=.15*sin(elapsed*2.7)
		else:
			actor.position=Vector3.ZERO;actor.rotation.y=0.
		_update_view()
func _sync_parameters()->void:
	if actor==null or anim==null or mode==0:return
	var rigid:=actor.global_basis.orthonormalized()
	var phase:=fmod(anim.current_animation_position/maxf(.001,anim.current_animation_length),1.0)
	for entry:Dictionary in entries:
		for m:ShaderMaterial in entry.materials:
			m.set_shader_parameter("reference_origin",actor.global_position)
			m.set_shader_parameter("reference_right",rigid.x)
			m.set_shader_parameter("reference_up",rigid.y)
			m.set_shader_parameter("reference_back",rigid.z)
			m.set_shader_parameter("light_world",current_light)
			m.set_shader_parameter("phase",phase)
			m.set_shader_parameter("motion_id",1.0 if walking else 0.0)
