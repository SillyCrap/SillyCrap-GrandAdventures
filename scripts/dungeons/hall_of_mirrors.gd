extends Node3D
const MECHANISM_AUDIO=preload("res://scripts/dungeons/dungeon_mechanism_audio.gd")
## Independent interior with authored optics and host-owned visit state.
## No campaign recipe or unlock is granted; receipt is for controller review.
signal dungeon_finished(seat:int, receipt:String)
const ROCK=preload("res://assets/textures/painted/rock.png")
const ROCK_N=preload("res://assets/textures/painted/rock_n.png")
const GATE=preload("res://assets/models/kit/dock_gate.glb")
const CLIFF=preload("res://assets/models/kit/cliff_gate.glb")
const RAW_CRAG_A=preload("res://assets/models/dungeons/original_rock_packs/snow_crag_a.gltf")
const RAW_CRAG_B=preload("res://assets/models/dungeons/original_rock_packs/snow_crag_b.gltf")
const RAW_CRAG_C=preload("res://assets/models/dungeons/original_rock_packs/snow_crag_c.gltf")
const RAW_CRAG_D=preload("res://assets/models/dungeons/original_rock_packs/snow_crag_d.gltf")
const RAW_CURVED_CLIFF=preload("res://assets/models/dungeons/original_rock_packs/snow_curved_cliff.gltf")
const RAW_HONEY_OVERHANG=preload("res://assets/models/dungeons/original_rock_packs/bee_honey_overhang.gltf")
const PACK_ROCK_A=preload("res://assets/models/kit/rocks_a.glb")
const PACK_ROCK_B=preload("res://assets/models/kit/rocks_b.glb")
const PACK_ROCK_C=preload("res://assets/models/kit/rocks_c.glb")
const PACK_ROCK_D=preload("res://assets/models/kit/rocks_d.glb")
const BOULDERS=preload("res://assets/models/kit/boulders.glb")
# Exact existing Claude/route art, not duplicated or replaced.
const BOG_CAVE:Mesh=preload("res://assets/models/bog/cave_rock.res")
const HIVE_HALL:Resource=preload("res://assets/models/hive/rock_hall.res")
const HIVE_DOWN:Resource=preload("res://assets/models/hive/rock_down.res")
const HIVE_LAKE:Mesh=preload("res://assets/models/hive/lake.res")
const CAVE_HONEY:Mesh=preload("res://assets/models/bog/cave_honey.res")
const CLIFF_HOUSE=preload("res://assets/models/kit/cliff_house.glb")
const CLIFF_BALCONY=preload("res://assets/models/kit/cliff_balcony.glb")
const HONEY_STALACTITES=preload("res://assets/models/kit/honey_stalactites.glb")
const HONEY_POOL_SHADER=preload("res://shaders/honey_pool.gdshader")
const HONEY_RUN_SHADER=preload("res://shaders/honey_ooze.gdshader")
const HONEY_HAZE_SHADER=preload("res://shaders/honey_haze.gdshader")
const SMOKE_BILLOW=preload("res://assets/textures/weather/smoke_billow.png")
const RAVINE_HONEY_Y:float=-4.925

const OVERHANG:Mesh=preload("res://assets/models/lantern/overhang.res")
const STONE_BASE=preload("res://assets/models/kit/base_stone.glb")
const STONE_WALL=preload("res://assets/models/kit/wall_stone.glb")
const STONE_BRIDGE=preload("res://assets/models/kit/bridge_stone.glb")
const CLIFF_DIFF=preload("res://assets/textures/cloud_dock_stone/headwall_albedo.webp")
const CLIFF_RELIEF=preload("res://assets/textures/cloud_dock_stone/headwall_relief.webp")
const STONE_DIFF=preload("res://assets/textures/cloud_dock_stone/footing_albedo.webp")
const STONE_NORMAL=preload("res://assets/textures/cloud_dock_stone/footing_normal.webp")
const PLANK_DIFF=preload("res://assets/textures/painted/planks.png")
const PLANK_NORMAL=preload("res://assets/textures/painted/planks_n.png")
const GEOM_MASK:=1
const OPTICS_MASK:=1<<19
const RECEIPT: String="hall_mirror_optical_tool_preview"
const HEIGHT:=2.3
const GOLD:=Color(1.0,0.67,0.22)
const VIOLET:=Color(0.74,0.30,1.0)
const MIRROR_POS: Array[Vector3]=[Vector3(0,HEIGHT,12),Vector3(0,HEIGHT,23),Vector3(8,HEIGHT,12),Vector3(8,HEIGHT,23)]
const SOURCES: Array[Vector3]=[Vector3(-11,HEIGHT,12),Vector3(15,HEIGHT,12)]
const RECEIVERS: Array[Vector3]=[Vector3(-6,HEIGHT,23),Vector3(3.5,HEIGHT,23)]
var _owner:int=0
var _finished:bool=false
var _open:bool=false
var _angles:Array[int]=[1,0,3,0]
var _mirrors:Array[Node3D]=[]
var _plates:Array[StaticBody3D]=[]
var _receivers:Array[StaticBody3D]=[]
var _beams:Array[MeshInstance3D]=[]
var _door:StaticBody3D
var _tool:Node3D
var _mat:Dictionary={}
var _trace_dirty:int=3
var _last_actor_id:int=0
var _last_interact_t:float=-INF
var _lit:Array[bool]=[false,false]
var visual_batch_stats:Dictionary={}
var _honey_surface:MeshInstance3D
var _haze_material:ShaderMaterial
var _haze_local_mid:=Vector3(0,-4.35,20)
var _breath_clock:float=0.0
var _external_breath:bool=false
var _breath_pressure:float=0.0
var _breath_exhaling:float=0.0
var depth_donor_stats:Dictionary={}
var _pack_rocks:Array[Mesh]=[]
var pack_formation_count:int=0
var raw_master_triangles:int=0
var raw_master_modules:int=0
var _pack_visual_bounds:Array[AABB]=[]
var _dungeon_camera_environment:Environment


func _ready()->void:
	# Local camera lease only. No WorldEnvironment affects other players.
	_dungeon_camera_environment=Environment.new()
	_dungeon_camera_environment.background_mode=Environment.BG_COLOR
	_dungeon_camera_environment.background_color=Color("#030205")
	_dungeon_camera_environment.ambient_light_source=Environment.AMBIENT_SOURCE_DISABLED
	_dungeon_camera_environment.ambient_light_energy=0.0
	_dungeon_camera_environment.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	_dungeon_camera_environment.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	_make_materials()
	_prepare_pack_rocks()
	_build_cavern()
	_build_platforms()
	_build_architecture()
	_build_practical_route_lamps()
	_build_optics()
	_batch_static_visuals()
	set_physics_process(true)
	set_process(true)

## Camera-only environment lease, shared with the common dungeon controller.
func get_dungeon_camera_environment()->Environment:
	return _dungeon_camera_environment

# Isolated legacy previews retain their visual-only receipt. Campaign
# callers must arm the same current visit before physical tool pickup.
const DUNGEON_REWARD_GUARD=preload("res://scripts/dungeons/dungeon_reward_guard.gd")
var _reward_guard:=DUNGEON_REWARD_GUARD.new()
func bind_dungeon_encounter(encounter:Node,required:bool=true)->bool:
	return _reward_guard.bind(encounter,self,"hall_of_mirrors",required)
func require_campaign_combat(visit_key:String="")->void:
	_reward_guard.require_campaign(visit_key,self,"hall_of_mirrors")
func combat_reward_ready(seat:int=0,actor:Node3D=null)->bool:
	return _reward_guard.reward_ready(self,"hall_of_mirrors",seat,actor)
func campaign_combat_reward_ready(seat:int,actor:Node3D,visit_key:String)->bool:
	return _reward_guard.campaign_ready(self,"hall_of_mirrors",seat,actor,visit_key)

## Shared Hall mode is a deliberate controller-owned host group. Individual
## native enter tokens remain distinct; this key never changes on join/exit.
var _group_key: String=""
var _group_members:Dictionary={}
var _group_claims:Dictionary={}
var _group_press:Dictionary={}

func begin_shared_group(key:String)->bool:
	if _owner!=0 or not _group_key.is_empty() or key.is_empty():return false
	_reward_guard.reset_visit(self,"hall_of_mirrors")
	_group_key=key;_group_members.clear();_group_claims.clear();_group_press.clear()
	require_campaign_combat(key)
	return true

func abort_empty_shared_group(key:String)->bool:
	if key!=_group_key or not _group_members.is_empty():return false
	_reward_guard.reset_visit(self,"hall_of_mirrors")
	_group_key="";_group_claims.clear();_group_press.clear();_reset_room()
	return true

func add_shared_member(key:String,seat:int,actor:CharacterBody3D,enter_token:int,reward_eligible:bool)->bool:
	if _group_key.is_empty() or key!=_group_key or seat<1 or seat>5 or enter_token<=0 or _group_members.has(seat) or not is_instance_valid(actor) or not actor.is_inside_tree() or actor.get_world_3d()!=get_world_3d():return false
	for member:Dictionary in _group_members.values():
		if int(member.actor)==actor.get_instance_id():return false
	_group_members[seat]={"actor":actor.get_instance_id(),"token":enter_token,"reward_eligible":reward_eligible}
	var encounter:=_reward_guard._current(self,"hall_of_mirrors")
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
	return not _group_key.is_empty() and key==_group_key and _open and combat_reward_ready()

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
	var encounter:=_reward_guard._current(self,"hall_of_mirrors")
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
	var encounter:=_reward_guard._current(self,"hall_of_mirrors")
	if is_instance_valid(encounter):encounter.remove_seat(seat)
	_group_members.erase(seat);_group_press.erase(seat)
	# Keep group-scoped once-only claim even if the same seat rejoins.
	if _group_members.is_empty():
		_reward_guard.reset_visit(self,"hall_of_mirrors")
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

func begin(owner_seat:int)->bool:
	if owner_seat<1 or owner_seat>5 or _owner!=0 or not _group_key.is_empty():return false
	_reward_guard.reset_visit(self,"hall_of_mirrors")
	_owner=owner_seat
	return true

func entry_position()->Vector3:return $EntryMarker.global_position
func exit_position()->Vector3:return $ExitGate.global_position

func publish_interaction_hint(seat:int,actor:CharacterBody3D)->void:
	if not is_instance_valid(actor) or not actor.is_inside_tree() or actor.get_world_3d()!=get_world_3d() or not actor.is_on_floor():return
	var grouped:=not _group_key.is_empty()
	if (grouped and (not _shared_actor(seat,actor) or _group_claims.has(seat))) or (not grouped and (_owner!=seat or _owner==0 or _finished)):return
	var here:=to_local(actor.global_position)
	if absf(here.y)>.8:return
	for i:int in range(_mirrors.size()):
		var center:=MIRROR_POS[i]
		if Vector2(here.x-center.x,here.z-center.z).length()>2.45 or not _clear_actor_to(actor,to_global(center)):continue
		if grouped and _open:return
		preload("res://scripts/ui/context_interaction_offers.gd").publish(actor,self,"Turn mirror","interact",2.6,to_global(Vector3(center.x,0.,center.z)))
		return
	if _open and Vector2(here.x,here.z-31.1).length()<1.85 and is_instance_valid(_tool) and _clear_actor_to(actor,_tool.global_position):
		if grouped and not bool(_group_members[seat].get("reward_eligible",false)):return
		if combat_reward_ready(seat,actor):preload("res://scripts/ui/context_interaction_offers.gd").publish(actor,_tool,"Collect jade fan","interact",3.)

func interact(seat:int,actor:Node3D)->String:
	if not is_instance_valid(actor) or not actor is CharacterBody3D:return ""
	var grouped:=not _group_key.is_empty()
	if (grouped and not _shared_actor(seat,actor)) or (not grouped and (_owner!=seat or _owner==0)):return ""
	if actor.get_world_3d()!=get_world_3d() or not actor.is_inside_tree() or not actor.is_on_floor():return ""
	# Portal controller verifies fresh authenticated B, but defensively refuse
	# duplicate native timestamp whenever the production actor exposes it.
	if "last_interact_t" in actor:
		var v:=float(actor.last_interact_t)
		if not is_finite(v):return ""
		if grouped:
			if v<=float(_group_press.get(seat,-INF)):return ""
			_group_press[seat]=v
		else:
			if _last_actor_id==actor.get_instance_id() and v<=_last_interact_t:return ""
			_last_actor_id=actor.get_instance_id();_last_interact_t=v
	if (not grouped and _finished) or (grouped and _group_claims.has(seat)):return ""
	var here:=to_local(actor.global_position)
	if absf(here.y)>0.8:return ""
	for i:int in range(_mirrors.size()):
		var center:=MIRROR_POS[i]
		if Vector2(here.x-center.x,here.z-center.z).length()>2.45:continue
		if not _clear_actor_to(actor,to_global(center)):continue
		if grouped and _open:return ""
		_angles[i]=(_angles[i]+1)%4
		_mirrors[i].rotation.y=float(_angles[i])*PI/4.0
		_trace_dirty=3
		play_mirror_audio(i)
		return "mirror_turned"
	if _open and Vector2(here.x,here.z-31.1).length()<1.85 and is_instance_valid(_tool) and _clear_actor_to(actor,_tool.global_position):
		if grouped and not bool(_group_members[seat].get("reward_eligible",false)):return ""
		if not combat_reward_ready(seat,actor):return ""
		if grouped:
			_group_claims[seat]=true;_update_shared_tool()
		else:_finished=true;_tool.hide()
		dungeon_finished.emit(seat,RECEIPT)
		return RECEIPT
	return ""

func _clear_actor_to(actor:CharacterBody3D,point:Vector3)->bool:
	var ray:=PhysicsRayQueryParameters3D.create(actor.global_position+Vector3.UP*0.8,point,GEOM_MASK,[actor.get_rid()])
	var hit:=get_world_3d().direct_space_state.intersect_ray(ray)
	# An interaction ray may end on the object itself, but never pass a wall.
	return hit.is_empty() or hit.position.distance_to(point)<0.65

func _physics_process(_delta:float)->void:
	if _trace_dirty>0:
		_trace_dirty-=1
		if _trace_dirty==0:_trace()
	if _open and is_instance_valid(_door):
		_door.position.y=move_toward(_door.position.y,5.5,_delta*3.2)

func _material(color:Color,metal:float=0.0,rough:float=0.8,emission:float=0.0)->StandardMaterial3D:
	var m:=StandardMaterial3D.new();m.albedo_color=color;m.metallic=metal;m.roughness=rough
	if emission>0.0:m.emission_enabled=true;m.emission=color;m.emission_energy_multiplier=emission
	return m

func _make_materials()->void:
	for row:Array in [["bronze",Color("#906033"),0.72,0.44],["gold",Color("#cda35b"),0.78,0.34],["dark",Color("#37261c"),0.34,0.64],["jade",Color("#438d73"),0.18,0.53],["wood",Color("#d4ad83"),0.03,0.73],["stone",Color("#827366"),0.05,0.85],["glass",Color("#b9c9d1"),0.78,0.13],["paper",Color("#c79b49"),0.0,0.9],["ink",Color("#8c372d"),0.0,0.9]]:
		_mat[row[0]]=_material(row[1],row[2],row[3])
	# Current route headwall map is packed R/G normals + B roughness,
	# never bind the roughness channel as the missing normal Z.
	var relief:=CLIFF_RELIEF.get_image()
	if relief.is_compressed():relief.decompress()
	var normals:=Image.create_empty(relief.get_width(),relief.get_height(),false,Image.FORMAT_RGB8)
	var roughness:=Image.create_empty(relief.get_width(),relief.get_height(),false,Image.FORMAT_L8)
	for y:int in range(relief.get_height()):
		for x:int in range(relief.get_width()):
			var c:=relief.get_pixel(x,y);var dx:=c.r*2.0-1.0;var dy:=c.g*2.0-1.0
			var nz:=sqrt(maxf(0.0,1.0-dx*dx-dy*dy))
			normals.set_pixel(x,y,Color(c.r,c.g,nz*.5+.5))
			roughness.set_pixel(x,y,Color(c.b,c.b,c.b))
	normals.generate_mipmaps();roughness.generate_mipmaps()
	var rock:=_material(Color("#77706a"));rock.albedo_texture=CLIFF_DIFF;rock.normal_enabled=true;rock.normal_texture=ImageTexture.create_from_image(normals);rock.roughness_texture=ImageTexture.create_from_image(roughness);rock.roughness=1.0
	rock.uv1_triplanar=true;rock.uv1_scale=Vector3.ONE*0.38
	rock.normal_scale=.93
	rock.uv1_world_triplanar=true
	_mat.rock=rock
	for row:Array in [["pack_deep","#615f66",.34],["pack_lip","#867c70",.48],["pack_wet","#6c7072",.42]]:
		var rocky:StandardMaterial3D=rock.duplicate();rocky.albedo_color=Color(row[1]);rocky.uv1_scale=Vector3.ONE*float(row[2]);rocky.cull_mode=BaseMaterial3D.CULL_DISABLED;_mat[row[0]]=rocky
	for name_:String in ["stone","jade","wood","bronze"]:
		var surface:StandardMaterial3D=_mat[name_]
		surface.normal_enabled=true;surface.normal_texture=ROCK_N
		surface.normal_scale=0.35 if name_=="bronze" else 0.72
		surface.uv1_triplanar=true;surface.uv1_scale=Vector3.ONE*(1.8 if name_=="bronze" else 0.95)
		if name_=="stone" or name_=="jade":
			surface.albedo_texture=STONE_DIFF;surface.normal_texture=STONE_NORMAL
		elif name_=="wood":
			surface.albedo_texture=PLANK_DIFF;surface.normal_texture=PLANK_NORMAL
			surface.uv1_triplanar=false;surface.uv1_scale=Vector3(1,1,1)
	for i:int in range(6):
		var variant:StandardMaterial3D=_mat.stone.duplicate()
		variant.albedo_color=Color("#827366").lightened(float(i-3)*0.045) if i>=3 else Color("#827366").darkened(float(3-i)*0.05)
		_mat["paver_%d"%i]=variant
	_mat.red_lantern=_material(Color("#e74e2a"),0.0,0.58,0.92)
	_mat.amber_lantern=_material(Color("#eab25b"),0.0,0.63,0.85)
	_mat.purple_lantern=_material(Color("#ba5dc1"),0.0,0.64,0.76)
	_mat.ember=_material(Color("#ff9a36"),0.0,0.66,1.3)
	_mat.lava=_material(Color("#783569"),0.0,0.68,0.65)
	_mat.gold_ray=_material(Color("#ffc55c"),0.0,0.2,1.9)
	_mat.violet_ray=_material(Color("#b34cef"),0.0,0.2,1.75)
	_mat.gold_glow=_material(GOLD,0.0,0.45,1.3)
	_mat.violet_glow=_material(VIOLET,0.0,0.45,1.3)
	for key:String in _mat:_mat[key].resource_name=key

func _mesh(parent:Node3D,mesh:Mesh,pos:Vector3,m:Material)->MeshInstance3D:
	var n:=MeshInstance3D.new();n.mesh=mesh;n.material_override=m;n.name=m.resource_name if not m.resource_name.is_empty() else "HallVisual";parent.add_child(n);n.position=pos
	return n

func _shape(parent:Node3D,shape:Shape3D,pos:Vector3,layer:int=GEOM_MASK)->StaticBody3D:
	var b:=StaticBody3D.new();b.collision_layer=layer;b.collision_mask=0
	var c:=CollisionShape3D.new();c.shape=shape;b.add_child(c);parent.add_child(b);b.position=pos
	return b

func _box(parent:Node3D,pos:Vector3,size:Vector3,m:Material,collide:bool=false)->MeshInstance3D:
	var mesh:=BoxMesh.new();mesh.size=size
	var n:=_mesh(parent,mesh,pos,m)
	if collide:
		var s:=BoxShape3D.new();s.size=size;_shape(parent,s,pos)
	return n

func _cyl(parent:Node3D,pos:Vector3,rt:float,rb:float,h:float,m:Material,sides:int=24)->MeshInstance3D:
	var mesh:=CylinderMesh.new();mesh.top_radius=rt;mesh.bottom_radius=rb;mesh.height=h;mesh.radial_segments=sides;mesh.rings=1
	return _mesh(parent,mesh,pos,m)

func _sphere(parent:Node3D,pos:Vector3,scale_:Vector3,m:Material)->MeshInstance3D:
	var mesh:=SphereMesh.new();mesh.radius=0.5;mesh.height=1.0;mesh.radial_segments=20;mesh.rings=12
	var n:=_mesh(parent,mesh,pos,m);n.scale=scale_;return n

func _torus(parent:Node3D,pos:Vector3,r:float,thickness:float,m:Material)->MeshInstance3D:
	var mesh:=TorusMesh.new();mesh.inner_radius=maxf(0.02,r-thickness);mesh.outer_radius=r+thickness;mesh.rings=48;mesh.ring_segments=12
	var n:=_mesh(parent,mesh,pos,m);n.rotation.x=PI/2.0;return n

func _rail(a:Vector3,b:Vector3)->void:
	var delta:=b-a
	var n:=maxi(1,int(ceil(delta.length()/1.7)))
	for i:int in range(n+1):
		var p:=a.lerp(b,float(i)/n)
		_cyl(self,p+Vector3.UP*0.47,0.11,0.15,0.94,_mat.bronze,10)
		_sphere(self,p+Vector3.UP*0.98,Vector3.ONE*0.23,_mat.gold)
		if i<n:
			var q:=a.lerp(b,float(i+1)/n)
			for k:int in range(10):
				var t:=(k+.5)/10.0
				var pt:=p.lerp(q,t)+Vector3.UP*(.69-.15*sin(t*PI))
				# Small chain links need a separate compact native ring mesh;
				# unlike hero mirror rims, these are only 12 cm across.
				var link_mesh:=TorusMesh.new();link_mesh.inner_radius=.048;link_mesh.outer_radius=.076
				link_mesh.rings=12;link_mesh.ring_segments=6
				var chain:=_mesh(self,link_mesh,pt,_mat.dark)
				chain.rotation.x=PI/2.0
				chain.scale=Vector3(1.6,1.0,1.0)
				chain.rotation.y=atan2(q.x-p.x,q.z-p.z)+PI/2.0
				if k%2==1:chain.rotation.z=PI/2.0
	# Discrete rail collision prevents falling without blocking the bridge span.
	var hull:=BoxShape3D.new();hull.size=Vector3(0.13,0.80,delta.length())
	var rail_body:=_shape(self,hull,(a+b)/2.0+Vector3.UP*0.40);rail_body.rotation.y=atan2(delta.x,delta.z)

func _link(parent:Node3D,a:Vector3,b:Vector3,r:float,m:Material)->MeshInstance3D:
	var d:=b-a
	var n:=_cyl(parent,(a+b)/2.0,r,r,d.length(),m,12)
	n.basis=Basis(Quaternion(Vector3.UP,d.normalized()))
	return n

func _irregular_slab(parent:Node3D,center:Vector3,w:float,d:float,seed_:int,mat:Material)->void:
	var rng:=RandomNumberGenerator.new();rng.seed=seed_+103
	var outline: Array[Vector2]=[Vector2(-0.5,-0.31),Vector2(-0.31,-0.5),Vector2(0.31,-0.5),Vector2(0.5,-0.31),Vector2(0.5,0.31),Vector2(0.31,0.5),Vector2(-0.31,0.5),Vector2(-0.5,0.31)]
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top:Array[Vector3]=[];var bottom:Array[Vector3]=[]
	for q:Vector2 in outline:
		var v:=Vector3(q.x*w+rng.randf_range(-0.028,0.028),-0.004-rng.randf_range(0.0,0.012),q.y*d+rng.randf_range(-0.025,0.025))
		top.append(v*Vector3(0.96,1,0.96));bottom.append(Vector3(v.x,-0.085,v.z))
	for i:int in range(8):
		var j:=(i+1)%8
		for v:Vector3 in [Vector3(0,-0.001,0),top[i],top[j],top[i],bottom[i],bottom[j],top[i],bottom[j],top[j]]:
			st.set_uv(Vector2(v.x,v.z));st.add_vertex(v)
	st.generate_normals();var mesh:=st.commit()
	_mesh(parent,mesh,center,mat)

func _fractured_shelf(parent:Node3D,center:Vector3,size:Vector2)->void:
	var n:=36;var rng:=RandomNumberGenerator.new();rng.seed=int(absf(center.x)*53+absf(center.z)*103+123)
	var layers:Array[Array]=[]
	for l:int in range(5):
		var row:Array[Vector3]=[]
		for i:int in range(n):
			var a:=float(i)*TAU/float(n)
			# Rectangular perimeter follows the collision platform lip, tapering in
			# natural split strata lower down. No visual surface rises above floor.
			var factor:=1.0/maxf(absf(cos(a)),absf(sin(a)))
			var radius:=1.0-float(l)*0.075+rng.randf_range(-0.048,0.048)
			row.append(Vector3(cos(a)*factor*size.x*0.5*radius,-0.13-l*1.08+rng.randf_range(-0.13,0.04),sin(a)*factor*size.y*0.5*radius))
		layers.append(row)
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for l:int in range(4):
		for i:int in range(n):
			var j:=(i+1)%n
			for v:Vector3 in [layers[l][i],layers[l+1][j],layers[l+1][i],layers[l][i],layers[l][j],layers[l+1][j]]:
				st.set_uv(Vector2(v.x+v.z,v.y)*0.5);st.add_vertex(v)
	st.generate_normals()
	var mat:StandardMaterial3D=_mat.rock.duplicate();mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	_mesh(parent,st.commit(),center,mat)

func _island(center:Vector3,size:Vector2)->void:
	# Same tested native walk collision; visual bedding remains below chamfer
	# pavers instead of swallowing their real grooves at a coplanar surface.
	var support:=BoxShape3D.new();support.size=Vector3(size.x,.46,size.y)
	_shape(self,support,center+Vector3.DOWN*.23)
	_box(self,center+Vector3.DOWN*.28,Vector3(size.x,.38,size.y),_mat.rock)
	_fractured_shelf(self,center,size)
	# Four exact authored terrain-pack rock shapes with jagged physical
	# silhouettes, rotated and fitted under the native walking slab.
	var rng:=RandomNumberGenerator.new();rng.seed=int(absf(center.x)*17.0+center.z*113.0+217.0)
	for i:int in range(12):
		var angle:=float(i)*TAU/12.0
		var vx:=cos(angle);var vz:=sin(angle);var factor:=1.0/maxf(absf(vx),absf(vz))
		var p:=center+Vector3(vx*factor*size.x*.44,-2.68,vz*factor*size.y*.44)
		_pack_crag(self,p,Vector3(rng.randf_range(1.6,3.1),rng.randf_range(3.8,4.9),rng.randf_range(1.5,2.9)),Vector3(rng.randf_range(-.6,.6),angle+.27,rng.randf_range(-.6,.6)),i,_mat.pack_wet if i%3==0 else _mat.pack_lip)
	for x:int in range(int(size.x)):
		for z:int in range(int(size.y)):
			var p:=center+Vector3(float(x)+0.5-size.x/2.0,0,float(z)+0.5-size.y/2.0)
			var seed_:=x*97+z*181+int(absf(center.z)*19)
			_irregular_slab(self,p,0.97,0.98,seed_,_mat["paver_%d"%(seed_%6)])
	_box(self,center+Vector3.DOWN*4.5,Vector3(size.x*0.75,8.0,size.y*0.75),_mat.rock)

func _bridge(a:Vector3,b:Vector3,width:float,wood:bool=false)->void:
	var d:=b-a;var along:=d.normalized();var side:=Vector3(-along.z,0,along.x)
	var root:=Node3D.new();add_child(root);root.position=(a+b)/2.0;root.rotation.y=atan2(d.x,d.z)
	# Preserve exactly the old physical support, lower only its visual layer.
	var bridge_support:=BoxShape3D.new();bridge_support.size=Vector3(width,.34,d.length()+.10)
	_shape(root,bridge_support,Vector3(0,-.17,0))
	_box(root,Vector3(0,-.21,0),Vector3(width,.26,d.length()+.10),_mat.wood if wood else _mat.jade)
	var n:=maxi(1,ceili(d.length()/0.7))
	for i:int in range(n):
		var z:=-d.length()/2.0+(i+0.5)*d.length()/n
		if wood:
			_box(root,Vector3(0,-0.035,z),Vector3(width,0.07,d.length()/n-0.025),_mat.wood)
			for sign:int in [-1,1]:
				_cyl(root,Vector3(sign*width*0.37,-0.002,z),0.036,0.048,0.025,_mat.dark,10)
		else:
			for j:int in range(3):
				_irregular_slab(root,Vector3((j-1)*width/3.0,0,z),width/3.0-0.02,d.length()/n-0.019,i*47+j*117,_mat.jade)
	if not wood:
		# Reuse native artist sculpted stone bridge support beneath our tested
		# flat collision path. This donor never defines or changes route floor.
		_borrow_kit(root,STONE_BRIDGE,Vector3(0,-.94,0),Vector3(width/1.6664,1.15,d.length()/1.5178),_mat.jade)
	# Deep carved support arch; wholly beneath the existing walk collision.
	if d.length()>2.7 and not wood:
		for side_:int in [-1,1]:
			for i:int in range(12):
				var a0:=float(i)*PI/12.0
				var a1:=float(i+1)*PI/12.0
				var p0:=Vector3(side_*width*0.46,-1.65+sin(a0)*1.2,cos(a0)*d.length()/2.0)
				var p1:=Vector3(side_*width*0.46,-1.65+sin(a1)*1.2,cos(a1)*d.length()/2.0)
				_link(root,p0,p1,0.19,_mat.stone)
	_rail(a+side*width*0.48,b+side*width*0.48);_rail(a-side*width*0.48,b-side*width*0.48)
	for sign:int in [-1,1]:
		_link(self,a+side*width*0.36+Vector3.DOWN*0.7,b+side*width*0.36+Vector3.DOWN*0.7,0.15,_mat.bronze)

func _edge(a:Vector3,b:Vector3,gaps:Array[Vector2]=[])->void:
	var d:=b-a;var cursor:float=0.0;var length:=d.length()
	for gap:Vector2 in gaps:
		if gap.x>cursor+0.08:_rail(a+d*(cursor/length),a+d*(gap.x/length))
		cursor=gap.y
	if cursor<length-0.08:_rail(a+d*(cursor/length),b)

func _build_platforms()->void:
	_island(Vector3(0,0,1.5),Vector2(11,9))
	_island(Vector3(0,0,12),Vector2(8,8))
	_island(Vector3(8,0,12),Vector2(6,7))
	_island(Vector3(-11,0,12),Vector2(6,7))
	_island(Vector3(15,0,12),Vector2(5,6))
	_island(Vector3(0,0,24),Vector2(22,9))
	_island(Vector3(0,0,31),Vector2(8,7))
	_bridge(Vector3(0,0,6),Vector3(0,0,8),3.2)
	_bridge(Vector3(4,0,12),Vector3(5,0,12),2.8,true)
	_bridge(Vector3(-8,0,12),Vector3(-4,0,12),2.8,true)
	_bridge(Vector3(11,0,12),Vector3(12.5,0,12),2.4,true)
	_bridge(Vector3(0,0,16),Vector3(0,0,19.5),3.0)
	_bridge(Vector3(8,0,15.5),Vector3(8,0,19.5),2.8,true)
	# Guard every exposed walkable rim, preserving all actual bridge openings.
	_edge(Vector3(-5.5,0,-3),Vector3(-5.5,0,6))
	_edge(Vector3(5.5,0,-3),Vector3(5.5,0,6))
	_edge(Vector3(-5.5,0,-3),Vector3(5.5,0,-3),[Vector2(3.5,7.5)])
	_edge(Vector3(-5.5,0,6),Vector3(5.5,0,6),[Vector2(3.9,7.1)])
	_edge(Vector3(-4,0,8),Vector3(4,0,8),[Vector2(2.4,5.6)])
	_edge(Vector3(-4,0,16),Vector3(4,0,16),[Vector2(2.5,5.5)])
	_edge(Vector3(-4,0,8),Vector3(-4,0,16),[Vector2(2.6,5.4)])
	_edge(Vector3(4,0,8),Vector3(4,0,16),[Vector2(2.6,5.4)])
	_edge(Vector3(5,0,8.5),Vector3(11,0,8.5))
	_edge(Vector3(5,0,15.5),Vector3(11,0,15.5),[Vector2(1.6,4.4)])
	_edge(Vector3(5,0,8.5),Vector3(5,0,15.5),[Vector2(2.1,4.9)])
	_edge(Vector3(11,0,8.5),Vector3(11,0,15.5),[Vector2(2.3,4.7)])
	_edge(Vector3(-14,0,8.5),Vector3(-8,0,8.5))
	_edge(Vector3(-14,0,15.5),Vector3(-8,0,15.5))
	_edge(Vector3(-14,0,8.5),Vector3(-14,0,15.5))
	_edge(Vector3(-8,0,8.5),Vector3(-8,0,15.5),[Vector2(2.1,4.9)])
	_edge(Vector3(12.5,0,9),Vector3(17.5,0,9))
	_edge(Vector3(12.5,0,15),Vector3(17.5,0,15))
	_edge(Vector3(17.5,0,9),Vector3(17.5,0,15))
	_edge(Vector3(12.5,0,9),Vector3(12.5,0,15),[Vector2(1.8,4.2)])
	_edge(Vector3(-11,0,19.5),Vector3(11,0,19.5),[Vector2(9.5,12.5),Vector2(17.6,20.4)])
	_edge(Vector3(-11,0,19.5),Vector3(-11,0,28.5))
	_edge(Vector3(11,0,19.5),Vector3(11,0,28.5))
	_edge(Vector3(-11,0,28.5),Vector3(11,0,28.5),[Vector2(7,15)])
	_edge(Vector3(-4,0,28.5),Vector3(-4,0,34.5))
	_edge(Vector3(4,0,28.5),Vector3(4,0,34.5))
	_edge(Vector3(-4,0,34.5),Vector3(4,0,34.5))

## Keep the actual native source mesh shapes rather than substituting
## cylinders; the exact cave PBR surface overrides the source snow atlas
## only for these interior weathering variants. Source masters unchanged.
func _prepare_pack_rocks()->void:
	for src:PackedScene in [PACK_ROCK_A,PACK_ROCK_B,PACK_ROCK_C,PACK_ROCK_D]:
		var instance:=src.instantiate()
		var parts:=instance.find_children("*","MeshInstance3D",true,false)
		assert(parts.size()==1 and parts[0].mesh!=null)
		_pack_rocks.append(parts[0].mesh)
		instance.free()

## Fit *oriented* native mesh bounds to the approved visual extent. The
## entire shape stays below the walkable floor or outside playable islands.
func _pack_crag(parent:Node3D,center:Vector3,size_:Vector3,angles:Vector3,variant:int,mat:Material)->void:
	var mesh:=_pack_rocks[posmod(variant,_pack_rocks.size())]
	var original:=mesh.get_aabb()
	var orientation:=Basis.from_euler(angles)
	var oriented:=Transform3D(orientation,Vector3.ZERO)*original
	var stretch:=Vector3(size_.x/maxf(oriented.size.x,.01),size_.y/maxf(oriented.size.y,.01),size_.z/maxf(oriented.size.z,.01))
	var fitted_basis:=orientation.scaled(stretch)
	var result:=Transform3D(fitted_basis,Vector3.ZERO)*original
	var stone:=_mesh(parent,mesh,Vector3.ZERO,mat)
	stone.transform=Transform3D(fitted_basis,center-result.get_center())
	pack_formation_count+=1
	_pack_visual_bounds.append(stone.transform*original)


func pack_geometry_clearance_ok()->bool:
	var core:=AABB(Vector3(-20.,-.10,-4.5),Vector3(40.5,4.9,40.5))
	for box:AABB in _pack_visual_bounds:
		if box.intersects(core):return false
	return true

## A few genuine full-topology original pack masters close to the viewer.
## Original UVs, normals and high-resolution source atlas remain attached;
## distant modules stay on existing lower-cost runtime shapes.
func _raw_formation(parent:Node3D,scene:PackedScene,center:Vector3,size_:Vector3,angles:Vector3)->void:
	var n:=scene.instantiate()
	var parts:=n.find_children("*","MeshInstance3D",true,false)
	assert(parts.size()==1)
	var mesh:Mesh=parts[0].mesh
	var source_mat:BaseMaterial3D=mesh.surface_get_material(0)
	assert(source_mat!=null and source_mat.albedo_texture!=null)
	var mm:BaseMaterial3D=source_mat.duplicate()
	mm.albedo_color=Color("#b8acad")
	mm.cull_mode=BaseMaterial3D.CULL_DISABLED
	var original:=mesh.get_aabb()
	var basis:=Basis.from_euler(angles)
	var turned:=Transform3D(basis,Vector3.ZERO)*original
	basis=basis.scaled(size_/turned.size)
	var box:=Transform3D(basis,Vector3.ZERO)*original
	var node:=_mesh(parent,mesh,Vector3.ZERO,mm)
	node.transform=Transform3D(basis,center-box.get_center())
	_pack_visual_bounds.append(node.transform*original)
	raw_master_triangles+=int(mesh.surface_get_array_index_len(0)/3)
	raw_master_modules+=1
	n.free()

func _build_high_detail_pack_faces(parent:Node3D)->void:
	# Full original individual sculpted rock/cliff components, sunk into
	# existing authentic lower-poly wall masses with no physical obstruction.
	_raw_formation(parent,RAW_CRAG_A,Vector3(-24.7,-.1,16.8),Vector3(7.4,8.5,9.2),Vector3(.09,1.23,-.11))
	_raw_formation(parent,RAW_CRAG_B,Vector3(24.8,-.7,17.0),Vector3(7.5,8.0,8.4),Vector3(-.05,-1.35,.12))
	_raw_formation(parent,RAW_CRAG_C,Vector3(-25.1,-2.0,26.2),Vector3(8.0,5.8,7.5),Vector3(.12,-.66,.06))
	_raw_formation(parent,RAW_CRAG_D,Vector3(26.3,-1.6,24.9),Vector3(8.2,7.4,8.1),Vector3(-.08,.59,-.04))
	_raw_formation(parent,RAW_CURVED_CLIFF,Vector3(28.6,2.0,33.0),Vector3(10.8,8.5,13.2),Vector3(.08,-.65,.02))
	# Original Bee Cave honey-drip rock overhang: top is supported by the
	# adjacent source crag, golden stalactites point into the honey ravine.
	_raw_formation(parent,RAW_HONEY_OVERHANG,Vector3(-25.5,.1,30.1),Vector3(9.1,6.3,8.0),Vector3(0,.88,0))


## Real wall sconces on the newly exposed rock faces, so their source UV
## and geological texture can be seen without increasing global ambient.
func _mount_crag_sconces(parent:Node3D)->void:
	for row:Array in [[-1,17.0,1.75], [1,17.0,1.65], [-1,25.8,.8], [1,25.0,1.25]]:
		var side:int=row[0]
		var p:=Vector3(side*20.8,float(row[2]),float(row[1]))
		# Stone boulder's front face lies behind this anchored bracket.
		_link(parent,p+Vector3(side*2.3,.32,0),p+Vector3(side*.35,.1,0),.065,_mat.bronze)
		_cyl(parent,p+Vector3.UP*.48,.065,.15,.32,_mat.bronze,12)
		_sphere(parent,p+Vector3.UP*.2,Vector3(.52,.72,.52),_mat.amber_lantern if side<0 else _mat.purple_lantern)
		for j:int in range(6):
			var a:=j*TAU/6.0
			_link(parent,p+Vector3(cos(a)*.25,-.11,sin(a)*.25),p+Vector3(cos(a)*.25,.52,sin(a)*.25),.02,_mat.bronze)
		_light(parent,p+Vector3(-side*.24,.20,0),Color("#efb77d") if side<0 else Color("#bf83ed"),2.75,7.5)


func _borrow_rock(parent:Node3D,mesh:Mesh,center:Vector3,scale_:Vector3,yaw:float)->void:
	var n:=_mesh(parent,mesh,Vector3.ZERO,_mat.rock)
	n.scale=scale_;n.rotation.y=yaw
	n.position=center-n.basis*mesh.get_aabb().get_center()

func _borrow_kit(parent:Node3D,scene:PackedScene,pos:Vector3,scale_:Vector3,mat:Material)->void:
	var n:Node3D=scene.instantiate();parent.add_child(n);n.position=pos;n.scale=scale_
	for m:MeshInstance3D in n.find_children("*","MeshInstance3D",true,false):
		m.material_override=mat

## Continuous visual backing behind the genuine Queen-Cave donor shell.
## This closes any source entry/cut edges at the farthest visible depth,
## rather than leave a black void or fake flat wall around the puzzle.
func _deep_backing(parent:Node3D)->void:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng:=FastNoiseLite.new();rng.seed=73182;rng.frequency=.105;rng.fractal_octaves=3
	var levels:Array[float]=[-18,-13,-8,-2,5,12,20,28,35,42,48,51]
	var radii:Array[float]=[38,52,64,67,68,70,67,62,54,39,19,1]
	var rings:Array[Array]=[]
	var segments:=96
	for i:int in range(levels.size()):
		var row:Array[Vector3]=[]
		for j:int in range(segments):
			var a:=float(j)*TAU/float(segments)
			var rr:=radii[i]+rng.get_noise_2d(j*.9,i*4.8)*5.6*float(i<levels.size()-1)
			var x:=cos(a)*rr+sin(i*.66)*2.2
			var z:=32.0+sin(a)*rr*1.36+cos(i*.7)*2.4
			var y:=levels[i]+rng.get_noise_2d(j*.8,i*4.3+47.0)*2.3
			row.append(Vector3(x,y,z))
		rings.append(row)
	for i:int in range(rings.size()-1):
		for j:int in range(segments):
			var k:=(j+1)%segments
			for v:Vector3 in [rings[i][j],rings[i+1][j],rings[i+1][k],rings[i][j],rings[i+1][k],rings[i][k]]:
				st.set_uv(Vector2(v.x+v.z,v.y)*.16);st.add_vertex(v)
	for j:int in range(segments):
		var k:=(j+1)%segments
		for v:Vector3 in [Vector3(0,-20,32),rings[0][j],rings[0][k],Vector3(0,53,32),rings[-1][k],rings[-1][j]]:
			st.set_uv(Vector2(v.x,v.z)*.13);st.add_vertex(v)
	st.generate_normals()
	var m:StandardMaterial3D=_mat.rock.duplicate();m.cull_mode=BaseMaterial3D.CULL_DISABLED;m.albedo_color=Color("#4c4548")
	_mesh(parent,st.commit(),Vector3.ZERO,m)

## Use the unchanged 18 original Queen-cave hall blocks plus 4 passage
## blocks together, preserving their real sculpted cracks, folds and seams.
## Fit tested wholly outside the protected playable core; no gameplay
## collision from the geological ruins. Their original floor is below honey.
func _mount_original_cavern(parent:Node3D)->void:
	var fit:=Transform3D(Basis.IDENTITY.scaled(Vector3(1.12,1.04,1.33)),Vector3(2.45,-12.1,26.12))
	var triangles:int=0;var blocks:int=0
	var cave_mat:StandardMaterial3D=_mat.rock.duplicate();cave_mat.cull_mode=BaseMaterial3D.CULL_DISABLED;cave_mat.albedo_color=Color("#80736a")
	cave_mat.uv1_world_triplanar=true
	for resource:Resource in [HIVE_HALL,HIVE_DOWN]:
		for block:Mesh in resource.get_meta("blocks"):
			var node:=_mesh(parent,block,Vector3.ZERO,cave_mat);node.transform=fit;blocks+=1
			for surface:int in range(block.get_surface_count()):
				var arr:=block.surface_get_arrays(surface)
				triangles+=int((arr[Mesh.ARRAY_INDEX].size() if arr[Mesh.ARRAY_INDEX]!=null and arr[Mesh.ARRAY_INDEX].size()>0 else arr[Mesh.ARRAY_VERTEX].size())/3)
	depth_donor_stats={"queen_cave_blocks":blocks,"queen_cave_triangles":triangles,"fit_origin":str(fit.origin),"fit_scale":str(fit.basis.get_scale())}

## Nonplayable organic buttress, deep in the actual cavern. Each terrace
## grows continuously upward from beneath the lake, with chipped strata
## and irregular upper ledges. Source rock blocks are embedded into it.
func _deep_ledge(parent:Node3D,center:Vector3,radius:Vector2,seed_:int)->void:
	var rng:=RandomNumberGenerator.new();rng.seed=seed_
	var height:=center.y+11.8
	# Main solid native boulders overlap down to the floor under the honey.
	# The higher tiers lean and break unevenly, leaving angled alcoves.
	_pack_crag(parent,center-Vector3.UP*(height*.54),Vector3(radius.x*1.72,height*1.08,radius.y*1.70),Vector3(.07,rng.randf_range(-PI,PI),-.13),seed_,_mat.pack_deep)
	_pack_crag(parent,center-Vector3.UP*(height*.18),Vector3(radius.x*1.38,height*.37,radius.y*1.40),Vector3(-.12,rng.randf_range(-PI,PI),.05),seed_+2,_mat.pack_lip)
	# Jagged flanks break any broad flat cliff wall with differently oriented
	# authentic source modules. Their inner portions overlap the parent rock.
	for j:int in range(7):
		var a:=float(j)*TAU/7.0+rng.randf_range(-.2,.2)
		var x:=cos(a)*radius.x*.48;var z:=sin(a)*radius.y*.48
		var y:=center.y-height*rng.randf_range(.34,.66)
		_pack_crag(parent,Vector3(center.x+x,y,center.z+z),Vector3(radius.x*rng.randf_range(.44,.78),height*rng.randf_range(.56,.85),radius.y*rng.randf_range(.38,.64)),Vector3(rng.randf_range(-.4,.4),a+rng.randf_range(-.5,.5),rng.randf_range(-.4,.4)),seed_+j,_mat.pack_wet if j%3==0 else _mat.pack_deep)
	# At the ruin's foot, irregular source uplifted slabs provide a true
	# rocky ledge; architecture mesh support remains at its authored height.
	for j:int in range(4):
		var a:=float(j)*PI*.5+.45
		var q:=center+Vector3(cos(a)*radius.x*.35,-1.05,sin(a)*radius.y*.36)
		_pack_crag(parent,q,Vector3(radius.x*.54,2.1,radius.y*.53),Vector3(.05,a,.12),seed_+j+7,_mat.pack_lip)

func _distant_ruin(parent:Node3D,at:Vector3,yaw:float,scale_:float,balcony:bool=false)->void:
	var anchor:=Node3D.new();parent.add_child(anchor);anchor.position=at;anchor.rotation.y=yaw
	# Original cliff house/balcony mesh from Claude; set footing with original
	# stone block source, visually supported by the deep ledge below.
	_borrow_kit(anchor,STONE_BASE,Vector3(0,-.10,0),Vector3(scale_*1.45,.84,scale_*1.28),_mat.stone)
	var donor:Node3D=(CLIFF_BALCONY if balcony else CLIFF_HOUSE).instantiate()
	anchor.add_child(donor);donor.scale=Vector3.ONE*scale_;donor.position.y=.15
	var dim:=scale_*1.2
	# Distant lantern and carved cap distinguish architecture from bare rock.
	_cyl(anchor,Vector3(-dim*.37,.35,-.1),.12,.2,.7,_mat.bronze,12)
	_sphere(anchor,Vector3(-dim*.37,.82,-.1),Vector3(.31,.47,.31),_mat.amber_lantern)
	_light(anchor,Vector3(-dim*.37,1.1,-.4),Color("#d8a35c"),7.0,18.0)

func _borrow_honeyfall(parent:Node3D,m:ShaderMaterial,foot:Vector3,scale_:Vector3,yaw:float)->void:
	# Authentic sculpted honey runoff source with original UV/UV2 and alpha
	# thickness. Native source applies Liquid.running(2.6), same parameters.
	var node:=_mesh(parent,CAVE_HONEY,Vector3.ZERO,m)
	node.scale=scale_;node.rotation.y=yaw
	var bounds:=CAVE_HONEY.get_aabb()
	node.position=foot-node.basis*Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _mount_honey(parent:Node3D)->void:
	# Original Queen Cave lake asset and exact native lake optical shader.
	# This surface is strictly visual, no Liquid.sea/physics registration.
	# Same exact source honey mesh and native optical equation. Add only
	# a subtle luminous dimensional vein in the actual moving surface,
	# sourced from existing honey shader coordinates and noise; no overlay
	# rectangle or replacement fake lake.
	var derivative:=Shader.new()
	var code:=HONEY_POOL_SHADER.code
	var shader_mark:="uniform float below = 0.0;"
	assert(code.contains(shader_mark))
	code=code.replace(shader_mark,"uniform float mirror_dimension_breath = 0.0;\nuniform float below = 0.0;")
	var end_marker:="m.a = max(m.a, lake * 0.9);"
	assert(code.contains(end_marker))
	code=code.replace(end_marker,end_marker+"\n\t\tfloat thread = abs(sin((q.x + bend.x * 1.36) * 0.54 + sin(q.y * 0.17 + t * 0.035) * 1.6 + q.y * 0.11)); float flow = smoothstep(0.22, 0.77, hvn((q + bend) * 0.18 + 52.0)); float wispy = (1.0 - smoothstep(0.035, 0.26, thread)) * flow * smoothstep(0.04, 0.58, COLOR.a); a = mix(a, out_(vec3(0.19, 0.025, 0.34)), wispy * 0.28); l += out_(vec3(0.085, 0.012, 0.25)) * wispy * (0.48 + 0.20 * mirror_dimension_breath);")
	derivative.code=code
	var m:=ShaderMaterial.new();m.resource_name="OriginalHoneyLakeDimensionalVeins";m.shader=derivative
	m.set_shader_parameter("lake",1.0);m.set_shader_parameter("below",.5);m.set_shader_parameter("comes",Vector2(.27,.96))
	var a:=HIVE_LAKE.get_aabb()
	_honey_surface=_mesh(parent,HIVE_LAKE,Vector3.ZERO,m)
	_honey_surface.scale=Vector3(1.68,1.0,1.4)
	_honey_surface.position=Vector3(0,RAVINE_HONEY_Y,22)-_honey_surface.basis*Vector3(a.get_center().x,a.position.y,a.get_center().z)
	_honey_surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var run:=ShaderMaterial.new();run.resource_name="OriginalBogCaveHoney";run.shader=HONEY_RUN_SHADER
	for row:Array in [["speed",7.0],["fold",2.0],["drawn",.45],["broad",2.4],["dense",4.42],["backlit",.07]]:
		run.set_shader_parameter(row[0],row[1])
	_borrow_honeyfall(parent,run,Vector3(-25.3,RAVINE_HONEY_Y,29.8),Vector3(.67,1.08,.72),PI*.5)
	_borrow_honeyfall(parent,run,Vector3(25.6,RAVINE_HONEY_Y,33.6),Vector3(.73,1.28,.71),-PI*.5)
	_borrow_honeyfall(parent,run,Vector3(4.5,RAVINE_HONEY_Y,52.5),Vector3(.86,1.65,.77),PI)
	# Genuine honey-stalactite source clusters mounted at embedded rock lips.
	for data:Array in [[Vector3(32,5.0,39),3.3],[Vector3(5,10.8,57),3.7]]:
		var n:Node3D=HONEY_STALACTITES.instantiate();parent.add_child(n);var pivot:Vector3=data[0]
		n.scale=Vector3.ONE*float(data[1]);n.position=pivot-Vector3.UP*.52*float(data[1])

func _mount_dimension_haze(parent:Node3D)->void:
	# Derivative of Claude's existing honey_haze asset: exact billow texture,
	# original cloud opacity, depth behavior and path movement. Only the
	# color palette, puff scale and authored ravine paths change.
	var derivative:=Shader.new()
	var src:=HONEY_HAZE_SHADER.code
	var old_color:="vec3 col = mix(vec3(0.80, 0.50, 0.20), vec3(1.0, 0.83, 0.50), fold); col = mix(col, vec3(1.0, 0.74, 0.30), wave * 0.5);"
	assert(src.contains(old_color))
	src=src.replace(old_color,"vec3 col = mix(vec3(0.25, 0.07, 0.40), vec3(0.77, 0.51, 0.96), fold); col = mix(col, vec3(0.95, 0.35, 0.72), wave * 0.35);")
	src=src.replace("float spread = mix(0.8, 5.2, smoothstep(0.0, 0.35, t));","float spread = mix(0.28, 1.45, smoothstep(0.0, 0.35, t));")
	src=src.replace("float size = mix(3.0, 11.5, pow(t, 0.55))","float size = mix(1.7, 5.6, pow(t, 0.55))")
	src=src.replace("mix(0.05, 0.10, window_dusk)","mix(0.46, 0.58, window_dusk)")
	src=src.replace("* 0.42 * much *","* 0.65 * much *")
	derivative.code=src
	_haze_material=ShaderMaterial.new();_haze_material.resource_name="ExistingHoneyHazePurpleDerivative";_haze_material.shader=derivative
	_haze_material.set_shader_parameter("billow",SMOKE_BILLOW);_haze_material.set_shader_parameter("mid",to_global(_haze_local_mid));_haze_material.set_shader_parameter("secs",34.0);_haze_material.set_shader_parameter("thick",.8)
	var starts:Array[Vector2]=[Vector2(-23,28),Vector2(22,34),Vector2(-9,8),Vector2(9,5),Vector2(2,48)]
	var ways:=Image.create_empty(48,starts.size(),false,Image.FORMAT_RGBAH)
	for i:int in range(starts.size()):
		var c:=starts[i]
		for j:int in range(48):
			var t:=float(j)/47.0
			# Loose spirals expanding around actual honey fissures below
			# the walking plane. Evaporate before they reach gameplay.
			var a:=i*.91+(1.0 if i%2==0 else -1.0)*(t*TAU*.92)
			var radius:=lerpf(.8,7.0,t)
			var q:=c+Vector2(cos(a),sin(a))*radius
			var y:=lerpf(.28,1.05,t)+.16*sin(t*TAU+i)
			ways.set_pixel(j,i,Color(q.x-_haze_local_mid.x,y,q.y-_haze_local_mid.z,t*15.0))
	_haze_material.set_shader_parameter("ways",ImageTexture.create_from_image(ways))
	var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.use_custom_data=true
	var quad:=QuadMesh.new();quad.size=Vector2.ONE;mm.mesh=quad;mm.instance_count=42
	var rng:=RandomNumberGenerator.new();rng.seed=420
	for i:int in range(mm.instance_count):
		mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,_haze_local_mid))
		mm.set_instance_custom_data(i,Color(rng.randf(),(i+.5)/mm.instance_count,(i%starts.size()+.5)/starts.size(),rng.randf_range(-1.,1.)))
	var puff:=MultiMeshInstance3D.new();puff.multimesh=mm;puff.name="ExistingBillowPurpleRavineHaze";puff.material_override=_haze_material
	puff.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;puff.custom_aabb=AABB(Vector3(-35,-8,-8),Vector3(70,12,75));parent.add_child(puff)

## Source-pack wall outcrops and buttresses: layered foreground silhouettes
## hide the backing geometry, and actual whole Queen cavern behind them
## supplies natural ceiling/depth. These remain visual-only and outside the
## protected native play volume; no collision/progression changes.
func _build_pack_wall_outcrops(parent:Node3D)->void:
	var rng:=RandomNumberGenerator.new();rng.seed=804
	for side:int in [-1,1]:
		for j:int in range(6):
			var z:float=-2.0+j*11.0+rng.randf_range(-2.,2.)
			var x:float=side*(31.0+rng.randf_range(-2.5,3.0)+maxf(0.,z-38.)*.11)
			var v:=Vector3(rng.randf_range(9.,14.),rng.randf_range(14.,23.),rng.randf_range(10.,17.))
			_pack_crag(parent,Vector3(x,4.0+rng.randf_range(-2.,3.),z),v,Vector3(rng.randf_range(-.5,.5),side*.6+j*.9,rng.randf_range(-.35,.35)),j+side,_mat.pack_deep)
			# Offset lower wet rock strata and inset ledges, not uniform pillars.
			_pack_crag(parent,Vector3(x-side*2.5,-4.8,z+2.4),Vector3(8.6,8.2,12.1),Vector3(-.25,j*.64,.51*side),j+3,_mat.pack_wet)

func _build_cavern()->void:
	var cavern:=Node3D.new();cavern.name="DeepCavernVisuals";add_child(cavern)
	_deep_backing(cavern)
	_mount_original_cavern(cavern)
	_build_pack_wall_outcrops(cavern)
	_build_high_detail_pack_faces(cavern)
	_mount_crag_sconces(cavern)
	# Multiple ancient terraces beyond the puzzle islands. All outside
	# the playable footprint, anchored below in the true geological chamber.
	for row:Array in [[Vector3(-33,3.5,30),Vector2(12,13),37],[Vector3(34,5.0,39),Vector2(13,10),41],[Vector3(-22,7.0,54),Vector2(11,13),73],[Vector3(14,10.5,62),Vector2(12,14),97]]:
		_deep_ledge(cavern,row[0],row[1],row[2])
	_distant_ruin(cavern,Vector3(-32,3.63,30),-.9,4.5)
	_distant_ruin(cavern,Vector3(33,5.13,38),.9,4.1,true)
	_distant_ruin(cavern,Vector3(-22,7.13,54),PI,4.8)
	_distant_ruin(cavern,Vector3(14,10.63,62),PI,3.9,true)
	# These suspended artifacts put small pools of light into the deep
	# geography itself; lighting is still all actual practical sources.
	for data:Array in [[Vector3(-28,3.8,26),Color("#a86ceb")],[Vector3(30,5.3,35),Color("#edaa5d")],[Vector3(-18,7.3,49),Color("#edaa5d")],[Vector3(9,10.9,57),Color("#a86ceb")]]:
		var p:Vector3=data[0];var tint:Color=data[1]
		_cyl(cavern,p+Vector3.UP*1.05,.15,.23,2.2,_mat.bronze,12)
		_sphere(cavern,p+Vector3.UP*2.2,Vector3(.82,1.2,.82),_mat.purple_lantern if tint.b>tint.r else _mat.amber_lantern)
		_light(cavern,p+Vector3.UP*2.25,tint,5.5,15.5)
	# Glowing fissures just above surface from actual honey stalactite
	# clusters. This provides soft geological depth, not fake sky fill.
	for data:Array in [[Vector3(25,-2.9,29),Color("#ba68df")],[Vector3(-25,-2.9,20),Color("#d88b47")],[Vector3(28,-2.8,43),Color("#d88b47")],[Vector3(-27,-2.8,42),Color("#ab65e5")]]:
		var p:Vector3=data[0];var tint:Color=data[1]
		var n:Node3D=HONEY_STALACTITES.instantiate();cavern.add_child(n);n.position=p;n.scale=Vector3.ONE*3.8
		_light(cavern,p,tint,3.4,12.5)
	_mount_honey(cavern)
	_mount_dimension_haze(cavern)
	# Exact existing catch collision, without a flat visual slab visible
	# through the deep honey. Recoveries stay host-only; no checkpoints.
	var original_catch:=BoxShape3D.new();original_catch.size=Vector3(48,.5,43)
	_shape(self,original_catch,Vector3(0,-6.0,15))
	# Subtle bounded illumination from the real honey surface. No ambient
	# cavern flood, sky wash or overhead fill: all other light comes from
	# visible lanterns, receivers, the portal and actual optical emitters.
	for p:Vector3 in [Vector3(-9,-4.6,7),Vector3(9,-4.6,8),Vector3(-10,-4.6,22),Vector3(13,-4.6,20)]:
		_light(self,p,Color("#e89348"),1.72,10.5)
	for p:Vector3 in [Vector3(-24,-4.6,32),Vector3(25,-4.6,38),Vector3(4,-4.6,51)]:
		_light(self,p,Color("#b750df"),1.9,12.5)

## Root's optional per-view world-breath driver may supply a normalized
## pressure and exhaling flag. This is render-only, no camera, actors,
## collision, checkpoints or gameplay data.
func set_dungeon_breath(pressure:float,exhaling:float)->void:
	_external_breath=true
	_breath_pressure=clampf(pressure,0.,1.);_breath_exhaling=clampf(exhaling,0.,1.)
	_apply_environment_breath()

func _apply_environment_breath()->void:
	if is_instance_valid(_haze_material):
		_haze_material.set_shader_parameter("mid",to_global(_haze_local_mid))
		_haze_material.set_shader_parameter("breath",_breath_pressure)
		_haze_material.set_shader_parameter("thick",.72+.24*_breath_exhaling*(1.-_breath_pressure))
	if is_instance_valid(_honey_surface):
		# Tiny visual surface drift only; real catch/bridge collisions fixed.
		_honey_surface.position.y=RAVINE_HONEY_Y-HIVE_LAKE.get_aabb().position.y+.055*_breath_pressure
		_honey_surface.material_override.set_shader_parameter("mirror_dimension_breath",_breath_pressure)

func _process(delta:float)->void:
	if not _external_breath:
		_breath_clock=fposmod(_breath_clock+delta,12.0)
		_breath_pressure=smoothstep(0.,4.,_breath_clock) if _breath_clock<4. else 1. if _breath_clock<6. else 1.-smoothstep(6.,12.,_breath_clock)
		_breath_exhaling=1. if _breath_clock>=6. else 0.
	_apply_environment_breath()

func _light(parent:Node3D,pos:Vector3,color:Color,energy:float,r:float)->void:
	var light:=OmniLight3D.new();light.light_color=color;light.light_energy=energy;light.omni_range=r;light.shadow_enabled=false;parent.add_child(light);light.position=pos

## Actual light-bearing lantern posts fixed atop existing railing rims,
## never fake ambient wash. Their falloff lights the walking floor and
## handrails. Decorative mesh stays within the protected rim footprint.
func _build_practical_route_lamps()->void:
	var points:Array[Vector3]=[Vector3(-5.5,0,-.4),Vector3(5.5,0,4.2),Vector3(-4,0,9.0),Vector3(4,0,15.0),Vector3(11,0,9.2),Vector3(-14,0,11.0),Vector3(17.5,0,11.0),Vector3(-11,0,20.5),Vector3(11,0,22.0),Vector3(-4,0,32.2),Vector3(4,0,32.2)]
	for j:int in range(points.size()):
		var p:=points[j]
		_cyl(self,p+Vector3.UP*.82,.105,.145,1.64,_mat.bronze,10)
		_cyl(self,p+Vector3.UP*1.64,.27,.32,.12,_mat.bronze,12)
		_sphere(self,p+Vector3.UP*1.93,Vector3(.48,.56,.48),_mat.amber_lantern if j%3!=0 else _mat.purple_lantern)
		for k:int in range(6):
			var a:=float(k)*TAU/6.
			_link(self,p+Vector3(cos(a)*.23,1.66,sin(a)*.23),p+Vector3(cos(a)*.23,2.20,sin(a)*.23),.018,_mat.bronze)
		_cyl(self,p+Vector3.UP*2.25,.04,.32,.24,_mat.bronze,12)
		_light(self,p+Vector3.UP*1.93,Color("#f4b16d") if j%3!=0 else Color("#bd70e0"),2.5,8.2)

func _lantern(p:Vector3,index:int)->void:
	_link(self,p+Vector3.UP*0.4,p+Vector3.UP*1.1,0.025,_mat.dark)
	var glow:Material=[_mat.red_lantern,_mat.amber_lantern,_mat.purple_lantern][index%3]
	_sphere(self,p,Vector3(0.58,0.73,0.58),glow)
	for i:int in range(8):
		var a:=i*TAU/8.0
		_link(self,p+Vector3(cos(a)*0.1,-0.35,sin(a)*0.1),p+Vector3(cos(a)*0.29,0,sin(a)*0.29),0.018,_mat.gold)
		_link(self,p+Vector3(cos(a)*0.29,0,sin(a)*0.29),p+Vector3(cos(a)*0.1,0.35,sin(a)*0.1),0.018,_mat.gold)
	_cyl(self,p+Vector3.DOWN*0.48,0.1,0.045,0.20,_mat.gold)
	for i:int in range(3):
		_link(self,p+Vector3(0,-0.53,0),p+Vector3(0.035*sin(i*2),-0.88,0.035*cos(i*2)),0.016,_mat.ink)
	_light(self,p,[Color("#de4320"),Color("#f1a54c"),Color("#b756ea")][index%3],2.2,7.5)

func _temple_facade(pos:Vector3,w:float)->void:
	# Donor temple roof retained. Recessed masonry, coffered timber facade
	# and voussoir arch frame are authored visual details, not route collision.
	var root:=Node3D.new();add_child(root);root.position=pos+Vector3(0,0,0.18)
	var front:float=-0.72
	var masonry:Material=_mat.rock
	for sign:int in [-1,1]:
		var colx:=sign*(w*.5-.55)
		for y:int in range(5):
			_borrow_kit(root,STONE_WALL,Vector3(colx,.03+y*.50,front),Vector3(1.06,1.19,.65),_mat["paver_%d"%((y+sign+6)%6)])
		_box(root,Vector3(colx,2.72,front),Vector3(.92,.30,.61),_mat.wood)
		_box(root,Vector3(colx,0.15,front),Vector3(.97,.28,.66),masonry)
		for i:int in range(2):
			_box(root,Vector3(colx,1.0+i*.85,front-.26),Vector3(.55,.58,.08),_mat.dark)
			_torus(root,Vector3(colx,1.0+i*.85,front-.32),.22,.037,_mat.bronze)
		for row:int in range(4):
			for j:int in range(2):
				var x:=sign*(1.38+j*.58)
				_box(root,Vector3(x,.25+row*.5,front+.12),Vector3(.55,.47,.37),_mat["paver_%d"%((row*2+j)%6)])
	# Stone arch with individual wedged blocks and stepped ornamental fascia.
	for i:int in range(12):
		var a:=(float(i)+.5)*PI/12.0
		var p:=Vector3(cos(a)*1.20,1.32+sin(a)*1.22,front-.02)
		var v:=_box(root,p,Vector3(.31,.43,.54),_mat["paver_%d"%(i%6)]);v.rotation.z=a-PI/2.0
	_box(root,Vector3(0,2.93,front-.05),Vector3(w-.28,.32,.52),_mat.wood)
	_box(root,Vector3(0,3.16,front),Vector3(w+.12,.10,.40),_mat.bronze)
	for i:int in range(9):
		var x:=(float(i)-4.0)*w*.10
		_box(root,Vector3(x,3.00,front-.3),Vector3(.19,.28,.09),_mat.dark)
		_box(root,Vector3(x,3.00,front-.36),Vector3(.09,.21,.035),_mat.gold)
	# Carved cloud-shaped tablet above arch.
	_box(root,Vector3(0,3.42,front-.15),Vector3(1.55,.55,.12),_mat.dark)
	_box(root,Vector3(0,3.42,front-.24),Vector3(1.44,.45,.055),_mat.bronze)
	for i:int in range(3):
		_torus(root,Vector3((i-1)*.38,3.42,front-.29),.13,.025,_mat.gold)

func _temple(pos:Vector3,scale_:float,scene:PackedScene)->void:
	var n:Node3D=scene.instantiate();add_child(n);n.position=pos;n.scale=Vector3.ONE*scale_
	_temple_facade(pos,4.5)
	# Donor curved roof and textured timber; no donor collisions in passage.
	for sign:int in [-1,1]:
		_box(self,pos+Vector3(sign*2.3,0.4,0),Vector3(1.25,0.8,1.8),_mat.rock,true)

func _guardian(pos:Vector3)->void:
	var root:=Node3D.new();add_child(root);root.position=pos
	var patina:Material=_mat.stone
	var trim:Material=_mat.bronze
	_box(root,Vector3.UP*0.16,Vector3(1.35,0.32,0.86),_mat.rock,true)
	_borrow_kit(root,STONE_BASE,Vector3(0,0,0),Vector3(1.42,1.02,.84),_mat.stone)
	_box(root,Vector3.UP*0.36,Vector3(1.12,0.1,0.72),trim)
	for sign:int in [-1,1]:
		_sphere(root,Vector3(sign*0.32,0.51,-0.032),Vector3(0.34,0.27,0.52),patina)
		_sphere(root,Vector3(sign*0.26,0.88,0),Vector3(0.35,0.7,0.36),patina)
		_torus(root,Vector3(sign*0.26,0.86,-0.14),0.15,0.025,trim)
	_cyl(root,Vector3(0,1.26,0),0.44,0.62,0.60,patina,12)
	for i:int in range(9):
		var a:=PI*0.18+float(i)*TAU/9.0
		var plate:=_box(root,Vector3(cos(a)*0.47,1.24,sin(a)*0.41),Vector3(0.25,0.48,0.065),trim)
		plate.rotation.y=-a+PI/2.0
	_sphere(root,Vector3(0,1.82,0),Vector3(0.90,1.02,0.62),patina)
	_sphere(root,Vector3(0,1.88,-0.31),Vector3(0.6,0.64,0.12),trim)
	_torus(root,Vector3(0,1.87,-0.39),0.28,0.032,patina)
	_sphere(root,Vector3(0,1.86,-0.45),Vector3.ONE*0.18,trim)
	for sign:int in [-1,1]:
		_sphere(root,Vector3(sign*0.55,2.0,0),Vector3(0.52,0.40,0.56),trim)
		_sphere(root,Vector3(sign*0.65,1.70,-0.04),Vector3(0.34,0.59,0.36),patina)
		var fore:=_sphere(root,Vector3(sign*0.58,1.45,-0.29),Vector3(0.34,0.56,0.34),trim);fore.rotation.z=-sign*0.52
		_sphere(root,Vector3(sign*0.43,1.36,-0.43),Vector3.ONE*0.27,patina)
	_sphere(root,Vector3(0,2.48,0),Vector3(0.57,0.64,0.53),patina)
	_sphere(root,Vector3(0,2.40,-0.30),Vector3(0.4,0.22,0.28),trim)
	_sphere(root,Vector3(0,2.74,0),Vector3(0.61,0.32,0.57),trim)
	for sign:int in [-1,1]:
		_sphere(root,Vector3(sign*0.15,2.52,-0.23),Vector3(0.20,0.095,0.14),trim)
		_link(root,Vector3(sign*0.22,2.76,0),Vector3(sign*0.42,2.96,0.02),0.09,trim)
		_link(root,Vector3(sign*0.42,2.96,0.02),Vector3(sign*0.54,3.17,-0.05),0.055,patina)
	# Stone ceremonial staff with carved finial, not combat equipment.
	_link(root,Vector3(-0.70,0.38,-0.47),Vector3(-0.70,3.12,-0.47),0.057,trim)
	_torus(root,Vector3(-0.70,3.18,-0.47),0.19,0.045,trim)
	_sphere(root,Vector3(-0.70,3.18,-0.47),Vector3.ONE*0.2,patina)

func _build_architecture()->void:
	_temple(Vector3(-7.8,0,26.5),12.0,CLIFF)
	_temple(Vector3(7.8,0,26.5),12.0,CLIFF)
	_temple(Vector3(0,0,28.3),13.5,GATE)
	# Four stone guardian relief sculptures, original non-character art.
	for p:Vector3 in [Vector3(-5.2,0,27),Vector3(-10,0,26),Vector3(5.2,0,27),Vector3(10,0,26)]:
		_guardian(p)
	# Actual shrine threshold walls leave the central doorway as sole path.
	for sign:int in [-1,1]:
		_box(self,Vector3(sign*6.3,1.6,28.5),Vector3(9.4,3.2,0.5),_mat.rock,true)
	for i:int in range(13):
		var x:=-18.0+i*3.0
		var p:=Vector3(x,5.7+absf(x)*0.035,25)
		_lantern(p,i)
		if i<12:_link(self,p+Vector3.UP*1.05,p+Vector3(3,1.05,0),0.025,_mat.dark)
	# Gold paper talismans carry abstract geometric engravings, not fake Chinese text.
	for i:int in range(15):
		var x:=-15.0+2.1*i;var p:=Vector3(x,9.2+0.025*x*x,8.5)
		var plaque:=_box(self,p,Vector3(0.49,1.55,0.025),_mat.paper);plaque.rotation.z=0.08*sin(i*2.0)
		for j:int in range(5):
			_box(self,p+Vector3(0,0.55-j*0.25,-0.02),Vector3(0.30,0.025,0.015),_mat.ink)
			_box(self,p+Vector3(0.095*sin(j*1.8),0.50-j*0.25,-0.024),Vector3(0.035,0.15,0.016),_mat.ink)
		if i<14:_link(self,p+Vector3.UP*0.80,Vector3(x+2.1,10.0+0.025*(x+2.1)*(x+2.1),8.5),0.035,_mat.dark)

func _relief_tube(parent:Node3D,points:Array[Vector3],radius:float,mat:Material)->void:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows:Array[Array]=[]
	for i:int in range(points.size()):
		var tangent:Vector3=(points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]).normalized()
		var axis:=Vector3(-tangent.y,tangent.x,0).normalized();var depth:=tangent.cross(axis).normalized()
		var row:Array[Vector3]=[]
		var taper:=lerpf(0.35,1.0,minf(float(i)/4.0,1.0))
		for j:int in range(8):
			var a:=float(j)*TAU/8.0
			row.append(points[i]+radius*taper*(axis*cos(a)+depth*sin(a)))
		rows.append(row)
	for i:int in range(rows.size()-1):
		for j:int in range(8):
			var k:=(j+1)%8
			for v:Vector3 in [rows[i][j],rows[i+1][k],rows[i+1][j],rows[i][j],rows[i][k],rows[i+1][k]]:
				st.set_uv(Vector2(v.x,v.y));st.add_vertex(v)
	st.generate_normals();_mesh(parent,st.commit(),Vector3.ZERO,mat)

func _dragon_relief(parent:Node3D,r:float,side_:float,depth_:float)->void:
	# Mirror-surround dragon in raised hammered bronze: winding scaled body,
	# tapered tail, curled crest, articulated claw relief and whisker spirals.
	var path:Array[Vector3]=[]
	for i:int in range(48):
		var t:=float(i)/47.0
		var a:=lerpf(-1.30,1.32,t)
		var rr:=r*(1.04+0.10*sin(t*TAU*2.2))
		path.append(Vector3(side_*cos(a)*rr,sin(a)*rr,depth_))
	_relief_tube(parent,path,r*0.067,_mat.gold)
	for j:int in range(4,45,3):
		var p:=path[j]
		var n:=_sphere(parent,p+Vector3(0,0,signf(depth_)*r*.045),Vector3(r*.106,r*.071,r*.045),_mat.bronze)
		n.rotation.z=atan2(path[j+1].y-path[j-1].y,path[j+1].x-path[j-1].x)
	for i:int in [16,30]:
		var p:=path[i];var points:Array[Vector3]=[p,p+Vector3(side_*r*.08,-r*.11,depth_*.12),p+Vector3(side_*r*.16,-r*.06,depth_*.16)]
		_relief_tube(parent,points,r*.035,_mat.gold)
		for claw:int in range(3):
			_relief_tube(parent,[points[-1],points[-1]+Vector3(side_*r*.10,-r*.10+claw*r*.055,0)],r*.018,_mat.bronze)
	var head:=path[-1]
	_sphere(parent,head,Vector3(r*.23,r*.20,r*.15),_mat.gold)
	_sphere(parent,head+Vector3(-side_*r*.13,-r*.024,0),Vector3(r*.18,r*.09,r*.11),_mat.gold)
	_sphere(parent,head+Vector3(-side_*r*.054,r*.034,signf(depth_)*r*.082),Vector3.ONE*r*.045,_mat.dark)
	for j:int in range(2):
		var points:Array[Vector3]=[]
		for i:int in range(10):
			var t:=float(i)/9.0
			points.append(head+Vector3(-side_*r*(.1+t*.16),r*(.10+j*.03+t*.09+sin(t*PI)*.05),0))
		_relief_tube(parent,points,r*.023,_mat.gold)
	var whisker:Array[Vector3]=[]
	for i:int in range(18):
		var t:=float(i)/17.0
		whisker.append(head+Vector3(-side_*r*(.14+t*.21),r*(-.024-sin(t*TAU)*.045),signf(depth_)*r*.04))
	_relief_tube(parent,whisker,r*.014,_mat.bronze)

func _ornate_mirror(parent:Node3D,r:float,color:Color)->void:
	# Sculpted metal wreath, relief bosses and petals around a convex silver face.
	_torus(parent,Vector3.ZERO,r,0.115,_mat.bronze)
	_torus(parent,Vector3(0,0,0.095),r*0.91,0.045,_mat.gold)
	_torus(parent,Vector3(0,0,-0.095),r*0.91,0.045,_mat.gold)
	_torus(parent,Vector3.ZERO,r*1.13,0.045,_mat.gold)
	for i:int in range(16):
		var a:=float(i)*TAU/16.0;var radial:=Vector3(cos(a),sin(a),0)
		var petal:=_sphere(parent,radial*r*1.025,Vector3(0.19,0.36,0.22),_mat.gold)
		petal.rotation.z=a-PI/2.0
		_sphere(parent,radial*r*1.16,Vector3.ONE*0.115,_mat.bronze)
	var face:=_sphere(parent,Vector3.ZERO,Vector3(r*1.72,r*1.72,0.13),_mat.glass)
	var rim:=_material(color,0.65,0.25,0.25)
	_torus(parent,Vector3(0,0,0.13),r*0.83,0.035,rim)
	for sign:int in [-1,1]:
		var crown:=_sphere(parent,Vector3(0,sign*r*1.2,0.0),Vector3(0.28,0.48,0.18),_mat.gold)
		crown.rotation.z=sign*PI/4.0
	for face_sign:float in [-1.0,1.0]:
		# Double-sided bronze relief remains visible when the real mirror rotates.
		for side_:float in [-1.0,1.0]:
			_dragon_relief(parent,r,side_,face_sign*r*.105)
		_torus(parent,Vector3(0,0,face_sign*r*.09),r*.965,r*.025,_mat.gold)
		for i:int in range(24):
			var a:=float(i)*TAU/24.0
			var p:=Vector3(cos(a)*r*.94,sin(a)*r*.94,face_sign*r*.14)
			var rune:=_box(parent,p,Vector3(r*.045,r*.11,r*.018),_mat.dark)
			rune.rotation.z=a-PI/2.0
		# Ring medallions and cloud tracery, no invented written characters.
		for sign_:float in [-1.0,1.0]:
			var p:=Vector3(0,sign_*r*1.13,face_sign*r*.10)
			_torus(parent,p,r*.16,r*.035,_mat.gold)
			_sphere(parent,p,Vector3(r*.22,r*.22,r*.07),_mat.bronze)
			for i:int in range(3):
				_torus(parent,p+Vector3((i-1)*r*.12,sign_*r*.14,0),r*.074,r*.018,_mat.gold)
	face.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _build_optics()->void:
	for i:int in range(MIRROR_POS.size()):
		var pos:=MIRROR_POS[i];var r:=1.40 if i==0 else 0.93
		var base:=Vector3(pos.x,0,pos.z)
		_cyl(self,base+Vector3.UP*0.12,1.07,1.18,0.24,_mat.rock,8)
		_cyl(self,base+Vector3.UP*0.28,0.94,1.05,0.12,_mat.bronze,8)
		_cyl(self,base+Vector3.UP*0.65,0.28,0.52,0.62,_mat.bronze,16)
		_torus(self,base+Vector3.UP*0.43,0.36,0.06,_mat.gold).rotation.x=0.0
		# Collision on pedestal only, not a hidden wall across the chamber.
		var pedestal:=CylinderShape3D.new();pedestal.radius=0.85;pedestal.height=0.48;_shape(self,pedestal,base+Vector3.UP*0.24)
		var rotor:=Node3D.new();add_child(rotor);rotor.position=pos;rotor.rotation.y=float(_angles[i])*PI/4.0
		_ornate_mirror(rotor,r,GOLD if i<2 else VIOLET)
		var plate:=BoxShape3D.new();plate.size=Vector3(r*1.62,r*1.62,0.035)
		var body:=_shape(rotor,plate,Vector3.ZERO,OPTICS_MASK)
		body.set_meta("mirror_index",i);_mirrors.append(rotor);_plates.append(body)
	for i:int in range(2):
		var p:=SOURCES[i]
		_cyl(self,Vector3(p.x,0.55,p.z),0.55,0.78,1.1,_mat.bronze,8)
		_cyl(self,Vector3(p.x,1.43,p.z),0.34,0.42,0.75,_mat.gold,16)
		_sphere(self,p,Vector3.ONE*0.57,_mat.gold_glow if i==0 else _mat.violet_glow)
		_light(self,p,GOLD if i==0 else VIOLET,1.0,5.5)
		p=RECEIVERS[i]
		var receiver:=Node3D.new();add_child(receiver);receiver.position=p;receiver.rotation.y=PI/2.0
		_ornate_mirror(receiver,0.82,GOLD if i==0 else VIOLET)
		_cyl(self,Vector3(p.x,0.68,p.z),0.42,0.65,1.36,_mat.bronze,8)
		var target:=BoxShape3D.new();target.size=Vector3(1.55,1.55,0.08)
		var body:=_shape(receiver,target,Vector3.ZERO,OPTICS_MASK)
		body.set_meta("receiver_index",i);_receivers.append(body)
		_light(receiver,Vector3(0,0,0),GOLD if i==0 else VIOLET,0.3,3.0)
	# Gold and violet seals outside the real locked portcullis.
	_door=StaticBody3D.new();_door.collision_layer=GEOM_MASK;_door.collision_mask=0;add_child(_door);_door.position=Vector3(0,0,28.5)
	var lock_shape:=BoxShape3D.new();lock_shape.size=Vector3(3.25,3.15,0.30)
	var lock_c:=CollisionShape3D.new();lock_c.shape=lock_shape;lock_c.position.y=1.575;_door.add_child(lock_c)
	for i:int in range(8):
		var x:=-1.47+float(i)*0.42
		_box(_door,Vector3(x,1.60,0),Vector3(0.13,3.2,0.17),_mat.dark)
		_cyl(_door,Vector3(x,0.16,0),0.16,0.05,0.32,_mat.bronze,8)
	for y:float in [0.50,1.70,2.75]:_box(_door,Vector3(0,y,0),Vector3(3.24,0.18,0.23),_mat.bronze)
	_sphere(_door,Vector3(-0.48,2.04,-0.18),Vector3.ONE*0.37,_mat.gold_glow)
	_sphere(_door,Vector3(0.48,2.04,-0.18),Vector3.ONE*0.37,_mat.violet_glow)
	# Real collectible is an original modeled optical tool, not an assigned Doc recipe.
	_cyl(self,Vector3(0,0.28,31.1),0.7,0.85,0.56,_mat.rock,8)
	_tool=Node3D.new();add_child(_tool);_tool.position=Vector3(0,0.99,31.1)
	_tool.rotation.x=-0.32
	_torus(_tool,Vector3.ZERO,0.34,0.055,_mat.gold)
	_sphere(_tool,Vector3.ZERO,Vector3(0.58,0.58,0.06),_mat.glass)
	_cyl(_tool,Vector3(0,-0.50,0),0.07,0.085,0.40,_mat.bronze,12)
	_sphere(_tool,Vector3(0,-0.72,0),Vector3.ONE*0.14,_mat.gold)
	_light(self,Vector3(0,1.7,31.1),GOLD,1.25,5.0)

func _draw_segment(a:Vector3,b:Vector3,index:int)->void:
	if a.distance_to(b)<0.02:return
	var m:Material=_mat.gold_ray if index==0 else _mat.violet_ray
	var n:=_link(self,to_local(a),to_local(b),0.032,m);_beams.append(n)
	# Layered transparent halo with soft falloff, actual geometric beam segment.
	var halo:=_material(GOLD if index==0 else VIOLET,0.0,0.3,1.6)
	halo.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;halo.albedo_color.a=0.08;halo.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var airy:=_link(self,to_local(a),to_local(b),0.14,halo);_beams.append(airy)

func _trace()->void:
	for beam:MeshInstance3D in _beams:beam.queue_free()
	_beams.clear()
	for idx:int in range(2):
		_lit[idx]=false
		var origin:=to_global(SOURCES[idx]);var direction:=(global_basis*Vector3.RIGHT).normalized()*(1.0 if idx==0 else -1.0)
		var visited:Array[RID]=[]
		for bounce:int in range(5):
			var end:=origin+direction*32.0
			var query:=PhysicsRayQueryParameters3D.create(origin,end,OPTICS_MASK|GEOM_MASK,visited)
			var hit:=get_world_3d().direct_space_state.intersect_ray(query)
			if hit.is_empty():
				_draw_segment(origin,origin+direction*7.0,idx);break
			var point:Vector3=hit.position;_draw_segment(origin,point,idx)
			var collider:=hit.collider as StaticBody3D
			if collider==null:break
			if collider.has_meta("receiver_index"):
				_lit[idx]=int(collider.get_meta("receiver_index"))==idx and bounce>=2
				break
			if not collider.has_meta("mirror_index"):break
			visited.append(collider.get_rid())
			var mirror_index:=int(collider.get_meta("mirror_index"))
			var normal:=_mirrors[mirror_index].global_basis.z.normalized()
			direction=direction.bounce(normal).normalized()
			origin=point+direction*0.07
	if _lit[0] and _lit[1] and not _open:
		_open=true

## Release ownership only on authenticated controller exit. Re-entry rebuilds
## the unsolved optics; permanent progress belongs to campaign ledger, not here.
func end(seat:int)->bool:
	if _owner!=seat or seat==0 or not _group_key.is_empty():return false
	_reward_guard.reset_visit(self,"hall_of_mirrors")
	_reset_room()
	return true

func _reset_room()->void:
	MECHANISM_AUDIO.stop(self)
	_owner=0;_finished=false;_open=false;_last_actor_id=0;_last_interact_t=-INF
	_angles=[1,0,3,0];_lit=[false,false]
	for i:int in range(_mirrors.size()):_mirrors[i].rotation.y=float(_angles[i])*PI/4.0
	_door.position.y=0.0;_tool.show();_trace_dirty=3

## Controller may recover an authenticated, active interior owner after a
## deliberate leap over a railing: no checkpoint rewrite / receipt.
func fall_recovery_position(seat:int,actor:Node3D)->Variant:
	if not is_instance_valid(actor) or not actor.is_inside_tree():return null
	if not _group_key.is_empty():
		if not _shared_actor(seat,actor):return null
	elif _owner==0 or seat!=_owner:return null
	if actor.get_world_3d()!=get_world_3d():return null
	var p:=to_local(actor.global_position)
	if absf(p.x)>26.0 or p.z < -10.0 or p.z>40.0 or p.y>=-2.0:return null
	if _reward_guard.combat_fall(self,"hall_of_mirrors",seat,actor):return null
	return entry_position()+Vector3.UP*0.06

## Preserve exact visual triangles while reducing procedural draw calls.
## Batches are scoped by spatial tile, material/vertex layout and moving pivot.
## Collision nodes and borrowed donor masters are never changed or re-authored.
func _batch_static_visuals()->void:
	var groups:Dictionary={}
	var count_before:int=0
	var triangles_before:int=0
	for node:MeshInstance3D in find_children("*","MeshInstance3D",true,false):
		if node.mesh==null:continue
		count_before+=1
		for surf:int in range(node.mesh.get_surface_count()):
			var arrays:=node.mesh.surface_get_arrays(surf)
			triangles_before+=int((arrays[Mesh.ARRAY_INDEX].size() if arrays[Mesh.ARRAY_INDEX]!=null and arrays[Mesh.ARRAY_INDEX].size()>0 else arrays[Mesh.ARRAY_VERTEX].size())/3.0)
		if node.get_child_count()!=0 or node.mesh.get_surface_count()!=1 or node.material_override==null:continue
		if node.material_override is ShaderMaterial:continue
		var owner_:Node3D=self
		for rotor:Node3D in _mirrors:
			if rotor.is_ancestor_of(node):owner_=rotor;break
		if _door.is_ancestor_of(node):owner_=_door
		elif _tool.is_ancestor_of(node):owner_=_tool
		var layout:=node.mesh.surface_get_arrays(0)
		var bits:int=0
		for j:int in range(layout.size()):
			if layout[j]!=null and layout[j].size()>0:bits|=1<<j
		var cell:=Vector2i.ZERO
		if owner_==self:
			var p:=to_local(node.global_position)
			cell=Vector2i(floori(p.x/8.0),floori(p.z/8.0))
		var key:="%s:%s:%s:%s:%s"%[owner_.get_instance_id(),node.material_override.get_instance_id(),bits,node.cast_shadow,cell]
		if not groups.has(key):groups[key]={"owner":owner_,"mat":node.material_override,"shadow":node.cast_shadow,"nodes":[]}
		groups[key].nodes.append(node)
	for row:Dictionary in groups.values():
		var nodes:Array=row.nodes
		if nodes.size()<2:continue
		var owner_:Node3D=row.owner
		var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for node:MeshInstance3D in nodes:
			st.append_from(node.mesh,0,owner_.global_transform.affine_inverse()*node.global_transform)
		var mesh:=st.commit()
		if mesh==null or mesh.get_surface_count()==0:continue
		var combined:=_mesh(owner_,mesh,Vector3.ZERO,row.mat)
		combined.cast_shadow=row.shadow
		for node:MeshInstance3D in nodes:
			node.get_parent().remove_child(node);node.queue_free()
	var count_after:int=0;var triangles_after:int=0
	for node:MeshInstance3D in find_children("*","MeshInstance3D",true,false):
		if node.mesh==null:continue
		count_after+=1
		for surf:int in range(node.mesh.get_surface_count()):
			var arrays:=node.mesh.surface_get_arrays(surf)
			triangles_after+=int((arrays[Mesh.ARRAY_INDEX].size() if arrays[Mesh.ARRAY_INDEX]!=null and arrays[Mesh.ARRAY_INDEX].size()>0 else arrays[Mesh.ARRAY_VERTEX].size())/3.0)
	visual_batch_stats={"instances_before":count_before,"instances_after":count_after,"triangles_before":triangles_before,"triangles_after":triangles_after}

## Presentation only: same bronze pivot cue in native and guest rooms.
func play_mirror_audio(index:int)->void:
	if index<0 or index>=MIRROR_POS.size():return
	MECHANISM_AUDIO.play(self,"mirror",index,MIRROR_POS[index]-Vector3.UP*.45,1.0)
