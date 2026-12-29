extends Node3D
## Genuine standalone authored Mountain of Knives. No campaign location,
## recipes, game wallet, checkpoint changes or automatic portal activation.
## The authoritative controller calls observe_actor for its admitted owner.
signal dungeon_finished(seat:int, receipt:String)
const RECEIPT:="mountain_jade_fan_preview"
const ROCK=preload("res://assets/textures/painted/rock.png")
const ROCK_N=preload("res://assets/textures/painted/rock_n.png")
const SNOW=preload("res://assets/textures/painted/snow.png")
const GATE=preload("res://assets/models/kit/dock_gate.glb")
const CLIFF=preload("res://assets/models/kit/cliff_gate.glb")
const BOULDERS=preload("res://assets/models/kit/boulders.glb")
const CAVE_ROCK:Mesh=preload("res://assets/models/bog/cave_rock.res")
const CLIFF_OVERHANG:Mesh=preload("res://assets/models/lantern/overhang.res")
const CAVE_HONEY:Mesh=preload("res://assets/models/bog/cave_honey.res")
const HONEY_OOZE=preload("res://shaders/honey_ooze.gdshader")
const DIMENSION_HONEY=preload("res://shaders/dungeons/knives_dimensional_honey.gdshader")
# Exact owner pack source-component modules, native glTF with authentic UV
# and source atlas. Select reduced variants for repeated source formations.
const PACK_ROOT:="res://assets/models/dungeons/original_rock_packs/"
const PACK_CRAGS=[
 preload("res://assets/models/dungeons/original_rock_packs/snow_crag_a_runtime.gltf"),
 preload("res://assets/models/dungeons/original_rock_packs/snow_crag_b_runtime.gltf"),
 preload("res://assets/models/dungeons/original_rock_packs/snow_crag_c_runtime.gltf"),
 preload("res://assets/models/dungeons/original_rock_packs/snow_crag_d_runtime.gltf")
]
const PACK_CURVE=preload("res://assets/models/dungeons/original_rock_packs/snow_curved_cliff_runtime.gltf")
const PACK_HONEY_HERO=preload("res://assets/models/dungeons/original_rock_packs/bee_honey_overhang.gltf")
const PACK_HONEY=preload("res://assets/models/dungeons/original_rock_packs/bee_honey_overhang_runtime.gltf")
const PACK_BALCONY=preload("res://assets/models/dungeons/original_rock_packs/cliff_rock_balcony_runtime.gltf")
const PACK_PAGODA=preload("res://assets/models/dungeons/original_rock_packs/cliff_pagoda_rock_runtime.gltf")
const SMOKE_PLUME=preload("res://scripts/props/smoke_plume.gd")
const PLANKS=preload("res://assets/textures/painted/planks.png")
const PLANKS_N=preload("res://assets/textures/painted/planks_n.png")
const FOOTING=preload("res://assets/textures/cloud_dock_stone/footing_albedo.webp")
const FOOTING_N=preload("res://assets/textures/cloud_dock_stone/footing_normal.webp")
const GEOM:=1
const PLAYER:=8
const BLADE_PERIOD:=7.0
const WIND_PERIOD:=8.0
const FAN_POS:=Vector3(0.,.8,41.1)
var _owner:=0
var _finished:=false
var _first_cleared:=false
var _second_cleared:=false
var _first_started:=false
var _second_started:=false
var _observed_actor_id:=0
var _last_position:=Vector3.INF
var _last_stamp:=-INF
var _pending_hazard:=""
var _clock:=0.
var _blade_area:Area3D
var _blade_carriage:Node3D
var _wind_area:Area3D
var _wind_streamers:Array[MeshInstance3D]=[]
var _blade_warning:MeshInstance3D
var _wind_warning:MeshInstance3D
var _fan:Node3D
var _door:StaticBody3D
var _mat:Dictionary={}
var batched_static_meshes:=0
var static_material_batches:=0
var _terrain_noise:FastNoiseLite
var _deep_honey_pockets: Array[Vector4]=[
	Vector4(-.7,-11.1,10.4,5.5),
	Vector4(1.8,-15.2,23.8,6.7),
	Vector4(-1.1,-16.8,35.2,6.9),
	Vector4(1.2,-18.4,44.2,5.2)
]
var _purple_plumes: Array[Node3D]=[]
var _honey_visuals: Array[MeshInstance3D]=[]
var _deep_visual_count:=0
var _original_pack_count:=0
var _dimension_breath:=0.
var _dimension_exhale:=0.
var _dimension_honey_mat:ShaderMaterial
var _dungeon_camera_environment:Environment

func _ready()->void:
	# Actual per-view camera contract for this dark chamber. Never add a
	# WorldEnvironment that would change another adventurer's surface view.
	_dungeon_camera_environment=Environment.new()
	_dungeon_camera_environment.background_mode=Environment.BG_COLOR
	_dungeon_camera_environment.background_color=Color("#030205")
	_dungeon_camera_environment.ambient_light_source=Environment.AMBIENT_SOURCE_DISABLED
	_dungeon_camera_environment.ambient_light_energy=0.0
	_dungeon_camera_environment.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	_dungeon_camera_environment.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	_materials()
	_cavern()
	_platforms()
	_temple_architecture()
	_challenges()
	_reward_shrine()
	_batch_static_review_geometry()
	set_physics_process(true)

func get_dungeon_camera_environment()->Environment:
	return _dungeon_camera_environment

# Isolated legacy previews retain their visual-only receipt. Campaign
# callers must arm the same current visit before physical tool pickup.
const DUNGEON_REWARD_GUARD=preload("res://scripts/dungeons/dungeon_reward_guard.gd")
var _reward_guard:=DUNGEON_REWARD_GUARD.new()
func bind_dungeon_encounter(encounter:Node,required:bool=true)->bool:
	return _reward_guard.bind(encounter,self,"mountain_of_knives",required)
func require_campaign_combat(visit_key:String="")->void:
	_reward_guard.require_campaign(visit_key,self,"mountain_of_knives")
func combat_reward_ready(seat:int=0,actor:Node3D=null)->bool:
	return _reward_guard.reward_ready(self,"mountain_of_knives",seat,actor)
func campaign_combat_reward_ready(seat:int,actor:Node3D,visit_key:String)->bool:
	return _reward_guard.campaign_ready(self,"mountain_of_knives",seat,actor,visit_key)

# Optional host-owned shared visit. Hazard progress is personal; a physical
# crossing by an eligible member advances the shared route. Nobody inherits
# a traversal or a reward receipt from another seat.
var _group_key:String=""
var _group_members:Dictionary={}
var _group_claims:Dictionary={}

func begin_shared_group(key:String)->bool:
	if _owner!=0 or not _group_key.is_empty() or key.is_empty():return false
	_reward_guard.reset_visit(self,"mountain_of_knives")
	_group_key=key;_group_members.clear();_group_claims.clear();_clock=0.;_finished=false
	_reset_crossings();_door.position.y=0.;_fan.show()
	require_campaign_combat(key)
	return true

func abort_empty_shared_group(key:String)->bool:
	if _group_key.is_empty() or key!=_group_key or not _group_members.is_empty():return false
	_reset_shared_group()
	return true

func add_shared_member(key:String,seat:int,actor:CharacterBody3D,enter_token:int,reward_eligible:bool)->bool:
	if _group_key.is_empty() or key!=_group_key or seat<1 or seat>5 or enter_token<=0 or _group_members.has(seat) or not is_instance_valid(actor) or not actor.is_inside_tree() or actor.get_world_3d()!=get_world_3d():return false
	for member:Dictionary in _group_members.values():
		if int(member.actor)==actor.get_instance_id():return false
	_group_members[seat]={"actor":actor.get_instance_id(),"token":enter_token,"reward_eligible":reward_eligible,
		"first_started":false,"first_cleared":false,"second_started":false,"second_cleared":false,
		"last_position":Vector3.INF,"last_stamp":-INF,"pending_hazard":""}
	var encounter:=_reward_guard._current(self,"mountain_of_knives")
	if is_instance_valid(encounter) and not encounter.add_group_seat(seat,actor,key):
		_group_members.erase(seat);return false
	_update_shared_fan();return true

func shared_member_valid(key:String,seat:int,actor:CharacterBody3D,enter_token:int)->bool:
	var member:Dictionary=_group_members.get(seat,{})
	return not _group_key.is_empty() and key==_group_key and not member.is_empty() and is_instance_valid(actor) and actor.is_inside_tree() and actor.get_world_3d()==get_world_3d() and int(member.actor)==actor.get_instance_id() and int(member.token)==enter_token

func shared_reward_eligible(key:String,seat:int,actor:CharacterBody3D,enter_token:int)->bool:
	return shared_member_valid(key,seat,actor,enter_token) and bool(_group_members[seat].reward_eligible)

func shared_challenge_complete(key:String)->bool:
	return not _group_key.is_empty() and key==_group_key and _first_cleared and _second_cleared and combat_reward_ready()

func shared_group_key()->String:return _group_key
func shared_member_seats()->Array:return _group_members.keys().duplicate()
func shared_claimed(seat:int)->bool:return _group_claims.has(seat)

# Same authenticated visit replacement; eligibility and completed physical
# route milestones remain bound to the admitted seat, not its old model.
func replace_shared_member(key:String,seat:int,old:CharacterBody3D,next:CharacterBody3D,enter_token:int)->bool:
	if not shared_member_valid(key,seat,old,enter_token) or not is_instance_valid(next) or next==old or not next.is_inside_tree() or next.get_world_3d()!=get_world_3d() or not next.global_position.is_finite():return false
	for id:int in _group_members:
		if id!=seat and int(_group_members[id].actor)==next.get_instance_id():return false
	var encounter:=_reward_guard._current(self,"mountain_of_knives")
	if not is_instance_valid(encounter) or not encounter.handoff_group_seat(seat,old,next,key):return false
	var m:Dictionary=_group_members[seat]
	m.actor=next.get_instance_id();m.last_position=to_local(next.global_position);m.last_stamp=-INF
	return true

func remove_shared_member(key:String,seat:int,actor:CharacterBody3D,enter_token:int)->bool:
	if not shared_member_valid(key,seat,actor,enter_token):return false
	return remove_shared_member_identity(key,seat,actor.get_instance_id(),enter_token)

func remove_shared_member_identity(key:String,seat:int,old_id:int,enter_token:int)->bool:
	var member:Dictionary=_group_members.get(seat,{})
	if old_id<=0 or key!=_group_key or _group_key.is_empty() or member.is_empty() or int(member.actor)!=old_id or int(member.token)!=enter_token:return false
	var encounter:=_reward_guard._current(self,"mountain_of_knives")
	if is_instance_valid(encounter):encounter.remove_seat(seat)
	_group_members.erase(seat)
	if _group_members.is_empty():_reset_shared_group()
	else:_update_shared_fan()
	return true

func _reset_shared_group()->void:
	_reward_guard.reset_visit(self,"mountain_of_knives")
	_group_key="";_group_members.clear();_group_claims.clear()
	_finished=false;_clock=0.;_reset_crossings();_door.position.y=0.;_fan.show()

func _update_shared_fan()->void:
	if _group_key.is_empty():return
	_finished=not _group_members.is_empty()
	for slot:int in _group_members:
		if bool(_group_members[slot].reward_eligible) and not _group_claims.has(slot):_finished=false;break
	_fan.visible=not _finished

func _shared_actor(seat:int,actor:Node3D)->bool:
	if not is_instance_valid(actor) or not actor is CharacterBody3D or not actor.is_inside_tree() or actor.get_world_3d()!=get_world_3d() or not actor.global_position.is_finite():return false
	var member:Dictionary=_group_members.get(seat,{})
	return not _group_key.is_empty() and not member.is_empty() and int(member.actor)==actor.get_instance_id()

func _observe_shared(seat:int,actor:Node3D)->Dictionary:
	if not _shared_actor(seat,actor):return {}
	var m:Dictionary=_group_members[seat];var p:=to_local(actor.global_position);var result:Dictionary={}
	if absf(p.x)>13. or p.z< -5. or p.z>48.:return result
	if not (m.last_position as Vector3).is_finite() or p.distance_to(m.last_position)>.75:
		m.last_position=p;m.first_started=false;m.second_started=false;return result
	m.last_position=p
	if blade_phase()=="danger" and _blade_area.overlaps_body(actor):
		m.pending_hazard="blade";m.first_started=false
		return {"recovery":entry_position(),"reason":"blade_contact"}
	if wind_phase()=="danger" and _wind_area.overlaps_body(actor):
		result["push_velocity"]=global_basis*Vector3(4.2,0.,0.)
	if actor.is_on_floor() and absf(p.y)<.35 and absf(p.x)<1.5:
		if p.z>=7.2 and p.z<=8.4:m.first_started=true
		if m.first_started and p.z>=16.7 and p.z<=18.4:
			m.first_cleared=true
			if m.reward_eligible:_first_cleared=true
		if m.first_cleared and p.z>=23.2 and p.z<=24.4:m.second_started=true
		if m.second_started and p.z>=35.2 and p.z<=37.:
			m.second_cleared=true
			if m.reward_eligible:_second_cleared=true
	return result

func begin(seat:int)->bool:
	if seat<1 or seat>5 or _owner!=0 or not _group_key.is_empty():return false
	_reward_guard.reset_visit(self,"mountain_of_knives")
	_owner=seat;_clock=0.;_finished=false
	_reset_crossings();return true
func end(seat:int)->bool:
	if _owner!=seat or seat<=0:return false
	_reward_guard.reset_visit(self,"mountain_of_knives")
	_owner=0;_finished=false;_reset_crossings()
	_clock=0.;_door.position.y=0.;_fan.show();return true
func _reset_crossings()->void:
	_first_cleared=false;_second_cleared=false;_first_started=false;_second_started=false
	_observed_actor_id=0;_last_position=Vector3.INF;_last_stamp=-INF;_pending_hazard=""
func entry_position()->Vector3:return $EntryMarker.global_position
func exit_position()->Vector3:return $ExitGate.global_position
func _is_owner(seat:int,actor:Node3D)->bool:
	return _owner!=0 and seat==_owner and is_instance_valid(actor) and actor is CharacterBody3D and actor.is_inside_tree() and actor.get_world_3d()==get_world_3d() and actor.global_position.is_finite()
func blade_phase()->String:
	var t:=fposmod(_clock,BLADE_PERIOD)
	return "safe" if t<3.2 else ("warning" if t<4.2 else ("danger" if t<6.2 else "reset"))
func wind_phase()->String:
	var t:=fposmod(_clock,WIND_PERIOD)
	return "safe" if t<4.6 else ("warning" if t<5.6 else ("danger" if t<7.5 else "reset"))
func _physics_process(dt:float)->void:
	if _owner!=0 or not _group_key.is_empty():_clock+=dt
	var t:=fposmod(_clock,BLADE_PERIOD)
	# Native Area3D body detection follows exactly the moving sculpted blade.
	var x:= -3.4
	if t>=4.2 and t<6.2:x=lerpf(-3.4,3.4,(t-4.2)/2.0)
	elif t>=6.2:x=3.4
	_blade_carriage.position.x=x
	var phase:=blade_phase()
	(_blade_warning.material_override as StandardMaterial3D).albedo_color=Color(.28,.91,.45) if phase=="safe" else (Color(1.,.68,.09) if phase=="warning" else Color(.94,.16,.12))
	(_blade_warning.material_override as StandardMaterial3D).emission=(_blade_warning.material_override as StandardMaterial3D).albedo_color
	var wp:=wind_phase()
	(_wind_warning.material_override as StandardMaterial3D).albedo_color=Color(.28,.91,.45) if wp=="safe" else (Color(1.,.68,.09) if wp=="warning" else Color(.94,.16,.12))
	(_wind_warning.material_override as StandardMaterial3D).emission=(_wind_warning.material_override as StandardMaterial3D).albedo_color
	for i in range(_wind_streamers.size()):
		var stripe:=_wind_streamers[i]
		stripe.visible=wp=="warning" or wp=="danger"
		stripe.position.x=fposmod(_clock*(4.0 if wp=="danger" else 1.0)+float(i)*.66,5.8)-2.9
	if _first_cleared and _second_cleared:_door.position.y=move_toward(_door.position.y,5.7,dt*3.)
## Called ONLY by host-authoritative active visit dispatcher. Returns actual
## side force and/or a native hazard recovery request, never trusts guest target.
func observe_actor(seat:int,actor:Node3D)->Dictionary:
	if not _group_key.is_empty():return _observe_shared(seat,actor)
	if not _is_owner(seat,actor):return {}
	var p:=to_local(actor.global_position)
	var result:Dictionary={}
	if _observed_actor_id!=actor.get_instance_id():
		_observed_actor_id=actor.get_instance_id();_last_position=p;return result
	if absf(p.x)>13. or p.z< -5. or p.z>48.:return result
	# A large unexplained position jump cannot award crossing progress.
	if not _last_position.is_finite() or p.distance_to(_last_position)>.75:
		_last_position=p;_first_started=false;_second_started=false;return result
	_last_position=p
	var grounded:bool=actor.is_on_floor()
	if blade_phase()=="danger" and _blade_area.overlaps_body(actor):
		_pending_hazard="blade";_first_started=false
		result={"recovery":entry_position(),"reason":"blade_contact"};return result
	if wind_phase()=="danger" and _wind_area.overlaps_body(actor):
		# The caller applies the native side velocity while overlap lasts.
		result["push_velocity"]=global_basis*Vector3(4.2,0.,0.)
	if grounded and absf(p.y)<.35 and absf(p.x)<1.5:
		if p.z>=7.2 and p.z<=8.4:_first_started=true
		if _first_started and p.z>=16.7 and p.z<=18.4:_first_cleared=true
		if _first_cleared and p.z>=23.2 and p.z<=24.4:_second_started=true
		if _second_started and p.z>=35.2 and p.z<=37.:_second_cleared=true
	return result
func fall_recovery_position(seat:int,actor:Node3D)->Variant:
	if not _group_key.is_empty():
		if not _shared_actor(seat,actor):return null
		var local_p:=to_local(actor.global_position)
		if absf(local_p.x)>15. or local_p.z< -7. or local_p.z>49. or local_p.y>=-2.:return null
		if _reward_guard.combat_fall(self,"mountain_of_knives",seat,actor):return null
		var m:Dictionary=_group_members[seat];m.pending_hazard="fall";m.first_started=false;m.second_started=false
		return $FirstRefuge.global_position+Vector3.UP*.06 if m.first_cleared else entry_position()+Vector3.UP*.06
	if not _is_owner(seat,actor):return null
	var p:=to_local(actor.global_position)
	if absf(p.x)>15. or p.z< -7. or p.z>49. or p.y>=-2.:return null
	if _reward_guard.combat_fall(self,"mountain_of_knives",seat,actor):return null
	_pending_hazard="fall"
	_first_started=false;_second_started=false
	return $FirstRefuge.global_position+Vector3.UP*.06 if _first_cleared else entry_position()+Vector3.UP*.06
func hazard_recovery_position(seat:int,actor:Node3D)->Variant:
	if not _group_key.is_empty():
		if not _shared_actor(seat,actor) or _group_members[seat].pending_hazard!="blade":return null
		_group_members[seat].pending_hazard="";return entry_position()+Vector3.UP*.06
	if not _is_owner(seat,actor) or _pending_hazard!="blade":return null
	_pending_hazard="";return entry_position()+Vector3.UP*.06
func interact(seat:int,actor:Node3D)->String:
	var grouped:=not _group_key.is_empty()
	if grouped:
		if not _shared_actor(seat,actor) or _group_claims.has(seat):return ""
		var m:Dictionary=_group_members[seat]
		if not m.reward_eligible or not m.first_cleared or not m.second_cleared:return ""
	elif not _is_owner(seat,actor) or _finished:return ""
	if not actor.is_on_floor() or not _first_cleared or not _second_cleared:return ""
	if "last_interact_t" in actor:
		var stamp:=float(actor.last_interact_t)
		if not is_finite(stamp):return ""
		if grouped:
			if stamp<=float(_group_members[seat].last_stamp):return ""
			_group_members[seat].last_stamp=stamp
		else:
			if stamp<=_last_stamp:return ""
			_last_stamp=stamp
	var p:=to_local(actor.global_position)
	if absf(p.y)>.7 or Vector2(p.x-FAN_POS.x,p.z-FAN_POS.z).length()>2.05:return ""
	var ray:=PhysicsRayQueryParameters3D.create(actor.global_position+Vector3.UP*.8,to_global(FAN_POS+Vector3.UP*1.1),GEOM,[actor.get_rid()])
	var hit:=get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty() and hit.position.distance_to(to_global(FAN_POS+Vector3.UP*1.1))>.65:return ""
	if not combat_reward_ready(seat,actor):return ""
	if grouped:
		_group_claims[seat]=true;_update_shared_fan()
	else:_finished=true;_fan.hide()
	dungeon_finished.emit(seat,RECEIPT);return RECEIPT
func _material(c:Color,metal:=0.,rough:=.8,glow:=0.)->StandardMaterial3D:
	var m:=StandardMaterial3D.new();m.albedo_color=c;m.metallic=metal;m.roughness=rough
	if glow>0.:m.emission_enabled=true;m.emission=c;m.emission_energy_multiplier=glow
	return m
func _materials()->void:
	var rock:=_material(Color(.49,.53,.57));rock.albedo_texture=ROCK;rock.normal_enabled=true;rock.normal_texture=ROCK_N;rock.normal_scale=.52;rock.uv1_triplanar=true;rock.uv1_scale=Vector3.ONE*.55;rock.cull_mode=BaseMaterial3D.CULL_DISABLED;_mat.rock=rock
	var snow:=_material(Color(.92,.95,.99));snow.albedo_texture=SNOW;snow.uv1_triplanar=true;snow.uv1_scale=Vector3.ONE*.8;_mat.snow=snow
	var paving:=_material(Color(.64,.66,.67));paving.albedo_texture=FOOTING;paving.normal_enabled=true;paving.normal_texture=FOOTING_N;paving.normal_scale=.38;paving.uv1_triplanar=true;paving.uv1_scale=Vector3.ONE*.65;_mat.stone=paving;_mat.bronze=_material(Color(.53,.33,.15),.62,.45);_mat.gold=_material(Color(.80,.54,.18),.66,.31);_mat.jade=_material(Color(.24,.50,.36),.42,.34)
	_mat.dark=_material(Color(.065,.09,.09),.15,.68);var timber:=_material(Color(.58,.45,.31),.03,.83);timber.albedo_texture=PLANKS;timber.normal_enabled=true;timber.normal_texture=PLANKS_N;timber.normal_scale=.45;timber.uv1_triplanar=true;timber.uv1_scale=Vector3.ONE*.72;_mat.wood=timber;_mat.rope=_material(Color(.31,.22,.12),0.,.89)
	_mat.ember=_material(Color(.90,.35,.12),.05,.46,.72);_mat.glow=_material(Color(.23,.66,.44),.35,.31,.25);_mat.paper=_material(Color(.74,.50,.19),0.,.86);(_mat.glow as StandardMaterial3D).cull_mode=BaseMaterial3D.CULL_DISABLED;(_mat.snow as StandardMaterial3D).cull_mode=BaseMaterial3D.CULL_DISABLED;_mat.spark=_material(Color(.93,.63,.18),.10,.35,1.4)
	var glacial:=rock.duplicate() as StandardMaterial3D;glacial.albedo_color=Color(.38,.52,.62);glacial.roughness=.39;glacial.metallic=.10;glacial.normal_scale=.36;_mat.ice=glacial
	var deep:=rock.duplicate() as StandardMaterial3D;deep.albedo_color=Color(.23,.26,.31);deep.roughness=.89;_mat.deep_rock=deep
	_mat.mineral=_material(Color(.21,.40,.35),.38,.34,.08)
func _mesh(parent:Node3D,shape:Mesh,p:Vector3,mat:Material)->MeshInstance3D:
	var n:=MeshInstance3D.new();n.mesh=shape;n.material_override=mat;parent.add_child(n);n.position=p;n.set_meta("knives_generated_static_candidate",true);return n
func _box(parent:Node3D,p:Vector3,size:Vector3,mat:Material,solid:=false)->MeshInstance3D:
	var mesh:=BoxMesh.new();mesh.size=size;var n:=_mesh(parent,mesh,p,mat)
	if solid:
		var b:=StaticBody3D.new();b.collision_layer=GEOM;b.collision_mask=0;parent.add_child(b);b.position=p
		var col:=CollisionShape3D.new();var shape:=BoxShape3D.new();shape.size=size;col.shape=shape;b.add_child(col)
	return n
func _cyl(parent:Node3D,p:Vector3,r0:float,r1:float,h:float,mat:Material,sides:=12)->MeshInstance3D:
	var m:=CylinderMesh.new();m.top_radius=r0;m.bottom_radius=r1;m.height=h;m.radial_segments=sides;return _mesh(parent,m,p,mat)
func _orb(parent:Node3D,p:Vector3,r:float,mat:Material)->MeshInstance3D:
	var m:=SphereMesh.new();m.radius=r;m.height=r*2.;m.radial_segments=12;m.rings=8;return _mesh(parent,m,p,mat)
func _link(parent:Node3D,a:Vector3,b:Vector3,r:float,mat:Material)->MeshInstance3D:
	var d:=b-a;var n:=_cyl(parent,(a+b)*.5,r,r,d.length(),mat,7)
	n.transform.basis=Basis.looking_at(d.normalized(),Vector3.UP if absf(d.normalized().dot(Vector3.UP))<.95 else Vector3.RIGHT)*Basis(Vector3.RIGHT,PI/2.)
	return n
func _light(parent:Node3D,p:Vector3,col:Color,e:float,r:float)->void:
	var l:=OmniLight3D.new();l.light_color=col;l.light_energy=e;l.omni_range=r;l.shadow_enabled=false;parent.add_child(l);l.position=p
func _cavern()->void:
	# The actual collision catcher remains IDENTICAL to the tested build.
	# It is not the floor players see: layered geology extends far below.
	var catcher:=_box(self,Vector3(0.,-7.8,22.),Vector3(31.,.4,58.),_mat.dark,true)
	catcher.name="UnchangedInvisibleReviewCatcher";catcher.hide()
	_terrain_noise=FastNoiseLite.new()
	_terrain_noise.seed=29117;_terrain_noise.frequency=.095
	_terrain_noise.fractal_type=FastNoiseLite.FRACTAL_FBM
	_terrain_noise.fractal_octaves=4
	_terrain_noise.fractal_lacunarity=2.15
	_terrain_noise.fractal_gain=.54
	_depth_terrain()
	# Existing authentic cave rock silhouettes, fitted to broad/outside
	# terrain layers rather than repeated regular rows bordering a box.
	var rng:=RandomNumberGenerator.new();rng.seed=98361
	for side:int in [-1,1]:
		for i in range(8):
			var z:=-7.+float(i)*8.5+rng.randf_range(-1.8,1.6)
			var x:=float(side)*(15.2+rng.randf_range(-1.0,3.2))
			_borrow_geo(CAVE_ROCK,Vector3(x,3.+rng.randf_range(-4.5,2.8),z),Vector3(rng.randf_range(.19,.25),rng.randf_range(.51,.75),rng.randf_range(.26,.40)),rng.randf_range(-.65,.65),_mat.rock)
			_borrow_geo(CLIFF_OVERHANG,Vector3(float(side)*(10.7+rng.randf_range(-.7,3.2)),10.5+rng.randf_range(-1.5,3.8),z+rng.randf_range(-1.6,1.6)),Vector3(rng.randf_range(.28,.45),rng.randf_range(.30,.47),rng.randf_range(.30,.44)),rng.randf_range(-.7,.7),_mat.rock)
			# Lower strata visible beneath natural snowbound lip rather than
			# rows of scenery props at equal heights.
			var lower:=Vector3(float(side)*(11.4+rng.randf_range(.2,3.4)),-11.+rng.randf_range(-4.,1.),z+rng.randf_range(-2.,2.))
			_pack_visual(PACK_CRAGS[(i+2)%PACK_CRAGS.size()],lower,Vector3(8.2,11.5,8.8),float(side)*(.25+sin(i*.9)*.45))
			if i%2==0:
				_pack_visual(PACK_CURVE,Vector3(float(side)*15.,-2.0+sin(i)*2.1,z),Vector3(7.8,9.,9.4),float(side)*PI*.5)
	# Closed distant irregular geography beyond the real traversable ledges.
	for z:float in [-12.,61.]:
		for x:float in [-11.5,.7,12.4]:
			_borrow_geo(CAVE_ROCK,Vector3(x,3.8,z),Vector3(.30,.75,.30),PI*.5+rng.randf_range(-.32,.32),_mat.deep_rock)
	_layered_vault()
	_distant_cliff_temple()
	_dimensional_honey_depth()
	# No ambient cavern fill: only visible practical lamps, jade and
	# the honey's localized underglow illuminate the geology.
func _pack_visual(scene:PackedScene,center:Vector3,size:Vector3,yaw:float)->Node3D:
	# Imported meshes are already source-normalized in centered local coordinates.
	# No material override: preserve the actual original atlas and sculpted normals.
	var n:=scene.instantiate() as Node3D
	add_child(n);n.position=center;n.scale=size;n.rotation.y=yaw
	n.set_meta("original_pack_formation",true);_original_pack_count+=1
	return n
func _borrow_rock(mesh:Mesh,center:Vector3,scale_:Vector3,yaw:float)->void:
	var n:=_mesh(self,mesh,Vector3.ZERO,_mat.rock)
	n.scale=scale_;n.rotation.y=yaw;n.position=center-n.basis*mesh.get_aabb().get_center()
	# Keep these actual prebuilt source meshes independently instanced.
	n.remove_meta("knives_generated_static_candidate")
func _island(center:Vector3,size:Vector2)->void:
	_box(self,center+Vector3.DOWN*.28,Vector3(size.x,.56,size.y),_mat.rock,true)
	_precipice_beneath_ledge(center,size)
	# Individually irregular snow dusted pavers and source rocky silhouettes.
	for x in range(int(size.x)):
		for z in range(int(size.y)):
			var p:=center+Vector3(float(x)+.5-size.x*.5,-.035,float(z)+.5-size.y*.5)
			_box(self,p,Vector3(.985,.07,.985),_mat.stone)
	# Thin irregular sculpted snow drifts soften actual paver edges; no
	# checkerboard tile substitution and no altered collision surface.
	for side in [-1,1]:
		for i in range(6):
			var x:=float(side)*(size.x*.5-1.2+.38*sin(i*2.1))
			var z:=-size.y*.41+float(i)*size.y*.164
			_snow_drift(center+Vector3(x,.019,z),Vector2(.89+.24*sin(i*2.4),.60+.28*cos(i*1.7)),i+side*13)
	# The visible rim uses four genuine separate source crags with real
	# authored snow on their tops. Fit peaks below the unchanged deck.
	for i in range(10):
		var a:=float(i)*TAU/10.
		var size_scale:=2.85+.40*sin(i*2.4+center.z)
		var pos:=center+Vector3(cos(a)*size.x*.47,-1.3,sin(a)*size.y*.46)
		_pack_visual(PACK_CRAGS[(i+int(center.z))%PACK_CRAGS.size()],pos,Vector3(size_scale,2.5,size_scale),a*.9)

func _rope_bridge(z0:float,z1:float,width:float,wind:=false)->void:
	var l:=z1-z0;var center:=Vector3(0.,-.13,(z1+z0)*.5)
	# Collision exactly follows continuous timber deck, native floor not
	# invisible gap or decorative rope. Planks kept as separate geometry.
	_box(self,center,Vector3(width,.26,l+.10),_mat.wood,true)
	for i in range(ceili(l/.40)):
		var z:=z0+(float(i)+.5)*l/ceili(l/.40)
		var plank:=_box(self,Vector3(.015*sin(i*1.9),-.030,z),Vector3(width-.05,.06,l/ceili(l/.40)-.018),_mat.wood)
		plank.rotation.y=.022*sin(i*2.8)
	for s in [-1,1]:
		var x:=float(s)*width*.49
		for z:float in [z0,z1]:
			_cyl(self,Vector3(x,.58,z),.11,.15,1.16,_mat.dark);_orb(self,Vector3(x,1.17,z),.15,_mat.bronze)
		for i in range(ceili(l/1.4)+1):
			var z:=z0+float(i)*l/ceili(l/1.4)
			_cyl(self,Vector3(x,.43,z),.057,.067,.86,_mat.wood)
			if i<ceili(l/1.4):
				var nz:=z+l/ceili(l/1.4);var sag:=.76-.16*sin((z-z0)*PI/l)
				_link(self,Vector3(x,.90,z),Vector3(x,sag,(z+nz)*.5),.038,_mat.rope)
				_link(self,Vector3(x,sag,(z+nz)*.5),Vector3(x,.90,nz),.038,_mat.rope)
				_link(self,Vector3(x,.42,z),Vector3(x,.37,nz),.018,_mat.rope)
		if not wind:
			# First bridge has real railing hull along each physical rope span.
			_box(self,Vector3(x,.43,(z0+z1)*.5),Vector3(.095,.86,l),_mat.rope,true).hide()
		else:
			# Second bridge has a broken right rope section where the visibly
			# blowing wind can push you off. Guard rails remain near ends.
			for zz:float in [z0+1.35,z1-1.35]:
				_box(self,Vector3(x,.41,zz),Vector3(.095,.83,2.6),_mat.rope,true).hide()
		for z:float in [z0,z1]:
			_link(self,Vector3(x,1.17,z),Vector3(x*1.35,.2,z+(-1.0 if z==z0 else 1.0)),.055,_mat.rope)
func _platforms()->void:
	_island(Vector3(0.,0.,3.0),Vector2(11.,8.4)) # exit+arrival through first bridge start z7.2
	_island(Vector3(0.,0.,19.7),Vector2(10.,7.1)) # refuge, first bridge end z16.15
	_island(Vector3(0.,0.,40.),Vector2(12.,10.6)) # temple/fan ledge z34.7..45.3
	_rope_bridge(7.2,16.2,3.3)
	_rope_bridge(23.2,34.7,3.1,true)
	# Safe guard rails at peripheral ledges, deliberate jump can still fall.
	for site:Vector3 in [Vector3(0.,0.,3.),Vector3(0.,0.,19.7),Vector3(0.,0.,40.)]:
		var width:=5.35 if site.z<5. else (4.8 if site.z<25. else 5.85)
		var length:=4.1 if site.z<5. else (3.5 if site.z<25. else 5.25)
		for s in [-1,1]:
			var x:=float(s)*width
			_box(self,site+Vector3(x,.40,0),Vector3(.12,.80,2.*length),_mat.rope,true).hide()
			_link(self,site+Vector3(x,.83,-length),site+Vector3(x,.83,length),.038,_mat.rope)
			for i in range(5):_cyl(self,site+Vector3(x,.47,-length+float(i)*length*.5),.072,.1,.94,_mat.wood)
func _triangle(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3)->void:
	st.add_vertex(a);st.add_vertex(b);st.add_vertex(c)
func _blade(parent:Node3D,length:float,width:float,scenic:=true)->Node3D:
	# Original sculpted fantasy bronze/jade artifact silhouette. Diamond
	# cross-section, thick ornamental bevel, visible raised central ridge.
	var root:=Node3D.new();parent.add_child(root)
	var rows:Array[Vector4]=[Vector4(0.,.025,.025,0.),Vector4(length*.13,width*.36,width*.20,0.),Vector4(length*.83,width*.50,width*.22,0.),Vector4(length,width*.44,width*.18,0.)]
	for side in [0,1,2,3]:
		var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(rows.size()-1):
			var verts:Array[Vector3]=[]
			for k in [i,i+1]:
				var q:=rows[k]
				verts.append(Vector3(-q.y,q.x,0.));verts.append(Vector3(0.,q.x,q.z));verts.append(Vector3(q.y,q.x,0.));verts.append(Vector3(0.,q.x,-q.z))
			var n:int=(int(side)+1)%4
			_triangle(st,verts[side],verts[side+4],verts[n+4])
			_triangle(st,verts[side],verts[n+4],verts[n])
		st.generate_normals()
		_mesh(root,st.commit(),Vector3.ZERO,_mat.jade if side%2==0 else _mat.bronze)
	# Raised gold edges, tapered and shaped rather than flat painted marks.
	for s in [-1,1]:
		_link(root,Vector3(0.,0.,0.),Vector3(float(s)*width*.36,length*.13,0.),width*.045,_mat.gold)
		_link(root,Vector3(float(s)*width*.36,length*.13,0.),Vector3(float(s)*width*.5,length*.83,0.),width*.045,_mat.gold)
		_link(root,Vector3(float(s)*width*.5,length*.83,0.),Vector3(float(s)*width*.44,length,0.),width*.048,_mat.gold)
		# Repeating raised cloud curls and decorative jade inset bands.
		for i in range(5):
			var y:=length*(.25+float(i)*.125)
			var pts:Array[Vector3]=[]
			for k in range(8):
				var a:=float(k)*TAU/7.;pts.append(Vector3(float(s)*width*.18+cos(a)*width*.09,y+sin(a)*width*.12,width*.18))
			for k in range(pts.size()-1):_link(root,pts[k],pts[k+1],width*.014,_mat.gold)
	# Solid crossguard with horned ends and bronze grooved grip.
	_box(root,Vector3(0.,length+.08*width,0.),Vector3(width*1.45,width*.20,width*.40),_mat.bronze)
	for s in [-1,1]:
		_link(root,Vector3(float(s)*width*.53,length+.08*width,0.),Vector3(float(s)*width*.75,length+.24*width,0.),width*.12,_mat.gold)
		_orb(root,Vector3(float(s)*width*.75,length+.24*width,0.),width*.10,_mat.jade)
	_cyl(root,Vector3(0.,length+width*.62,0.),width*.16,width*.19,width*.92,_mat.dark,14)
	for i in range(7):
		_cyl(root,Vector3(0.,length+width*(.24+.118*float(i)),0.),width*.195,width*.195,width*.047,_mat.bronze,14)
	_orb(root,Vector3(0.,length+width*1.12,0.),width*.20,_mat.gold)
	return root
func _lantern(p:Vector3)->void:
	var root:=Node3D.new();add_child(root);root.position=p
	_orb(root,Vector3.ZERO,.34,_mat.ember)
	_cyl(root,Vector3(0.,.34,0.),.17,.20,.12,_mat.bronze)
	_cyl(root,Vector3(0.,-.34,0.),.20,.17,.12,_mat.bronze)
	for i in range(8):
		var a:=float(i)*TAU/8.
		_link(root,Vector3(cos(a)*.16,-.35,sin(a)*.16),Vector3(cos(a)*.33,0.,sin(a)*.33),.012,_mat.gold)
		_link(root,Vector3(cos(a)*.33,0.,sin(a)*.33),Vector3(cos(a)*.16,.35,sin(a)*.16),.012,_mat.gold)
	_link(root,Vector3(0,-.41,0),Vector3(0,-.70,0),.026,_mat.gold)
	_light(root,Vector3.ZERO,Color(1.,.58,.25),2.5,8.0)
func _temple_architecture()->void:
	# Actual repo curved Chinese roof donor models, not generic cubes.
	for p:Vector3 in [Vector3(0.,0.,38.2),Vector3(-5.8,1.8,19.9),Vector3(6.4,1.3,39.9)]:
		var n:Node3D=(GATE if p.x==0. else CLIFF).instantiate();add_child(n);n.position=p;n.scale=Vector3.ONE*(8.0 if p.x==0. else 6.5)
		if p.x!=0.:_box(self,p+Vector3.DOWN*.35,Vector3(2.3,.7,2.4),_mat.rock)
	# Decorative upright blades in ravine at different heights, real
	# raised sculpting and gold trim. Not collision hazards on the route.
	for i in range(12):
		var side:float=-1. if i%2==0 else 1.
		var b:=_blade(self,8.5+3.5*sin(float(i)*1.8)*sin(float(i)*1.8),1.65+.45*cos(float(i)),true)
		b.position=Vector3(side*(5.8+1.0*sin(i*2.1)),-6.4+cos(i*.9)*1.2,5.+float(i)*3.8)
		b.rotation=Vector3(.11*sin(i*1.7),float(i)*.8,.25*sin(i*1.1))
	for i in range(11):
		var z:=4.+float(i)*3.8;var side:float=-1. if i%2==0 else 1.
		_lantern(Vector3(side*4.65,3.8+sin(i*.7)*.6,z))
	_lantern(Vector3(-2.3,2.25,.8))
	_lantern(Vector3(2.5,2.25,15.8))
	_lantern(Vector3(-2.7,2.25,28.6))
	_lantern(Vector3(2.5,2.4,43.7))
	# Overhead hanging paper talisman strips, original abstract engraving.
	for z:float in [5.,19.,38.]:
		_link(self,Vector3(-8.,6.6,z),Vector3(0.,5.8,z),.04,_mat.rope);_link(self,Vector3(0.,5.8,z),Vector3(8.,6.6,z),.04,_mat.rope)
		for i in range(10):
			var x:=-7.2+float(i)*1.6;var y:=5.7+.11*absf(x)
			var n:=_box(self,Vector3(x,y-.46,z),Vector3(.42,.90,.025),_mat.paper);n.rotation.z=.14*sin(i*2.)
			for j in range(4):_box(self,Vector3(x,y-.23-float(j)*.14,z+.019),Vector3(.18,.018,.018),_mat.bronze)
func _area(parent:Node3D,p:Vector3,size:Vector3)->Area3D:
	var area:=Area3D.new();parent.add_child(area);area.position=p;area.collision_layer=0;area.collision_mask=PLAYER;area.monitoring=true
	var col:=CollisionShape3D.new();var shape:=BoxShape3D.new();shape.size=size;col.shape=shape;area.add_child(col);return area
func _warning(p:Vector3)->MeshInstance3D:
	# Distinct luminous amber warning, green safe, red moving hazard.
	return _box(self,p,Vector3(.18,.84,.18),_material(Color(.28,.91,.45),.1,.35,2.8))
func _challenges()->void:
	_blade_carriage=Node3D.new();add_child(_blade_carriage);_blade_carriage.position=Vector3(-3.4,.03,12.)
	_blade(_blade_carriage,3.6,1.25,false)
	_blade_area=_area(_blade_carriage,Vector3(0.,1.52,0.),Vector3(1.15,3.02,.42))
	# The blade strikes across the actual bridge, and only active phase
	# native overlap requests recovery. No harm through invisible proximity.
	_blade_warning=_warning(Vector3(-1.55,1.55,7.65));_blade_warning.name="BladeCrossingTelegraph"
	_wind_warning=_warning(Vector3(-1.48,1.55,23.65));_wind_warning.name="WindCrossingTelegraph"
	_wind_area=_area(self,Vector3(0.,1.3,29.),Vector3(7.0,2.6,5.5))
	var jade:=_material(Color(.16,.90,.56),0.,.28,1.2)
	for i in range(9):
		var stripe:=_box(self,Vector3(-2.8,.8+float(i%3)*.22,26.9+float(i)*.53),Vector3(.72,.035,.065),jade)
		stripe.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;_wind_streamers.append(stripe)
func _reward_shrine()->void:
	# Real physical portcullis across shrine path, not an invisible quest lock.
	_door=StaticBody3D.new();_door.collision_layer=GEOM;_door.collision_mask=0;add_child(_door);_door.position=Vector3(0.,0.,37.35)
	var col:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(3.3,3.2,.20);col.shape=box;col.position.y=1.6;_door.add_child(col)
	for i in range(9):
		_box(_door,Vector3(-1.45+float(i)*.36,1.60,0.),Vector3(.10,3.2,.18),_mat.bronze)
	_box(_door,Vector3(0.,1.55,0.),Vector3(3.3,.17,.28),_mat.gold)
	for s in [-1,1]:
		_box(self,Vector3(float(s)*3.6,1.5,37.35),Vector3(4.0,3.0,.6),_mat.rock,true)
	# Stepped altar pedestal and radiant ornate fan: individually folded
	# jade panels with actual gold ribs, scalloped rim and etched insets.
	var center:=Vector3(0.,0.,41.1)
	for i in range(4):
		var width:=2.7-float(i)*.38
		_box(self,center+Vector3.UP*(.12+float(i)*.19),Vector3(width,.20,width*.66),_mat.bronze if i%2 else _mat.rock)
	_fan=Node3D.new();add_child(_fan);_fan.position=center+Vector3(0.,.83,0.)
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(16):
		var theta0:=lerpf(-1.12,1.12,float(i)/16.)
		var theta1:=lerpf(-1.12,1.12,float(i+1)/16.)
		var middle:=(theta0+theta1)*.5
		for side in [-1,1]:
			var z:=float(side)*.025
			var a:=Vector3(sin(theta0)*.32,cos(theta0)*.32,z)
			var b:=Vector3(sin(theta0)*1.73,cos(theta0)*1.73,z)
			var c:=Vector3(sin(middle)*1.82,cos(middle)*1.82,z+.065)
			var e:=Vector3(sin(theta1)*1.73,cos(theta1)*1.73,z)
			var f:=Vector3(sin(theta1)*.32,cos(theta1)*.32,z)
			_triangle(st,a,b,c);_triangle(st,a,c,f);_triangle(st,c,e,f)
		var tip:=Vector3(sin(theta0)*1.73,cos(theta0)*1.73,.055)
		_link(_fan,Vector3.ZERO,tip,.030,_mat.gold)
		_link(_fan,tip,Vector3(sin(middle)*1.82,cos(middle)*1.82,.065),.031,_mat.gold)
		_link(_fan,Vector3(sin(middle)*1.82,cos(middle)*1.82,.065),Vector3(sin(theta1)*1.73,cos(theta1)*1.73,.055),.031,_mat.gold)
		var a:=Vector3(sin(middle)*1.22,cos(middle)*1.22,.09)
		_orb(_fan,a,.045,_mat.gold)
		_link(_fan,a+Vector3(-.05,-.075,0.),a+Vector3(.05,.075,0.),.015,_mat.gold)
	st.generate_normals();_mesh(_fan,st.commit(),Vector3.ZERO,_mat.glow)
	_orb(_fan,Vector3(0.,.14,.085),.12,_mat.gold)
	_cyl(_fan,Vector3(0.,-.18,0.),.11,.15,.38,_mat.bronze)
	for i in range(20):
		var a:=float(i)*TAU/20.;var radius:=1.92+.12*sin(i*1.9)
		_orb(_fan,Vector3(cos(a)*radius,1.04+sin(a)*radius*.65,.16+.14*sin(i*2.7)),.023+.009*sin(i*3.)*sin(i*3.),_mat.spark)
	_light(self,center+Vector3(0.,2.1,.65),Color(.81,1.,.57),1.65,6.)

## Preserve real donor scene instances, physical collision, gate/shrine animation,
## wind streamers and moving blade as separate native nodes. Consolidate only
## authored static visuals by shared material to avoid thousands of draw calls.
func _batch_static_review_geometry()->void:
	var groups:Dictionary={}
	for candidate:Node in find_children("*","MeshInstance3D",true,false):
		var mesh:=candidate as MeshInstance3D
		if not mesh.has_meta("knives_generated_static_candidate") or not mesh.visible or mesh==_blade_warning or mesh==_wind_warning or _wind_streamers.has(mesh):continue
		if _blade_carriage.is_ancestor_of(mesh) or _door.is_ancestor_of(mesh) or _fan.is_ancestor_of(mesh) or mesh.mesh==null or mesh.mesh.get_surface_count()!=1:continue
		var key:int=mesh.material_override.get_instance_id() if mesh.material_override!=null else 0
		if not groups.has(key):groups[key]={"surface":SurfaceTool.new(),"material":mesh.material_override,"nodes":[]}
		var row:Dictionary=groups[key]
		var st:SurfaceTool=row.surface
		if row.nodes.is_empty():st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.append_from(mesh.mesh,0,global_transform.affine_inverse()*mesh.global_transform)
		row.nodes.append(mesh)
	for row:Dictionary in groups.values():
		if row.nodes.size()<2:continue
		var combined:=MeshInstance3D.new();combined.name="StaticKnifeArchitectureBatch"
		combined.mesh=row.surface.commit();combined.material_override=row.material;add_child(combined)
		for old:MeshInstance3D in row.nodes:old.hide();old.queue_free()
		batched_static_meshes+=row.nodes.size()
		static_material_batches+=1

func _snow_drift(center:Vector3,radii:Vector2,seed:int)->void:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var middle:=center+Vector3.UP*.078
	for i in range(16):
		var t0:=float(i)*TAU/16.
		var t1:=float(i+1)*TAU/16.
		var f0:=1.+.18*sin(t0*5.+float(seed))+.10*cos(t0*7.)
		var f1:=1.+.18*sin(t1*5.+float(seed))+.10*cos(t1*7.)
		var a:=center+Vector3(cos(t0)*radii.x*f0,.014,sin(t0)*radii.y*f0)
		var b:=center+Vector3(cos(t1)*radii.x*f1,.014,sin(t1)*radii.y*f1)
		for v:Vector3 in [middle,b,a]:
			st.set_uv(Vector2(v.x,v.z));st.set_normal(Vector3.UP);st.add_vertex(v)
	_mesh(self,st.commit(),Vector3.ZERO,_mat.snow)

func _borrow_geo(mesh:Mesh,center:Vector3,scale_:Vector3,yaw:float,mat:Material)->MeshInstance3D:
	var n:=_mesh(self,mesh,Vector3.ZERO,mat);n.scale=scale_;n.rotation.y=yaw
	n.position=center-n.basis*mesh.get_aabb().get_center()
	n.remove_meta("knives_generated_static_candidate")
	n.name="AuthenticLayeredCliffSource"
	_deep_visual_count+=1
	return n

## Natural deeply cut broken rock terrain. The actual hazard/recovery
## collision floor is a separate invisible existing catcher, not this art.
func _depth_y(x:float,z:float)->float:
	var centerline:=1.7*sin((z-5.)*.095)+1.1*sin(z*.21)
	var cross:=absf(x-centerline)
	var y:=-23.7+pow(clampf(cross/14.,0.,1.),1.35)*15.7
	y+=_terrain_noise.get_noise_2d(x,z)*6.8
	y+=sin(z*.42+x*.61)*.9+sin(x*1.4-z*.61)*.46
	# Carved organic basins in actual terrain for fitted real honey material.
	for pool:Vector4 in _deep_honey_pockets:
		var d:=Vector2((x-pool.x)/(pool.w*.76),(z-pool.z)/pool.w).length()
		if d<1.30:
			var lip:=pool.y-.65+1.35*smoothstep(.72,1.05,d)+_terrain_noise.get_noise_2d(x*1.4,z*1.4)*.37
			y=lerpf(lip,y,smoothstep(1.02,1.30,d))
	return y
func _stone_vertex(st:SurfaceTool,p:Vector3)->void:
	st.set_uv(Vector2(p.x*.24,p.z*.24+p.y*.12));st.add_vertex(p)
func _depth_terrain()->void:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const NX=44
	const NZ=76
	for x:int in range(NX):
		for z:int in range(NZ):
			var pts:Array[Vector3]=[]
			for dx in [0,1]:
				for dz in [0,1]:
					var px:=-22.+float(x+dx)*44./float(NX)
					var pz:=-14.+float(z+dz)*80./float(NZ)
					pts.append(Vector3(px,_depth_y(px,pz),pz))
			if (x+z)%2==0:
				for p:Vector3 in [pts[0],pts[1],pts[3],pts[0],pts[3],pts[2]]:_stone_vertex(st,p)
			else:
				for p:Vector3 in [pts[0],pts[1],pts[2],pts[1],pts[3],pts[2]]:_stone_vertex(st,p)
	st.generate_normals()
	var floor:=_mesh(self,st.commit(),Vector3.ZERO,_mat.deep_rock);floor.name="DeepFracturedGeologicalRavine"
	_deep_visual_count+=1
	# Separate exact source rock shelf overhangs in the lower terrain,
	# positioned at irregular gorge coordinates outside the bridge path.
	var rng:=RandomNumberGenerator.new();rng.seed=80231
	for i in range(23):
		var side:float=-1. if i%2==0 else 1.
		var z:=rng.randf_range(-8.,55.)
		var x:=side*rng.randf_range(8.7,14.8)
		var y:=_depth_y(x,z)+rng.randf_range(-.45,1.1)
		_borrow_geo(CLIFF_OVERHANG,Vector3(x,y,z),Vector3(rng.randf_range(.13,.24),rng.randf_range(.12,.24),rng.randf_range(.15,.27)),rng.randf_range(-PI,PI),_mat.deep_rock)

## Detailed strata beneath the real walkable slab: visually ties each
## unchanged route island to the precipitous mountain instead of floaters.
func _precipice_beneath_ledge(center:Vector3,size:Vector2)->void:
	var radii:=size*.5
	var rings:Array[Array]=[]
	var heights:Array[float]=[-.31,-1.6,-3.7,-7.5,-11.8,-16.7,-22.4]
	for ring:int in range(heights.size()):
		var row:Array[Vector3]=[]
		for i in range(40):
			var a:=float(i)*TAU/40.
			# Rounded rock rectangle at actual slab lip, steep irregular
			# inward taper into rock field; no extra navigable platform.
			var c:=cos(a);var sn:=sin(a)
			var sx:=signf(c)*pow(absf(c),.43);var sz:=signf(sn)*pow(absf(sn),.43)
			var f:=1.-float(ring)*.075
			var rough:=.86+.18*sin(a*5.+center.z*.43+ring*.89)+.12*cos(a*9.1-ring*1.3)
			if ring==0:rough=.98+.035*sin(a*7.+center.z)
			var px:=center.x+sx*radii.x*f*rough
			var pz:=center.z+sz*radii.y*f*rough
			var py:=center.y+heights[ring]+(0. if ring==0 else .55*sin(a*3.4+ring*1.31))
			row.append(Vector3(px,py,pz))
		rings.append(row)
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(rings.size()-1):
		for j in range(40):
			var k:=(j+1)%40
			var a:Vector3=rings[i][j];var b:Vector3=rings[i+1][j];var c:Vector3=rings[i+1][k];var d:Vector3=rings[i][k]
			for v:Vector3 in [a,b,c,a,c,d]:_stone_vertex(st,v)
	st.generate_normals();var rock:=_mesh(self,st.commit(),Vector3.ZERO,_mat.rock)
	rock.name="LayeredNaturalPrecipiceBelowPlayableLedge";_deep_visual_count+=1
	# Real source crag profiles at cliff lips, not synthetic cylinder
	# caps or tiny generic triangles. Recess below walkable deck.
	for side:int in [-1,1]:
		for j in range(3):
			var z:=center.z+lerpf(-radii.y*.70,radii.y*.70,float(j)/2.)
			var x:=center.x+float(side)*(radii.x*.89+.25*sin(j*2.+center.z))
			_pack_visual(PACK_CURVE,Vector3(x,-2.8-.37*cos(j*1.3),z),Vector3(4.,5.2,3.5),float(side)*PI*.5+.18*sin(j))

func _layered_vault()->void:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side:int in [-1,1]:
		for i in range(25):
			for k in range(7):
				var pts:Array[Vector3]=[]
				for iz in [i,i+1]:
					for ix in [k,k+1]:
						var f:=float(ix)/7.
						var z:=-14.+float(iz)*3.2
						var x:=float(side)*lerpf(20.,2.0,pow(f,.82)) + _terrain_noise.get_noise_2d(z*1.3,float(ix)*9.+side*12.)*2.2
						var y:=lerpf(10.2,21.2,pow(f,.65)) + _terrain_noise.get_noise_2d(z*1.4,ix*6.+side*7.)*3.1
						pts.append(Vector3(x,y,z))
				for v:Vector3 in [pts[0],pts[1],pts[3],pts[0],pts[3],pts[2]]:_stone_vertex(st,v)
	st.generate_normals();var roof:=_mesh(self,st.commit(),Vector3.ZERO,_mat.rock)
	roof.name="LayeredNaturalCaveVault";_deep_visual_count+=1
	# Authentic scaly overhangs + long gold honey stalactites from the
	# original Bee Cave pack. Select one hero and lower repeated forms.
	for i in range(8):
		var side:float=-1. if i%2==0 else 1.
		var z:=2.+float(i)*6.4+.9*sin(i*2.2)
		var x:=side*(6.7+sin(i*.78)*1.35)
		var mesh:PackedScene=PACK_HONEY_HERO if i==2 else PACK_HONEY
		var size_scale:=5.6+1.5*sin(i*1.3)*sin(i*1.3)
		_pack_visual(mesh,Vector3(x,5.6+.6*cos(i*.6),z),Vector3(size_scale,size_scale,size_scale),float(side)*(.3+.45*sin(i*.9)))

func _distant_cliff_temple()->void:
	# Actual source roof donor silhouettes embedded in supported rock
	# shelves well beyond bridge walk/jump reach. No navigation marker.
	var shelves:Array[Vector3]=[Vector3(-12.5,4.1,12.5),Vector3(-14.1,5.6,28.5),Vector3(12.8,4.8,25.0),Vector3(14.0,6.0,44.7)]
	for i in range(shelves.size()):
		var at:=shelves[i]
		var pack:PackedScene=PACK_PAGODA if i%2==0 else PACK_BALCONY
		_pack_visual(pack,at+Vector3.UP*.4,Vector3(8.1,7.3,7.4),PI*.5 if at.x<0. else -PI*.5)
		# Rock and architecture are one actual sculpt from the pack. Visible
		# wall lamps provide practical local light only.
		_lantern(at+Vector3(float(-signf(at.x))*2.15,1.0,1.0))

	# Remote decorative suspended footways read as terrain-scale context,
	# well outside the actual bridge collision and optional no-waypoint routes.
	_scenic_bridge(shelves[0]+Vector3(1.2,0.,1.3),shelves[1]+Vector3(1.2,0.,-1.2))
	_scenic_bridge(shelves[2]+Vector3(-1.1,0.,1.4),shelves[3]+Vector3(-1.1,0.,-1.3))
func _scenic_bridge(a:Vector3,b:Vector3)->void:
	var length:float=a.distance_to(b);var dir:Vector3=(b-a).normalized()
	var across:Vector3=Vector3(-dir.z,0.,dir.x).normalized()
	var steps:=ceili(length/.48)
	var last:Array[Vector3]=[]
	for i in range(steps+1):
		var t:=float(i)/float(steps);var point:=a.lerp(b,t)-Vector3.UP*(1.2*sin(t*PI))
		var plank:=_box(self,point,Vector3(1.5,.10,.46),_mat.wood);plank.rotation.y=atan2(dir.x,dir.z)
		var row:Array[Vector3]=[]
		for side:int in [-1,1]:
			var edge:=point+across*float(side)*.70+Vector3.UP*.63;row.append(edge)
			if i%3==0:_cyl(self,edge-Vector3.UP*.33,.035,.055,.68,_mat.rope)
			if i>0:_link(self,last[row.size()-1],edge,.027,_mat.rope)
		last=row

func _dimensional_honey_depth()->void:
	# Original shared honey optics and exact owner-provided Honey Bog
	# sculpt. Purple eddies are a small shader derivative in the amber
	# liquid; source shader, source mesh and source smoke never overwritten.
	var mat:=ShaderMaterial.new();mat.shader=DIMENSION_HONEY;_dimension_honey_mat=mat
	mat.set_shader_parameter("below",.48)
	mat.set_shader_parameter("lake",.34)
	mat.set_shader_parameter("purple_strength",.17)
	mat.set_shader_parameter("comes",Vector2(.25,1.).normalized())
	for pool:Vector4 in _deep_honey_pockets:
		var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rows:Array[Array]=[]
		for ring:int in range(10):
			var radius:=float(ring+1)/10.
			var arr:Array[Vector3]=[]
			for i in range(64):
				var a:=float(i)*TAU/64.
				var wiggle:=1.+.075*sin(a*5.+pool.z*.4)+.06*cos(a*8.-pool.z*.23)
				var x:=pool.x+cos(a)*pool.w*.76*radius*wiggle
				var z:=pool.z+sin(a)*pool.w*radius*wiggle
				var y:=pool.y+(.105*sin(x*.86+z*.62)+.054*cos(x*1.15-z*.70)+.032*sin(a*5.+pool.z))*radius-.18*pow(radius,6.)
				arr.append(Vector3(x,y,z))
			rows.append(arr)
		for j in range(64):
			var k:=(j+1)%64
			_honey_vertex(st,Vector3(pool.x,pool.y,pool.z),0.,.85)
			_honey_vertex(st,rows[0][j],.08,.84)
			_honey_vertex(st,rows[0][k],.08,.84)
		for ring in range(9):
			var under:=float(ring+1)/10.;var over:=float(ring+2)/10.
			for j in range(64):
				var k:=(j+1)%64
				_honey_vertex(st,rows[ring][j],under,1.-under*.69)
				_honey_vertex(st,rows[ring+1][j],over,1.-over*.69)
				_honey_vertex(st,rows[ring+1][k],over,1.-over*.69)
				_honey_vertex(st,rows[ring][j],under,1.-under*.69)
				_honey_vertex(st,rows[ring+1][k],over,1.-over*.69)
				_honey_vertex(st,rows[ring][k],under,1.-under*.69)
		# Explicit upright normals and source honey vertex-color fields.
		var honey:=_mesh(self,st.commit(),Vector3.ZERO,mat)
		honey.name="OrganicGoldHoneyPoolPurpleEddies";honey.remove_meta("knives_generated_static_candidate");honey.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_honey_visuals.append(honey);_deep_visual_count+=1
		# Claude's original smoke plume asset/shader/texture. Retint actual
		# puffs purple and keep them below the bridge, not a fake whole box.
		for s:int in [-1,1]:
			var pos:=Vector3(pool.x+float(s)*pool.w*.32,pool.y+.20,pool.z+float(s)*pool.w*.25)
			var plume:=SMOKE_PLUME.new().build(pos,"kiln")
			plume.how=plume.how.duplicate(true)
			plume.how.up=.84;plume.how.hot=.64;plume.how.life=5.0;plume.how.thick=.22;plume.how.mix=.12;plume.how.grow=.17
			plume.tint=Color(.34,.24,.46,.26);plume.name="ClaudePurpleHoneySmokePlume"
			add_child(plume);_purple_plumes.append(plume)
		_light(self,Vector3(pool.x,pool.y+.40,pool.z),Color(.95,.56,.22),1.6,8.)
		_light(self,Vector3(pool.x+2.,pool.y+.25,pool.z+1.),Color(.49,.28,.66),.6,5.5)
	var flow:=ShaderMaterial.new();flow.shader=HONEY_OOZE
	# Original Liquid.running(2.6) exact values from bog cave.
	for k:String in ["speed","fold","drawn","broad","dense","backlit"]:
		flow.set_shader_parameter(k,{"speed":7.0,"fold":2.0,"drawn":.45,"broad":2.4,"dense":4.42,"backlit":.07}[k])
	for j in range(3):
		var side:float=-1. if j%2==0 else 1.
		var pos:=Vector3(side*7.2,-9.2-float(j)*1.4,12.0+float(j)*11.6)
		var ooze:=_borrow_geo(CAVE_HONEY,pos,Vector3(.82,1.42,.78),side*.42,flow)
		ooze.name="ExactBogCaveHoneySculptRunoff";ooze.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_honey_visuals.append(ooze)

func _honey_vertex(st:SurfaceTool,p:Vector3,radius:float,depth:float)->void:
	st.set_uv(Vector2(p.x,p.z)*.12)
	var slope_x:=.090*cos(p.x*.86+p.z*.62)-.062*sin(p.x*1.15-p.z*.70)
	var slope_z:=.065*cos(p.x*.86+p.z*.62)+.038*sin(p.x*1.15-p.z*.70)
	st.set_normal(Vector3(-slope_x*radius,1.,-slope_z*radius).normalized())
	st.set_color(Color(1.,1.,smoothstep(.80,1.0,radius),depth))
	st.add_vertex(p)


## Reusable dimensional inhale/hold/exhale driver calls this visual-only
## seam; the shared phase owner controls time. Never changes collision,
## hazard phase, actor transform, checkpoint, receipt or the camera.
func set_dungeon_breath(pressure:float,exhaling:float)->void:
	if not is_finite(pressure) or not is_finite(exhaling):return
	var value:=clampf(pressure,0.,1.);var flag:=clampf(exhaling,0.,1.)
	if absf(value-_dimension_breath)<.012 and absf(flag-_dimension_exhale)<.012:return
	_dimension_breath=value;_dimension_exhale=flag
	if is_instance_valid(_dimension_honey_mat):
		_dimension_honey_mat.set_shader_parameter("dimensional_breath",_dimension_breath)
		_dimension_honey_mat.set_shader_parameter("dimensional_exhale",_dimension_exhale)
	for plume:Node3D in _purple_plumes:
		if is_instance_valid(plume):
			# Actual existing plume simulation emits along its own up vector.
			# Inhale tilts into the deeper local ravine and slows upward flow;
			# exhale leans toward approach, rises and loosens. Existing particle
			# trails continue naturally. No gameplay bodies are moved.
			plume.rotation.x=lerpf(.10+.29*value,-.12-.19*value,flag)
			plume.how.up=lerpf(.84-.31*value,.90+.43*value,flag)
			plume.tint=Color(.32+.05*value,.23+.04*value,.44+.06*value,.24+.08*value)
