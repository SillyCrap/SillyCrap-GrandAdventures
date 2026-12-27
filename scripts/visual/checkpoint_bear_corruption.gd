extends RefCounted
## One normal Bear's escalating dimensional glow. The exact existing
## authoritative receipt set determines appearance on host and LAN guests.
## No separate progression counter, material mutation, damage, audio or physics.
# The already approved early source PNG remains untouched. At each ordered
# receipt band, this one material swaps to a single richer limb-atlas mask.
const MASK_PATHS:=[
	"res://assets/textures/quality/bear_checkpoint_corruption_emission.png",
	"res://assets/textures/quality/bear_checkpoint_corruption_stage1_emission.png",
	"res://assets/textures/quality/bear_checkpoint_corruption_stage2_emission.png",
	"res://assets/textures/quality/bear_checkpoint_corruption_stage3_emission.png",
	"res://assets/textures/quality/bear_checkpoint_corruption_stage4_emission.png",
	"res://assets/textures/quality/bear_checkpoint_corruption_stage5_emission.png",
]
const LIMB_STAGE_THRESHOLDS:=[.16,.35,.55,.74,.90]
const MODEL_PATH:="res://assets/models/folk/bear.glb"
const ENTER:=48.
const LEAVE:=57.
const POLL:=.12
const PINK:=Color(1.,.08,.45)
const JADE:=Color(.09,1.,.53)
var _model:Node3D
var _mesh:MeshInstance3D
var _original:Material
var _finish:BaseMaterial3D
var _mounts:Array[BoneAttachment3D]=[]
var _arcs:Array[MeshInstance3D]=[]
var _mask_stage:=-1
var _last_count:=-1
var _last_total:=-1
var _last_ended:=false
var _clock:=0.
var _elapsed:=POLL

## Same normalized unique cleared-kettle fraction as Bear pursuit/cadence.
## Last required encounter can attain full stage before its reward.
static func fraction(count:int,total:int)->float:
	return clampf(float(count)/float(maxi(1,total-1)),0.,1.)

static func emission_stage(count:int,total:int)->int:
	var p:=fraction(count,total)
	var stage:=0
	for threshold in LIMB_STAGE_THRESHOLDS:
		stage+=int(p>=threshold)
	return stage

static func visual_parameters(count:int,total:int,ended:=false)->Dictionary:
	var p:=fraction(count,total)
	if count<=0:return {"fraction":0.,"emission":0.,"arcs":0,"period":0.,"duration":0.,"mask_stage":0}
	var energy:=.28+2.42*pow(p,.70)
	return {"fraction":p,"emission":energy*(.22 if ended else 1.),"mask_stage":emission_stage(count,total),
		"arcs":0 if ended else 1 if p<.32 else 2 if p<.70 else 3,
		"period":lerpf(5.5,1.4,p),"duration":lerpf(.14,.32,p)}

static func unique_wins(controller)->int:
	var count:=0
	if controller!=null:
		for id in controller.required_ids():count+=int(controller.receipts.has(id))
	return count

static func ordinary_bear(b)->bool:
	return is_instance_valid(b) and b.is_inside_tree() and b.role=="bear" and b.char_name=="The Bear" and b.visual_path()==MODEL_PATH

static func _mask(stage:=0)->Texture2D:
	var path:String=MASK_PATHS[clampi(stage,0,MASK_PATHS.size()-1)]
	if ResourceLoader.exists(path,"Texture2D"):
		var texture:=load(path) as Texture2D
		if texture:return texture
	# Source-only QA can read the actual authored PNG without reimporting a
	# full checkout. Packaged Godot builds use its imported texture.
	if FileAccess.file_exists(path):
		var image:=Image.load_from_file(path)
		if image and not image.is_empty():return ImageTexture.create_from_image(image)
	# Missing derived art must not replace the authentic original model.
	return _mask(0) if stage>0 else null

func tick(story,dt:float)->void:
	_elapsed+=dt
	_clock+=dt
	if _elapsed<POLL:return
	_elapsed=0.
	if not is_instance_valid(story.main) or not story.main.is_playing():
		clear();return
	var ctrl=story.checkpoint_bear
	var wins:=unique_wins(ctrl)
	if wins==0:
		clear();return
	# The guest streamed actor may arrive after Story's original map build.
	# Look up the same immutable ordinary actor identity, not every NPC.
	var b=story.bear
	if is_instance_valid(story.main.get("folk")):
		var live=story.main.folk.by_name.get("The Bear")
		if is_instance_valid(live):b=live
	if not ordinary_bear(b) or not b.has_visual() or not b.visible or not _near_camera(b):
		clear();return
	apply(b,wins,ctrl.required_ids().size(),bool(story.beaten))

func _near_camera(b)->bool:
	var limit:float=LEAVE if is_instance_valid(_model) and b.model==_model else ENTER
	var center:Vector3=b.global_position+Vector3.UP*b.height*.55
	for candidate in b.get_tree().get_nodes_in_group("player_cam"):
		var cam:=candidate as Camera3D
		if not is_instance_valid(cam) or not cam.current or cam.get_world_3d()!=b.get_world_3d():continue
		if cam.global_position.distance_squared_to(center)<=limit*limit:return true
	return false

## Public for native visual regression. In shipped gameplay only tick above
## reads real host/received receipts. No request or wallet pathway.
func apply(b,count:int,total:int,ended:=false)->bool:
	if not ordinary_bear(b) or count<=0 or not b.has_visual():
		clear();return false
	var model:Node3D=b.model
	var info:=visual_parameters(count,total,ended)
	var wanted_stage:int=info.mask_stage
	if not is_instance_valid(_model) or model!=_model:
		clear()
		if not _mount(model,wanted_stage):return false
	elif _mask_stage!=wanted_stage:
		# Change only on the six stable receipt bands, never each frame.
		# No other staged texture is held by this actor.
		var texture:=_mask(wanted_stage)
		if texture:_finish.emission_texture=texture
		_mask_stage=wanted_stage
	if _last_count!=count or _last_total!=total or _last_ended!=ended:
		_finish.emission_energy_multiplier=info.emission
		_last_count=count;_last_total=total;_last_ended=ended
	# No full-screen flash or dynamic lights. A few cached, crossed ribbon
	# lightning segments flicker around the actual head/shoulder bones.
	for i in _arcs.size():
		var visible_now:bool=i<int(info.arcs) and fposmod(_clock+float(i)*float(info.period)*.31,float(info.period))<float(info.duration)
		_arcs[i].visible=visible_now
	return true

func _mount(model:Node3D,stage:int)->bool:
	# The emission bake is specific to the authentic fused material atlas.
	# Refuse a generic stand-in or a differently named future skin.
	var mesh:MeshInstance3D
	for candidate in model.find_children("*","MeshInstance3D",true,false):
		if candidate.mesh and candidate.mesh.get_surface_count()==1 and String(candidate.name).contains("Bare_Knuckle_Bruin"):
			mesh=candidate;break
	if mesh==null:return false
	var base:=mesh.get_active_material(0) as BaseMaterial3D
	if base==null or base.albedo_texture==null:return false
	var skeleton:=_skeleton(model)
	if skeleton==null or skeleton.find_bone("head")<0 or skeleton.find_bone("chest")<0:return false
	var mask:=_mask(stage)
	if mask==null:return false
	_model=model;_mesh=mesh;_original=mesh.get_surface_override_material(0)
	_finish=base.duplicate() as BaseMaterial3D
	_finish.emission_enabled=true
	_finish.emission=Color.WHITE
	_finish.emission_operator=BaseMaterial3D.EMISSION_OP_MULTIPLY
	_finish.emission_texture=mask
	_mask_stage=stage
	_finish.emission_energy_multiplier=0.
	mesh.set_surface_override_material(0,_finish)
	_make_arc(skeleton,model,"head",PINK,[
		[Vector3(-.037,.852,.202),Vector3(-.060,.872,.23),Vector3(-.093,.866,.244),Vector3(-.081,.908,.25),Vector3(-.132,.927,.202)],
		[Vector3(-.093,.866,.244),Vector3(-.130,.873,.22),Vector3(-.15,.90,.18)]])
	_make_arc(skeleton,model,"head",JADE,[
		[Vector3(.087,.85,.19),Vector3(.113,.865,.223),Vector3(.102,.899,.237),Vector3(.148,.907,.202),Vector3(.167,.942,.15)],
		[Vector3(.102,.899,.237),Vector3(.138,.885,.25),Vector3(.161,.88,.205)]])
	_make_arc(skeleton,model,"chest",PINK.lerp(JADE,.36),[
		[Vector3(-.17,.66,.245),Vector3(-.215,.687,.27),Vector3(-.195,.719,.286),Vector3(-.258,.748,.238)],
		[Vector3(.18,.68,.225),Vector3(.227,.697,.265),Vector3(.207,.729,.286),Vector3(.256,.756,.238)]])
	return true

static func _skeleton(model:Node3D)->Skeleton3D:
	if model is Skeleton3D:return model
	for n in model.find_children("*","Skeleton3D",true,false):return n as Skeleton3D
	return null

func _make_arc(sk:Skeleton3D,model:Node3D,bone:String,tint:Color,paths:Array)->void:
	var index:=sk.find_bone(bone)
	if index<0:return
	var attached:=BoneAttachment3D.new()
	attached.name="CheckpointCorruptionArc_"+str(_arcs.size())
	attached.bone_idx=index
	sk.add_child(attached);_mounts.append(attached)
	var anchor:=Node3D.new()
	anchor.transform=sk.get_bone_global_rest(index).affine_inverse()*sk.global_transform.affine_inverse()*model.global_transform
	attached.add_child(anchor)
	var material:=StandardMaterial3D.new()
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	material.cull_mode=BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo=true
	var mesh:=ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,material)
	for path in paths:
		for i in path.size()-1:
			var a:Vector3=path[i];var b:Vector3=path[i+1]
			var d:Vector3=(b-a).normalized()
			var side:=d.cross(Vector3.UP).normalized()
			if side.length()<.1:side=Vector3.RIGHT
			var other:=d.cross(side).normalized()
			# Low-geometry colored halo + pale center; both depth-tested.
			for layer in 2:
				var color:=Color(tint.r,tint.g,tint.b,.24) if layer==0 else Color(tint.lerp(Color.WHITE,.47),.94)
				var width:=.0055 if layer==0 else .00185
				for off in [side*width,other*width]:
					for v in [a-off,a+off,b+off,a-off,b+off,b-off]:
						mesh.surface_set_color(color);mesh.surface_add_vertex(v)
	mesh.surface_end()
	var glow:=MeshInstance3D.new()
	glow.name="CheckpointBearLightning";glow.mesh=mesh
	glow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glow.visible=false
	anchor.add_child(glow);_arcs.append(glow)

func clear()->void:
	if is_instance_valid(_mesh) and is_instance_valid(_finish) and _mesh.get_surface_override_material(0)==_finish:
		_mesh.set_surface_override_material(0,_original)
	for attached in _mounts:
		if is_instance_valid(attached):attached.free()
	_mounts.clear();_arcs.clear();_model=null;_mesh=null;_finish=null;_original=null
	_mask_stage=-1;_last_count=-1;_last_total=-1;_last_ended=false
