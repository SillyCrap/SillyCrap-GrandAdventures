extends Node3D
## Isolated dungeon; controller owns visit, seat identity and eventual reward.
signal dungeon_finished(seat:int, receipt:String)
const RECEIPT:="cauldron_reincarnation_bell_preview"
const BELL=preload("res://assets/models/kit/bell_post.glb")
const BRIDGE=preload("res://assets/models/kit/bridge_stone.glb")
const LANTERN=preload("res://assets/models/kit/lantern_post.glb")
const ROCK=preload("res://assets/textures/painted/rock.png")
const ROCK_N=preload("res://assets/textures/painted/rock_n.png")
const STONE=preload("res://assets/textures/painted/cobbles.png")
const STONE_N=preload("res://assets/textures/painted/cobbles_n.png")
const GATE=preload("res://assets/models/kit/dock_gate.glb")
const PATH=preload("res://assets/shared/world_detail/stony_dirt_path_color.webp")
const PATH_N=preload("res://assets/shared/world_detail/stony_dirt_path_normal.webp")
const PATH_R=preload("res://assets/shared/world_detail/stony_dirt_path_roughness.webp")
const VESSEL=preload("res://assets/models/dungeons/reincarnation_cauldron.glb")
const TRIAL_BELL=preload("res://assets/models/dungeons/reincarnation_trial_bell.glb")
const CAVE_HONEY:Mesh=preload("res://assets/models/bog/cave_honey.res")
const REAL_SMOKE_TEXTURE=preload("res://assets/textures/weather/smoke_billow.png")
const SOURCE_HALO=preload("res://shaders/dungeons/cauldron_source_halo.gdshader")
const CAULDRON_POOL=preload("res://shaders/dungeons/cauldron_honey_pool.gdshader")
const REAL_OOZE=preload("res://shaders/honey_ooze.gdshader")
const CAULDRON_HAZE=preload("res://shaders/dungeons/cauldron_honey_haze.gdshader")
const DRAGON_RELIEF=preload("res://assets/models/dungeons/reincarnation_dragon_relief.glb")
const PACK_HERO=preload("res://assets/models/dungeons/original_rock_packs/bee_honey_overhang.gltf")
const PACK_BEE=preload("res://assets/models/dungeons/original_rock_packs/bee_honey_overhang_runtime.gltf")
const PACK_CRAGS:Array[PackedScene]=[
	preload("res://assets/models/dungeons/original_rock_packs/snow_crag_a_runtime.gltf"),
	preload("res://assets/models/dungeons/original_rock_packs/snow_crag_b_runtime.gltf"),
	preload("res://assets/models/dungeons/original_rock_packs/snow_crag_c_runtime.gltf"),
	preload("res://assets/models/dungeons/original_rock_packs/snow_crag_d_runtime.gltf"),
	preload("res://assets/models/dungeons/original_rock_packs/snow_curved_cliff_runtime.gltf")]
const PACK_BALCONY=preload("res://assets/models/dungeons/original_rock_packs/cliff_rock_balcony_runtime.gltf")
const PACK_PAGODA=preload("res://assets/models/dungeons/original_rock_packs/cliff_pagoda_rock_runtime.gltf")
const PACK_STAIRS=preload("res://assets/models/dungeons/original_rock_packs/cliff_rock_stairs_runtime.gltf")
const STONE_BASE=preload("res://assets/models/kit/base_stone.glb")
const STONE_WALL=preload("res://assets/models/kit/wall_stone.glb")
const CLIFF_DIFF=preload("res://assets/textures/cloud_dock_stone/headwall_albedo.webp")
const CLIFF_RELIEF=preload("res://assets/textures/cloud_dock_stone/headwall_relief.webp")
const STONE_DIFF=preload("res://assets/textures/cloud_dock_stone/footing_albedo.webp")
const STONE_NORMAL=preload("res://assets/textures/cloud_dock_stone/footing_normal.webp")
const CHIME=preload("res://assets/audio/bees/great_bell.ogg")
const FLOW=preload("res://assets/audio/bog/honey_pour_loop.ogg")
const BELL_POS:Array[Vector3]=[Vector3(-10.5,0,13),Vector3(10.5,0,13),Vector3(0,0,7)]
# Lowest bell is the largest; ring upward in physical pitch: large, medium, small.
const SEQUENCE:Array[int]=[1,2,0]
const PITCH:Array[float]=[1.38,0.73,1.0]
const SIZES:Array[float]=[2.6,4.0,3.3]
const MASK:=1
var _owner:int=0
var _step:int=0
var _opened:=false
var _finished:=false
var _gate:StaticBody3D
var _tool:Node3D
var _bells:Array[Node3D]=[]
var _tones:Array[AudioStreamPlayer3D]=[]
var _bell_tweens:Array[Tween]=[]
var _channels:Array[MeshInstance3D]=[]
var _indicators:Array[MeshInstance3D]=[]
var _last_actor:int=0
var _last_t:float=-INF
var _rock:StandardMaterial3D
var _stone:StandardMaterial3D
var _basin_rock:StandardMaterial3D
var _bronze:StandardMaterial3D
var _gold:StandardMaterial3D
var _lit:StandardMaterial3D
var _dull:StandardMaterial3D
var _flow:ShaderMaterial
var _ooze:ShaderMaterial
var _native_honey_falls:Array[MeshInstance3D]=[]
var _native_haze:MultiMeshInstance3D
var _pressure_lamp:OmniLight3D
var _dungeon_camera_environment:Environment
var _source_halos:Array[MeshInstance3D]=[]
var _honey_underlights:Array[OmniLight3D]=[]
var _local_crystal_lights:Array[OmniLight3D]=[]
var _cliff:StandardMaterial3D
var _masonry:StandardMaterial3D
var _mist:ShaderMaterial
var _cavern_surfaces:Array[MeshInstance3D]=[]
var _pack_formations:Array[Node3D]=[]
var _pack_materials:Dictionary={}
var _flowstone:StandardMaterial3D

func _ready()->void:
	_rock=_material(Color("#756b61"),0.0,0.92)
	_rock.albedo_texture=ROCK;_rock.normal_enabled=true;_rock.normal_texture=ROCK_N;_rock.uv1_triplanar=true;_rock.uv1_scale=Vector3.ONE*0.4
	_stone=_material(Color("#b4a28d"),0.0,0.9)
	_stone.albedo_texture=STONE;_stone.normal_enabled=true;_stone.normal_texture=STONE_N;_stone.uv1_triplanar=true;_stone.uv1_scale=Vector3.ONE*0.65
	_basin_rock=_material(Color("#5a4b39"),0.0,0.83)
	_basin_rock.albedo_texture=PATH;_basin_rock.normal_enabled=true;_basin_rock.normal_texture=PATH_N;_basin_rock.roughness_texture=PATH_R;_basin_rock.uv1_triplanar=true;_basin_rock.uv1_scale=Vector3.ONE*0.48
	_bronze=_material(Color("#7b5330"),0.8,0.53)
	_gold=_material(Color("#bd8d38"),0.83,0.38)
	_lit=_material(Color("#ffbb46"),0.15,0.32,2.0)
	_dull=_material(Color("#51402d"),0.42,0.8)
	_make_stone_donors()
	_make_flow()
	_build()

# Isolated legacy previews retain their visual-only receipt. Campaign
# callers must arm the same current visit before physical tool pickup.
const DUNGEON_REWARD_GUARD=preload("res://scripts/dungeons/dungeon_reward_guard.gd")
var _reward_guard:=DUNGEON_REWARD_GUARD.new()
func bind_dungeon_encounter(encounter:Node,required:bool=true)->bool:
	return _reward_guard.bind(encounter,self,"cauldron_of_reincarnation",required)
func require_campaign_combat(visit_key:String="")->void:
	_reward_guard.require_campaign(visit_key,self,"cauldron_of_reincarnation")
func combat_reward_ready(seat:int=0,actor:Node3D=null)->bool:
	return _reward_guard.reward_ready(self,"cauldron_of_reincarnation",seat,actor)
func campaign_combat_reward_ready(seat:int,actor:Node3D,visit_key:String)->bool:
	return _reward_guard.campaign_ready(self,"cauldron_of_reincarnation",seat,actor,visit_key)

## Shared Cauldron mode is a deliberate controller-owned host group. Individual
## native enter tokens remain distinct; this key never changes on join/exit.
var _group_key: String=""
var _group_members:Dictionary={}
var _group_claims:Dictionary={}
var _group_press:Dictionary={}

func begin_shared_group(key:String)->bool:
	if _owner!=0 or not _group_key.is_empty() or key.is_empty():return false
	_reward_guard.reset_visit(self,"cauldron_of_reincarnation")
	_group_key=key;_group_members.clear();_group_claims.clear();_group_press.clear()
	require_campaign_combat(key)
	return true

func abort_empty_shared_group(key:String)->bool:
	if key!=_group_key or not _group_members.is_empty():return false
	_reward_guard.reset_visit(self,"cauldron_of_reincarnation")
	_group_key="";_group_claims.clear();_group_press.clear();_reset_room()
	return true

func add_shared_member(key:String,seat:int,actor:CharacterBody3D,enter_token:int,reward_eligible:bool)->bool:
	if _group_key.is_empty() or key!=_group_key or seat<1 or seat>5 or enter_token<=0 or _group_members.has(seat) or not is_instance_valid(actor) or not actor.is_inside_tree() or actor.get_world_3d()!=get_world_3d():return false
	for member:Dictionary in _group_members.values():
		if int(member.actor)==actor.get_instance_id():return false
	_group_members[seat]={"actor":actor.get_instance_id(),"token":enter_token,"reward_eligible":reward_eligible}
	var encounter:=_reward_guard._current(self,"cauldron_of_reincarnation")
	if is_instance_valid(encounter) and not encounter.add_group_seat(seat,actor,key):
		_group_members.erase(seat);return false
	_group_press.erase(seat)
	_update_shared_tool()
	return true

func shared_member_valid(key:String,seat:int,actor:CharacterBody3D,enter_token:int)->bool:
	var member:Dictionary=_group_members.get(seat,{})
	return not _group_key.is_empty() and key==_group_key and not member.is_empty() and is_instance_valid(actor) and int(member.actor)==actor.get_instance_id() and int(member.token)==enter_token

func shared_reward_eligible(key:String,seat:int,actor:CharacterBody3D,enter_token:int)->bool:
	return shared_member_valid(key,seat,actor,enter_token) and bool(_group_members[seat].get("reward_eligible",false))

func shared_challenge_complete(key:String)->bool:
	return not _group_key.is_empty() and key==_group_key and _opened and combat_reward_ready()

func shared_group_key()->String:return _group_key
func shared_member_seats()->Array:return _group_members.keys().duplicate()
func shared_claimed(seat:int)->bool:return _group_claims.has(seat)

## Exact existing member/token replacement; never rerun admission or
## reward eligibility. The host controller authenticates this same-seat
## transaction before reaching the physical room/encounter.
func replace_shared_member(key:String,seat:int,old:CharacterBody3D,next:CharacterBody3D,enter_token:int)->bool:
	if not shared_member_valid(key,seat,old,enter_token) or not is_instance_valid(next) or next==old or not next.is_inside_tree() or next.get_world_3d()!=get_world_3d():return false
	for id:int in _group_members:
		if id!=seat and int(_group_members[id].actor)==next.get_instance_id():return false
	var encounter:=_reward_guard._current(self,"cauldron_of_reincarnation")
	if not is_instance_valid(encounter) or not encounter.handoff_group_seat(seat,old,next,key):return false
	_group_members[seat].actor=next.get_instance_id()
	_group_press.erase(seat)
	return true

func remove_shared_member(key:String,seat:int,actor:CharacterBody3D,enter_token:int)->bool:
	if not shared_member_valid(key,seat,actor,enter_token):return false
	return remove_shared_member_identity(key,seat,actor.get_instance_id(),enter_token)

## Only called from the trusted controller's exact failed handoff recovery
## after the actual replacement body reaches the prior ordinary kettle.
## The old object may already have been freed, but the original binding,
## token and group key still have to agree. No eligibility is transferred.
func remove_shared_member_identity(key:String,seat:int,old_id:int,enter_token:int)->bool:
	var member:Dictionary=_group_members.get(seat,{})
	if old_id<=0 or key!=_group_key or _group_key.is_empty() or member.is_empty() or int(member.actor)!=old_id or int(member.token)!=enter_token:return false
	var encounter:=_reward_guard._current(self,"cauldron_of_reincarnation")
	if is_instance_valid(encounter):encounter.remove_seat(seat)
	_group_members.erase(seat);_group_press.erase(seat)
	# Keep group-scoped once-only claim even if the same seat rejoins.
	if _group_members.is_empty():
		_reward_guard.reset_visit(self,"cauldron_of_reincarnation")
		_group_key="";_group_claims.clear();_group_press.clear()
		_reset_room()
	else:_update_shared_tool()
	return true

func _update_shared_tool()->void:
	if _group_key.is_empty():return
	_finished=not _group_members.is_empty()
	for slot:int in _group_members:
		if bool(_group_members[slot].get("reward_eligible",false)) and not _group_claims.has(slot):_finished=false;break
	if is_instance_valid(_tool):_tool.visible=not _finished

func _shared_actor(seat:int,actor:Node3D)->bool:
	if not is_instance_valid(actor):return false
	var member:Dictionary=_group_members.get(seat,{})
	return not _group_key.is_empty() and not member.is_empty() and int(member.actor)==actor.get_instance_id()

func begin(seat:int)->bool:
	if _owner!=0 or seat<1 or seat>5 or not _group_key.is_empty():return false
	_reward_guard.reset_visit(self,"cauldron_of_reincarnation")
	_owner=seat
	return true

func entry_position()->Vector3:return $EntryMarker.global_position
func exit_position()->Vector3:return $ExitGate.global_position

func interact(seat:int, actor:Node3D)->String:
	if not is_instance_valid(actor) or not actor is CharacterBody3D:return ""
	var grouped:=not _group_key.is_empty()
	if (grouped and not _shared_actor(seat,actor)) or (not grouped and (_owner!=seat or _owner==0)):return ""
	if not actor.is_inside_tree() or not actor.is_on_floor() or actor.get_world_3d()!=get_world_3d():return ""
	# Collective bell state, independent deliberate press per admitted seat.
	if "last_interact_t" in actor:
		var t:=float(actor.last_interact_t)
		if not is_finite(t):return ""
		if grouped:
			if t<=float(_group_press.get(seat,-INF)):return ""
			_group_press[seat]=t
		else:
			if _last_actor==actor.get_instance_id() and t<=_last_t:return ""
			_last_actor=actor.get_instance_id();_last_t=t
	if (not grouped and _finished) or (grouped and _group_claims.has(seat)):return ""
	var p:=to_local(actor.global_position)
	if absf(p.y)>0.75:return ""
	if _opened:
		if _gate.position.y>=4.1 and Vector2(p.x,p.z-27.0).length()<1.9 and _visible(actor,to_global(Vector3(0,1.4,27))):
			if grouped and not bool(_group_members[seat].get("reward_eligible",false)):return ""
			if not combat_reward_ready(seat,actor):return ""
			if grouped:
				_group_claims[seat]=true;_update_shared_tool()
			else:_finished=true;_tool.hide()
			dungeon_finished.emit(seat,RECEIPT)
			return RECEIPT
		return ""
	for i:int in range(BELL_POS.size()):
		var q:=BELL_POS[i]
		if Vector2(p.x-q.x,p.z-q.z).length()>2.15 or not _visible(actor,to_global(q+Vector3.UP*1.0)):continue
		_ring(i)
		return "bell_rung"
	return ""

func _visible(actor:CharacterBody3D, dest:Vector3)->bool:
	var hit:=get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(actor.global_position+Vector3.UP*0.7,dest,MASK,[actor.get_rid()]))
	return hit.is_empty() or hit.position.distance_to(dest)<0.55

func _ring(index:int)->void:
	if DisplayServer.get_name()!="headless":_tones[index].play()
	var bell:=_bells[index]
	if is_instance_valid(_bell_tweens[index]):_bell_tweens[index].kill()
	var tween:=create_tween();_bell_tweens[index]=tween;tween.tween_property(bell,"rotation:z",0.09,0.13);tween.tween_property(bell,"rotation:z",-0.055,0.2);tween.tween_property(bell,"rotation:z",0.0,0.3)
	if index==SEQUENCE[_step]:_step+=1
	else:_step=1 if index==SEQUENCE[0] else 0
	for i:int in range(3):
		_channels[i].visible=i<_step
		_indicators[i].material_override=_lit if i<_step else _dull
	if _step==3:_opened=true

func _physics_process(delta:float)->void:
	if _opened and is_instance_valid(_gate):_gate.position.y=move_toward(_gate.position.y,4.5,delta*2.1)

func _material(c:Color,metal:float,rough:float,emission:float=0.0)->StandardMaterial3D:
	var m:=StandardMaterial3D.new();m.albedo_color=c;m.metallic=metal;m.roughness=rough
	if emission>0:m.emission_enabled=true;m.emission=c;m.emission_energy_multiplier=emission
	return m

func _mesh(m:Mesh,p:Vector3,mat:Material,parent:Node3D=self)->MeshInstance3D:
	var n:=MeshInstance3D.new();n.mesh=m;n.material_override=mat;parent.add_child(n);n.position=p
	if mat==_flow:n.name="GoldenFlow"
	return n

func _solid(shape:Shape3D,p:Vector3)->StaticBody3D:
	var b:=StaticBody3D.new();b.collision_layer=MASK;b.collision_mask=0
	var c:=CollisionShape3D.new();c.shape=shape;b.add_child(c);add_child(b);b.position=p;return b

func _box(p:Vector3,s:Vector3,mat:Material,collide:bool=true)->MeshInstance3D:
	var m:=BoxMesh.new();m.size=s;var n:=_mesh(m,p,mat)
	if collide:
		var sh:=BoxShape3D.new();sh.size=s;_solid(sh,p)
	return n

func _disk(p:Vector3,r:float,h:float,mat:Material,collide:bool=true)->MeshInstance3D:
	var m:=CylinderMesh.new();m.top_radius=r;m.bottom_radius=r;m.height=h;m.radial_segments=80
	var n:=_mesh(m,p,mat)
	if collide:
		var sh:=CylinderShape3D.new();sh.radius=r;sh.height=h;_solid(sh,p)
	return n

func _asset(scene:PackedScene,p:Vector3,s:Vector3,ry:float=0.0)->Node3D:
	var n:=scene.instantiate() as Node3D;add_child(n);n.position=p;n.scale=s;n.rotation.y=ry;return n

func _rock_fit(scene:PackedScene,p:Vector3,dimensions:Vector3,ry:float)->Node3D:
	var n:=scene.instantiate() as Node3D;add_child(n)
	var bounds:=AABB();var first:=true
	for m:MeshInstance3D in n.find_children("*","MeshInstance3D",true,false):
		var a:=n.global_transform.affine_inverse()*m.global_transform*m.get_aabb()
		bounds=a if first else bounds.merge(a);first=false
	n.scale=dimensions/bounds.size.max(Vector3.ONE*0.001);n.position=p;n.rotation.y=ry
	return n

func _source_halo(p:Vector3,c:Color,diameter:float,strength:float)->void:
	var halo:=ShaderMaterial.new();halo.shader=SOURCE_HALO
	halo.set_shader_parameter("source_tint",c)
	halo.set_shader_parameter("halo_strength",strength)
	var quad:=QuadMesh.new();quad.size=Vector2.ONE*diameter
	var n:=_mesh(quad,p,halo);n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_source_halos.append(n)

func _point(p:Vector3,c:Color,energy:float,r:float)->OmniLight3D:
	var l:=OmniLight3D.new();l.light_color=c;l.light_energy=energy;l.omni_range=r;l.shadow_enabled=false;add_child(l);l.position=p;return l

func _make_stone_donors()->void:
	var image:=CLIFF_RELIEF.get_image()
	if image.is_compressed():image.decompress()
	var normal:=Image.create_empty(image.get_width(),image.get_height(),false,Image.FORMAT_RGB8)
	var rough:=Image.create_empty(image.get_width(),image.get_height(),false,Image.FORMAT_L8)
	for y:int in range(image.get_height()):
		for x:int in range(image.get_width()):
			var c:=image.get_pixel(x,y);var nx:=c.r*2.-1.;var ny:=c.g*2.-1.
			normal.set_pixel(x,y,Color(c.r,c.g,sqrt(maxf(0.0,1.-nx*nx-ny*ny))*0.5+0.5))
			rough.set_pixel(x,y,Color(c.b,c.b,c.b))
	normal.generate_mipmaps();rough.generate_mipmaps()
	_cliff=_material(Color("#999080"),0.0,0.96);_cliff.albedo_texture=CLIFF_DIFF;_cliff.normal_enabled=true;_cliff.normal_texture=ImageTexture.create_from_image(normal);_cliff.roughness_texture=ImageTexture.create_from_image(rough);_cliff.uv1_triplanar=true;_cliff.uv1_triplanar_sharpness=2.;_cliff.uv1_world_triplanar=true;_cliff.uv1_scale=Vector3.ONE*0.33;_cliff.cull_mode=BaseMaterial3D.CULL_DISABLED
	_flowstone=_cliff.duplicate() as StandardMaterial3D;_flowstone.albedo_color=Color("#bcad90");_flowstone.roughness=.77;_flowstone.normal_scale=.66
	_masonry=_material(Color("#84725b"),0.0,0.83);_masonry.albedo_texture=STONE_DIFF;_masonry.normal_enabled=true;_masonry.normal_texture=STONE_NORMAL;_masonry.uv1_triplanar=true;_masonry.uv1_scale=Vector3.ONE*0.72
	_mist=ShaderMaterial.new();_mist.shader=CAULDRON_HAZE
	_mist.set_shader_parameter("billow",REAL_SMOKE_TEXTURE)
	_mist.set_shader_parameter("thick",.21)
	_mist.set_shader_parameter("dimensional_mix",.36)
	_mist.set_shader_parameter("secs",39.0)

func _make_flow()->void:
	# Claude's actual honey pool shader with restrained Cauldron purple body
	# currents, and the original unmodified honey ooze shader/optics.
	_flow=ShaderMaterial.new();_flow.shader=CAULDRON_POOL
	_flow.set_shader_parameter("below",.67);_flow.set_shader_parameter("lake",1.0)
	_flow.set_shader_parameter("comes",Vector2(.10,1.0))
	_flow.set_shader_parameter("chamber_origin",global_position)
	_ooze=ShaderMaterial.new();_ooze.shader=REAL_OOZE
	for k:String in {"speed":3.6,"fold":1.35,"drawn":.45,"broad":2.4,"dense":4.42,"backlit":.08}:
		_ooze.set_shader_parameter(k,{"speed":3.6,"fold":1.35,"drawn":.45,"broad":2.4,"dense":4.42,"backlit":.08}[k])


func _liquid_ribbon(points:Array[Vector3],widths:Array[float])->MeshInstance3D:
	var surf:=SurfaceTool.new();surf.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i:int in range(points.size()-1):
		var a:=points[i];var b:=points[i+1]
		var axis:=Vector3.UP.cross(b-a).normalized()
		if axis.length()<0.05:axis=Vector3.RIGHT
		var q:Array[Vector3]=[a-axis*widths[i]*.5,a+axis*widths[i]*.5,b+axis*widths[i+1]*.5,b-axis*widths[i+1]*.5]
		for k:int in [0,2,1,0,3,2]:
			var across:float=float(k==1 or k==2)
			var along_:float=float(i+(1 if k>=2 else 0))/float(points.size()-1)
			surf.set_uv(Vector2(across*widths[i],along_*a.distance_to(points[-1])))
			surf.set_uv2(Vector2(along_,absf(across*2.-1.)))
			surf.set_color(Color(0.,0.,0.,.85));surf.add_vertex(q[k])
	surf.generate_normals();surf.generate_tangents()
	var n:=_mesh(surf.commit(),Vector3.ZERO,_ooze);n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;return n

func _gold_basin()->void:
	var surf:=SurfaceTool.new();surf.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Irregular elliptical outline; submerged physical floor remains unchanged.
	for i:int in range(96):
		var a:=float(i)*TAU/96.;var b:=float(i+1)*TAU/96.
		var ra:=1.+.025*sin(a*7.)+.018*cos(a*13.)
		var rb:=1.+.025*sin(b*7.)+.018*cos(b*13.)
		for v:Vector3 in [Vector3(0,-2.02,13.),Vector3(cos(b)*20.5*rb,-2.02,13.+sin(b)*22.0*rb),Vector3(cos(a)*20.5*ra,-2.02,13.+sin(a)*22.0*ra)]:
			surf.set_color(Color(0.,0.,0.,.92));surf.set_uv(Vector2(v.x,v.z)*.03);surf.add_vertex(v)
	surf.generate_normals();var basin:=_mesh(surf.commit(),Vector3.ZERO,_flow);basin.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _pack_formation(scene:PackedScene,center:Vector3,dimensions:Vector3,angle:float,full:bool=false,dry:bool=false)->void:
	# The native glTF geometry and atlas are exact original/faithful lower
	# pack variants. Cave tint multiplies (not replaces) their original albedo.
	var n:=scene.instantiate() as Node3D;add_child(n)
	var bounds:=AABB();var first:=true
	for m:MeshInstance3D in n.find_children("*","MeshInstance3D",true,false):
		var a:=n.global_transform.affine_inverse()*m.global_transform*m.get_aabb()
		bounds=a if first else bounds.merge(a);first=false
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i:int in range(m.mesh.get_surface_count()):
			var base:=m.get_active_material(i) as StandardMaterial3D
			if base!=null:
				var key:=str(base.get_instance_id())+":"+str(dry)
				if not _pack_materials.has(key):
					var mat:=base.duplicate() as StandardMaterial3D
					if dry:mat.albedo_color*=Color(.57,.43,.31)
					mat.roughness=.88
					_pack_materials[key]=mat
				m.set_surface_override_material(i,_pack_materials[key])
	for physics:CollisionObject3D in n.find_children("*","CollisionObject3D",true,false):
		physics.collision_layer=0;physics.collision_mask=0
	if first or bounds.size.x<=.001 or bounds.size.y<=.001 or bounds.size.z<=.001:n.queue_free();return
	n.scale=dimensions/bounds.size.max(Vector3.ONE*.001);n.rotation.y=angle
	n.position=center-n.basis*bounds.get_center()
	n.set_meta("original_pack",scene.resource_path);n.set_meta("full_topology",full);_pack_formations.append(n)

func _pack_walls()->void:
	# Layer the actual sculpted geological faces, with the unlit backing
	# shell only closing distant gaps. Keep 14m-radius dry route/camera clear.
	for i:int in range(14):
		var a:=float(i)*TAU/14.;var r:=23.5+.9*sin(i*2.41)+_recess(a)*.42
		var yaw:=atan2(-cos(a),-sin(a))+.11*sin(i*1.3)
		_pack_formation(PACK_CRAGS[i%5],Vector3(cos(a)*r,3.1+1.1*cos(i*2.7),14.+sin(a)*r),Vector3(11.8+1.8*sin(i),11.6+2.2*cos(i*1.8),8.0),yaw,false,true)
		_pack_formation(PACK_CRAGS[(i+2)%5],Vector3(cos(a)*(r+2.2),11.35+1.3*sin(i),14.+sin(a)*(r+2.2)),Vector3(12.6,9.0+1.4*sin(i*1.6),8.6),yaw+.3,false,true)
	# A genuinely hanging golden stalactite source, close enough to show
	# full original topology. Repeated shelves preserve the same 4K atlas
	# with the already validated 42K Runtime derivative.
	_pack_formation(PACK_HERO,Vector3(0.,14.5,17.9),Vector3(12.3,7.1,10.5),.42,true,false)
	for i:int in range(6):
		var a:=float(i)*TAU/6.+.34;var r:=19.6+1.3*cos(i*1.5)
		_pack_formation(PACK_BEE,Vector3(cos(a)*r,15.2+1.6*sin(i),14.+sin(a)*r),Vector3(11.7,7.0,10.7),atan2(-cos(a),-sin(a)),false,false)
	# Real ancient cliff alcove modules: recessed wooden balcony and pagoda
	# remain architectural silhouettes in the larger abandoned cavern.
	_pack_formation(PACK_BALCONY,Vector3(-22.2,5.8,19.5),Vector3(8.2,9.4,6.3),PI*.5,false,false)
	_pack_formation(PACK_PAGODA,Vector3(22.5,6.5,24.6),Vector3(8.7,11.0,7.1),-PI*.5,false,false)
	_pack_formation(PACK_STAIRS,Vector3(-17.6,3.3,34.7),Vector3(8.8,7.4,6.5),-.24,false,true)
	# Actual Bee shelf supplies waterfalls' physical-looking sources.
	for side:float in [-1.,1.]:
		_pack_formation(PACK_BEE,Vector3(side*18.6,13.8,35.2),Vector3(8.2,5.8,6.6),side*.32,false,false)

func _recess(a:float)->float:
	# Three broad, naturally shadowed chambers recessed behind foreground
	# buttresses. A fourth opens towards the old entrance side; no door illusion.
	var recess:=0.0
	for center:float in [0.18,PI-.22,PI/2.0]:
		var delta:=absf(wrapf(a-center,-PI,PI))
		recess+=7.2*exp(-pow(delta/.31,2.0))
	return recess

func _ring_surface(rows:Array[Array],material:Material,name_:String)->MeshInstance3D:
	var surf:=SurfaceTool.new();surf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count:int=rows[0].size()
	for row:int in range(rows.size()-1):
		for j:int in range(count):
			var k:=(j+1)%count
			for v:Vector3 in [rows[row][j],rows[row][k],rows[row+1][k],rows[row][j],rows[row+1][k],rows[row+1][j]]:
				surf.set_uv(Vector2(v.x+v.z,v.y)*.17);surf.add_vertex(v)
	surf.generate_normals();var n:=_mesh(surf.commit(),Vector3.ZERO,material);n.name=name_;n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;_cavern_surfaces.append(n);return n

func _cave_vault()->void:
	# Irregular rising bedrock shore, broad ledges, deep side/back alcoves and
	# an enclosed continuous ribbed vault. All are decorative over existing
	# physics; the expanding lake surface continues under these rock banks.
	var bank:Array[Array]=[]
	for row:int in range(8):
		var points:Array[Vector3]=[]
		var u:=float(row)/7.0
		for j:int in range(128):
			var a:=float(j)*TAU/128.
			var r:=lerpf(15.5,25.1,u)+(.55+.8*u)*sin(a*7.0+u*3.1)+.45*cos(a*17.+u*2.2)
			r+=_recess(a)*smoothstep(.35,1.,u)
			var y:=lerpf(-2.24,.7,u)+1.45*sin(u*PI)*sin(a*4.8+u*5.)+.24*cos(a*13.)
			points.append(Vector3(cos(a)*r,y,14.+sin(a)*r))
		bank.append(points)
	_ring_surface(bank,_flowstone,"LayeredCavernShore")
	var shell:Array[Array]=[]
	for row:int in range(18):
		var u:=float(row)/17.
		var y:=lerpf(-3.,16.0,u)
		var points:Array[Vector3]=[]
		for j:int in range(128):
			var a:=float(j)*TAU/128.
			var deform:=1.65*sin(a*5.0+u*2.8)+.9*sin(a*13.0-u*4.4)+.43*cos(a*29.0+u*6.)
			var base:=lerpf(22.3,25.4,u)+deform
			var r:=base+_recess(a)*(.35+.65*sin(u*PI))
			points.append(Vector3(cos(a)*r,y+.55*sin(a*8.+u*10.)+.37*cos(a*16.-u*8.0),14.+sin(a)*r))
		shell.append(points)
	_ring_surface(shell,_cliff,"ContinuousRockBank")
	var vault:Array[Array]=[]
	for row:int in range(14):
		var u:=float(row)/13.;var points:Array[Vector3]=[]
		var radius:=lerpf(26.2,0.45,u)
		for j:int in range(128):
			var a:=float(j)*TAU/128.
			var wave:=1.+.065*sin(a*7.+row*.66)+.048*cos(a*13.-row*.8)
			var height:=15.0+8.2*u+1.2*sin(a*5.+u*8.)*(1.-u)+.52*cos(a*17.+row)*(1.-u)
			points.append(Vector3(cos(a)*radius*wave,height,14.+sin(a)*radius*wave))
		vault.append(points)
	_ring_surface(vault,_cliff,"DeepCavernVault")
	_pack_walls()
	# Stalactite / flowstone reliefs are actual irregular tapering lofts whose
	# upper extents meet the vault. Shore columns start below the honey.
	for i:int in range(24):
		var a:=float(i)*TAU/24.+.12*sin(i*3.)
		var r:=17.6+2.8*sin(i*1.79)+1.1*cos(i*2.9)
		var height:=16.9+1.5*sin(i*1.7)
		var len_:=3.4+3.0*(.5+.5*sin(i*2.32))
		_spire(Vector3(cos(a)*r,height,14.+sin(a)*r),1.05+.68*(.5+.5*cos(i*2.)),len_,-1.0,i)
	for i:int in range(18):
		var a:=float(i)*TAU/18.+.08*cos(i*2.0)
		var r:=17.7+1.6*sin(i*1.68)
		_spire(Vector3(cos(a)*r,-2.6,14.+sin(a)*r),.8+1.0*(.5+.5*sin(i*2.4)),2.1+3.3*(.5+.5*cos(i*1.8)),1.0,i+31)
		

func _spire(base:Vector3,radius:float,length_:float,axis:float,seed_:int)->void:
	var rows:Array[Array]=[]
	for row:int in range(12):
		var u:=float(row)/11.
		var r:=radius*pow(1.-u,.67)*(.82+.18*sin(u*18.+seed_))+0.035
		var points:Array[Vector3]=[]
		for j:int in range(18):
			var a:=float(j)*TAU/18.;var f:=1.+.21*sin(a*3.+u*6.+seed_)+.11*cos(a*7.+u*9.)
			points.append(base+Vector3(cos(a)*r*f+.25*u*sin(seed_*.8),axis*length_*u,sin(a)*r*f+.21*u*cos(seed_*1.2)))
		rows.append(points)
	_ring_surface(rows,_flowstone,"NaturalFlowstone")


func _native_honey_fall(side:float)->void:
	# Authentic Claude original waterfall mesh: all original vertices, UV,
	# UV2 and thickness color unchanged. Recenter original terrain-space
	# coordinates into this room and orient original downhill +Z toward -Z.
	var n:=_mesh(CAVE_HONEY,Vector3.ZERO,_ooze)
	n.scale=Vector3(4.5,14.0,10.3)/CAVE_HONEY.get_aabb().size
	n.rotation.y=PI+side*.12
	n.position=Vector3(side*14.6,5.0,30.0)-n.basis*CAVE_HONEY.get_aabb().get_center()
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_native_honey_falls.append(n)

func _cavern_light_sources()->void:
	# Seven small submerged gold/violet pools, not a screen-space color wash.
	# The real honey shader does its own refraction and slight body light.
	var under:Array[Vector3]=[Vector3(-8.,-2.15,6.),Vector3(8.,-2.15,6.),Vector3(-15.,-2.15,18.),Vector3(15.,-2.15,18.),Vector3(-7.5,-2.15,26.),Vector3(7.5,-2.15,26.),Vector3(0.,-2.15,32.)]
	for i:int in range(under.size()):
		var c:=Color("#b66aee") if i%3==0 else Color("#f2a74a")
		var q:=under[i]
		_honey_underlights.append(_point(q,c,.37 if i%3==0 else .50,4.4))
	# Actual small dimensional mineral emitters embedded in the cave shore
	# and visible from the route. Their lights stay local to rock.
	var glow:=_material(Color("#692e88"),.13,.43,.44)
	var centers:Array[Vector3]=[Vector3(-17.9,-1.2,7.),Vector3(17.9,-.9,8.),Vector3(-18.4,-.7,19.),Vector3(18.4,-.7,20.),Vector3(-13.7,.5,32.0),Vector3(13.7,.5,32.0)]
	for i:int in range(centers.size()):
		var p:=centers[i]
		for j:int in range(4):
			var crystal:=CylinderMesh.new();crystal.radial_segments=5;crystal.rings=1;crystal.top_radius=.015;crystal.bottom_radius=.17+.09*float(j%2);crystal.height=.48+.22*float((i+j)%3)
			var n:=_mesh(crystal,p+Vector3(.32*sin(j*2.4),crystal.height*.30,.31*cos(j*2.4)),glow);n.rotation.z=.18*sin(j*2.8+i);n.rotation.x=.22*cos(i+j*.8);n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_local_crystal_lights.append(_point(p+Vector3.UP*.42,Color("#bc75e5"),.65,4.2))
		_source_halo(p+Vector3.UP*.42,Color("#bc75e5"),1.8,.20)

func _wall_lantern(at:Vector3,tint:Color,height:float)->void:
	# Visible low-profile paper lamp with bronze suspension rod actually
	# ascending to a nearby cavern flowstone/overhang; actual bounded point
	# light lies inside its glowing body.
	var lamp:=SphereMesh.new();lamp.radius=.40;lamp.height=.94;lamp.radial_segments=24;lamp.rings=12
	_mesh(lamp,at,_material(tint,.0,.6,1.5))
	_source_halo(at,tint,2.65,.36)
	_disk(at+Vector3.UP*.50,.19,.15,_bronze,false)
	_disk(at+Vector3.DOWN*.50,.15,.11,_bronze,false)
	var suspension:=CylinderMesh.new();suspension.top_radius=.034;suspension.bottom_radius=.034;suspension.height=height
	_mesh(suspension,at+Vector3.UP*(height*.5+.55),_bronze)
	_point(at,tint,2.5,7.8)

func _cavern_lantern_sources()->void:
	for side:float in [-1.,1.]:
		for i:int in range(2):
			var z:float=8.5+15.5*i
			# Floor-standing original game lanterns on the bank; the existing
			# shore has no playable collision and light reach trims at 7.8m.
			var p:=Vector3(side*16.5,-1.6,z)
			_asset(LANTERN,p,Vector3.ONE*2.8)
			_point(p+Vector3.UP*2.25,Color("#e5a25d") if i==0 else Color("#b07be0"),2.7,7.8)
			_source_halo(p+Vector3.UP*2.25,Color("#e5a25d") if i==0 else Color("#b07be0"),1.9,.25)
			# Hanging wall lamp, physically attached to original cave ceiling.
			_wall_lantern(Vector3(side*19.0,6.8,z+1.2),Color("#e8b266") if i==0 else Color("#ac7cdf"),9.0)
	# Suspended practicals reveal the true honey-stalactite shelf itself,
	# rather than brightening the world/black gaps or adding ambient fill.
	_wall_lantern(Vector3(0.,10.65,17.4),Color("#f4ad59"),5.5)
	_wall_lantern(Vector3(-13.9,10.7,17.8),Color("#c08be0"),6.1)
	_wall_lantern(Vector3(13.9,10.7,17.8),Color("#e5b173"),6.1)

func _vapor(_pos:Vector3,_scale_:float)->void:
	# Retained call sites are conceptual source positions only. Native cloud
	# is a single instanced draw assembled once after all sources are known.
	pass

func _notification(what:int)->void:
	if what==NOTIFICATION_TRANSFORM_CHANGED and is_instance_valid(_native_haze):
		_mist.set_shader_parameter("mid",to_global(Vector3(0,-1.8,14.)))
		_flow.set_shader_parameter("chamber_origin",global_position)

func _native_honey_haze()->void:
	var paths:Array[Array]=[
		[Vector3(-12.0,.0,25.),Vector3(-14.0,1.05,20.),Vector3(-15.5,1.3,13.),Vector3(-12.,1.05,6.),Vector3(-8.,.65,2.)],
		[Vector3(12.,.0,25.),Vector3(14.5,1.05,20.),Vector3(16.,1.4,13.),Vector3(12.,1.05,6.),Vector3(8.,.65,2.)],
		[Vector3(0,5.4,14),Vector3(-1.5,6.45,15),Vector3(-4.0,6.9,17),Vector3(-6.0,7.1,19),Vector3(-8.,6.7,21)],
		[Vector3(0,5.4,14),Vector3(1.6,6.5,15),Vector3(4.0,6.8,17),Vector3(6.0,7.1,19),Vector3(8.,6.7,21)]]
	var pic:=Image.create_empty(48,paths.size(),false,Image.FORMAT_RGBAH)
	var mid:=Vector3(0,-1.8,14.)
	for w:int in range(paths.size()):
		var points:Array=paths[w]
		for i:int in range(48):
			var t:=float(i)/47.;var f:=t*float(points.size()-1);var idx:=mini(int(f),points.size()-2)
			var pos:Vector3=points[idx].lerp(points[idx+1],f-float(idx))
			var q:=pos-mid;pic.set_pixel(i,w,Color(q.x,q.y,q.z,t*18.))
	_mist.set_shader_parameter("mid",to_global(mid));_mist.set_shader_parameter("ways",ImageTexture.create_from_image(pic))
	var r:=RandomNumberGenerator.new();r.seed=420
	var quad:=QuadMesh.new();quad.size=Vector2.ONE
	var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.use_custom_data=true;mm.mesh=quad;mm.instance_count=48
	for i:int in range(48):
		mm.set_instance_transform(i,Transform3D(Basis(),mid))
		mm.set_instance_custom_data(i,Color(r.randf(),(float(i)+.5)/48.,(float(i%paths.size())+.5)/float(paths.size()),r.randf_range(-.55,.55)))
	var clouds:=MultiMeshInstance3D.new();clouds.name="NativeClaudeHoneyCloud";clouds.multimesh=mm;clouds.material_override=_mist;clouds.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	clouds.custom_aabb=AABB(Vector3(-21,-4,-4),Vector3(42,20,43));add_child(clouds);_native_haze=clouds;set_notify_transform(true)



func _build()->void:
	# Owner lighting direction: no sun, fake ambient or environment reflection
	# fill. Actual lamps/artifacts and a restrained submerged honey layer light
	# the chamber. The review camera retains normal exposure.
	var e:=Environment.new()
	e.background_mode=Environment.BG_COLOR;e.background_color=Color("#030205")
	e.ambient_light_source=Environment.AMBIENT_SOURCE_DISABLED;e.ambient_light_energy=0.0
	e.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	e.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	# Optional native per-camera preset only, disabled by default: live
	# Compatibility A/B sweeps darkened the frame rather than improving
	# source halos. Shared camera helper can opt in after renderer proof.
	# Actual local source halos remain visible without a renderer-wide pass.
	e.glow_enabled=false;e.glow_intensity=.72;e.glow_strength=1.05;e.glow_bloom=0.0
	e.glow_hdr_threshold=.86;e.glow_hdr_scale=2.0;e.glow_hdr_luminance_cap=8.0
	e.glow_blend_mode=Environment.GLOW_BLEND_MODE_ADDITIVE
	e.set_glow_level(0,.0);e.set_glow_level(1,.65);e.set_glow_level(2,.32);e.set_glow_level(3,.12)
	e.set_glow_level(4,.0);e.set_glow_level(5,.0);e.set_glow_level(6,.0)
	_dungeon_camera_environment=e
	# Full collision floor beneath gold basin; safe dry paths are at y=0.
	_box(Vector3(0,-2.65,13),Vector3(34,1,37),_basin_rock)
	_gold_basin()
	_cave_vault()
	_cavern_light_sources()
	_cavern_lantern_sources()
	_box(Vector3(0,-0.5,3.8),Vector3(6,1,8.6),_stone)
	_disk(Vector3(0,-0.55,14),6.2,1.1,_stone)
	_disk(Vector3(0,-0.21,14),4.1,0.48,_stone,false)
	_annulus_tiles()
	# Two side islands, accessible authored crossings with safe stone deck and railings.
	for side:float in [-1.0,1.0]:
		_disk(Vector3(side*10.5,-0.5,13),3.1,1.0,_stone)
		_box(Vector3(side*7.0,-0.38,13),Vector3(3.7,0.7,2.8),_stone)
		_asset(BRIDGE,Vector3(side*7.0,-0.80,13),Vector3(2.4,1.4,1.85),PI/2)
		# Raised carved stone rails outside the collision-supported walk line.
		for z:float in [11.65,14.35]:
			for j:int in range(5):
				var x:float=side*(5.55+0.75*j)
				var h:float=0.65+0.18*sin(float(j)*PI/4.0)
				_box(Vector3(x,h*0.5,z),Vector3(0.20,h,0.20),_stone)
				_box(Vector3(x,h,z),Vector3(0.32,0.14,0.32),_stone,false)
				if j<4:
					var h2:float=0.65+0.18*sin(float(j+1)*PI/4.0)
					var a:=Vector3(x,h-0.17,z);var b:=Vector3(x+0.75*side,h2-0.17,z)
					var rail:=_box((a+b)*0.5,Vector3(0.16,0.18,a.distance_to(b)),_stone,false);rail.look_at(to_global(b))
		_asset(GATE,Vector3(side*12.4,0,13),Vector3.ONE*5.6,PI/2)
		_asset(LANTERN,Vector3(side*10.2,0,15.4),Vector3.ONE*2.8)
		_point(Vector3(side*10.2,2.45,15.4),Color("#ffad54"),1.8,6.7)
		_source_halo(Vector3(side*10.2,2.45,15.4),Color("#ffad54"),1.8,.27)
		_asset(LANTERN,Vector3(side*10.2,0,10.8),Vector3.ONE*2.3)
		_point(Vector3(side*10.2,1.95,10.8),Color("#e6ab5a"),1.3,5.5)
		_source_halo(Vector3(side*10.2,1.95,10.8),Color("#e6ab5a"),1.75,.24)
	_box(Vector3(0,-0.53,22),Vector3(5,1,10),_stone)
	_box(Vector3(0,-0.48,27.2),Vector3(7,1,5),_stone)
	for side:float in [-1.,1.]:
		_box(Vector3(side*3.9,2,23),Vector3(2.8,4,5),_masonry)
		var gate_veneer:=_rock_fit(STONE_WALL,Vector3(side*3.9,0,20.45),Vector3(2.7,3.8,.45),0.)
		for m:MeshInstance3D in gate_veneer.find_children("*","MeshInstance3D",true,false):m.material_override=_masonry
		_asset(GATE,Vector3(side*6.6,1.6,24),Vector3.ONE*6.5)
	# Physical door seals the one dry rear passage; animate body and collision together.
	var sh:=BoxShape3D.new();sh.size=Vector3(5,3.6,0.6)
	_gate=_solid(sh,Vector3(0,1.8,23))
	var gate_mesh:=BoxMesh.new();gate_mesh.size=sh.size
	_mesh(gate_mesh,Vector3.ZERO,_stone,_gate)
	for i:int in range(7):
		var rib:=BoxMesh.new();rib.size=Vector3(0.13,3.45,0.1);_mesh(rib,Vector3(-2.15+0.7*i,0,0.34),_gold,_gate)
	_asset(GATE,Vector3(0,0,23),Vector3(9.2,8.5,8.5))
	# Giant original bronze cauldron, solid vessel base, molten liquid surface.
	_asset(VESSEL,Vector3(0,0,14),Vector3.ONE*1.55)
	_asset(DRAGON_RELIEF,Vector3(0,0,14),Vector3.ONE*1.55)
	_vapor(Vector3(0,5.25,14),1.8)
	# Honey spill follows actual side profile and stays away from the three
	# sculpted mask centers, narrow neck to spreading pool.
	for side:float in [-1.,1.]:
		var stream:Array[Vector3]=[Vector3(side*1.42,4.77,11.),Vector3(side*1.50,4.25,10.82),Vector3(side*1.61,3.5,10.85),Vector3(side*1.69,2.75,10.75),Vector3(side*1.75,1.8,11.0),Vector3(side*1.78,.65,11.42),Vector3(side*1.83,.08,11.1),Vector3(side*2.05,.08,10.65)]
		_liquid_ribbon(stream,[.16,.19,.18,.22,.23,.25,.39,.51])
	var core:=CylinderShape3D.new();core.radius=3.7;core.height=5.5;_solid(core,Vector3(0,2.75,14))
	_disk(Vector3(0,4.72,14),3.2,0.12,_flow,false)
	_pressure_lamp=_point(Vector3(0,4.9,14),Color("#ffc36b"),3.1,8.2)
	_source_halo(Vector3(0,4.95,14),Color("#ffc36b"),3.9,.24)
	# Small cauldron-foot light represents the glowing honey below the cast.
	_point(Vector3(0,.20,14),Color("#d98a37"),1.8,6.5)
	var pour:=AudioStreamPlayer3D.new();pour.stream=FLOW;pour.volume_db=-23;pour.max_distance=20;add_child(pour);pour.position=Vector3(0,4,14)
	if DisplayServer.get_name()!="headless":pour.play()
	for i:int in range(3):
		# Gold sluice strips are visibly fed after the matching sequence stage.
		var end:=BELL_POS[SEQUENCE[i]]
		var a:=Vector3(end.x,0.045,end.z);var b:=Vector3(0,0.045,14)
		var points:Array[Vector3]=[];var widths:Array[float]=[]
		for j:int in range(13):
			var t:=float(j)/12.;var q:=a.lerp(b,t);q.y=.085
			if absf(end.x)>1.:q.z+=sin(t*PI)*.27
			else:q.x+=sin(t*PI*2.)*.16
			points.append(q);widths.append(.24+.30*sin(t*PI))
		var strip:=_liquid_ribbon(points,widths);strip.hide();_channels.append(strip)
		var lamp:=_disk(Vector3(-1.2+1.2*i,0.08,9.9),0.36-0.075*i,0.14,_dull,false);_indicators.append(lamp)
		_disk(Vector3(-1.2+1.2*i,0.03,9.9),0.43-0.075*i,0.07,_gold,false)
	for i:int in range(3):
		var pos:=BELL_POS[i]
		_asset(BELL,pos+Vector3(0,0,0.7),Vector3.ONE*SIZES[i])
		# Secondary tuned handbell is a separate rigid visual from the authentic
		# rack; swing its suspension pivot, never the whole post.
		var pivot:=Node3D.new();add_child(pivot);pivot.position=pos+Vector3(0,1.25*SIZES[i]/3.3,-0.35)
		var n:=TRIAL_BELL.instantiate() as Node3D;pivot.add_child(n);n.scale=Vector3.ONE*(SIZES[i]/3.3);n.position.y=-0.97*SIZES[i]/3.3
		_bells.append(pivot);_bell_tweens.append(null)
		var tone:=AudioStreamPlayer3D.new();tone.stream=CHIME;tone.pitch_scale=PITCH[i];tone.volume_db=-13;tone.max_distance=27;add_child(tone);tone.position=BELL_POS[i]+Vector3.UP;_tones.append(tone)
		_disk(BELL_POS[i]+Vector3.DOWN*0.12,1.35,0.22,_bronze,false)
	# Exit token physically displayed behind the lock. No campaign inventory is touched.
	_disk(Vector3(0,0.32,27),0.92,0.64,_stone)
	_tool=_asset(TRIAL_BELL,Vector3(0,0.78,27),Vector3.ONE*1.2)
	_point(Vector3(0,1.3,27),Color("#ffbd49"),.78,3.3)
	for side:float in [-1.,1.]:
		_asset(LANTERN,Vector3(side*2.45,0,26.0),Vector3.ONE*2.0)
		_point(Vector3(side*2.45,1.84,26.0),Color("#ffb35c"),1.6,6.0)
		_source_halo(Vector3(side*2.45,1.84,26.0),Color("#ffb35c"),1.9,.28)
	# The exact original non-playable boundary colliders remain unchanged.
	# No redundant hidden older rock meshes are instantiated: the actual
	# source-pack formations now dress these rock banks.
	for side:float in [-1.0,1.0]:
		for i:int in range(5):
			var p:=Vector3(side*21.0,-2,1.0+7.0*i)
			var c:=BoxShape3D.new();c.size=Vector3(4.6,12,6.4);_solid(c,p+Vector3.UP*6)
	for i:int in range(5):
		_asset(GATE,Vector3(-12+6*i,1.4,31),Vector3.ONE*8.3)
	# Brick voussoir arches around the cavern, each built as a radial cut stone wedge.
	for x:float in [-10.0,0.0,10.0]:
		_arch(Vector3(x,0,29.8),3.5,4.5)
	for side:float in [-1.0,1.0]:
		_native_honey_fall(side)
		_spire(Vector3(side*17.2,15.5,34.0),1.05,4.6,-1.0,35)
		_point(Vector3(side*17.6,10.8,32.7),Color("#e9ae55"),.5,4.0)
		_point(Vector3(side*12,-1.88,25),Color("#ffad36"),.65,5.0)
	_native_honey_haze()
	for j:int in range(9):
		var x:float=-12.4+3.1*j
		var y:float=6.8+0.014*x*x
		var lamp:=SphereMesh.new();lamp.radius=0.38;lamp.height=0.87;lamp.radial_segments=24;lamp.rings=12
		var c:=Color("#e64b24") if j%3==0 else Color("#eab543") if j%3==1 else Color("#a850d3")
		_mesh(lamp,Vector3(x,y,9.8),_material(c,0.0,0.57,1.16))
		_source_halo(Vector3(x,y,9.8),c,2.5,.37)
		var frames:=SurfaceTool.new();frames.begin(Mesh.PRIMITIVE_TRIANGLES)
		# Fine vertical paper ribs, one batch for each lantern, actual geometry.
		for rib:int in range(9):
			var phi:=float(rib)*TAU/9.;var ring:Array[Vector3]=[]
			for k:int in range(10):
				var theta:float=float(k)*PI/9.;var radius:float=.386*sin(theta)
				ring.append(Vector3(cos(phi)*radius,cos(theta)*.442,sin(phi)*radius))
			for k:int in range(9):
				var a:=ring[k];var b:=ring[k+1];var offset:=Vector3(-sin(phi),0,cos(phi))*.012
				for q:Vector3 in [a-offset,b-offset,b+offset,a-offset,b+offset,a+offset]:frames.add_vertex(q)
		frames.generate_normals();_mesh(frames.commit(),Vector3(x,y,9.8),_bronze)
		var tassel:=CylinderMesh.new();tassel.top_radius=.035;tassel.bottom_radius=.045;tassel.height=.32
		_mesh(tassel,Vector3(x,y-.61,9.8),_gold)
		_disk(Vector3(x,y+0.45,9.8),0.17,0.12,_bronze,false)
		_disk(Vector3(x,y-0.45,9.8),0.13,0.10,_bronze,false)
		_point(Vector3(x,y-0.25,9.8),c,1.15,6.5)
		if j<8:
			var nx:=x+3.1;var ny:=6.8+.014*nx*nx
			var a:=Vector3(x,y+.51,9.8);var b:=Vector3(nx,ny+.51,9.8)
			var chain:=_box((a+b)*.5,Vector3(.045,.045,a.distance_to(b)),_bronze,false);chain.look_at(to_global(b))
	for i:int in range(4):
		var a:=Vector3(-11+7.3*i,0,5)
		_asset(LANTERN,a,Vector3.ONE*2.4);_point(a+Vector3.UP*2.0,Color("#ed9345"),1.45,6.5)
		_source_halo(a+Vector3.UP*2.0,Color("#ed9345"),1.85,.25)

func _annulus_tiles()->void:
	# One batch of wedge-cut, bevelled flagstones over the actual solid
	# annulus, with narrow visible seams; not an oversized flat color disc.
	var surf:=SurfaceTool.new();surf.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring:int in range(2):
		var a_r:=4.05+float(ring)*1.03
		var b_r:=a_r+0.99
		for i:int in range(36):
			var a:float=(float(i)+0.045+float(ring)*0.5)*TAU/36.0
			var b:float=(float(i)+0.955+float(ring)*0.5)*TAU/36.0
			var corners:Array[Vector3]=[
				Vector3(cos(a)*a_r,0.045,sin(a)*a_r),
				Vector3(cos(a)*b_r,0.045,sin(a)*b_r),
				Vector3(cos(b)*b_r,0.045,sin(b)*b_r),
				Vector3(cos(b)*a_r,0.045,sin(b)*a_r)]
			var center:Vector3=(corners[0]+corners[1]+corners[2]+corners[3])/4.0
			var top:Array[Vector3]=[]
			for corner:Vector3 in corners:top.append(corner.lerp(center,0.055)+Vector3.UP*0.025)
			for k:int in [0,2,1,0,3,2]:surf.add_vertex(top[k])
			for k:int in range(4):
				var j:int=(k+1)%4
				for v:Vector3 in [corners[k],top[k],top[j],corners[k],top[j],corners[j]]:surf.add_vertex(v)
	surf.generate_normals();_mesh(surf.commit(),Vector3(0,0,14),_stone)

func _arch(p:Vector3,r:float,spring:float)->void:
	for side:float in [-1.,1.]:
		for course:int in range(8):
			_box(p+Vector3(side*(r+0.38),float(course)*spring/8.0+spring/16.0,0),Vector3(0.92,spring/8.0-0.025,0.94),_stone,false)
			if course%3==0:_box(p+Vector3(side*(r+0.38),float(course)*spring/8.0+0.1,0),Vector3(1.04,0.15,1.04),_bronze,false)
	for i:int in range(15):
		var a:float=(float(i)+0.5)*PI/15
		var stone:=_box(p+Vector3(cos(a)*(r+0.44),spring+sin(a)*(r+0.44),0),Vector3(0.78,0.86,0.98),_stone,false)
		stone.rotation.z=a-PI/2

func needs_recovery(actor:Node3D)->bool:
	return is_instance_valid(actor) and to_local(actor.global_position).y< -1.0

func end(seat:int)->bool:
	if seat==0 or seat!=_owner or not _group_key.is_empty():return false
	_reward_guard.reset_visit(self,"cauldron_of_reincarnation")
	_reset_room()
	return true

func _reset_room()->void:
	_owner=0;_step=0;_opened=false;_finished=false;_last_actor=0;_last_t=-INF
	_gate.position.y=1.8;_tool.show()
	for i:int in range(3):
		_channels[i].hide();_indicators[i].material_override=_dull
		if is_instance_valid(_bell_tweens[i]):_bell_tweens[i].kill()
		_bells[i].rotation.z=0.0;_tones[i].stop()

func fall_recovery_position(seat:int,actor:Node3D)->Variant:
	if not is_instance_valid(actor) or not actor.is_inside_tree():return null
	if not _group_key.is_empty():
		if not _shared_actor(seat,actor):return null
	elif _owner==0 or seat!=_owner:return null
	if actor.get_world_3d()!=get_world_3d():return null
	var p:=to_local(actor.global_position)
	if absf(p.x)>18.0 or p.z< -7.0 or p.z>34.0 or p.y>=-1.0:return null
	if _reward_guard.combat_fall(self,"cauldron_of_reincarnation",seat,actor):return null
	return entry_position()+Vector3.UP*0.06

## Driven by shared dungeon atmosphere clock (4s inhale, 2s hold, 6s
## exhale). This seam changes only visual material parameters and the one
## local amber lamp, never mover transforms, collisions or interaction.
func set_dungeon_breath(pressure:float,exhaling:float)->void:
	pressure=clampf(pressure,0.0,1.0)
	var exhale:=clampf(exhaling,0.0,1.0)*sin(PI*(1.0-pressure))
	if not is_instance_valid(_native_haze):return
	_mist.set_shader_parameter("breath",pressure)
	_mist.set_shader_parameter("thick",.185+.085*exhale)
	_mist.set_shader_parameter("dimensional_mix",.30+.10*exhale)
	_flow.set_shader_parameter("chamber_pressure",pressure)
	_flow.set_shader_parameter("chamber_exhale",exhale)
	if is_instance_valid(_pressure_lamp):_pressure_lamp.light_energy=3.1-.14*pressure+.18*exhale
	for i:int in range(_honey_underlights.size()):
		_honey_underlights[i].light_energy=(.50 if i%3!=0 else .37)*(1.0-.055*pressure+.09*exhale)

## Active interior camera lease only. No WorldEnvironment node is attached
## to the scene: another seat outside retains its own surface lighting.
func get_dungeon_camera_environment()->Environment:
	return _dungeon_camera_environment
