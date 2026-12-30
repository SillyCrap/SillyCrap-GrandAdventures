extends Node3D
const MECHANISM_AUDIO=preload("res://scripts/dungeons/dungeon_mechanism_audio.gd")
## Weaver Maiden's Loom: independent native challenge. Four strand selectors
## operate real counterweighted pivot bridges. No campaign rewards are written.
signal dungeon_finished(seat:int, receipt:String)
const RECEIPT := "weaver_maiden_jade_shuttle_preview"
const ROCK=preload("res://assets/textures/painted/rock.png")
const ROCK_N=preload("res://assets/textures/painted/rock_n.png")
const PLANKS=preload("res://assets/textures/painted/planks.png")
const PLANKS_N=preload("res://assets/textures/painted/planks_n.png")
const STONE=preload("res://assets/textures/cloud_dock_stone/headwall_albedo.webp")
const STONE_N=preload("res://assets/textures/cloud_dock_stone/footing_normal.webp")
const STONY=preload("res://assets/shared/world_detail/stony_dirt_path_color.webp")
const STONY_N=preload("res://assets/shared/world_detail/stony_dirt_path_normal.webp")
const STONY_R=preload("res://assets/shared/world_detail/stony_dirt_path_roughness.webp")
# Exact native Claude liquid/smoke resources. The dungeon never owns the
# shared world liquid clock; the campaign Liquid system already supplies it.
const HONEY_POOL=preload("res://shaders/honey_pool.gdshader")
const HONEY_OOZE=preload("res://shaders/honey_ooze.gdshader")
const SMOKE_SHADER=preload("res://shaders/smoke_plume.gdshader")
const BILLOW=preload("res://assets/textures/weather/smoke_billow.png")
const SOURCE_HALO=preload("res://shaders/dungeons/cauldron_source_halo.gdshader")
const SMOKE=preload("res://scripts/props/smoke_plume.gd")
const CAVE:Mesh=preload("res://assets/models/bog/cave_rock.res")
const OVERHANG:Mesh=preload("res://assets/models/lantern/overhang.res")
const BASE=preload("res://assets/models/kit/base_stone.glb")
const WALL=preload("res://assets/models/kit/wall_stone.glb")
const STONE_TILE=preload("res://assets/models/kit/bridge_stone.glb")
const ROCKS:Array[PackedScene]=[
 preload("res://assets/models/kit/rocks_a.glb"),preload("res://assets/models/kit/rocks_b.glb"),
 preload("res://assets/models/kit/rocks_c.glb"),preload("res://assets/models/kit/rocks_d.glb"),
 preload("res://assets/models/kit/boulders.glb")]
const SITE:Array[Vector3]=[Vector3(0,0,17),Vector3(-14,0,7),Vector3(0,1,-3),Vector3(16,2,-3),Vector3(0,3,-18)]
const SIZE:Array[Vector2]=[Vector2(10,10),Vector2(10,10),Vector2(12,12),Vector2(10,10),Vector2(12,10)]
const LEVER_POS:Array[Vector3]=[Vector3(-2,0,15),Vector3(-12,0,5),Vector3(3.5,1,-1.5),Vector3(13.5,2,-6)]
const START:Array[Vector3]=[Vector3(-4.6,0,14.5),Vector3(-9.3,0,5),Vector3(5.7,1,-3),Vector3(11.4,2,-7)]
const FINISH:Array[Vector3]=[Vector3(-9.4,0,10.5),Vector3(-5.7,1,-.6),Vector3(11.3,2,-3),Vector3(5.7,3,-14)]
const TINT:Array[Color]=[Color("#e9ad4c"),Color("#46c6b9"),Color("#ad85e5"),Color("#e5bc77")]
const TITLES:Array[String]=["GOLD WARP", "JADE WEFT", "VIOLET SELVEDGE", "SHUTTLE THREAD"]
var _owner:=0
var _finished:=false
var _last_actor_id:=0
var _bound_actor_id:=0
var _last_interact_t:float=-INF
var _mat:Dictionary={}
var _bridges:Array[AnimatableBody3D]=[]
var _hubs:Array[Node3D]=[]
var _lever:Array[Node3D]=[]
var _receiver:Array[MeshInstance3D]=[]
var _routes:Array[Node3D]=[]
var _idle_routes:Array[Node3D]=[]
var _deployed:Array[bool]=[false,false,false,false]
var _amount:Array[float]=[0.,0.,0.,0.]
var _pitch:Array[float]=[]
var _gear_drives:Array[Array]=[[],[],[],[]]
var _shuttle:Node3D
var _shuttle_home:Vector3
var _safe_markers:Array[Marker3D]=[]
var _entry:Marker3D
var _exit:Marker3D
var _clock:=0.0
var _last_safe:int=0
var _built:=false
var _purple_swirl:MultiMeshInstance3D
var _purple_swirl_positions:=PackedVector3Array()
var _honey_visual_material:ShaderMaterial
var _honey_fall_paints:Array[ShaderMaterial]=[]
var _breath_external:=false
var _breath_amount:=0.
var _breath_exhaling:=0.
var _scenery_workshops:Array[Node3D]=[]
var visual_batch_stats:Dictionary={}
var _dungeon_camera_environment:Environment
var _source_halos:Array[MeshInstance3D]=[]
var _pack_pieces:Array[Node3D]=[]
const PACK_ROOT:="res://assets/models/dungeons/original_rock_packs/"

func get_dungeon_camera_environment()->Environment:
 return _dungeon_camera_environment
func _configure_camera_environment()->void:
 var e:=Environment.new()
 e.background_mode=Environment.BG_COLOR;e.background_color=Color("#030205")
 e.ambient_light_source=Environment.AMBIENT_SOURCE_DISABLED;e.ambient_light_energy=0.
 e.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 e.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 e.glow_enabled=true;e.glow_intensity=.72;e.glow_strength=1.05;e.glow_bloom=0.
 e.glow_hdr_threshold=.86;e.glow_hdr_scale=2.;e.glow_hdr_luminance_cap=8.
 e.glow_blend_mode=Environment.GLOW_BLEND_MODE_ADDITIVE
 e.set_glow_level(0,0.);e.set_glow_level(1,.65);e.set_glow_level(2,.32);e.set_glow_level(3,.12)
 e.set_glow_level(4,0.);e.set_glow_level(5,0.);e.set_glow_level(6,0.)
 e.fog_enabled=true;e.fog_light_color=Color("#28203c");e.fog_density=.004
 _dungeon_camera_environment=e

func _source_halo(parent:Node3D,p:Vector3,tint:Color,scale_:float,strength:float)->void:
 var halo:=QuadMesh.new();halo.size=Vector2.ONE*scale_
 var mat:=ShaderMaterial.new();mat.shader=SOURCE_HALO
 mat.set_shader_parameter("source_tint",tint);mat.set_shader_parameter("halo_strength",strength)
 var inst:=_mesh(parent,halo,p,mat);inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 _source_halos.append(inst)

func _ready()->void:
 _configure_camera_environment()
 _make_materials()
 _build_cavern()
 for i in range(SITE.size()):_island(i)
 _build_loom(SITE[2]+Vector3(0,0,-2.5),1.25,2,true)
 _build_loom(SITE[1]+Vector3(-1.9,0,-1.9),.63,1,false)
 _build_loom(SITE[3]+Vector3(2.2,0,-.8),.66,3,false)
 _build_loom(SITE[0]+Vector3(2.4,0,0.8),.42,0,false)
 for i in range(4):
  _bridge(i)
  _selector(i)
  _route_silk(i)
 _build_overhead()
 _build_distant_workshops()
 _build_shuttle()
 _build_guardrails()
 _marker_platforms()
 _batch_visuals()
 _built=true
 _reset()
 set_physics_process(true)

# Isolated legacy previews retain their visual-only receipt. Campaign
# callers must arm the same current visit before physical tool pickup.
const DUNGEON_REWARD_GUARD=preload("res://scripts/dungeons/dungeon_reward_guard.gd")
var _reward_guard:=DUNGEON_REWARD_GUARD.new()
func bind_dungeon_encounter(encounter:Node,required:bool=true)->bool:
 return _reward_guard.bind(encounter,self,"weaver_maidens_loom",required)
func require_campaign_combat(visit_key:String="")->void:
 _reward_guard.require_campaign(visit_key,self,"weaver_maidens_loom")
func combat_reward_ready(seat:int=0,actor:Node3D=null)->bool:
 return _reward_guard.reward_ready(self,"weaver_maidens_loom",seat,actor)
func campaign_combat_reward_ready(seat:int,actor:Node3D,visit_key:String)->bool:
 return _reward_guard.campaign_ready(self,"weaver_maidens_loom",seat,actor,visit_key)

## Opt-in collective Weaver lease. Physical bridges, rollers and fabric are
## one shared mechanism. Enter tokens and safe landing/press/claim state are
## independently authenticated for every admitted actor.
var _group_key: String=""
var _group_members:Dictionary={}
var _group_admitted:Dictionary={}
var _group_claims:Dictionary={}
var _group_press:Dictionary={}
var _group_safe:Dictionary={}

func begin_shared_group(key:String)->bool:
 if not _built or _owner!=0 or not _group_key.is_empty() or key.is_empty():return false
 _reward_guard.reset_visit(self,"weaver_maidens_loom")
 _reset()
 _group_key=key;_group_members.clear();_group_admitted.clear();_group_claims.clear();_group_press.clear();_group_safe.clear()
 require_campaign_combat(key)
 return true

func abort_empty_shared_group(key:String)->bool:
 if _group_key.is_empty() or key!=_group_key or not _group_members.is_empty():return false
 _end_shared_group()
 return true

func add_shared_member(key:String,seat:int,actor:CharacterBody3D,enter_token:int,reward_eligible:bool)->bool:
 if _group_key.is_empty() or key!=_group_key or seat<1 or seat>5 or enter_token<=0 or _group_members.has(seat) or not is_instance_valid(actor) or not actor.is_inside_tree() or actor.get_world_3d()!=get_world_3d():return false
 var admitted:Dictionary=_group_admitted.get(seat,{})
 if not admitted.is_empty() and int(admitted.actor)!=actor.get_instance_id():return false
 for member:Dictionary in _group_admitted.values():
  if int(member.actor)==actor.get_instance_id() and admitted.is_empty():return false
 # An actor who entered before completion may retry; a fresh spectator can
 # never promote themselves after the decks and encounter are complete.
 var eligible:bool=bool(admitted.reward_eligible) if not admitted.is_empty() else reward_eligible and not shared_challenge_complete(key)
 _group_members[seat]={"actor":actor.get_instance_id(),"token":enter_token,"reward_eligible":eligible}
 var encounter:=_reward_guard._current(self,"weaver_maidens_loom")
 if is_instance_valid(encounter) and not encounter.add_group_seat(seat,actor,key):
  _group_members.erase(seat);return false
 if admitted.is_empty():_group_admitted[seat]={"actor":actor.get_instance_id(),"reward_eligible":eligible}
 _group_press[seat]=float(actor.last_interact_t) if "last_interact_t" in actor and is_finite(float(actor.last_interact_t)) else -INF
 _group_safe[seat]=0
 _update_shared_tool()
 return true

func shared_member_valid(key:String,seat:int,actor:CharacterBody3D,enter_token:int)->bool:
 var member:Dictionary=_group_members.get(seat,{})
 return not _group_key.is_empty() and key==_group_key and not member.is_empty() and is_instance_valid(actor) and actor.is_inside_tree() and actor.get_world_3d()==get_world_3d() and int(member.actor)==actor.get_instance_id() and int(member.token)==enter_token

func shared_reward_eligible(key:String,seat:int,actor:CharacterBody3D,enter_token:int)->bool:
 return shared_member_valid(key,seat,actor,enter_token) and bool(_group_members[seat].get("reward_eligible",false))

func _all_strands_ready()->bool:
 for i:int in range(4):
  if not _deployed[i] or _amount[i]<.99:return false
 return true

func shared_challenge_complete(key:String)->bool:
 return not _group_key.is_empty() and key==_group_key and _all_strands_ready() and combat_reward_ready()

func shared_group_key()->String:return _group_key
func shared_member_seats()->Array:return _group_members.keys().duplicate()
func shared_claimed(seat:int)->bool:return _group_claims.has(seat)

## Exact admitted member/token body replacement. Keep the collective decks,
## prior dry island, initial eligibility and once-only claim. Only the
## controller's trusted native transaction can reach this encounter method.
func replace_shared_member(key:String,seat:int,old:CharacterBody3D,next:CharacterBody3D,enter_token:int)->bool:
 if not shared_member_valid(key,seat,old,enter_token) or not is_instance_valid(next) or next==old or not next.is_inside_tree() or next.get_world_3d()!=get_world_3d():return false
 var admitted:Dictionary=_group_admitted.get(seat,{})
 if admitted.is_empty() or int(admitted.actor)!=old.get_instance_id():return false
 for id:int in _group_admitted:
  if id!=seat and int(_group_admitted[id].actor)==next.get_instance_id():return false
 var encounter:=_reward_guard._current(self,"weaver_maidens_loom")
 if not is_instance_valid(encounter) or not encounter.handoff_group_seat(seat,old,next,key):return false
 _group_members[seat].actor=next.get_instance_id()
 _group_admitted[seat].actor=next.get_instance_id()
 # Identity-specific deliberate edge must be freshly seeded by controller.
 _group_press.erase(seat)
 return true

func remove_shared_member(key:String,seat:int,actor:CharacterBody3D,enter_token:int)->bool:
 if not shared_member_valid(key,seat,actor,enter_token):return false
 return remove_shared_member_identity(key,seat,actor.get_instance_id(),enter_token)

## Trusted failed native handoff recovery may have lost the actual old object.
## Exact old identity and enter token remain mandatory; no reward eligibility
## is transferred to the failed replacement or another actor.
func remove_shared_member_identity(key:String,seat:int,old_id:int,enter_token:int)->bool:
 var member:Dictionary=_group_members.get(seat,{})
 if old_id<=0 or key!=_group_key or _group_key.is_empty() or member.is_empty() or int(member.actor)!=old_id or int(member.token)!=enter_token:return false
 var encounter:=_reward_guard._current(self,"weaver_maidens_loom")
 if is_instance_valid(encounter):encounter.remove_seat(seat)
 _group_members.erase(seat);_group_press.erase(seat);_group_safe.erase(seat)
 if _group_members.is_empty():_end_shared_group()
 else:_update_shared_tool()
 return true

func _end_shared_group()->void:
 _reward_guard.reset_visit(self,"weaver_maidens_loom")
 _group_key="";_group_members.clear();_group_admitted.clear();_group_claims.clear();_group_press.clear();_group_safe.clear()
 _reset()

func _update_shared_tool()->void:
 if _group_key.is_empty():return
 _finished=not _group_members.is_empty()
 for slot:int in _group_members:
  if bool(_group_members[slot].get("reward_eligible",false)) and not _group_claims.has(slot):_finished=false;break
 if is_instance_valid(_shuttle):_shuttle.visible=not _finished

func _shared_actor(seat:int,actor:Node3D)->bool:
 if not is_instance_valid(actor):return false
 var member:Dictionary=_group_members.get(seat,{})
 return not _group_key.is_empty() and not member.is_empty() and int(member.actor)==actor.get_instance_id()

func _record_safe(seat:int,index:int)->void:
 if _group_key.is_empty():_last_safe=index
 else:_group_safe[seat]=index

func begin(seat:int)->bool:
 if not _built or seat<1 or seat>5 or _owner!=0 or not _group_key.is_empty():return false
 _reward_guard.reset_visit(self,"weaver_maidens_loom")
 _reset();_owner=seat;return true

func end(seat:int)->bool:
 if seat==0 or seat!=_owner or not _group_key.is_empty():return false
 _reward_guard.reset_visit(self,"weaver_maidens_loom")
 _owner=0;_reset();return true

func entry_position()->Vector3:return _entry.global_position
func exit_position()->Vector3:return _exit.global_position

func fall_recovery_position(seat:int,actor:Node3D)->Variant:
 if not is_instance_valid(actor) or not actor.is_inside_tree():return null
 var grouped:=not _group_key.is_empty()
 if (grouped and not _shared_actor(seat,actor)) or (not grouped and (_owner==0 or seat!=_owner)):return null
 if actor.get_world_3d()!=get_world_3d():return null
 if not grouped and _bound_actor_id!=0 and actor.get_instance_id()!=_bound_actor_id:return null
 var p:=to_local(actor.global_position)
 if p.y>-2.0 or absf(p.x)>34.0 or absf(p.z)>33.:return null
 # Recovery returns to that actor's last supported actual island. A combat
 # knockout remains the coordinator's existing outside-checkpoint return.
 if _reward_guard.combat_fall(self,"weaver_maidens_loom",seat,actor):return null
 var safe:=int(_group_safe.get(seat,0)) if grouped else _last_safe
 return entry_position()+Vector3.UP*.01 if safe==0 else to_global(SITE[safe]+Vector3(0,.08,2.8))

## Return only the exact authored dry marker for that admitted actor's
## current safe island; the coordinator independently ray-tests the floor,
## capsule clearance and candidate match. No saved checkpoint mutation.
func hazard_recovery_marker(seat:int,actor:Node3D,candidate:Vector3)->Node3D:
 if not candidate.is_finite() or not is_instance_valid(actor) or not actor.is_inside_tree() or actor.get_world_3d()!=get_world_3d():return null
 var grouped:=not _group_key.is_empty()
 if (grouped and not _shared_actor(seat,actor)) or (not grouped and (_owner==0 or seat!=_owner)):return null
 if not grouped and _bound_actor_id!=0 and actor.get_instance_id()!=_bound_actor_id:return null
 var safe:=int(_group_safe.get(seat,0)) if grouped else _last_safe
 if safe<0 or safe>=_safe_markers.size():return null
 var marker:=_safe_markers[safe]
 if not is_instance_valid(marker) or marker.global_position.distance_to(candidate)>.04:return null
 return marker

func interact(seat:int,actor:Node3D)->String:
 if not is_instance_valid(actor) or not actor is CharacterBody3D:return ""
 var grouped:=not _group_key.is_empty()
 if (grouped and not _shared_actor(seat,actor)) or (not grouped and (_owner==0 or seat!=_owner or _finished)):return ""
 if not actor.is_inside_tree() or actor.get_world_3d()!=get_world_3d() or not actor.is_on_floor():return ""
 if not grouped and _bound_actor_id!=0 and actor.get_instance_id()!=_bound_actor_id:return ""
 if "last_interact_t" in actor:
  var stamp:=float(actor.last_interact_t)
  if not is_finite(stamp):return ""
  if grouped:
   if stamp<=float(_group_press.get(seat,-INF)):return ""
   _group_press[seat]=stamp
  else:
   if actor.get_instance_id()==_last_actor_id and stamp<=_last_interact_t:return ""
   _last_actor_id=actor.get_instance_id();_last_interact_t=stamp
 if grouped and _group_claims.has(seat):return ""
 var p:=to_local(actor.global_position)
 for i in range(4):
  if Vector2(p.x-LEVER_POS[i].x,p.z-LEVER_POS[i].z).length()>1.85 or absf(p.y-LEVER_POS[i].y)>.75:continue
  if not _clear_actor_to(actor,to_global(LEVER_POS[i]+Vector3.UP*.85)):continue
  # Selector is a physical valve/detent, not a collection counter.
  if i>0 and _amount[i-1]<.99:return ""
  if absf(_amount[i]-(1.0 if _deployed[i] else 0.0))>.01:return "loom_in_motion"
  # Shared detents are one-way for the group: nobody can retract a bridge
  # under another traveler on a moving deck or trap them on a later island.
  if grouped and _deployed[i]:return "strand_tension_locked"
  # Exclusive original remains reversible when downstream tension permits.
  if _deployed[i] and i<3 and _deployed[i+1]:return "strand_tension_locked"
  if not grouped:_bound_actor_id=actor.get_instance_id()
  _record_safe(seat,i);_deployed[i]=not _deployed[i]
  play_strand_audio(i,_deployed[i])
  return "strand_redirected_"+str(i+1) if _deployed[i] else "strand_released_"+str(i+1)
 if Vector2(p.x,p.z+17.1).length()<1.8 and absf(p.y-3.)<.7 and _amount[3]>.99 and _clear_actor_to(actor,_shuttle.global_position):
  if grouped and (not _all_strands_ready() or not bool(_group_members[seat].get("reward_eligible",false))):return ""
  if not combat_reward_ready(seat,actor):return ""
  _record_safe(seat,4)
  if grouped:_group_claims[seat]=true;_update_shared_tool()
  else:_finished=true;_shuttle.hide()
  dungeon_finished.emit(seat,RECEIPT);return RECEIPT
 return ""

func _clear_actor_to(actor:CharacterBody3D,point:Vector3)->bool:
 var rq:=PhysicsRayQueryParameters3D.create(actor.global_position+Vector3.UP*.78,point,1,[actor.get_rid()])
 var hit:=get_world_3d().direct_space_state.intersect_ray(rq)
 return hit.is_empty() or hit.position.distance_to(point)<.65

func update_safe_position(seat:int,actor:CharacterBody3D)->void:
 if not is_instance_valid(actor) or not actor.is_on_floor() or actor.get_world_3d()!=get_world_3d():return
 var grouped:=not _group_key.is_empty()
 if (grouped and not _shared_actor(seat,actor)) or (not grouped and (seat!=_owner or _owner==0)):return
 if not grouped and _bound_actor_id!=0 and actor.get_instance_id()!=_bound_actor_id:return
 var p:=to_local(actor.global_position)
 for i in range(SITE.size()):
  if i>0 and _amount[i-1]<.98:break
  var d:=p-SITE[i]
  if absf(d.x)<SIZE[i].x*.5-.4 and absf(d.z)<SIZE[i].y*.5-.4 and absf(d.y)<.5:_record_safe(seat,i)

func _reset()->void:
 MECHANISM_AUDIO.stop(self)
 _finished=false;_last_actor_id=0;_bound_actor_id=0;_last_interact_t=-INF;_last_safe=0
 for i in range(4):
  _deployed[i]=false;_amount[i]=0.;_bridges[i].rotation.x=-PI*.48
  _lever[i].rotation.z=-.66;_routes[i].hide();_idle_routes[i].show()
  _receiver[i].material_override=_mat["bronze"]
 if is_instance_valid(_shuttle):_shuttle.show()

func _physics_process(delta:float)->void:
 if not _built:return
 _clock+=delta
 if not _breath_external:
  var phase:=fposmod(_clock,12.)
  _breath_amount=smoothstep(0.,4.,phase) if phase<4. else (1. if phase<6. else 1.-smoothstep(6.,12.,phase))
  _breath_exhaling=1. if phase>=6. else 0.
 _update_visual_breath()
 _update_purple_swirl()
 for i in range(4):
  var target:=1.0 if _deployed[i] else 0.
  _amount[i]=move_toward(_amount[i],target,delta*.62)
  var eased:=smoothstep(0.,1.,_amount[i])
  _bridges[i].rotation.x=lerpf(-PI*.48,_pitch[i],eased)
  _lever[i].rotation.z=lerpf(-.66,.66,eased)
  _routes[i].visible=_amount[i]>.10;_idle_routes[i].visible=_amount[i]<.91
  _receiver[i].material_override=_mat["signal_"+str(i)] if _amount[i]>.98 else _mat["bronze"]
  for rotor:Node3D in _gear_drives[i]:
   rotor.rotation.x+=delta*float(rotor.get_meta("drive"))*(.17+_amount[i]*1.25)
 if is_instance_valid(_shuttle):
  _shuttle.position=_shuttle_home+Vector3.UP*(.1*sin(_clock*1.9));_shuttle.rotation.z=.12+.07*sin(_clock*1.6)

func _marker_platforms()->void:
 _entry=Marker3D.new();_entry.name="EntryMarker";add_child(_entry);_entry.position=SITE[0]+Vector3(0,.07,.7)
 _safe_markers=[_entry]
 for i:int in range(1,SITE.size()):
  var safe:=Marker3D.new();safe.name="TemporaryIslandHazardMarker_"+str(i);add_child(safe);safe.position=SITE[i]+Vector3(0,.08,2.8);_safe_markers.append(safe)
 # Canonical framed doorway: dry entry pad is 1.6m directly in +Z local
 # of the rear-facing exit marker. Set site transforms before tree entry.
 _exit=Marker3D.new();_exit.name="ExitGate";add_child(_exit);_exit.position=SITE[0]+Vector3(0,.07,2.3);_exit.rotation.y=PI
 _sign(self,_exit.position+Vector3.UP*2.90,"RETURN TO THE MOUNTAIN",.40)
 var arch:=_node(self,SITE[0]+Vector3(0,0,-3.7),"WeaverWorkshopArch")
 for x in [-1,1]:
  _box(arch,Vector3(float(x)*1.52,1.45,0),Vector3(.28,2.9,.34),_mat.wood,true)
  _box(arch,Vector3(float(x)*1.52,.27,0),Vector3(.48,.54,.53),_mat.stone)
  _box(arch,Vector3(float(x)*1.52,2.72,0),Vector3(.47,.16,.43),_mat.gold)
  _lantern(arch,Vector3(float(x)*1.58,2.30,.25),1)
 _box(arch,Vector3(0,2.92,0),Vector3(3.5,.32,.44),_mat.darkwood)
 _roof(arch,Vector3(0,3.03,0),4.25,1.8,.60)

func _standard(color:Color,metal:float,rough:float,emit:float=0.)->StandardMaterial3D:
 var m:=StandardMaterial3D.new();m.albedo_color=color;m.metallic=metal;m.roughness=rough
 if emit>0.:m.emission_enabled=true;m.emission=color;m.emission_energy_multiplier=emit
 return m

func _make_materials()->void:
 for row:Array in [
  ["wood",Color("#886142"),.04,.78],["darkwood",Color("#4b3021"),.03,.85],["endgrain",Color("#b18c60"),.03,.73],
  ["bronze",Color("#a07843"),.67,.40],["gold",Color("#d4ac55"),.78,.27],["blackmetal",Color("#3b3940"),.70,.37],
  ["stone",Color("#777b75"),.02,.85],["jade",Color("#4c9b88"),.27,.29],["jade_dark",Color("#285c58"),.36,.44],
  ["ceramic",Color("#385653"),.18,.47],["brick",Color("#81452e"),.02,.88],["paper",Color("#d0a361"),0.,.92],
  ["rope",Color("#6d4e39"),0.,.92],["black",Color("#181e21"),.08,.88],
  ["orange",Color("#ff9d4c"),0.,.55,1.65],["lantern_red",Color("#d9533a"),0.,.49,.65],
  ["lantern_gold",Color("#e9b857"),0.,.49,.65],["lantern_violet",Color("#9567cc"),0.,.49,.65],
  ["water",Color("#bb8333"),.12,.41,1.0]]:
  _mat[row[0]]=_standard(row[1],row[2],row[3],row[4] if row.size()>4 else 0.)
 for key:String in ["wood","darkwood","endgrain"]:
  var m:StandardMaterial3D=_mat[key];m.albedo_texture=PLANKS;m.normal_enabled=true;m.normal_texture=PLANKS_N;m.normal_scale=.6;m.uv1_triplanar=true;m.uv1_scale=Vector3.ONE*.85
 var rm:=_standard(Color("#929893"),0.,.9);rm.albedo_texture=ROCK;rm.normal_enabled=true;rm.normal_texture=ROCK_N;rm.normal_scale=.9;rm.uv1_triplanar=true;rm.uv1_scale=Vector3.ONE*.38
 _mat.rock=rm
 var sm:StandardMaterial3D=_mat.stone;sm.albedo_texture=STONE;sm.normal_enabled=true;sm.normal_texture=STONE_N;sm.normal_scale=.8;sm.uv1_triplanar=true;sm.uv1_scale=Vector3.ONE*.8
 for i in range(4):
  _mat["signal_"+str(i)]=_standard(TINT[i],.12,.38,1.25)
  _mat["silk_"+str(i)]=_fabric(TINT[i],1.0)
  _mat["air_"+str(i)]=_fabric(TINT[i],.48)
 _mat["warp"]= _fabric(Color("#e8d29c"),1.0)
 var rubble:=_standard(Color("#858479"),0.,.9);rubble.albedo_texture=STONY;rubble.normal_enabled=true;rubble.normal_texture=STONY_N;rubble.roughness_texture=STONY_R;rubble.uv1_triplanar=true;rubble.uv1_scale=Vector3.ONE*.72;_mat.path=rubble
 var jade_sh:=Shader.new();jade_sh.code="""shader_type spatial;
render_mode cull_disabled;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
 float vein=pow(.5+.5*sin(14.*p.x+sin(p.z*18.+p.y*11.)*2.1+sin(p.x*8.-p.z*7.)*3.),10.);
 float milky=.5+.5*sin(p.z*11.+p.x*7.+sin(p.x*16.)*1.8);
 ALBEDO=mix(vec3(.05,.29,.23),vec3(.27,.64,.46),milky*.65);ALBEDO=mix(ALBEDO,vec3(.65,.86,.61),vein*.55);
 ROUGHNESS=.29+vein*.14;METALLIC=.09;EMISSION=vec3(.035,.10,.05);
}"""
 var jm:=ShaderMaterial.new();jm.shader=jade_sh;_mat.jade_vein=jm

func _fabric(tint:Color,alpha:float)->ShaderMaterial:
 var shader:=Shader.new()
 shader.code="""shader_type spatial;
render_mode cull_disabled,blend_mix,depth_draw_opaque;
uniform vec4 silk : source_color=vec4(1.,.7,.3,1.);
uniform float transparency=1.;
uniform float dimension_breath=0.;
void vertex(){VERTEX.y+=sin(UV.y*18.+TIME*1.8+UV.x*8.)*(.024+.018*dimension_breath)*sin(UV.x*3.14159);}
void fragment(){
 float warp_phase=UV.x*150.+sin(UV.y*3.)*.8;
 float weft_phase=UV.y*95.+TIME*2.;
 float warp=mix(pow(.5+.5*cos(warp_phase),5.),.24,smoothstep(.32,2.0,fwidth(warp_phase)));
 float weft=mix(pow(.5+.5*cos(weft_phase),4.),.27,smoothstep(.32,2.0,fwidth(weft_phase)));
 float border=1.-smoothstep(.025,.065,min(UV.x,1.-UV.x));
 float petal=pow(abs(sin(UV.y*16.)*sin(UV.x*12.56)),8.);
 float stitching=min(1.,warp*.37+weft*.18+border*.8+petal*.32);
 vec3 dye=silk.rgb*(.57+.47*weft)+vec3(.75,.49,.17)*stitching;
 ALBEDO=dye;ROUGHNESS=.48;METALLIC=.13;EMISSION=silk.rgb*(.09+warp*.14+border*.35);
 ALPHA=transparency>0.95 ? 1.0 : transparency*(.62+.38*warp);
}"""
 var m:=ShaderMaterial.new();m.shader=shader;m.set_shader_parameter("silk",tint);m.set_shader_parameter("transparency",alpha);return m

func _mesh(parent:Node3D,mesh:Mesh,p:Vector3,m:Material)->MeshInstance3D:
 var n:=MeshInstance3D.new();n.mesh=mesh;n.material_override=m;parent.add_child(n);n.position=p;return n
func _node(parent:Node3D,p:Vector3,n:String)->Node3D:
 var a:=Node3D.new();a.name=n;parent.add_child(a);a.position=p;return a
func _shape(parent:CollisionObject3D,shape:Shape3D,p:Vector3)->CollisionShape3D:
 var a:=CollisionShape3D.new();a.shape=shape;parent.add_child(a);a.position=p;return a
func _box(parent:Node3D,p:Vector3,size:Vector3,m:Material,solid:bool=false)->MeshInstance3D:
 var b:=BoxMesh.new();b.size=size;var v:=_mesh(parent,b,p,m)
 if solid:
  var o:=StaticBody3D.new();o.collision_layer=1;o.collision_mask=0;parent.add_child(o);o.position=p
  var q:=BoxShape3D.new();q.size=size;_shape(o,q,Vector3.ZERO)
 return v
func _cyl(parent:Node3D,p:Vector3,r0:float,r1:float,h:float,m:Material,sides:int=28)->MeshInstance3D:
 var c:=CylinderMesh.new();c.top_radius=r0;c.bottom_radius=r1;c.height=h;c.radial_segments=sides;c.rings=1;return _mesh(parent,c,p,m)
func _sphere(parent:Node3D,p:Vector3,sc:Vector3,m:Material)->MeshInstance3D:
 var c:=SphereMesh.new();c.radius=.5;c.height=1.;c.radial_segments=24;c.rings=14;var v:=_mesh(parent,c,p,m);v.scale=sc;return v
func _torus(parent:Node3D,p:Vector3,r:float,th:float,m:Material)->MeshInstance3D:
 var c:=TorusMesh.new();c.inner_radius=maxf(.01,r-th);c.outer_radius=r+th;c.rings=40;c.ring_segments=12;return _mesh(parent,c,p,m)
func _link(parent:Node3D,a:Vector3,b:Vector3,r:float,m:Material)->MeshInstance3D:
 var d:=b-a;var c:=_cyl(parent,(a+b)*.5,r,r,d.length(),m,12);c.basis=Basis(Quaternion(Vector3.UP,d.normalized()));return c
func _bar(parent:Node3D,a:Vector3,b:Vector3,w:float,m:Material)->MeshInstance3D:
 var d:=b-a;var c:=_box(parent,(a+b)*.5,Vector3(w,d.length(),w),m);c.basis=Basis(Quaternion(Vector3.UP,d.normalized()));return c
func _light(parent:Node3D,p:Vector3,tint:Color,power:float,r:float)->void:
 var l:=OmniLight3D.new();l.light_color=tint;l.light_energy=power;l.omni_range=r;l.shadow_enabled=false;parent.add_child(l);l.position=p
func _sign(parent:Node3D,p:Vector3,s:String,w:float=.38)->void:
 var l:=Label3D.new();l.text=s;l.font_size=42;l.pixel_size=.0032*w/.38;l.outline_size=7;l.modulate=Color("#f9db9d");l.outline_modulate=Color("#291b17");l.billboard=BaseMaterial3D.BILLBOARD_ENABLED;parent.add_child(l);l.position=p

func _borrow(parent:Node3D,packed:PackedScene,center:Vector3,size:Vector3,yaw:float=0.)->Node3D:
 var holder:=_node(parent,center,"BorrowedOriginal")
 var n:=packed.instantiate() as Node3D;holder.add_child(n)
 var bounds:=AABB();var started:=false
 for inst:MeshInstance3D in n.find_children("*","MeshInstance3D",true,false):
  if inst.mesh==null:continue
  var x:=holder.global_transform.affine_inverse()*inst.global_transform
  var b:=x*inst.mesh.get_aabb()
  if not started:bounds=b;started=true
  else:bounds=bounds.merge(b)
 if started:
  n.scale=size/Vector3(maxf(.01,bounds.size.x),maxf(.01,bounds.size.y),maxf(.01,bounds.size.z));n.position=-bounds.get_center()*n.scale
 holder.rotation.y=yaw;return holder

func _rock_mesh(parent:Node3D,mesh:Mesh,p:Vector3,sz:Vector3,yaw:float)->void:
 var inst:=_mesh(parent,mesh,Vector3.ZERO,_mat.rock);var a:=mesh.get_aabb();inst.scale=sz/Vector3(maxf(.01,a.size.x),maxf(.01,a.size.y),maxf(.01,a.size.z));inst.rotation.y=yaw;inst.position=p-inst.basis*a.get_center()

func _pack_piece(parent:Node3D,piece:String,center:Vector3,size:Vector3,yaw:float=0.,full_detail:bool=false)->Node3D:
 var native:PackedScene=load(PACK_ROOT+piece+("" if full_detail else "_runtime")+".gltf")
 var placed:=_borrow(parent,native,center,size,yaw)
 placed.set_meta("original_pack_component",piece);placed.set_meta("complete_source_mesh",full_detail);_pack_pieces.append(placed)
 # Native donor UV/material remains untouched. Soft warm and purple lighting is
 # sourced from actual lamps, no procedural rock replacement or color fill.
 return placed

func _build_cavern()->void:
 var cav:=_node(self,Vector3.ZERO,"WeavingCavern")
 _cavern_wall(cav)
 # Full source-sculpt rock walls: exact UV-preserving original Snowbound
 # wall/stacks, staggered tangentially; far backing shell only prevents void.
 for i in range(15):
  var a:=float(i)*TAU/15.;var r:=35.2+1.8*sin(i*2.35);var yaw:=atan2(-cos(a),-sin(a))
  var source: String=["snow_curved_cliff","snow_crag_a","snow_crag_b"][i%3]
  _pack_piece(cav,source,Vector3(cos(a)*r,2.4+2.0*sin(i*1.4),sin(a)*r),Vector3(17.+2.2*sin(i),15.8+4.1*cos(i*1.7),13.),yaw)
  # Wall brackets physically attach small lamps to rock; localized practical
  # spots graze the authentic textured cliff face, not a broad flood.
  if i%2==0:
   var anchor:=Vector3(cos(a)*(r-4.1),5.9+2.3*sin(i),sin(a)*(r-4.1))
   var mouth:=Vector3(cos(a)*(r-7.1),anchor.y-.25,sin(a)*(r-7.1))
   _bar(cav,anchor+Vector3.UP*.85,mouth+Vector3.UP*.6,.13,_mat.darkwood)
   _link(cav,mouth+Vector3.UP*.6,mouth+Vector3.UP*.2,.025,_mat.rope)
   _lantern(cav,mouth,0 if i%4==0 else 2)
   var tint:=Color("#e9b66e") if i%4==0 else Color("#b18abc")
   _spot(cav,mouth,anchor+Vector3.UP*1.7,tint,6.5,11.,48.)
 for i in range(6):
  var a:=float(i)*TAU/6.+.22;var r:=27.5+2.2*cos(i*1.3);var yaw:=atan2(-cos(a),-sin(a))
  _pack_piece(cav,"bee_honey_overhang",Vector3(cos(a)*r,15.2+2.6*sin(i),sin(a)*r),Vector3(13.7,7.5+1.8*cos(i),11.8),yaw)
 # Craggy vaulted ceiling, open central skylight in actual geometry.
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for ring in range(7):
  var rr:=lerpf(40.,3.8,float(ring)/7.);var rr2:=lerpf(40.,3.8,float(ring+1)/7.)
  for i in range(48):
   var a:=float(i)*TAU/48.;var b:=float(i+1)*TAU/48.
   var p:=_vault_point(rr,ring,a);var q:=_vault_point(rr,ring,b);var r:=_vault_point(rr2,ring+1,b);var t:=_vault_point(rr2,ring+1,a)
   for v:Vector3 in [p,q,r,p,r,t]:st.set_uv(Vector2(v.x,v.z)*.14);st.add_vertex(v)
 st.generate_normals();var mat:StandardMaterial3D=_mat.rock.duplicate();mat.cull_mode=BaseMaterial3D.CULL_DISABLED;_mesh(cav,st.commit(),Vector3.ZERO,mat)
 # Replace the former decorative flat amber strip with the exact native
 # honey optical material on a rounded, irregular deep rock basin.
 _build_honey_basin(cav)
 _build_purple_swirl(cav)
 # Additional irregular rock insets below distant architecture.
 for i in range(9):
  var a:=float(i)*TAU/9.+.08;var r:=29.+2.4*sin(i*1.7)
  var source:String=["snow_crag_b","snow_curved_cliff","snow_crag_a"][i%3]
  _pack_piece(cav,source,Vector3(cos(a)*r,-2.8+2.6*sin(i*1.8),sin(a)*r),Vector3(11.4+1.2*sin(i),10.2+2.1*cos(i),9.6),atan2(-cos(a),-sin(a)))
 # No overhead ambient flood: only nearby emissive loom, lantern and honey fixtures.
 for i in range(5):_light(self,SITE[i]+Vector3(0,-3,0),Color("#ecaa5d"),.42,6.)


func _basin_edge(angle:float,t:float)->Vector3:
 var reach:=37.+1.8*sin(angle*5.)+.78*cos(angle*11.)
 return Vector3(cos(angle)*reach*t,-8.0+.035*sin(angle*7.+t*5.)*t,sin(angle)*reach*t)

func _build_honey_basin(parent:Node3D)->void:
 var root:=_node(parent,Vector3.ZERO,"NativeHoneyBasin")
 # Solid-looking rock substrate sits underneath translucent syrup; visual only.
 var bed:=SphereMesh.new();bed.radius=.5;bed.height=1.;bed.radial_segments=56;bed.rings=20
 var floor_:=_mesh(root,bed,Vector3(0,-10.9,0),_mat.rock);floor_.scale=Vector3(78.,3.9,80.)
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 const N:=88
 for ring in range(1,21):
  var t0:=float(ring-1)/20.;var t1:=float(ring)/20.
  for j in range(N):
   var a:=float(j)*TAU/N;var b:=float(j+1)*TAU/N
   var p:=_basin_edge(a,t0);var q:=_basin_edge(a,t1);var r:=_basin_edge(b,t1);var t:=_basin_edge(b,t0)
   for row:Array in [[p,t0],[q,t1],[r,t1],[p,t0],[r,t1],[t,t0]]:
    var at:Vector3=row[0];var radial:float=row[1]
    st.set_uv(Vector2(at.x,at.z));st.set_normal(Vector3.UP)
    # Native honey pool vertex-color convention: green top clamp, blue
    # edge, alpha depth. Distinct true amber optical depth across basin.
    st.set_color(Color(0.,0.,smoothstep(.82,1.,radial),1.-radial*radial*.66));st.add_vertex(at)
 var paint:=ShaderMaterial.new();paint.resource_name="ExactClaudeHoneyLake";paint.shader=HONEY_POOL
 paint.set_shader_parameter("below",1.15);paint.set_shader_parameter("lake",1.0);paint.set_shader_parameter("comes",Vector2(.35,.94));_honey_visual_material=paint
 _mesh(root,st.commit(),Vector3.ZERO,paint)
 # Wide irregular rocky banks conceal the distant liquid edge instead of
 # a visible square plane. Actual original scan shapes, native PBR.
 for i:int in range(15):
  var a:=float(i)*TAU/15.;var p:=_basin_edge(a,.96)
  var src:String=["snow_curved_cliff","snow_crag_a","snow_crag_b"][i%3]
  _pack_piece(root,src,p+Vector3.UP*.6,Vector3(12.8+2.1*sin(i),4.4+1.4*cos(i),7.5),atan2(-cos(a),-sin(a)))
 # Two native honey optic ooze falls issue from real cliff ledges far
 # outside all playable paths. They meet the genuine honey basin.
 for d:Array in [[Vector3(-26,7,-17),Vector3(-24,-7.95,-15),Vector3(0.6,0,1.)],[Vector3(28,8.5,-12),Vector3(25,-7.95,-10),Vector3(-.8,0,.6)],[Vector3(-11,8.0,-30),Vector3(-10,-7.95,-27),Vector3(.2,0,1.)]]:
  _honey_cascade(root,d[0],d[1],d[2])
 for a:Vector3 in [Vector3(-19,-7.9,5),Vector3(17,-7.9,3),Vector3(9,-7.9,-17),Vector3(-10,-7.9,-18)]:
  _light(root,a,Color("#ffb14c"),3.5,15.)
 # Actual honey surface emits a soft golden halo toward nearby rock bases.
 for platform:Vector3 in SITE:
  _light(root,Vector3(platform.x,-7.65,platform.z+3.),Color("#e9aa5e"),4.2,13.)

func _honey_cascade(parent:Node3D,top:Vector3,bottom:Vector3,normal:Vector3)->void:
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);normal=normal.normalized();var side:=Vector3.UP.cross(normal).normalized();var h:=top.distance_to(bottom)
 for j in range(40):
  for i in range(13):
   var t0:=float(j)/40.;var t1:=float(j+1)/40.;var u0:=float(i)/13.;var u1:=float(i+1)/13.
   for row:Vector2 in [Vector2(u0,t0),Vector2(u1,t0),Vector2(u1,t1),Vector2(u0,t0),Vector2(u1,t1),Vector2(u0,t1)]:
    var u:=row.x*2.-1.;var t:=row.y
    var width:=2.1+.55*sin(t*PI)+.13*sin(t*8.)+1.7*pow(t,8.)
    var p:=top.lerp(bottom,t)+side*u*width+normal*(.10+.17*sqrt(maxf(0.,1.-u*u)))
    st.set_normal(normal);st.set_tangent(Plane(side,1.));st.set_uv(Vector2(u*width,t*h));st.set_uv2(Vector2(t,absf(u)));st.set_color(Color(1.,1.,1.,.9+.22*(1.-absf(u))));st.add_vertex(p)
 var m:=ShaderMaterial.new();m.shader=HONEY_OOZE;m.set_shader_parameter("speed",1.8);m.set_shader_parameter("fold",1.6);m.set_shader_parameter("drawn",.42);m.set_shader_parameter("broad",2.4);m.set_shader_parameter("dense",2.4);m.set_shader_parameter("backlit",.38);_honey_fall_paints.append(m)
 _mesh(parent,st.commit(),Vector3.ZERO,m)
 _light(parent,top.lerp(bottom,.55),Color("#e49141"),1.35,9.)

func _build_purple_swirl(parent:Node3D)->void:
 # Exact Claude SmokePlume material and billow atlas, with a new authored
 # dimensional arrangement: curled purple smoke below the walkable islands.
 var mat:=ShaderMaterial.new();mat.resource_name="NativePurpleSmokeSwirls";mat.shader=SMOKE_SHADER
 mat.set_shader_parameter("billow",BILLOW);mat.set_shader_parameter("wisp",1.10);mat.set_shader_parameter("self_light",.46);mat.set_shader_parameter("far_fade",Vector2(72.,88.))
 var quad:=QuadMesh.new();quad.size=Vector2.ONE;quad.material=mat
 var many:=MultiMesh.new();many.transform_format=MultiMesh.TRANSFORM_3D;many.use_colors=true;many.use_custom_data=true;many.mesh=quad;many.instance_count=66
 many.custom_aabb=AABB(Vector3(-38,-11,-38),Vector3(76,17,76))
 _purple_swirl=MultiMeshInstance3D.new();_purple_swirl.name="ExactBillowPurpleDimensionalSwirls";_purple_swirl.multimesh=many;_purple_swirl.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;parent.add_child(_purple_swirl)
 _update_purple_swirl()
 # Exact original native smoke physics for real distant warm purple plumes.
 # This uses an existing preset; only each instance's emitted tint changes.
 for p:Vector3 in [Vector3(-25,-6.9,-9),Vector3(27,-6.7,12),Vector3(9,-6.9,-27)]:
  var smoke:Node3D=SMOKE.new().build(p,"kiln")
  smoke.tint=Color("#8756b4");parent.add_child(smoke)

## Optional system-owned normalized inhale/lung phase. A local 4s inhale,
## 2s hold, 6s exhale fallback is used only without a shared phase driver.
## Changes only decorative shader params and smoke instancing, never collision.
func set_dungeon_breath(pressure:float,exhaling:float)->void:
 _breath_external=true;_breath_amount=clampf(pressure,0.,1.);_breath_exhaling=clampf(exhaling,0.,1.)
func clear_dungeon_breath_override()->void:
 _breath_external=false
func _update_visual_breath()->void:
 if is_instance_valid(_honey_visual_material):
  _honey_visual_material.set_shader_parameter("below",1.15+.12*_breath_amount)
 for paint:ShaderMaterial in _honey_fall_paints:
  paint.set_shader_parameter("dense",2.4+.18*_breath_amount)
 for i in range(4):
  _mat["silk_"+str(i)].set_shader_parameter("dimension_breath",_breath_amount)
  _mat["air_"+str(i)].set_shader_parameter("dimension_breath",_breath_amount)
 _mat["warp"].set_shader_parameter("dimension_breath",_breath_amount)

func _update_purple_swirl()->void:
 if not is_instance_valid(_purple_swirl):return
 var mm:=_purple_swirl.multimesh
 _purple_swirl_positions.resize(mm.instance_count)
 for i in range(mm.instance_count):
  var group:=int(float(i)/22.);var k:=float(i%22)/22.
  var phase:=k*TAU*1.37+_clock*.11*(1.0 if group%2==0 else -1.0)
  var mid:Vector3=[Vector3(-16,-5.1,-5),Vector3(13,-4.7,-10),Vector3(-3,-5.2,14)][group]
  var radius:=(2.7+6.0*k)*lerpf(1.,.84,_breath_amount)
  var flow:=_breath_exhaling*(1.-_breath_amount)*.55
  var p:=mid+Vector3(cos(phase)*(radius+flow),.52*sin(phase*1.7)+k*.75,sin(phase)*(radius+flow)*.64)
  var size:=1.13+1.55*k+.34*sin(float(i)*2.1)
  var fade:=sin(k*PI)*(.145+.045*_breath_amount)
  var b:=Basis(Vector3(size,.02,0),Vector3(0,.025,0),Vector3(.15,.08,.07))
  _purple_swirl_positions[i]=p
  mm.set_instance_transform(i,Transform3D(b,p))
  mm.set_instance_color(i,Color(.52+.14*sin(phase),.23,.77,fade))
  mm.set_instance_custom_data(i,Color(k*.72,float(i)*.17,phase*.3,.015))

func _build_distant_workshops()->void:
 # The playable route is unchanged. Distant ledges are true 3D architecture
 # nested into layered cavern walls with stone foundations, actual timber/
 # fabric material, light pools and supports. No collision or interactive nodes.
 var root:=_node(self,Vector3.ZERO,"LayeredDistantLoomSettlement")
 var locations:Array[Vector3]=[Vector3(-28,4.6,-6),Vector3(-23,7.5,-22),Vector3(-10,5.0,-32),Vector3(12,6.5,-31),Vector3(27,8.9,-17),Vector3(30,4.4,7)]
 for i in range(locations.size()):
  var at:=locations[i];var n:=_node(root,at,"DistantWorkshop_"+str(i));_scenery_workshops.append(n)
  n.rotation.y=atan2(-at.x,-at.z)
  # Rock-built balcony/pagoda modules are actual authored structures with
  # original carved timber and source masonry, not generic duplicate boxes.
  if i%2==0:
   _pack_piece(n,"cliff_rock_balcony",Vector3(0,0,-2.9),Vector3(10.6,9.7,9.8),0.,i==0)
  else:
   _pack_piece(n,"cliff_pagoda_rock",Vector3(0,1.2,-3.8),Vector3(11.6,9.4,9.3),0.)
  _pack_piece(n,"snow_curved_cliff",Vector3(0,-4.2,0),Vector3(12.8,6.5,10.5),0.)
  # A small actual loom annex on each ledge keeps the unique weaving theme.
  _box(n,Vector3(0,-.25,.55),Vector3(8.2,.5,4.9),_mat.stone)
  for x in [-2.8,2.8]:
   _box(n,Vector3(x,1.8,1.4),Vector3(.31,3.6,.31),_mat.wood)
   _box(n,Vector3(x,3.3,1.4),Vector3(.52,.19,.52),_mat.gold)
  _box(n,Vector3(0,3.57,1.4),Vector3(6.2,.28,.7),_mat.darkwood)
  for x in [-2.2,2.2]:_box(n,Vector3(x,1.50,0),Vector3(.28,2.85,.26),_mat.darkwood)
  _roller(n,Vector3(0,2.55,-.34),.24,3.9,i%4,.55)
  _roller(n,Vector3(0,1.18,.78),.31,3.9,i%4,-.8)
  _gear(n,Vector3(2.48,1.18,.78),.57,.24,i%4,.75,18)
  _ribbon(n,[Vector3(0,2.72,-.18),Vector3(0,2.0,.12),Vector3(0,1.3,1.04),Vector3(0,.34,1.48),Vector3(0,-2.4,2.4)],3.7,_mat["silk_"+str(i%4)],Vector3.RIGHT)
  for x in [-3.1,3.1]:_lantern(n,Vector3(x,2.62,1.75),i)
  for x in [-4.3,4.3]:
   _bar(n,Vector3(x,-.35,2.85),Vector3(x,-5.,-1.75),.38,_mat.darkwood)
  _light(n,Vector3(0,1.8,1.9),Color("#edb579"),2.3,8.)
  # Mounted loom lights graze original rock/stucco behind their annex.
  _spot(n,Vector3(-3.1,2.62,1.75),Vector3(-2.0,3.1,-3.5),Color("#ffce86"),5.8,9.,48.)
  _spot(n,Vector3(3.1,2.62,1.75),Vector3(2.0,2.0,-3.2),Color("#e4b7a5"),5.6,9.,48.)
 # Distant cloth links convey connected depth, with local lantern glow only.
 for i in range(locations.size()-1):
  var a:=locations[i]+Vector3.UP*3.9;var b:=locations[i+1]+Vector3.UP*3.9
  var dir:=(b-a).normalized();var width_axis:=Vector3.UP.cross(dir).normalized()
  _ribbon(root,[a,a.lerp(b,.30)+Vector3.DOWN*1.5,a.lerp(b,.60)+Vector3.DOWN*2.0,b],.54,_mat["air_"+str(i%4)],width_axis)

func _vault_point(r:float,ring:int,a:float)->Vector3:
 var u:=1.+.05*sin(a*9.+ring*.8)+.03*cos(a*14.-ring)
 return Vector3(cos(a)*r*u,13.0+float(ring)*2.0+1.8*sin(a*5.+ring*.7),sin(a)*r*u)

func _island(i:int)->void:
 var p:=SITE[i];var size:=SIZE[i];var n:=_node(self,p,"StoneWorkshop_"+str(i))
 # Uneven rocky mass under the genuine solid platform; visual-only donors below it.
 var source:String=["snow_crag_a","snow_crag_b","snow_curved_cliff"][i%3]
 _pack_piece(n,source,Vector3(0,-5.1,0),Vector3(size.x+1.6,9.,size.y+1.5),i*.82,true)
 if i==0 or i==2 or i==4:_pack_piece(n,"bee_honey_overhang",Vector3(0,-5.8,0),Vector3(size.x*.70,8.,size.y*.74),i*.39,i==2)
 _box(n,Vector3(0,-.33,0),Vector3(size.x,.66,size.y),_mat.stone,true)
 _box(n,Vector3(0,-.65,0),Vector3(size.x+.28,.20,size.y+.28),_mat.jade_dark)
 _box(n,Vector3(0,-.93,0),Vector3(size.x-.5,.35,size.y-.5),_mat.stone)
 # Worn stone slabs and inset brass corners, preserving flat walkable collision.
 for x in range(int(size.x/1.6)):
  for z in range(int(size.y/1.6)):
   var at:=Vector3(-size.x*.5+.86+float(x)*1.6,.01,-size.y*.5+.86+float(z)*1.6)
   var c:=_box(n,at,Vector3(1.54,.035,1.54),_mat.path if (x+z)%5==0 else _mat.stone)
   c.rotation.y=.012*sin(x+z*3)
 for corner:Vector2 in [Vector2(-1,-1),Vector2(-1,1),Vector2(1,1),Vector2(1,-1)]:
  var a:=Vector3(corner.x*(size.x*.5-.55),.0,corner.y*(size.y*.5-.55))
  # The lantern's solid pedestal must not pinch the adjacent diagonal
  # hinge landing. Move only these three visible rim fixtures with their
  # intact collision; width, rails, island floor and fall hazards stay authored.
  if i==1 and corner==Vector2(1,1):a.x-=1.60
  if i==3 and corner==Vector2(-1,-1):a.x+=1.55
  if i==4 and corner==Vector2(1,1):a.x-=1.60
  _box(n,a+Vector3(0,.15,0),Vector3(.75,.3,.75),_mat.jade_dark,true)
  _box(n,a+Vector3(0,.38,0),Vector3(.42,.55,.42),_mat.stone)
  _box(n,a+Vector3(0,.69,0),Vector3(.51,.13,.51),_mat.gold)
  _lantern(n,a+Vector3(0,1.13,0),i)
 # Carved retaining panels are the original builder kit at every island.
 for x in [-1,1]:
  _borrow(n,WALL,Vector3(float(x)*(size.x*.5-.15),-1.2,0),Vector3(.48,1.65,size.y*.65),PI*.5)
 for z in [-1,1]:
  _borrow(n,BASE,Vector3(0,-1.18,float(z)*(size.y*.5-.10)),Vector3(size.x*.75,1.2,.5))
 _sign(n,Vector3(0,2.05,3.0),["THREAD GATE","JADE WORKSHOP","THE MAIDEN'S LOOM","SELVEDGE GALLERY","THE SHUTTLE ALTAR"][i],.45)

func _lantern(parent:Node3D,p:Vector3,index:int)->void:
 var m:StandardMaterial3D=[_mat.lantern_gold,_mat.lantern_red,_mat.lantern_violet][index%3]
 _sphere(parent,p,Vector3(.53,.65,.53),m)
 for i in range(8):
  var a:=float(i)*TAU/8.;_link(parent,p+Vector3(cos(a)*.11,-.30,sin(a)*.11),p+Vector3(cos(a)*.25,0,sin(a)*.25),.012,_mat.bronze)
  _link(parent,p+Vector3(cos(a)*.25,0,sin(a)*.25),p+Vector3(cos(a)*.11,.30,sin(a)*.11),.012,_mat.bronze)
 for y in [-.15,0.,.15]:
  var rr:=.245*sqrt(maxf(.15,1.-pow(float(y)/.34,2.)))
  _torus(parent,p+Vector3.UP*float(y),rr,.012,_mat.bronze)
 _cyl(parent,p+Vector3.UP*.32,.16,.16,.08,_mat.blackmetal)
 _cyl(parent,p-Vector3.UP*.34,.13,.13,.08,_mat.gold)
 _link(parent,p-Vector3.UP*.37,p-Vector3.UP*.58,.023,_mat.rope)
 _light(parent,p,m.albedo_color,2.6,8.5)
 _source_halo(parent,p,m.albedo_color,1.15,.14)

func _gear(parent:Node3D,p:Vector3,r:float,width:float,index:int,dir:float,teeth:int)->Node3D:
 var rot:=_node(parent,p,"DriveWheel")
 rot.set_meta("drive",dir);_gear_drives[index].append(rot)
 var disk:=_cyl(rot,Vector3.ZERO,r*.22,r*.22,width*1.25,_mat.bronze);disk.rotation.z=PI*.5
 var rim:=_torus(rot,Vector3.ZERO,r*.76,r*.095,_mat.wood);rim.rotation.z=PI*.5
 for k in range(8):
  var a:=float(k)*TAU/8.;_bar(rot,Vector3(0,cos(a)*r*.22,sin(a)*r*.22),Vector3(0,cos(a)*r*.77,sin(a)*r*.77),r*.105,_mat.endgrain)
 for k in range(teeth):
  var a:=float(k)*TAU/float(teeth);var tooth:=_box(rot,Vector3(0,cos(a)*r*.88,sin(a)*r*.88),Vector3(width,r*.25,r*.14),_mat.wood)
  tooth.rotation.x=a
 for side in [-1,1]:
  var ring:=_torus(rot,Vector3(float(side)*width*.44,0,0),r*.80,r*.025,_mat.gold);ring.rotation.z=PI*.5
 return rot

func _roller(parent:Node3D,p:Vector3,r:float,w:float,index:int,dir:float)->Node3D:
 var rot:=_node(parent,p,"ThreadRoller");rot.set_meta("drive",dir);_gear_drives[index].append(rot)
 var v:=_cyl(rot,Vector3.ZERO,r,r,w,_mat.endgrain);v.rotation.z=PI*.5
 for j in range(11):
  var ring:=_torus(rot,Vector3(-w*.5+float(j)*w/10.,0,0),r,.018,_mat.gold);ring.rotation.z=PI*.5
 for x in [-1,1]:
  var end:=_cyl(rot,Vector3(float(x)*(w*.5+.05),0,0),r*1.14,r*1.14,.13,_mat.bronze);end.rotation.z=PI*.5
 return rot

func _build_loom(p:Vector3,sc:float,index:int,hero:bool)->void:
 var n:=_node(self,p,"MonumentalLoom" if hero else "AuxiliaryLoom_"+str(index));n.scale=Vector3.ONE*sc
 # Solid base stays out of the route corridor; actual geometry, not an image.
 _box(n,Vector3(0,.19,0),Vector3(5.4,.38,4.3),_mat.darkwood,true)
 for x in [-1,1]:
  for z in [-1,1]:
   var a:=Vector3(float(x)*2.22,0,float(z)*1.49)
   _box(n,a+Vector3(0,2.72,0),Vector3(.47,5.25,.47),_mat.wood,true)
   _box(n,a+Vector3(0,.37,0),Vector3(.70,.68,.70),_mat.stone)
   for y in [1.1,4.75]:
    _box(n,a+Vector3(0,y,0),Vector3(.61,.13,.61),_mat.gold)
   _bar(n,a+Vector3(0,1.0,0),Vector3(float(x)*1.30,2.15,float(z)*1.49),.23,_mat.darkwood)
 for y in [.65,4.95,5.4]:
  for z in [-1,1]:_box(n,Vector3(0,y,float(z)*1.49),Vector3(5.1,.30,.43),_mat.wood)
 for x in [-1,1]:
  _box(n,Vector3(float(x)*2.22,4.95,0),Vector3(.4,.28,3.28),_mat.darkwood)
  _box(n,Vector3(float(x)*2.2,2.50,0),Vector3(.35,.2,3.15),_mat.darkwood)
 # Parallel roller axes and exposed counterweights. Gears actually turn.
 _roller(n,Vector3(0,4.15,-.92),.39,3.65,index,1.)
 _roller(n,Vector3(0,2.88,.22),.24,3.65,index,-1.6)
 _roller(n,Vector3(0,1.54,1.24),.47,3.65,index,1.2)
 _roller(n,Vector3(0,.82,1.70),.31,3.65,index,-1.8)
 for side in [-1,1]:
  _gear(n,Vector3(float(side)*2.55,1.55,1.21),1.04,.31,index,float(side),24)
  _gear(n,Vector3(float(side)*2.55,3.45,-.38),.69,.28,index,-float(side)*1.4,18)
  _link(n,Vector3(float(side)*2.8,1.55,1.21),Vector3(float(side)*2.8,3.45,-.38),.035,_mat.rope)
  # Brass flyweight + bent crank.
  _link(n,Vector3(float(side)*2.68,1.55,1.21),Vector3(float(side)*3.02,1.55,1.21),.08,_mat.bronze)
  _link(n,Vector3(float(side)*3.02,1.55,1.21),Vector3(float(side)*3.02,1.95,1.43),.065,_mat.bronze)
  _link(n,Vector3(float(side)*3.02,1.95,1.43),Vector3(float(side)*3.38,1.95,1.43),.09,_mat.endgrain)
 # Three loom heddle frame rails and authentic fine visible parallel warp cords.
 for y in [3.68,3.26,2.48]:
  _box(n,Vector3(0,y,.13),Vector3(3.8,.12,.15),_mat.bronze)
 for i in range(48):
  var x:=-1.76+float(i)*3.52/47.
  _link(n,Vector3(x,4.15,-.58),Vector3(x,3.26,.26),.012,_mat.gold if hero else _mat["signal_"+str(index)])
  _link(n,Vector3(x,3.26,.26),Vector3(x,1.64,1.34),.012,_mat.gold if hero else _mat["signal_"+str(index)])
 _ribbon(n,[Vector3(0,4.40,-.62),Vector3(0,3.4,-.05),Vector3(0,2.88,.48),Vector3(0,1.73,1.52),Vector3(0,.80,2.04),Vector3(0,.35,2.5)],3.5,_mat["silk_0"] if hero else _mat["silk_"+str(index)],Vector3.RIGHT)
 # Decorative doorboard / gilded loom maker's lattice and a roof that
 # references Chinese timber joinery rather than a generic industrial rig.
 _box(n,Vector3(0,5.7,-.72),Vector3(4.7,.55,.32),_mat.darkwood)
 _box(n,Vector3(0,5.7,-.52),Vector3(4.15,.32,.10),_mat.jade_dark)
 for x in [-1.75,-.9,0,.9,1.75]:
  var m:=_torus(n,Vector3(x,5.7,-.44),.15,.028,_mat.gold);m.rotation.x=PI*.5
 _roof(n,Vector3(0,5.95,-.4),5.95,4.25,.78)
 if hero:
  _ribbon(n,[Vector3(0,3.6,-1.35),Vector3(0,1.35,-2.1),Vector3(0,.12,-3.05),Vector3(0,-1.1,-3.4),Vector3(0,-4.0,-3.8)],3.2,_mat["silk_0"],Vector3.RIGHT)
  _ornament_panel(n,Vector3(0,5.70,1.33),4.4,.58)
  _dust(n,Vector3(0,1.5,2.7),Vector3(2.4,1.7,1.0),46)
  _box(n,Vector3(0,6.53,-.54),Vector3(4.15,1.08,2.75),_mat.wood)
  for x in [-1.47,-.49,.49,1.47]:
   _box(n,Vector3(x,6.55,.88),Vector3(.67,.62,.08),_mat.jade_dark)
   for k in [-1,0,1]:_box(n,Vector3(x+float(k)*.17,6.55,.94),Vector3(.034,.63,.06),_mat.gold)
  _roof(n,Vector3(0,7.18,-.43),5.1,3.45,.8)
  _roof(n,Vector3(0,8.50,-.42),3.85,2.65,.65)
  for x in [-1,1]:
   _lantern(n,Vector3(float(x)*2.6,5.43,1.28),1)
   _spot(n,Vector3(float(x)*2.6,5.33,1.28),Vector3(float(x)*.7,1.8,1.8),Color("#ffc690"),3.4,9.,55.)
 # Two locally mounted lanterns illuminate the loom face and the moving cord.
 for side_:int in [-1,1]:
  _lantern(n,Vector3(side_*2.5,3.30,1.65),0)
  _spot(n,Vector3(side_*2.5,3.26,1.85),Vector3(side_*.6,1.2,1.2),Color("#ffc690"),5.0,6.,58.)
 _light(n,Vector3(0,2.6,2.5),TINT[index],2.4,7.5)

func _roof(parent:Node3D,p:Vector3,width:float,depth:float,rise:float)->void:
 var n:=_node(parent,p,"SweptTileRoof")
 # Build curved roof panels and individual glazed tile ribs. Ridge runs x axis.
 for side in [-1,1]:
  var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
  for ix in range(28):
   for iz in range(8):
    var a:=_roof_p(width,depth,rise,side,float(ix)/28.,float(iz)/8.)
    var b:=_roof_p(width,depth,rise,side,float(ix+1)/28.,float(iz)/8.)
    var c:=_roof_p(width,depth,rise,side,float(ix+1)/28.,float(iz+1)/8.)
    var d:=_roof_p(width,depth,rise,side,float(ix)/28.,float(iz+1)/8.)
    for v:Vector3 in [a,b,c,a,c,d]:st.set_uv(Vector2(v.x,v.z));st.add_vertex(v)
  st.generate_normals();var mat:StandardMaterial3D=_mat.ceramic.duplicate();mat.cull_mode=BaseMaterial3D.CULL_DISABLED;_mesh(n,st.commit(),Vector3.ZERO,mat)
  for ix in range(30):
   var u:=float(ix)/29.
   for iz in range(5):
    var a:=_roof_p(width,depth,rise,side,u,float(iz)/5.)+Vector3.UP*.04
    var b:=_roof_p(width,depth,rise,side,u,float(iz+1)/5.)+Vector3.UP*.04
    _link(n,a,b,.045,_mat.ceramic)
  for j in range(16):
   var a:=_roof_p(width,depth,rise,side,float(j)/16.,1.);var b:=_roof_p(width,depth,rise,side,float(j+1)/16.,1.)
   _link(n,a,b,.075,_mat.gold)
 _link(n,Vector3(-width*.50,rise,0),Vector3(width*.50,rise,0),.09,_mat.ceramic)
 for sign_ in [-1,1]:_link(n,Vector3(float(sign_)*width*.5,rise,0),Vector3(float(sign_)*(width*.5+.16),rise+.34,0),.075,_mat.gold)

func _roof_p(w:float,d:float,r:float,side:int,u:float,v:float)->Vector3:
 var x:=(u-.5)*w;var up:=r*(1.-v)+r*.20*sin(v*PI)+r*.37*pow(absf(u-.5)*2.,5.)*v
 return Vector3(x,up,float(side)*d*.5*v)

func _landing_lantern(parent:Node3D,p:Vector3,index:int)->void:
 var post:=_node(parent,p,"LocalLandingLantern");post.set_meta("weaver_landing_lantern",true)
 _cyl(post,Vector3(0,.11,0),.23,.29,.22,_mat.stone,16)
 _cyl(post,Vector3(0,.8,0),.085,.12,1.4,_mat.darkwood,12)
 _box(post,Vector3(0,1.44,0),Vector3(.48,.11,.48),_mat.bronze)
 _box(post,Vector3(0,1.72,0),Vector3(.35,.46,.35),_mat.lantern_gold)
 for x in [-1,1]:
  for z in [-1,1]:_box(post,Vector3(x*.21,1.72,z*.21),Vector3(.04,.52,.04),_mat.darkwood)
 _box(post,Vector3(0,2.,0),Vector3(.57,.12,.57),_mat.ceramic)
 var roof:=_cyl(post,Vector3(0,2.15,0),.14,.42,.22,_mat.ceramic,4);roof.rotation.y=PI*.25
 _cyl(post,Vector3(0,2.31,0),.06,.10,.12,_mat.gold,12)
 _light(post,Vector3(0,1.72,.04),Color("#ffd099"),4.0,7.5)
 _source_halo(post,Vector3(0,1.72,.04),Color("#ffd099"),.95,.14)
 _light(post,Vector3(0,1.37,.06),TINT[index],.45,3.3)

func _bridge(i:int)->void:
 var a:=START[i];var b:=FINISH[i];var d:=b-a;var flat:=Vector3(d.x,0,d.z)
 var len_:float=d.length()+.38;var yaw:=atan2(flat.x,flat.z)
 var pivot:=_node(self,a,"BridgeAnchor_"+str(i));pivot.rotation.y=yaw
 var perp:=Vector3.UP.cross(flat.normalized())
 for sign_:int in [-1,1]:
  _landing_lantern(self,a+perp*(1.78*sign_)-flat.normalized()*.35,i)
  _landing_lantern(self,b+perp*(1.78*sign_)+flat.normalized()*.35,i)
 _pitch.append(-atan2(d.y,flat.length()))
 var hinge:=AnimatableBody3D.new();hinge.name="CounterweightedBridge_"+str(i);hinge.sync_to_physics=true;hinge.collision_layer=1;hinge.collision_mask=0;pivot.add_child(hinge)
 _bridges.append(hinge);hinge.rotation.x=-PI*.48
 var ground:=BoxShape3D.new();ground.size=Vector3(2.55,.23,len_);_shape(hinge,ground,Vector3(0,-.10,len_*.5-.18))
 var count:=int(ceil(len_/.37))
 for j in range(count):
  var z:=-.18+(float(j)+.5)*len_/float(count)
  _box(hinge,Vector3(0,-.015,z),Vector3(2.55,.18,len_/float(count)-.025),_mat.wood)
  for x in [-1,1]:_cyl(hinge,Vector3(float(x)*1.08,.085,z),.033,.033,.026,_mat.bronze,10)
 for sign_ in [-1,1]:
  var x:=float(sign_)*1.18
  _box(hinge,Vector3(x,-.21,len_*.5-.18),Vector3(.18,.24,len_),_mat.darkwood)
  var rail:=BoxShape3D.new();rail.size=Vector3(.12,.95,maxf(.3,len_-.78));_shape(hinge,rail,Vector3(x,.48,len_*.5-.18))
  for j in range(1,int(ceil(len_/1.3))):
   var z:=float(j)*len_/float(ceil(len_/1.3))-.18
   _box(hinge,Vector3(x,.46,z),Vector3(.13,.98,.13),_mat.darkwood)
   _cyl(hinge,Vector3(x,.99,z),.105,.105,.10,_mat.gold)
  _link(hinge,Vector3(x,.87,-.18),Vector3(x,.87,len_-.18),.037,_mat.rope)
  _link(hinge,Vector3(x,.36,-.18),Vector3(x,.36,len_-.18),.026,_mat.rope)
  for j in range(int(ceil(len_/1.5))):
   var z0:=float(j)*len_/float(ceil(len_/1.5))-.18;var z1:=float(j+1)*len_/float(ceil(len_/1.5))-.18
   _link(hinge,Vector3(x,.35,z0),Vector3(x,.78,z1),.020,_mat.rope)
  # Brass eyelet and bearing on hinge pivot, physically fixed to source island.
  var ring:=_torus(pivot,Vector3(float(sign_)*1.35,0,0),.30,.065,_mat.gold);ring.rotation.z=PI*.5
  _cyl(pivot,Vector3(float(sign_)*1.52,-.05,0),.23,.30,.32,_mat.stone)
 # Midspan rope lanterns are attached to hinge rails, light moves with the deck.
 for side_:int in [-1,1]:
  var lamp:=Vector3(side_*1.32,1.14,len_*.53)
  _cyl(hinge,lamp-Vector3.UP*.15,.13,.15,.10,_mat.bronze,12)
  _sphere(hinge,lamp,Vector3(.23,.28,.23),_mat.lantern_gold)
  _cyl(hinge,lamp+Vector3.UP*.16,.12,.17,.09,_mat.darkwood,12)
  _light(hinge,lamp,Color("#ffd19a"),2.3,4.)
  _source_halo(hinge,lamp,Color("#ffd19a"),.72,.13)
 # Real visible silk runner along the deck, no fake collision; wood is solid.
 _ribbon(hinge,[Vector3(0,.095,-.16),Vector3(0,.095,len_*.45),Vector3(0,.095,len_-.18)],1.10,_mat["silk_"+str(i)],Vector3.RIGHT)

func _selector(i:int)->void:
 var p:=LEVER_POS[i];var n:=_node(self,p,"StrandSelector_"+str(i));_hubs.append(n)
 _box(n,Vector3(0,.12,0),Vector3(1.15,.24,1.0),_mat.jade_dark,true)
 _box(n,Vector3(0,.39,0),Vector3(.78,.35,.68),_mat.stone,true)
 _box(n,Vector3(0,.60,0),Vector3(.95,.12,.81),_mat.gold)
 # Visible rotating toothed ratchet, brass spool and physical lever detent.
 _gear(n,Vector3(.46,.77,0),.29,.12,i,2.2,12)
 _roller(n,Vector3(0,.76,-.2),.21,.68,i,-1.2)
 var lever:=_node(n,Vector3(0,.7,.12),"LeverPivot")
 _lever.append(lever)
 _link(lever,Vector3.ZERO,Vector3(0,.86,0),.075,_mat.bronze)
 _sphere(lever,Vector3(0,.95,0),Vector3(.29,.29,.29),_mat.jade)
 _torus(lever,Vector3(0,.90,0),.16,.027,_mat.gold)
 var receiver:=_sphere(n,Vector3(0,1.60,-.17),Vector3(.36,.36,.36),_mat.bronze);_receiver.append(receiver)
 _cyl(n,Vector3(0,1.35,-.17),.18,.19,.22,_mat.blackmetal)
 _sign(n,Vector3(0,2.02,0),TITLES[i]+" — PULL",.34)
 _sign(n,Vector3(0,1.47,.58),["I","II","III","IV"][i],.28)
 # The opposite endpoint has a genuine color-marked guide bracket.
 var target:=_node(self,FINISH[i]+Vector3.UP*.03,"ReceiverGuide_"+str(i))
 target.rotation.y=atan2((FINISH[i]-START[i]).x,(FINISH[i]-START[i]).z)
 for sign_ in [-1,1]:
  var x:=float(sign_)*1.48
  _cyl(target,Vector3(x,.39,0),.16,.22,.78,_mat.jade_dark)
  _torus(target,Vector3(x,.82,0),.18,.045,_mat["signal_"+str(i)])
  _sphere(target,Vector3(x,.92,0),Vector3(.21,.21,.21),_mat["signal_"+str(i)])

func _ribbon(parent:Node3D,pts:Array,width:float,mat:Material,axis:Vector3=Vector3.RIGHT)->MeshInstance3D:
 # Piecewise smooth Catmull-Rom cloth sheet with real UVs/normal surface.
 var geom:=SurfaceTool.new();geom.begin(Mesh.PRIMITIVE_TRIANGLES)
 var steps:=maxi(20,(pts.size()-1)*16)
 for i in range(steps):
  var t:=float(i)/float(steps);var u:=float(i+1)/float(steps)
  var c:=_curve(pts,t);var d:=_curve(pts,u)
  var sway0:=axis*width*.5;var sway1:=axis*width*.5
  for j in range(8):
   var l:=float(j)/8.;var r:=float(j+1)/8.
   var a:=c+sway0*(l*2.-1.);var b:=c+sway0*(r*2.-1.)
   var z:=d+sway1*(r*2.-1.);var y:=d+sway1*(l*2.-1.)
   for row:Array in [[a,Vector2(l,t)],[b,Vector2(r,t)],[z,Vector2(r,u)],[a,Vector2(l,t)],[z,Vector2(r,u)],[y,Vector2(l,u)]]:
    geom.set_uv(row[1]);geom.add_vertex(row[0])
 geom.generate_normals();return _mesh(parent,geom.commit(),Vector3.ZERO,mat)

func _curve(pts:Array,t:float)->Vector3:
 var v:=clampf(t,0.,1.)*float(pts.size()-1);var i:=mini(int(v),pts.size()-2);var f:=v-float(i)
 var a:Vector3=pts[maxi(i-1,0)];var b:Vector3=pts[i];var c:Vector3=pts[i+1];var d:Vector3=pts[mini(i+2,pts.size()-1)]
 return .5*((2.*b)+(-a+c)*f+(2.*a-5.*b+4.*c-d)*f*f+(-a+3.*b-3.*c+d)*f*f*f)

func _route_silk(i:int)->void:
 var live:=_node(self,Vector3.ZERO,"DirectedSilk_"+str(i));var idle:=_node(self,Vector3.ZERO,"SlackSilk_"+str(i));_routes.append(live);_idle_routes.append(idle)
 var a:=START[i];var b:=FINISH[i];var d:=b-a;var tangent:=Vector3(d.x,0,d.z).normalized();var axis:=Vector3.UP.cross(tangent)
 var h:=LEVER_POS[i]+Vector3.UP*1.9
 _ribbon(live,[h,h.lerp(a,.60)+Vector3.UP*2.5,a+Vector3.UP*2.9,a.lerp(b,.5)+Vector3.UP*2.0,b+Vector3.UP*.9],.42,_mat["air_"+str(i)],axis)
 # Slack strand falls into a catch spool well out of walk corridor.
 _ribbon(idle,[h,h+Vector3.UP*.7,a+Vector3.UP*2.9,a+Vector3.UP*1.2+tangent*.2,a+Vector3.DOWN*2.7+tangent*.5],.42,_mat["air_"+str(i)],axis)

func _build_overhead()->void:
 var n:=_node(self,Vector3.ZERO,"OverheadEnchantedWeave")
 # Great arching coloured silk swags and hanging loom threads between cliff temples.
 for i in range(9):
  var s:=float(i)
  var a:=Vector3(-22.+s*5.2,15.5+1.2*sin(s),-15.+float(i%3)*6.)
  var b:=Vector3(22.-s*4.9,15.+sin(s*1.6),16.-float(i%4)*5.)
  var mid:=a.lerp(b,.52)+Vector3.DOWN*(4.0+fmod(s,3.)*.82)
  var axis:=Vector3.RIGHT if i%2==0 else Vector3.FORWARD
  _ribbon(n,[a,a.lerp(mid,.5),mid,mid.lerp(b,.5),b],.68+float(i%3)*.26,_mat["air_"+str(i%4)],axis)
 # Fixed overhead galleries above walkway, with woven lantern rails and posts.
 for side:int in [-1,1]:
  var x:=float(side)*11.0
  var gal:=_node(n,Vector3(x,8.7,-6.5),"HighGallery")
  _box(gal,Vector3.ZERO,Vector3(11.5,.36,2.8),_mat.wood)
  for sig in [-1,1]:
   _box(gal,Vector3(0,-.32,float(sig)*1.15),Vector3(11.5,.35,.24),_mat.darkwood)
   _link(gal,Vector3(-5.7,.85,float(sig)*1.24),Vector3(5.7,.85,float(sig)*1.24),.055,_mat.rope)
   for j in range(9):
    var xx:=-5.3+float(j)*1.325;_box(gal,Vector3(xx,.48,float(sig)*1.24),Vector3(.13,.94,.13),_mat.darkwood)
  for j in range(9):
   var xx:=-5.2+float(j)*1.30;_box(gal,Vector3(xx,-.20,0),Vector3(.8,.20,2.8),_mat.wood)
   if j%2==0:_lantern(gal,Vector3(xx,-.7,1.2),j)
  _bar(gal,Vector3(float(side)*4.4,-3.8,0),Vector3(0,-.2,0),.36,_mat.darkwood)
  for dx in [-1.,1.]:
   for dz in [-1.,1.]:
    _box(gal,Vector3(float(side)*3.1+dx*1.7,1.5,dz*1.08),Vector3(.22,2.7,.22),_mat.wood)
    _box(gal,Vector3(float(side)*3.1+dx*1.7,2.64,dz*1.08),Vector3(.36,.15,.36),_mat.gold)
  _box(gal,Vector3(float(side)*3.1,2.72,0),Vector3(3.8,.20,2.45),_mat.darkwood)
  _roof(gal,Vector3(float(side)*3.1,2.8,0),4.5,3.25,.68)
  # Suspended gallery ties and bracing are physically anchored into outer cliff.
  _bar(gal,Vector3(float(side)*5.2,-4.3,0.4),Vector3(float(side)*1.3,-.15,0.4),.44,_mat.darkwood)
  _bar(gal,Vector3(float(side)*5.2,-4.3,-.9),Vector3(float(side)*1.3,-.15,-.9),.42,_mat.darkwood)
  # Actual timber tied into the cave wall, not a floating scenic balcony.
  for dz in [-.98,.98]:
   _bar(gal,Vector3(float(side)*5.1,-.16,dz),Vector3(float(side)*12.9,-.16,dz),.27,_mat.wood)
   _bar(gal,Vector3(float(side)*12.9,-5.2,dz),Vector3(float(side)*4.5,-.16,dz),.40,_mat.darkwood)
 # Connect the high galleries behind the loom through a genuine timber skywalk.
 var skywalk:=_node(n,Vector3(0,8.7,-8.1),"HighLoomCatwalk")
 for j in range(24):
  var x:=-5.75+float(j)*.50;var y:=-.35*sin(float(j)/23.*PI)
  _box(skywalk,Vector3(x,y,0),Vector3(.48,.19,2.25),_mat.wood)
 for side_:int in [-1,1]:
  for j in range(13):
   var x:=-5.8+float(j)*.97;var y:=-.35*sin(float(j)/12.*PI)
   _box(skywalk,Vector3(x,y+.47,float(side_)*1.0),Vector3(.12,.94,.12),_mat.darkwood)
   if j<12:
    var nx:=-5.8+float(j+1)*.97;var ny:=-.35*sin(float(j+1)/12.*PI)
    _link(skywalk,Vector3(x,y+.88,float(side_)*1.0),Vector3(nx,ny+.88,float(side_)*1.0),.042,_mat.rope)
    _link(skywalk,Vector3(x,y-.08,float(side_)*1.05),Vector3(nx,ny-.08,float(side_)*1.05),.055,_mat.rope)
 _dust(n,Vector3(0,7,-3),Vector3(8,5,7),76)
 # Prayer flags hang from real sagging ropes along both lower edges.
 for side:int in [-1,1]:
  var a:=Vector3(float(side)*18,8.,14.);var b:=Vector3(float(side)*20,10.,-16.)
  var prev:=a
  for j in range(19):
   var t:=float(j+1)/19.;var p:=a.lerp(b,t)+Vector3.DOWN*(1.6*sin(t*PI));_link(n,prev,p,.036,_mat.rope);prev=p
   if j%2==0:
    _box(n,p+Vector3.DOWN*.6,Vector3(.055,1.06,.58),_mat.paper)
    _box(n,p+Vector3.DOWN*.6+Vector3(float(-side)*.034,0,0),Vector3(.025,.70,.05),_mat.brick)
    _lantern(n,p+Vector3.DOWN*1.38,j)

func _build_shuttle()->void:
 var altar:=_node(self,Vector3(0,3,-17.1),"JadeShuttleAltar")
 _box(altar,Vector3(0,.14,0),Vector3(2.9,.28,1.85),_mat.stone,true)
 _box(altar,Vector3(0,.40,0),Vector3(2.6,.28,1.56),_mat.jade_dark,true)
 _box(altar,Vector3(0,.67,0),Vector3(2.35,.28,1.38),_mat.stone,true)
 _box(altar,Vector3(0,.85,0),Vector3(2.67,.13,1.65),_mat.jade_dark)
 for x in [-1,1]:
  for z in [-1,1]:_box(altar,Vector3(float(x)*1.10,.52,float(z)*.60),Vector3(.19,.50,.18),_mat.gold)
 # Raised spindle cradle, floating original-authored jade boat shuttle.
 _ornament_panel(altar,Vector3(0,.46,.81),2.4,.43)
 _ornament_panel(altar,Vector3(0,.46,-.81),2.4,.43)
 for sig in [-1,1]:
  var end_panel:=_node(altar,Vector3(float(sig)*1.34,.46,0),"CarvedJadeSide")
  end_panel.rotation.y=PI*.5
  _ornament_panel(end_panel,Vector3.ZERO,1.3,.38)
 _dust(altar,Vector3(0,1.6,0),Vector3(1.7,.8,.75),65)
 _cyl(altar,Vector3(0,1.04,0),.32,.46,.32,_mat.bronze)
 _shuttle=_node(altar,Vector3(0,1.61,0),"OrnateJadeShuttlePreview")
 _shuttle_home=_shuttle.position
 _shuttle.rotation.y=-.2
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 # Elongated lenticular open frame with authentic central spool pocket.
 for i in range(64):
  var u:=float(i)*TAU/64.;var v:=float(i+1)*TAU/64.
  var oa:=_shuttle_ring(u,1.,.00);var ob:=_shuttle_ring(v,1.,.00)
  var ia:=_shuttle_ring(u,.60,.075);var ib:=_shuttle_ring(v,.60,.075)
  var ba:=_shuttle_ring(u,.94,-.13);var bb:=_shuttle_ring(v,.94,-.13)
  for p:Vector3 in [oa,ob,ib,oa,ib,ia,ba,bb,ob,ba,ob,oa,ia,ib,bb,ia,bb,ba]:
   st.set_uv(Vector2(p.x*.5,p.z*.8));st.add_vertex(p)
 st.generate_normals();_mesh(_shuttle,st.commit(),Vector3.ZERO,_mat.jade_vein)
 for j in range(64):
  var a:=float(j)*TAU/64.;var b:=float(j+1)*TAU/64.
  _link(_shuttle,_shuttle_ring(a,1.,.022),_shuttle_ring(b,1.,.022),.025,_mat.gold)
  _link(_shuttle,_shuttle_ring(a,.61,.087),_shuttle_ring(b,.61,.087),.017,_mat.gold)
 # Actual spool axis and tightly wound thread rings set inside the open boat.
 var shaft:=_cyl(_shuttle,Vector3(0,.055,0),.12,.12,1.30,_mat.gold);shaft.rotation.z=PI*.5
 var spool:=_cyl(_shuttle,Vector3(0,.06,0),.215,.215,.99,_mat.warp);spool.rotation.z=PI*.5
 for k in range(28):
  var a:=-.48+float(k)*.96/27.;var ring:=_torus(_shuttle,Vector3(a,.06,0),.216,.012,_mat["signal_0"]);ring.rotation.z=PI*.5
 for sig in [-1,1]:
  var r:=_cyl(_shuttle,Vector3(float(sig)*.55,.06,0),.26,.26,.085,_mat.gold);r.rotation.z=PI*.5
  # Gilded stylized cloud scroll on each tip (authored, not a borrowed generic icon).
  for z in [-1,1]:
   var last:=Vector3(float(sig)*.78,.10,float(z)*.16)
   for k in range(17):
    var t:=float(k+1)/17.;var rad:=.20*(1.-t);var q:=Vector3(float(sig)*(.93+rad*cos(t*TAU*1.5)),.09,float(z)*(.12+rad*sin(t*TAU*1.5)))
    _link(_shuttle,last,q,.018,_mat.gold);last=q
 for sig in [-1,1]:
  for j in range(7):
   var x:=-.95+float(j)*.31;var z:=float(sig)*.40*sqrt(maxf(.05,1.-pow(x/1.52,2.)))
   var curl:=_torus(_shuttle,Vector3(x,.02,z),.068,.017,_mat.gold);curl.rotation.x=PI*.47
 _light(altar,Vector3(0,2.1,0),Color("#a0ffcf"),1.8,6.)
 _sign(altar,Vector3(0,2.65,0),"JADE SHUTTLE — WEAVE THE FOUR PATHS",.40)
 _ribbon(altar,[Vector3(0,1.6,0),Vector3(.37,1.16,.75),Vector3(.77,.70,.98),Vector3(1.45,.15,1.25),Vector3(2.4,.10,2.2)],.12,_mat["air_0"],Vector3.RIGHT)

func _shuttle_ring(a:float,sc:float,h:float)->Vector3:
 return Vector3(cos(a)*1.52*sc,h+.055*cos(a)*cos(a),sin(a)*.47*pow(maxf(.0,absf(sin(a))),.50)*sc)

func _spot(parent:Node3D,p:Vector3,t:Vector3,c:Color,energy:float,r:float,angle:float)->void:
 var l:=SpotLight3D.new();l.light_color=c;l.light_energy=energy;l.spot_range=r;l.spot_angle=angle;l.shadow_enabled=false;parent.add_child(l);l.position=p;l.look_at(parent.to_global(t))
func _stalactite(parent:Node3D,p:Vector3,r:float,h:float)->void:
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for j in range(7):
  for k in range(11):
   var a:=float(k)*TAU/11.;var b:=float(k+1)*TAU/11.
   var p0:=_stal_point(r,h,float(j)/7.,a);var p1:=_stal_point(r,h,float(j)/7.,b);var p2:=_stal_point(r,h,float(j+1)/7.,b);var p3:=_stal_point(r,h,float(j+1)/7.,a)
   for q:Vector3 in [p0,p1,p2,p0,p2,p3]:st.set_uv(Vector2(q.x+q.z,q.y)*.3);st.add_vertex(q)
 st.generate_normals();_mesh(parent,st.commit(),p,_mat.rock)
func _stal_point(r:float,h:float,t:float,a:float)->Vector3:
 var shape:=r*pow(maxf(.012,1.-t),.82)*(1.+.18*sin(a*3.+t*6.)+.11*cos(a*5.-t*3.))
 return Vector3(cos(a)*shape+.15*sin(t*4.),-h*t,sin(a)*shape)

func _cavern_wall(parent:Node3D)->void:
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for j in range(9):
  for k in range(92):
   var a:=float(k)*TAU/92.;var b:=float(k+1)*TAU/92.
   var p:=_wall_point(a,j);var q:=_wall_point(b,j);var r:=_wall_point(b,j+1);var t:=_wall_point(a,j+1)
   for v:Vector3 in [p,q,r,p,r,t]:st.set_uv(Vector2(v.x+v.z,v.y)*.18);st.add_vertex(v)
 st.generate_normals();var mat:StandardMaterial3D=_mat.rock.duplicate();mat.cull_mode=BaseMaterial3D.CULL_DISABLED;_mesh(parent,st.commit(),Vector3.ZERO,mat)
func _wall_point(a:float,j:int)->Vector3:
 var r:=40.+3.2*sin(a*5.+float(j)*.8)+1.4*cos(a*13.-float(j)*.57)
 return Vector3(cos(a)*r,-11.+float(j)*3.45+1.3*sin(a*8.+float(j)),sin(a)*r)

func _ornament_panel(parent:Node3D,p:Vector3,w:float,h:float)->void:
 _box(parent,p,Vector3(w,h,.045),_mat.jade_dark)
 for y in [-1,1]:_bar(parent,p+Vector3(-w*.48,float(y)*h*.43,.04),p+Vector3(w*.48,float(y)*h*.43,.04),.026,_mat.gold)
 for s in [-1,1]:_bar(parent,p+Vector3(float(s)*w*.48,-h*.43,.04),p+Vector3(float(s)*w*.48,h*.43,.04),.026,_mat.gold)
 var count:=maxi(2,int(w/(h*.75)))
 for i in range(count):
  var c:=p+Vector3(-w*.43+float(i)*w*.86/float(count-1),0,.047)
  var r:=_torus(parent,c,h*.23,.016,_mat.gold);r.rotation.x=PI*.5
  var prev:=c+Vector3(h*.05,0,.005)
  for j in range(11):
   var t:=float(j+1)/11.;var angle:=t*TAU*1.25;var rr:=h*.20*t;var at:=c+Vector3(cos(angle)*rr,sin(angle)*rr,.006)
   _link(parent,prev,at,.013,_mat.gold);prev=at

func _dust(parent:Node3D,p:Vector3,ext:Vector3,count:int)->void:
 var cloud:=CPUParticles3D.new();cloud.amount=count;cloud.lifetime=3.4;cloud.preprocess=2.5;cloud.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX;cloud.emission_box_extents=ext
 cloud.direction=Vector3.UP;cloud.spread=35.;cloud.gravity=Vector3(0,.05,0);cloud.initial_velocity_min=.08;cloud.initial_velocity_max=.42;cloud.scale_amount_min=.38;cloud.scale_amount_max=1.0
 var sphere:=SphereMesh.new();sphere.radius=.026;sphere.height=.052;sphere.radial_segments=8;sphere.rings=4;sphere.material=_mat.orange;cloud.mesh=sphere;parent.add_child(cloud);cloud.position=p

func _build_guardrails()->void:
 var edges:Array=[
  [Vector3(-4.9,0,21.85),Vector3(4.9,0,21.85)],
  [Vector3(4.85,0,13.),Vector3(4.85,0,21.8)],
  [Vector3(-18.85,0,2.2),Vector3(-18.85,0,11.9)],
  [Vector3(-18.7,0,2.15),Vector3(-10.,0,2.15)],
  [Vector3(-5.8,1,-8.85),Vector3(5.8,1,-8.85)],
  [Vector3(20.85,2,-7.8),Vector3(20.85,2,1.8)],
  [Vector3(13.9,2,-7.85),Vector3(20.9,2,-7.85)],
  [Vector3(-5.85,3,-22.85),Vector3(5.85,3,-22.85)],
  [Vector3(-5.85,3,-22.8),Vector3(-5.85,3,-13.2)]]
 for row:Array in edges:
  var a:Vector3=row[0];var b:Vector3=row[1];var d:=b-a;var n:=_node(self,(a+b)*.5,"IslandSafetyRail");n.rotation.y=atan2(d.x,d.z)
  _box(n,Vector3(0,.43,0),Vector3(.12,.86,d.length()),_mat.darkwood,true).visible=false
  _link(n,Vector3(0,.74,-d.length()*.5),Vector3(0,.74,d.length()*.5),.055,_mat.rope)
  _link(n,Vector3(0,.30,-d.length()*.5),Vector3(0,.30,d.length()*.5),.037,_mat.rope)
  var count:=int(ceil(d.length()/1.5))
  for j in range(count+1):
   var z:=-d.length()*.5+float(j)*d.length()/float(count);_box(n,Vector3(0,.47,z),Vector3(.13,.94,.13),_mat.darkwood);_cyl(n,Vector3(0,.98,z),.10,.10,.055,_mat.gold)

func _batch_visuals()->void:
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
  if node.material_override is ShaderMaterial or node in _receiver:continue
  var owner_:Node3D=self
  var dynamic:Array[Node3D]=[]
  for group:Array in _gear_drives:
   for rotor:Node3D in group:dynamic.append(rotor)
  for hinge:AnimatableBody3D in _bridges:dynamic.append(hinge)
  for lever:Node3D in _lever:dynamic.append(lever)
  dynamic.append(_shuttle)
  for moving:Node3D in dynamic:
   if moving.is_ancestor_of(node):owner_=moving;break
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

## Presentation only: wood lever and small metal detent at the actual hub.
func play_strand_audio(index:int,deployed:bool)->void:
 if index<0 or index>=LEVER_POS.size():return
 MECHANISM_AUDIO.play(self,"loom",index,LEVER_POS[index]+Vector3.UP*.85,1.0 if deployed else .88)
