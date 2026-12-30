extends Node3D
const MECHANISM_AUDIO=preload("res://scripts/dungeons/dungeon_mechanism_audio.gd")
## Original Dragon King's Vault. Host dispatcher verifies the seat before invoking this contract.
## Standalone receipt only; no recipe, save, inventory or campaign mutation.
signal dungeon_finished(seat:int, receipt:String)
const RECEIPT := "dragon_vault_pearl_preview"
const ROCK=preload("res://assets/textures/painted/rock.png")
const ROCK_N=preload("res://assets/textures/painted/rock_n.png")
const BOULDERS=preload("res://assets/models/kit/boulders.glb")
const GATE=preload("res://assets/models/kit/dock_gate.glb")
const CLIFF=preload("res://assets/models/kit/cliff_gate.glb")
const JADE=preload("res://assets/textures/dungeons/dragon_jade_albedo.png")
const JADE_N=preload("res://assets/textures/dungeons/dragon_jade_normal.png")
const STONE=preload("res://assets/textures/dungeons/vault_stone_albedo.png")
const STONE_N=preload("res://assets/textures/dungeons/vault_stone_normal.png")
const BRONZE=preload("res://assets/textures/dungeons/vault_bronze_albedo.png")
const BRONZE_N=preload("res://assets/textures/dungeons/vault_bronze_normal.png")
const CRAG_A=preload("res://assets/models/kit/rocks_a.glb")
const CRAG_B=preload("res://assets/models/kit/rocks_b.glb")
const CRAG_C=preload("res://assets/models/kit/rocks_c.glb")
const CRAG_D=preload("res://assets/models/kit/rocks_d.glb")
const ARCH_DONOR=preload("res://assets/models/kit/bridge_stone.glb")
const PLINTH_DONOR=preload("res://assets/models/kit/base_stone.glb")
const WALL_DONOR=preload("res://assets/models/kit/wall_stone.glb")
const POST_DONOR=preload("res://assets/models/kit/lantern_post.glb")
const CAVE_MESH:Mesh=preload("res://assets/models/bog/cave_rock.res")
const LEDGE_MESH:Mesh=preload("res://assets/models/lantern/overhang.res")
const CLIFF_DIFF=preload("res://assets/textures/cloud_dock_stone/headwall_albedo.webp")
const CLIFF_RELIEF=preload("res://assets/textures/cloud_dock_stone/headwall_relief.webp")
const FOOT_DIFF=preload("res://assets/textures/cloud_dock_stone/footing_albedo.webp")
const FOOT_NORMAL=preload("res://assets/textures/cloud_dock_stone/footing_normal.webp")
const WOOD_DIFF=preload("res://assets/textures/painted/planks.png")
const WOOD_NORMAL=preload("res://assets/textures/painted/planks_n.png")
const PACK_CEILING=preload("res://assets/models/dungeons/original_rock_packs/bee_honey_overhang_runtime.gltf")
const PACK_BALCONY=preload("res://assets/models/dungeons/original_rock_packs/cliff_rock_balcony_runtime.gltf")
const PACK_PAGODA=preload("res://assets/models/dungeons/original_rock_packs/cliff_pagoda_rock_runtime.gltf")
const PACK_CRAG_A=preload("res://assets/models/dungeons/original_rock_packs/snow_crag_a_runtime.gltf")
const PACK_CRAG_B=preload("res://assets/models/dungeons/original_rock_packs/snow_crag_b_runtime.gltf")
const PACK_CURVE=preload("res://assets/models/dungeons/original_rock_packs/snow_curved_cliff_runtime.gltf")
const AUTHENTIC_HONEY:Mesh=preload("res://assets/models/bog/cave_honey.res")
const AUTHENTIC_HONEY_SHADER=preload("res://shaders/bee_latis_honey_fluid.gdshader")
const AUTHENTIC_SMOKE=preload("res://scripts/props/smoke_plume.gd")
const BILLOW=preload("res://assets/textures/weather/smoke_billow.png")
const FALL_ART=preload("res://shaders/dungeons/dragon_fall.gdshader")
const MIST_ART=preload("res://shaders/dungeons/dragon_mist.gdshader")
const WATER=preload("res://shaders/dungeons/dragon_water.gdshader")
const SOURCE_HALO=preload("res://shaders/dungeons/cauldron_source_halo.gdshader")
const A:=Vector3(4.2,0.0,4.5)
const B:=Vector3(-3.65,0.0,16.3)
const PEARL:=Vector3(0.0,0.0,34.0)
var owner_seat:=0
var complete:=false
var intake:=false
var spillway:=false
var water_height:=-2.75
var float_height:=-2.75
var bridge_height:=4.3
var water:MeshInstance3D
var float_deck:AnimatableBody3D
var bridge:AnimatableBody3D
var rotors:Array[Node3D]=[]
var streams:Array[Node3D]=[]
var stream_bases:Array[Vector3]=[]
var stream_floor:Array[float]=[]
var impact_mists:Array[Node3D]=[]
var vapor_sources:Array[Node3D]=[]
var breathing_materials:Array[ShaderMaterial]=[]
var honey_breath_materials:Array[ShaderMaterial]=[]
var under_honey_lights:Array[OmniLight3D]=[]
var source_halos:Array[MeshInstance3D]=[]
var pack_instances:Array[Node3D]=[]
var external_breath:=false
var breath_clock:=0.0
var dimension_breath:=0.0
var dimension_exhaling:=0.0
var pearl:Node3D
var pearl_globe:MeshInstance3D
var pearl_light:OmniLight3D
var notices:Array[Label3D]=[]
var _last_time:=-INF
var _actor_id:=0
var m:Dictionary
var rng:=RandomNumberGenerator.new()
var _dungeon_camera_environment:Environment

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

func _ready()->void:
 _configure_camera_environment()
 rng.seed=496733
 _materials()
 set_notify_transform(true)
 _cavern()
 _courts()
 _float_route()
 _architecture()
 _dragon(Vector3(-10.9,0.0,9.10),2.04,false,-.35)
 _dragon(Vector3(10.7,0.0,15.80),2.25,false,.43)
 _dragon(Vector3(0,2.2,29.1),2.86,true,0.0)
 _fall(Vector3(0,.055,24.90),1.05) # actual far court lip overflows into reservoir
 _beyond_vault()
 _local_ritual_lights()
 _sluice(A,"I • OPEN RIVER")
 _sluice(B,"II • RELEASE BRIDGE")
 _altar(PEARL)
 _reset()
# Isolated legacy previews retain their visual-only receipt. Campaign
# callers must arm the same current visit before physical tool pickup.
const DUNGEON_REWARD_GUARD=preload("res://scripts/dungeons/dungeon_reward_guard.gd")
var _reward_guard:=DUNGEON_REWARD_GUARD.new()
func bind_dungeon_encounter(encounter:Node,required:bool=true)->bool:
 return _reward_guard.bind(encounter,self,"dragon_kings_vault",required)
func require_campaign_combat(visit_key:String="")->void:
 _reward_guard.require_campaign(visit_key,self,"dragon_kings_vault")
func combat_reward_ready(seat:int=0,actor:Node3D=null)->bool:
 return _reward_guard.reward_ready(self,"dragon_kings_vault",seat,actor)
func campaign_combat_reward_ready(seat:int,actor:Node3D,visit_key:String)->bool:
 if not _group_key.is_empty():
  if not _shared_actor(seat,actor) or visit_key!=_group_key or not bool(_group_members[seat].get("reward_eligible",false)):return false
 return _reward_guard.campaign_ready(self,"dragon_kings_vault",seat,actor,visit_key)

## Shared Dragon Vault mode is a deliberate controller-owned host group. Individual
## native enter tokens remain distinct; this key never changes on join/exit.
var _group_key: String=""
var _group_members:Dictionary={}
var _group_claims:Dictionary={}
var _group_press:Dictionary={}
var _group_admitted:Dictionary={}

func begin_shared_group(key:String)->bool:
 if owner_seat!=0 or not _group_key.is_empty() or key.is_empty():return false
 _reward_guard.reset_visit(self,"dragon_kings_vault")
 _group_key=key;_group_members.clear();_group_claims.clear();_group_press.clear();_group_admitted.clear()
 _reset()
 require_campaign_combat(key)
 return true

func abort_empty_shared_group(key:String)->bool:
 if key!=_group_key or not _group_members.is_empty():return false
 _reward_guard.reset_visit(self,"dragon_kings_vault")
 _group_key="";_group_claims.clear();_group_press.clear();_group_admitted.clear();_reset()
 return true

func add_shared_member(key:String,seat:int,actor:CharacterBody3D,enter_token:int,reward_eligible:bool)->bool:
 if _group_key.is_empty() or key!=_group_key or seat<1 or seat>5 or enter_token<=0 or _group_members.has(seat) or not is_instance_valid(actor) or not actor.is_inside_tree() or actor.get_world_3d()!=get_world_3d():return false
 for member:Dictionary in _group_members.values():
  if int(member.actor)==actor.get_instance_id():return false
 var prior:Dictionary=_group_admitted.get(seat,{})
 if not prior.is_empty() and (int(prior.actor)!=actor.get_instance_id() or enter_token<=int(prior.token)):return false
 for old_seat:int in _group_admitted:
  if old_seat!=seat and int(_group_admitted[old_seat].actor)==actor.get_instance_id():return false
 # A fresh late member cannot obtain a completed challenge's reward even
 # if a caller misstates eligibility. An earlier eligible member retains
 # their entitlement through a legitimate new-token return.
 var eligible:=reward_eligible and (bool(prior.reward_eligible) if not prior.is_empty() else not shared_challenge_complete(key))
 _group_members[seat]={"actor":actor.get_instance_id(),"token":enter_token,"reward_eligible":eligible}
 var encounter:=_reward_guard._current(self,"dragon_kings_vault")
 if is_instance_valid(encounter) and not encounter.add_group_seat(seat,actor,key):
  _group_members.erase(seat);return false
 _group_admitted[seat]={"actor":actor.get_instance_id(),"token":enter_token,"reward_eligible":eligible}
 _group_press.erase(seat)
 _update_shared_pearl()
 return true

func shared_member_valid(key:String,seat:int,actor:CharacterBody3D,enter_token:int)->bool:
 var member:Dictionary=_group_members.get(seat,{})
 return not _group_key.is_empty() and key==_group_key and not member.is_empty() and is_instance_valid(actor) and int(member.actor)==actor.get_instance_id() and int(member.token)==enter_token

func shared_reward_eligible(key:String,seat:int,actor:CharacterBody3D,enter_token:int)->bool:
 return shared_member_valid(key,seat,actor,enter_token) and bool(_group_members[seat].get("reward_eligible",false))

func shared_challenge_complete(key:String)->bool:
 return not _group_key.is_empty() and key==_group_key and intake and spillway and float_height>=-.07 and bridge_height<.08 and combat_reward_ready()

func shared_group_key()->String:return _group_key
func shared_member_seats()->Array:return _group_members.keys().duplicate()
func shared_claimed(seat:int)->bool:return _group_claims.has(seat)

## Native host-authorized same-seat swap keeps the original hydraulic state,
## exact current visit, group eligibility/claim, and genuine encounter health.
func replace_shared_member(key:String,seat:int,old:CharacterBody3D,next:CharacterBody3D,enter_token:int)->bool:
 if not shared_member_valid(key,seat,old,enter_token) or not is_instance_valid(next) or next==old or not next.is_inside_tree() or next.get_world_3d()!=get_world_3d():return false
 var admitted:Dictionary=_group_admitted.get(seat,{})
 if admitted.is_empty() or int(admitted.actor)!=old.get_instance_id() or int(admitted.token)!=enter_token:return false
 for id:int in _group_admitted:
  if id!=seat and int(_group_admitted[id].actor)==next.get_instance_id():return false
 var encounter:=_reward_guard._current(self,"dragon_kings_vault")
 if not is_instance_valid(encounter) or not encounter.handoff_group_seat(seat,old,next,key):return false
 _group_members[seat].actor=next.get_instance_id()
 _group_admitted[seat].actor=next.get_instance_id()
 _group_press.erase(seat)
 return true

func remove_shared_member(key:String,seat:int,actor:CharacterBody3D,enter_token:int)->bool:
 if not shared_member_valid(key,seat,actor,enter_token):return false
 return remove_shared_member_identity(key,seat,actor.get_instance_id(),enter_token)

## Only the trusted controller calls this after failed native replacement
## reaches the same prior surface kettle. Old body may already be freed.
func remove_shared_member_identity(key:String,seat:int,old_id:int,enter_token:int)->bool:
 var member:Dictionary=_group_members.get(seat,{})
 if old_id<=0 or key!=_group_key or _group_key.is_empty() or member.is_empty() or int(member.actor)!=old_id or int(member.token)!=enter_token:return false
 var encounter:=_reward_guard._current(self,"dragon_kings_vault")
 if is_instance_valid(encounter):encounter.remove_seat(seat)
 _group_members.erase(seat);_group_press.erase(seat)
 # Keep group-scoped once-only claim even if the same seat rejoins.
 if _group_members.is_empty():
  _reward_guard.reset_visit(self,"dragon_kings_vault")
  _group_key="";_group_claims.clear();_group_press.clear();_group_admitted.clear()
  _reset()
 else:_update_shared_pearl()
 return true

func _update_shared_pearl()->void:
 if _group_key.is_empty():return
 complete=not _group_members.is_empty()
 for slot:int in _group_members:
  if bool(_group_members[slot].get("reward_eligible",false)) and not _group_claims.has(slot):complete=false;break
 if is_instance_valid(pearl):pearl.visible=not complete
 if is_instance_valid(pearl_light):pearl_light.visible=not complete

func _shared_actor(seat:int,actor:Node3D)->bool:
 if not is_instance_valid(actor):return false
 var member:Dictionary=_group_members.get(seat,{})
 return not _group_key.is_empty() and not member.is_empty() and int(member.actor)==actor.get_instance_id()

func begin(seat:int)->bool:
 if owner_seat!=0 or seat<1 or seat>5 or not _group_key.is_empty():return false
 _reward_guard.reset_visit(self,"dragon_kings_vault")
 owner_seat=seat;_reset()
 return true
func end(seat:int)->bool:
 if seat!=owner_seat or seat==0:return false
 _reward_guard.reset_visit(self,"dragon_kings_vault")
 owner_seat=0;_reset()
 return true
func entry_position()->Vector3:return $EntryMarker.global_position
func exit_position()->Vector3:return $ExitGate.global_position
func fall_recovery_position(seat:int=0,actor:Node3D=null)->Variant:
 # Only the admitted individual in an actual dangerous water/fall state.
 if actor==null:return entry_position()
 if seat==0 or not is_instance_valid(actor) or not actor.is_inside_tree() or actor.get_world_3d()!=get_world_3d():return null
 if (not _group_key.is_empty() and not _shared_actor(seat,actor)) or (_group_key.is_empty() and seat!=owner_seat):return null
 if to_local(actor.global_position).y>=-.65:return null
 if _reward_guard.combat_fall(self,"dragon_kings_vault",seat,actor):return null
 return entry_position()
func _reset()->void:
 MECHANISM_AUDIO.stop(self)
 intake=false;spillway=false;complete=false;water_height=-2.75;float_height=-2.75;bridge_height=4.3
 _actor_id=0;_last_time=-INF
 breath_clock=0.;_apply_dimension_breath(0.)
 if is_instance_valid(pearl):pearl.show()
 if is_instance_valid(pearl_light):pearl_light.show()
 _present()
func _sight(actor:CharacterBody3D,p:Vector3)->bool:
 var at:=to_global(p+Vector3.UP*.9)
 var ray:=PhysicsRayQueryParameters3D.create(actor.global_position+Vector3.UP*.65,at,1,[actor.get_rid()])
 return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
func interact(seat:int,actor:Node3D)->String:
 if not is_instance_valid(actor) or not actor is CharacterBody3D:return ""
 var grouped:=not _group_key.is_empty()
 if (grouped and not _shared_actor(seat,actor)) or (not grouped and (owner_seat!=seat or seat==0)):return ""
 if not actor.is_inside_tree() or actor.get_world_3d()!=get_world_3d() or not actor.is_on_floor():return ""
 if "last_interact_t" in actor:
  var t:=float(actor.last_interact_t)
  if not is_finite(t):return ""
  if grouped:
   if t<=float(_group_press.get(seat,-INF)):return ""
   _group_press[seat]=t
  else:
   if _actor_id==actor.get_instance_id() and t<=_last_time:return ""
   _actor_id=actor.get_instance_id();_last_time=t
 if (not grouped and complete) or (grouped and _group_claims.has(seat)):return ""
 var p:=to_local(actor.global_position)
 if absf(p.y)>.36:return ""
 if p.distance_to(A)<1.85 and _sight(actor,A) and not intake:
  intake=true
  notices[0].text="RIVER OPEN • WAIT FOR RAFT"
  play_valve_audio(0)
  return "vault_intake_open"
 if p.distance_to(B)<1.85 and _sight(actor,B) and intake and float_height>=-.07 and not spillway:
  spillway=true
  notices[1].text="BRIDGE LOWERING"
  play_valve_audio(1)
  return "vault_spillway_released"
 if p.distance_to(PEARL)<1.65 and intake and spillway and bridge_height<.08 and _sight(actor,PEARL):
  if grouped and not bool(_group_members[seat].get("reward_eligible",false)):return ""
  if not combat_reward_ready(seat,actor):return ""
  if grouped:
   _group_claims[seat]=true;_update_shared_pearl()
  else:complete=true;pearl.hide();pearl_light.hide()
  dungeon_finished.emit(seat,RECEIPT)
  return RECEIPT
 return ""
func _physics_process(dt:float)->void:
 var target:float=-.32 if intake else -2.75
 water_height=move_toward(water_height,target,dt*.64)
 float_height=water_height+.32 if intake else -2.75
 bridge_height=move_toward(bridge_height,0.0 if spillway else 4.3,dt*.95)
 _present()
func _present()->void:
 if water==null:return
 water.position.y=water_height
 for light in under_honey_lights:light.position.y=water_height-.16
 float_deck.position=Vector3(0,float_height,10.14)
 bridge.position=Vector3(0,bridge_height,22.16)
 for i:int in range(streams.size()):
  var root:=streams[i]
  var base:=stream_bases[i]
  # Two intake falls always active; far central diversion is slowed once released.
  var landing_y:=maxf(water_height,stream_floor[i])
  var length:=maxf(.25,base.y-landing_y)
  root.position.y=base.y-length*.5
  root.scale.y=length
  if i<impact_mists.size():impact_mists[i].position.y=landing_y+.10
  if i<vapor_sources.size():vapor_sources[i].position.y=landing_y+.15
  if i in [2,3]:
   root.scale.x=lerpf(1.,.16,clampf((4.3-bridge_height)/4.3,0.,1.))
   root.scale.z=root.scale.x
   impact_mists[i].scale.x=lerpf(1.,.55,clampf((4.3-bridge_height)/4.3,0.,1.))
   if i==3:
    vapor_sources[i].running=not spillway
    root.visible=bridge_height>.10
    impact_mists[i].visible=bridge_height>.10
 if rotors.size()>1:
  rotors[0].rotation.z=lerp_angle(rotors[0].rotation.z,1.6 if intake else 0.,.08)
  rotors[1].rotation.z=lerp_angle(rotors[1].rotation.z,1.6 if spillway else 0.,.08)
  if (owner_seat==0 and _group_key.is_empty()) or not intake:notices[0].text="I • OPEN RIVER"
  if (owner_seat==0 and _group_key.is_empty()) or not spillway:notices[1].text="II • RELEASE BRIDGE"
# Host/view owner supplies continuous 0..1 inhale amount. This is local
# presentation only: no camera, character, collision or gameplay height changes.
func set_dimension_breath(amount:float)->void:
 set_dungeon_breath(amount,0.)
func set_dungeon_breath(pressure:float,exhaling:float)->void:
 external_breath=true;_apply_dimension_breath(pressure,exhaling)
func clear_dimension_breath()->void:
 external_breath=false;breath_clock=0.
func _apply_dimension_breath(amount:float,exhaling:float=0.)->void:
 dimension_breath=clampf(amount,0.,1.);dimension_exhaling=clampf(exhaling,0.,1.)
 for mat in breathing_materials:
  mat.set_shader_parameter("breath",dimension_breath)
  mat.set_shader_parameter("exhaling",dimension_exhaling)
 for mat in honey_breath_materials:mat.set_shader_parameter("flow_speed",.66+.16*dimension_breath)
func _process(dt:float)->void:
 if not external_breath and (owner_seat>0 or not _group_key.is_empty()):
  breath_clock=fposmod(breath_clock+dt,12.)
  var amount:=smoothstep(0.,4.,breath_clock) if breath_clock<4. else (1. if breath_clock<6. else 1.-smoothstep(6.,12.,breath_clock))
  _apply_dimension_breath(amount,1. if breath_clock>=6. else 0.)
 if is_instance_valid(pearl_globe) and not complete:
  pearl_globe.rotation.y+=dt*.15
func _notification(what:int)->void:
 if what==NOTIFICATION_TRANSFORM_CHANGED and not m.is_empty():
  if m.has("water"):m.water.set_shader_parameter("chamber_origin",global_position)

func _mat(c:Color,metal=0.,rough=.8,emit=0.)->StandardMaterial3D:
 var a:=StandardMaterial3D.new();a.albedo_color=c;a.metallic=metal;a.roughness=rough
 if emit>0.:
  a.emission_enabled=true;a.emission=c;a.emission_energy_multiplier=emit
 return a
func _materials()->void:
 m={}
 for spec in [["rock","#69767b",0.,.9],["stone","#74817e",0.,.78],["jade","#487065",.12,.56],["dragon","#8aa587",.24,.48],["scale","#67856b",.12,.55],["gold","#cf9c48",.68,.34],["dark","#302a2a",.20,.87],["timber","#704b36",0.,.83],["roof","#48686a",.08,.57],["paper","#d6a05a",0.,.87]]:
  m[spec[0]]=_mat(Color(spec[1]),spec[2],spec[3])
 for key in ["rock","stone","jade","dragon","scale","roof"]:
  var a:StandardMaterial3D=m[key];a.albedo_texture=ROCK if key in ["rock","stone"] else null;a.normal_enabled=true;a.normal_texture=ROCK_N
  a.uv1_triplanar=true;a.uv1_scale=Vector3.ONE*(.4 if key=="rock" else 1.1);a.normal_scale=.63 if key=="rock" else .35
 for key in ["stone","jade","dragon","scale","gold"]:
  var a:StandardMaterial3D=m[key]
  a.albedo_texture=STONE if key=="stone" else (BRONZE if key=="gold" else JADE)
  a.normal_texture=STONE_N if key=="stone" else (BRONZE_N if key=="gold" else JADE_N)
  a.normal_enabled=true;a.uv1_triplanar=true;a.uv1_scale=Vector3.ONE*(.84 if key=="stone" else 1.45)
  a.albedo_color=Color("#dad7c8") if key=="stone" else (Color("#e1cf9a") if key=="gold" else Color("#c8dbc1") if key=="dragon" else Color("#afc6af"))
  a.normal_scale=.54
 # Reconstruct the authentic existing route relief's tangent Z, because B is roughness.
 var relief:=CLIFF_RELIEF.get_image()
 if relief.is_compressed():relief.decompress()
 var normal:=Image.create_empty(relief.get_width(),relief.get_height(),false,Image.FORMAT_RGB8)
 var rough:=Image.create_empty(relief.get_width(),relief.get_height(),false,Image.FORMAT_L8)
 for y in range(relief.get_height()):
  for x in range(relief.get_width()):
   var c:=relief.get_pixel(x,y);var nx:=c.r*2.-1.;var ny:=c.g*2.-1.
   var nz:=sqrt(maxf(0.,1.-nx*nx-ny*ny))
   normal.set_pixel(x,y,Color(c.r,c.g,nz*.5+.5));rough.set_pixel(x,y,Color(c.b,c.b,c.b))
 normal.generate_mipmaps();rough.generate_mipmaps()
 var rock:StandardMaterial3D=m.rock
 rock.albedo_color=Color("#847f73");rock.albedo_texture=CLIFF_DIFF;rock.normal_enabled=true;rock.normal_texture=ImageTexture.create_from_image(normal);rock.roughness=1.;rock.roughness_texture=ImageTexture.create_from_image(rough);rock.normal_scale=.94;rock.uv1_triplanar=true;rock.uv1_scale=Vector3.ONE*.43;rock.cull_mode=BaseMaterial3D.CULL_DISABLED
 m.wetrock=rock.duplicate();m.wetrock.albedo_color=Color("#62766f");m.wetrock.roughness=.76;m.wetrock.uv1_scale=Vector3.ONE*.64
 m.ledge=rock.duplicate();m.ledge.albedo_color=Color("#9a9580");m.ledge.uv1_scale=Vector3.ONE*.51
 var stone:StandardMaterial3D=m.stone
 stone.albedo_texture=FOOT_DIFF;stone.normal_texture=FOOT_NORMAL;stone.albedo_color=Color("#b6b9a2");stone.normal_enabled=true;stone.normal_scale=.82;stone.roughness=.78;stone.uv1_triplanar=true;stone.uv1_scale=Vector3.ONE*.81
 for i in range(6):
  var variant:StandardMaterial3D=stone.duplicate()
  variant.albedo_color=stone.albedo_color.darkened(.19-.036*i)
  m["paving_"+str(i)]=variant
 var timber:StandardMaterial3D=m.timber
 timber.albedo_texture=WOOD_DIFF;timber.normal_enabled=true;timber.normal_texture=WOOD_NORMAL;timber.normal_scale=.72;timber.albedo_color=Color("#947a55")
 m.lantern=_mat(Color("#f6a34b"),.0,.4,.85)
 m.jade_lamp=_mat(Color("#6bddb6"),.0,.4,.70)
 m.eyes=_mat(Color("#ffc249"),.2,.3,1.15)
 m.pearl=_mat(Color("#fff2b0"),.35,.17,.65)
 m.water=ShaderMaterial.new();m.water.shader=WATER;m.water.set_shader_parameter("chamber_origin",global_position);breathing_materials.append(m.water)
 var fall:ShaderMaterial=m.water.duplicate();fall.set_shader_parameter("vertical",1.);fall.set_shader_parameter("flow",1.4);fall.set_shader_parameter("color_deep",Color("#426c6a"));fall.set_shader_parameter("color_gold",Color("#bef5dc"));m.fall=fall
func _donor(p:Node3D,scene:PackedScene,at:Vector3,scale_:Vector3,angle:float)->Node3D:
 var node:=scene.instantiate() as Node3D;p.add_child(node);node.position=at;node.scale=scale_;node.rotation.y=angle
 # The approved scene uses original appearance/normal/UV, not new route collision.
 for col:CollisionObject3D in node.find_children("*","CollisionObject3D",true,false):
  col.collision_layer=0;col.collision_mask=0
 return node
func _mesh(p:Node3D,r:Mesh,at:Vector3,mat:Material)->MeshInstance3D:
 var a:=MeshInstance3D.new();a.mesh=r;a.material_override=mat;p.add_child(a);a.position=at;return a
func _body(p:Node3D,at:Vector3)->StaticBody3D:
 var a:=StaticBody3D.new();p.add_child(a);a.position=at;a.collision_layer=1;a.collision_mask=0;return a
func _box(p:Node3D,at:Vector3,s:Vector3,mat:Material,hit:=false)->MeshInstance3D:
 var shape:=BoxMesh.new();shape.size=s
 var a:=_mesh(p,shape,at,mat)
 if hit:
  var b:=_body(p,at);_box_shape(b,Vector3.ZERO,s)
 return a
func _box_shape(p:CollisionObject3D,at:Vector3,s:Vector3)->void:
 var c:=CollisionShape3D.new();var shape:=BoxShape3D.new();shape.size=s;c.shape=shape;p.add_child(c);c.position=at
func _sphere(p:Node3D,at:Vector3,s:Vector3,mat:Material)->MeshInstance3D:
 var r:=SphereMesh.new();r.radius=.5;r.height=1.;r.radial_segments=24;r.rings=16
 var a:=_mesh(p,r,at,mat);a.scale=s;return a
func _cyl(p:Node3D,at:Vector3,rad0:float,rad1:float,h:float,mat:Material,n:=24)->MeshInstance3D:
 var r:=CylinderMesh.new();r.top_radius=rad0;r.bottom_radius=rad1;r.height=h;r.radial_segments=n;r.rings=1
 return _mesh(p,r,at,mat)
func _rod(p:Node3D,a:Vector3,b:Vector3,r:float,mat:Material)->MeshInstance3D:
 var d:=b-a;var n:=_cyl(p,(a+b)*.5,r,r,d.length(),mat,12);n.basis=Basis(Quaternion(Vector3.UP,d.normalized()));return n
func _torus(p:Node3D,at:Vector3,r:float,t:float,mat:Material)->MeshInstance3D:
 var mesh:=TorusMesh.new();mesh.inner_radius=r-t;mesh.outer_radius=r+t;mesh.rings=36;mesh.ring_segments=12
 return _mesh(p,mesh,at,mat)
func _light(p:Node3D,at:Vector3,c:Color,e:float,r:float)->OmniLight3D:
 var n:=OmniLight3D.new();n.light_color=c;n.light_energy=e;n.omni_range=r;p.add_child(n);n.position=at;return n
func _source_halo(p:Node3D,at:Vector3,c:Color,diameter:float,strength:float)->void:
 var r:=QuadMesh.new();r.size=Vector2.ONE*diameter
 var halo:=ShaderMaterial.new();halo.shader=SOURCE_HALO
 halo.set_shader_parameter("source_tint",c);halo.set_shader_parameter("halo_strength",strength)
 var n:=_mesh(p,r,at,halo);n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 source_halos.append(n)
# Fit an authored pack component to its exact inspected mesh bounds without
# altering its UV atlas, vertex normals, material or visible sculpture.
# Interior dry-rock derivatives use existing stone PBR to remove a snowy skin.
func _pack_fit(parent:Node3D,scene:PackedScene,center:Vector3,size_:Vector3,yaw:float,override_:Material=null)->Node3D:
 var part:=scene.instantiate() as Node3D
 parent.add_child(part)
 var bounds:=AABB()
 var first:=true
 for mesh_:MeshInstance3D in part.find_children("*","MeshInstance3D",true,false):
  var local_xform:=part.global_transform.affine_inverse()*mesh_.global_transform
  var aabb:=local_xform*mesh_.get_aabb()
  bounds=aabb if first else bounds.merge(aabb);first=false
  if override_!=null:mesh_.material_override=override_
  mesh_.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 for col:CollisionObject3D in part.find_children("*","CollisionObject3D",true,false):
  col.collision_layer=0;col.collision_mask=0
 if not first and bounds.size.x>.001 and bounds.size.y>.001 and bounds.size.z>.001:
  part.scale=size_/bounds.size;part.rotation.y=yaw;part.position=center-part.basis*bounds.get_center()
 pack_instances.append(part)
 return part
func _rock_fit(parent:Node3D,donor:Mesh,center:Vector3,size_:Vector3,yaw:float,material:Material)->MeshInstance3D:
 var box:=donor.get_aabb();var part:=_mesh(parent,donor,Vector3.ZERO,material)
 part.scale=size_/box.size;part.rotation.y=yaw;part.position=center-part.basis*box.get_center()
 return part
func _pave(at:Vector3,s:Vector2)->void:
 # Non-uniform ashlar flagstones with chamfered, abraded raised edges.
 var batches:Array[SurfaceTool]=[]
 for i in 6:
  var mesh:=SurfaceTool.new();mesh.begin(Mesh.PRIMITIVE_TRIANGLES);batches.append(mesh)
 var z0:float=-s.y*.5
 while z0<s.y*.5-.05:
  var deep:=minf(rng.randf_range(.72,1.16),s.y*.5-z0)
  if s.y*.5-z0-deep<.34:deep=s.y*.5-z0
  var x0:float=-s.x*.5
  while x0<s.x*.5-.05:
   var wide:=minf(rng.randf_range(.66,1.36),s.x*.5-x0)
   if s.x*.5-x0-wide<.33:wide=s.x*.5-x0
   var left:=x0+.012;var right:=x0+wide-.013;var near:=z0+.015;var far:=z0+deep-.013
   var cut:=rng.randf_range(.023,.063)
   var ring:Array[Vector2]=[Vector2(left+cut,near),Vector2(right-cut,near),Vector2(right,near+cut),Vector2(right,far-cut),Vector2(right-cut,far),Vector2(left+cut,far),Vector2(left,far-cut),Vector2(left,near+cut)]
   var center:=Vector2((left+right)*.5,(near+far)*.5)
   var top:Array[Vector3]=[];var base:Array[Vector3]=[]
   for q in ring:
    var bevel:Vector2=q.lerp(center,.024)
    top.append(at+Vector3(bevel.x,.009+(.003*sin(q.x*17.+q.y*4.)),bevel.y))
    base.append(at+Vector3(q.x,-.055,q.y))
   var st:=batches[rng.randi_range(0,5)]
   var mid:=at+Vector3(center.x,.010,center.y)
   for j in range(8):
    var k:=(j+1)%8
    for p:Vector3 in [mid,top[j],top[k],top[j],base[k],top[k],top[j],base[j],base[k]]:
     st.set_uv(Vector2(p.x,p.z)*.8);st.add_vertex(p)
   x0+=wide
  z0+=deep
 for i in 6:
  batches[i].generate_normals();_mesh(self,batches[i].commit(),Vector3.ZERO,m["paving_"+str(i)])
func _island(at:Vector3,s:Vector2)->void:
 # Original exact collision slab remains permanently at the same transform/size.
 _box(self,at-Vector3.UP*.29,Vector3(s.x,.58,s.y),m.rock,true)
 _pave(at,s)
 # Watertight solid island bedrock, visible when the sluice is closed. Its
 # real outline merges with the shallows; the original collider is untouched.
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var ribs:Array=[]
 for level in 6:
  var row:Array[Vector3]=[]
  var depth:float=[-5.6,-4.1,-2.9,-1.6,-.73,-.25][level]
  var wide:float=[1.16,1.12,1.02,.99,.94,.98][level]
  for j in 48:
   var a:=j*TAU/48.;var x:=signf(cos(a))*pow(absf(cos(a)),.53)*s.x*.5
   var z:=signf(sin(a))*pow(absf(sin(a)),.53)*s.y*.5
   var wr:=wide*(1.+.045*sin(a*9.+level*.54)+.028*cos(a*17.-level*.85))
   row.append(at+Vector3(x*wr,depth+.11*sin(a*11.+level*.7),z*wr))
  ribs.append(row)
 for level in 5:
  for j in 48:
   var k:=(j+1)%48
   for v:Vector3 in [ribs[level][j],ribs[level+1][j],ribs[level+1][k],ribs[level][j],ribs[level+1][k],ribs[level][k]]:
    st.set_uv(Vector2(v.x+v.z,v.y)*.54);st.add_vertex(v)
 st.generate_normals();_mesh(self,st.commit(),Vector3.ZERO,m.wetrock)
 # Selected authentic rock forms protrude only from the underlying intact rock.
 for i in 7:
  var a:=float(i)*TAU/9.+.19*sin(i)
  var pos:=at+Vector3(cos(a)*s.x*.43,-3.25,sin(a)*s.y*.43)
  _rock_fit(self,CAVE_MESH if i%2==0 else LEDGE_MESH,pos,Vector3(lerpf(2.4,3.5,absf(cos(i))),4.2,3.2),a,m.wetrock)
func _rail(p:Node3D,a:Vector3,b:Vector3)->void:
 var count:=maxi(1,ceili(a.distance_to(b)/1.8))
 for i in count+1:
  var at:=a.lerp(b,float(i)/count)
  _cyl(p,at+Vector3.UP*.44,.105,.15,.88,m.jade,12)
  _sphere(p,at+Vector3.UP*.94,Vector3.ONE*.25,m.gold)
  if i<count:
   var next:=a.lerp(b,float(i+1)/count)
   _rod(p,at+Vector3.UP*.64,(at+next)*.5+Vector3.UP*.44,.043,m.dark)
   _rod(p,(at+next)*.5+Vector3.UP*.44,next+Vector3.UP*.64,.043,m.dark)
func _courts()->void:
 _island(Vector3(0,0,2.5),Vector2(12,9)) # z -2..7
 _island(Vector3(0,0,16.3),Vector2(11,6)) # 13.3..19.3
 _island(Vector3(0,0,31.5),Vector2(15,13)) # 25..38
 _island(Vector3(-11.8,0,11.5),Vector2(6,8))
 _island(Vector3(11.8,0,18.2),Vector2(6,8))
 for pair in [[Vector3(-6,0,-2),Vector3(-6,0,7)],[Vector3(6,0,-2),Vector3(6,0,7)],[Vector3(-6,0,7),Vector3(-1.8,0,7)],[Vector3(1.8,0,7),Vector3(6,0,7)],[Vector3(-5.5,0,13.3),Vector3(-5.5,0,19.3)],[Vector3(5.5,0,13.3),Vector3(5.5,0,19.3)],[Vector3(-5.5,0,19.3),Vector3(-1.8,0,19.3)],[Vector3(1.8,0,19.3),Vector3(5.5,0,19.3)]]:
  _rail(self,pair[0],pair[1])
func _dynamic(at:Vector3)->AnimatableBody3D:
 var b:=AnimatableBody3D.new();b.position=at;add_child(b);b.collision_layer=1;b.collision_mask=0;b.sync_to_physics=true;return b
func _float_route()->void:
 float_deck=_dynamic(Vector3(0,-2.75,10.14))
 # A real buoyant platform with connected narrow stone pads on a lashed bamboo bed.
 _box_shape(float_deck,Vector3(0,-.16,0),Vector3(3.35,.32,6.45))
 for i in 7:
  _rod(float_deck,Vector3(-1.45+i*.48,-.30,-3.22),Vector3(-1.45+i*.48,-.30,3.22),.23,m.timber)
 for z in [-2.8,-1.4,0,1.4,2.8]:
  for x in [-.76,.76]:
   var n:=_box(float_deck,Vector3(x,-.065,z),Vector3(1.47,.13,1.36),m.jade);n.rotation.y=rng.randf_range(-.02,.02)
 for x in [-1.58,1.58]:
  _rail(float_deck,Vector3(x,0,-3.10),Vector3(x,0,3.10))
  _lantern(float_deck,Vector3(x,1.16,-2.8),true)
  _lantern(float_deck,Vector3(x,1.16,2.8),true)
 bridge=_dynamic(Vector3(0,4.3,22.16))
 _box_shape(bridge,Vector3(0,-.21,0),Vector3(3.62,.42,5.9))
 _box(bridge,Vector3(0,-.25,0),Vector3(3.66,.38,6.),m.jade)
 # Exact textured curved stone donor beneath the collision-faithful moving deck.
 _donor(bridge,ARCH_DONOR,Vector3(0,-1.24,0),Vector3(2.12,1.64,3.90),0.)
 for i in 9:
  _box(bridge,Vector3(0,-.034,-2.68+i*.67),Vector3(3.60,.07,.65),m.stone)
 for x in [-1.68,1.68]:
  _rail(bridge,Vector3(x,0,-2.9),Vector3(x,0,2.9))
  _lantern(bridge,Vector3(x,1.15,-2.5),false)
  _lantern(bridge,Vector3(x,1.15,2.5),false)
  _rod(bridge,Vector3(x,-.45,-2.9),Vector3(x,-.9,0),.11,m.gold)
  _rod(bridge,Vector3(x,-.9,0),Vector3(x,-.45,2.9),.11,m.gold)
func _cave_boundary(a:float)->Vector2:
 # Three large asymmetric flooded grotto lobes. No constant cylindrical radius.
 var e:=pow(maxf(0.,cos(a-.20)),12.)
 var w:=pow(maxf(0.,cos(a-3.29)),18.)
 var n:=pow(maxf(0.,sin(a)),12.)
 var perturb:=1.+.085*sin(a*3.-.4)+.052*cos(a*7.+.7)+.031*sin(a*13.)
 return Vector2(cos(a)*(27.+9.*e+6.*w)*perturb, sin(a)*(32.+14.*n)*perturb)
func _cavern()->void:
 # Larger true geometry reservoir lies behind visible real shore rock; no rectangular edge.
 var ws:=SurfaceTool.new();ws.begin(Mesh.PRIMITIVE_TRIANGLES)
 var water_ring:Array[Vector3]=[]
 for u in 112:
  var a:=u*TAU/112.;var r:=_cave_boundary(a)*1.04
  water_ring.append(Vector3(r.x,0.,r.y))
 for u in 112:
  for p:Vector3 in [Vector3.ZERO,water_ring[u],water_ring[(u+1)%112]]:
   ws.set_uv(Vector2(p.x,p.z)*.10);ws.add_vertex(p)
 ws.generate_normals()
 water=_mesh(self,ws.commit(),Vector3(0,-2.75,21.),m.water)
 # Exactly unchanged catch collision. Scenic rock/shelf/water backdrop never collides.
 _box(self,Vector3(0,-5.2,18),Vector3(43,.5,52),m.rock,true)
 # Continuous, radially warped asymmetrical cavern from submerged bed to high
 # vaulted ceiling. Cross section narrows at ledges, then sweeps into a true roof.
 var y_profile:Array[float]=[-7.,-4.,-1.,2.0,5.,8.,11.,14.,17.,20.,23.,25.,27.]
 var radius_profile:Array[float]=[.82,.93,1.0,.98,1.04,.96,.91,.85,.75,.61,.44,.24,.035]
 var shell:=SurfaceTool.new();shell.begin(Mesh.PRIMITIVE_TRIANGLES)
 var rows:Array=[]
 for j in range(y_profile.size()):
  var row:Array[Vector3]=[]
  for u in 112:
   var a:=u*TAU/112.;var r:=_cave_boundary(a)
   var seam:=.055*sin(a*17.+j*.81)+.039*cos(a*31.-j*.72)+.023*sin(a*47.+j*1.57)
   var profile:=radius_profile[j]*(1.+seam)
   var yy:=y_profile[j]+1.15*sin(a*4.1+j*.54)+.64*cos(a*9.1-j*.77)
   row.append(Vector3(profile*r.x,yy,21.+profile*r.y))
  rows.append(row)
 for j in range(rows.size()-1):
  for u in 112:
   var k:=(u+1)%112
   for p:Vector3 in [rows[j][u],rows[j+1][u],rows[j+1][k],rows[j][u],rows[j+1][k],rows[j][k]]:
    shell.set_uv(Vector2(p.x+p.z,p.y)*.23);shell.add_vertex(p)
 shell.generate_normals();_mesh(self,shell.commit(),Vector3.ZERO,m.rock)
 # Varied overlapping real cliff chunks, each sized from its authored AABB, rooted
 # into terrain and oriented along the wall. No snow-cap donor meshes or round spikes.
 for i in 18:
  var a:=i*TAU/18.+.10*sin(i*2.1);var edge:=_cave_boundary(a)
  var pos:=Vector3(edge.x*.86,3.5+2.7*sin(i*1.8),21.+edge.y*.86)
  var size_:=Vector3(9.2+2.1*sin(i*1.9),14.2+4.5*cos(i*2.0),7.6+2.3*sin(i*1.2))
  # Authentic master's real stratified sides and folded cliff ribs; the
  # interior material deliberately excludes its snow (original is untouched).
  if i in [1,4,7,11,14,17]:
   _pack_fit(self,PACK_CRAG_A if i%2==0 else PACK_CRAG_B,pos,size_,a+.65*sin(i),m.rock)
  else:_rock_fit(self,CAVE_MESH,pos,size_,a+.65*sin(i),m.rock)
 for i in 14:
  var a:=i*TAU/14.+.18*cos(i*1.9);var edge:=_cave_boundary(a)
  var pos:=Vector3(edge.x*.69,14.5+2.4*sin(i*1.9),21.+edge.y*.69)
  var span:=Vector3(8.7+2.7*cos(i),8.2+2.8*sin(i*1.1),9.6+2.3*sin(i*1.4))
  _rock_fit(self,LEDGE_MESH,pos,span,a+.6,m.ledge)
 # Original golden stalactite pack at three visible side-ribs and rear
 # vault cornice, physically embedded into existing high overhangs.
 # At each source, the emitted light sits immediately beneath the actual drips.
 for spec in [
  [Vector3(-18,10.0,12.9),Vector3(10.0,8.5,9.4),.46,Vector3(-15.1,6.9,11.8)],
  [Vector3(19.5,11.1,27.2),Vector3(10.9,8.7,9.7),-.72,Vector3(16.4,8.2,25.8)],
  [Vector3(-8.,14.9,44.2),Vector3(10.5,9.8,10.9),.26,Vector3(-7.5,11.0,42.4)]
 ]:
  _pack_fit(self,PACK_CEILING,spec[0],spec[1],spec[2])
  _light(self,spec[3],Color("#e2a750"),3.5,8.2)
  _source_halo(self,spec[3],Color("#e2a750"),1.75,.15)
 # Real talus chain covers the water boundary but leaves irregular coves open.
 for i in 20:
  var a:=i*TAU/20.+.10*sin(i*1.8);var edge:=_cave_boundary(a)
  var pos:=Vector3(edge.x*.81,-2.0+1.5*sin(i*1.9),21.+edge.y*.81)
  var span:=Vector3(8.2+2.3*cos(i),5.4+1.4*sin(i*1.3),7.8+1.8*sin(i*1.9))
  if i in [0,8,12]:_pack_fit(self,PACK_CURVE,pos,span,a,m.wetrock)
  elif i in [5,16]:_pack_fit(self,PACK_CRAG_B,pos,span,a,m.wetrock)
  else:_rock_fit(self,CAVE_MESH if i%3 else LEDGE_MESH,pos,span,a,m.wetrock)
 # Separate real ledge strata along the far water vistas, not walls filled
 # with pushed-in little rocks. They are outside the traversable route.
 for sign_ in [-1,1]:
  for k in 3:
   var pos:=Vector3(sign_*(18.0+k*2.1),4.0+k*2.6,17.0+k*9.3+sign_*2.1)
   _rock_fit(self,LEDGE_MESH,pos,Vector3(8.7,5.1,13.4),sign_*(.3+k*.3),m.ledge)
 # No invisible room fill, directional light or ambient override here.
 # The real source lights are installed by the dragon, lantern and ritual builders.
func _roof(parent:Node3D,center:Vector3,w:float,d:float,h:float)->void:
 var surf:=SurfaceTool.new();surf.begin(Mesh.PRIMITIVE_TRIANGLES)
 var rows:Array=[]
 for i in range(9):
  var t:=i/8.;var row:Array=[]
  for j in range(15):
   var u:=j/14.*2.-1.
   row.append(center+Vector3(u*w*.5*(1.-.50*t),h*(.10+.90*t*t)+.25*pow(absf(u),4.)*(1.-t),d*.50*(1.-t)))
  rows.append(row)
 for side in [-1,1]:
  for i in 8:
   for j in 14:
    for v:Vector3 in [rows[i][j],rows[i][j+1],rows[i+1][j],rows[i][j+1],rows[i+1][j+1],rows[i+1][j]]:
     var p:=v;p.z=center.z+(v.z-center.z)*side;surf.set_uv(Vector2(p.x,p.z)*.6);surf.add_vertex(p)
 surf.generate_normals();var roof_mat:StandardMaterial3D=m.roof.duplicate();roof_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 _mesh(parent,surf.commit(),Vector3.ZERO,roof_mat)
 for side in [-1,1]:
  for j in range(15):
   for i in 8:
    var a:Vector3=rows[i][j];var b:Vector3=rows[i+1][j];a.z=center.z+(a.z-center.z)*side;b.z=center.z+(b.z-center.z)*side
    _rod(parent,a,b,.035,m.jade)
 _rod(parent,center+Vector3(-w*.26,h,0),center+Vector3(w*.26,h,0),.11,m.gold)
func _pavilion(at:Vector3,s:float)->void:
 var p:=Node3D.new();add_child(p);p.position=at;p.scale=Vector3.ONE*s
 _box(p,Vector3(0,.14,0),Vector3(4.4,.28,3.9),m.jade)
 for x in [-1.75,1.75]:
  for z in [-1.45,1.45]:
   _cyl(p,Vector3(x,1.5,z),.14,.19,2.6,m.timber)
   _cyl(p,Vector3(x,.32,z),.23,.29,.26,m.stone,12)
 for z in [-1.45,1.45]:
  _box(p,Vector3(0,2.68,z),Vector3(3.8,.24,.23),m.timber)
 for x in [-1.75,1.75]:
  _box(p,Vector3(x,2.68,0),Vector3(.23,.24,3.2),m.timber)
 for z in [-1.44,1.44]:
  for j in 9:
   _box(p,Vector3(-1.60+j*.4,2.42,z),Vector3(.06,.26,.10),m.gold)
  for x in [-1.2,1.2]:
   for j in 5:
    _box(p,Vector3(x-.40+j*.20,1.53,z),Vector3(.038,1.33,.05),m.timber)
   for y in [1.06,1.47,1.88]:
    _box(p,Vector3(x,y,z),Vector3(.92,.054,.06),m.timber)
 _roof(p,Vector3(0,2.72,0),5.4,4.8,1.15)
 _box(p,Vector3(0,3.70,0),Vector3(2.4,.35,1.65),m.timber)
 _roof(p,Vector3(0,3.94,0),3.4,2.65,.76)
 _lantern(p,Vector3(-1.54,2.25,-1.43),false);_lantern(p,Vector3(1.54,2.25,-1.43),true)
func _lantern(p:Node3D,at:Vector3,jade:bool)->void:
 _sphere(p,at,Vector3(.45,.57,.45),m.jade_lamp if jade else m.lantern)
 for ring in [-.16,0.,.16]:
  var n:=_torus(p,at+Vector3.UP*ring,.205 if ring!=0. else .231,.012,m.gold)
 _cyl(p,at+Vector3.UP*.29,.10,.12,.07,m.gold)
 for i in 8:
  var a:=i*TAU/8.;_rod(p,at+Vector3(0,.32,0),at+Vector3(.23*cos(a),0,.23*sin(a)),.018,m.gold)
  _rod(p,at+Vector3(.23*cos(a),0,.23*sin(a)),at-Vector3.UP*.32,.014,m.gold)
 _cyl(p,at-Vector3.UP*.35,.095,.045,.2,m.gold)
 _light(p,at,Color("#78c9b5") if jade else Color("#ffac62"),2.20 if jade else 2.75,8.7)
 _source_halo(p,at,Color("#78c9b5") if jade else Color("#ffac62"),2.05,.25)
func _architecture()->void:
 # Far temple facade: exact curved-roof kit donor plus stone pier arch.
 for x in [-8.0,8.0]:
  var a:Node3D=GATE.instantiate();add_child(a);a.position=Vector3(x/1.25,0,31.5);a.scale=Vector3.ONE*4.5
 _pavilion(Vector3(-13.3,0,9.5),.98);_pavilion(Vector3(13.7,0,21.0),.93)
 _donor(self,CLIFF,Vector3(-11.5,.03,14.3),Vector3.ONE*3.2,PI)
 _donor(self,CLIFF,Vector3(11.5,.03,15.2),Vector3.ONE*3.2,PI)
 _pavilion(Vector3(-5.5,0,33.8),.96);_pavilion(Vector3(5.5,0,33.8),.96)
 # Carved, deep arched masonry aperture with collision only on the flanks.
 for side in [-1,1]:
  _donor(self,PLINTH_DONOR,Vector3(side*3.10,-.03,28.75),Vector3(1.42,1.02,1.45),0.)
  for z in [3.4,15.8,25.7,36.3]:
   var x:float=4.90 if z<20. else 6.00
   _donor(self,POST_DONOR,Vector3(side*x,0,z),Vector3.ONE*1.62,.15*side)
   _light(self,Vector3(side*x,1.27,z),Color("#f7a45e"),1.75,6.4)
  for j in 6:
   _box(self,Vector3(side*3.08,.52+j*.74,29.7),Vector3(1.18,.72,1.8),m.stone,true)
  _box(self,Vector3(side*5.1,2.08,29.7),Vector3(2.7,4.16,1.65),m.rock,true)
  for level in 5:
   for k in 3:
    _donor(self,WALL_DONOR,Vector3(side*5.1-.84+k*.84,level*.79,28.81),Vector3(1.08,1.96,.55),0.)
 for j in 15:
  var a:=j*PI/14.;var stone:=_box(self,Vector3(cos(a)*3.05,4.24+sin(a)*2.58,29.7),Vector3(.73,1.08,1.8),m.jade);stone.rotation.z=a-PI/2.
 _roof(self,Vector3(0,6.6,30),10.2,4.3,1.7)
 for z in [3.0,13.5,24.4]:
  for j in range(12):
   var x:float=-15.0+j*2.7;var y:=8.45+.010*(x*x)
   var next_x:=x+2.7;var next_y:=8.45+.010*(next_x*next_x)
   _rod(self,Vector3(x,y,z),Vector3(next_x,next_y,z),.042,m.dark)
   if j%3==0:_lantern(self,Vector3(x,y-.9,z),j%2==0)
   else:
    var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var banner:=Vector3(x,y-.68,z)
    for hstep in 8:
     for wstep in 4:
      var a:=hstep/8.;var b:=(hstep+1)/8.;var u:=wstep/4.;var v:=(wstep+1)/4.
      for q:Vector2 in [Vector2(u,a),Vector2(v,b),Vector2(v,a),Vector2(u,a),Vector2(u,b),Vector2(v,b)]:
       var xx:float=(q.x-.5)*.59+.05*sin(q.y*TAU+j)*q.y
       var yy:float=(.5-q.y)*1.12+.075*absf(q.x-.5)*q.y*q.y
       var zz:float=.075*sin(q.x*PI*2.+j)*q.y
       st.set_uv(q);st.add_vertex(banner+Vector3(xx,yy,zz))
    st.generate_normals();var mat:StandardMaterial3D=m.paper.duplicate();mat.cull_mode=BaseMaterial3D.CULL_DISABLED
    _mesh(self,st.commit(),Vector3.ZERO,mat)
    for k in 3:
     var base:=banner+Vector3(0,.31-.29*k,-.07)
     var mark:Array[Vector3]=[base+Vector3(-.15,-.045,0),base+Vector3(-.08,.055,0),base+Vector3(.08,.055,0),base+Vector3(.15,-.045,0)]
     _sweep(self,mark,[.010,.012,.012,.010],m.gold)
func _scenic_temple(at:Vector3,scale_:float,rear:bool)->void:
 # Distance-readable Chinese-inspired ruined terraces: carved stone piers, timber,
 # actual curved tile roof, warm windows and a deeper recess below the stairs.
 var p:=Node3D.new();add_child(p);p.position=at;p.scale=Vector3.ONE*scale_
 _rock_fit(p,LEDGE_MESH,Vector3(0,-2.55,.0),Vector3(9.6,7.6,6.2),.17,m.rock)
 _box(p,Vector3(0,-3.8,0.15),Vector3(5.25,8.2,3.8),m.wetrock)
 for step in 4:
  _box(p,Vector3(0,-.20+step*.24,-2.45+step*.36),Vector3(5.2,.22,.51),m.stone)
 _box(p,Vector3(0,.60,0),Vector3(6.0,.34,4.15),m.stone)
 for x in [-2.36,0.,2.36]:
  for z in [-1.54,1.48]:
   _cyl(p,Vector3(x,2.16,z),.15,.22,2.9,m.timber,12)
   _cyl(p,Vector3(x,.88,z),.29,.34,.28,m.jade,12)
 for x in [-1.65,1.65]:
  for z in [-1.51,1.48]:
   _box(p,Vector3(x,2.04,z),Vector3(1.02,1.52,.13),m.dark)
   for k in 4:
    _box(p,Vector3(x-.34+k*.23,2.04,z-.085),Vector3(.038,1.34,.08),m.gold)
   for k in 3:
    _box(p,Vector3(x,1.54+k*.49,z-.085),Vector3(.98,.04,.08),m.gold)
 if rear:
  _box(p,Vector3(0,2.10,1.57),Vector3(4.7,2.38,.16),m.rock)
 else:
  _sphere(p,Vector3(0,2.05,1.43),Vector3(.47,.58,.44),m.lantern)
 _roof(p,Vector3(0,3.59,0),7.05,5.14,1.45)
 if rear:
  _box(p,Vector3(0,4.78,0),Vector3(3.16,.42,2.38),m.timber)
  _roof(p,Vector3(0,5.05,0),4.45,3.64,1.05)
 for x in [-2.3,2.3]:
  _lantern(p,Vector3(x,3.0,-1.6),false)
func _mist_pad(parent:Node3D,at:Vector3,w:float,h:float,opacity:float,phase_:float)->void:
 for j in 3:
  var plane:=QuadMesh.new();plane.size=Vector2(w*(.86+.12*j),h*(.74+.17*j))
  var mat:=ShaderMaterial.new();mat.shader=MIST_ART;breathing_materials.append(mat);mat.set_shader_parameter("billow",BILLOW);mat.set_shader_parameter("tint",Color(.64,.83,.79,opacity/(1.+.18*j)));mat.set_shader_parameter("phase",phase_+j*1.76)
  var n:=_mesh(parent,plane,at+Vector3(0,.15*j,0),mat)
  n.rotation.y=j*PI/3.+.17*phase_
func _brazier(at:Vector3)->void:
 # Decorative ritual basin with real emitted light from the visible ember.
 _cyl(self,at+Vector3.UP*.12,.32,.49,.24,m.jade,16)
 _cyl(self,at+Vector3.UP*.38,.23,.25,.36,m.gold,16)
 _cyl(self,at+Vector3.UP*.65,.61,.23,.29,m.gold,24)
 _cyl(self,at+Vector3.UP*.78,.52,.50,.06,m.dark,24)
 for j in 7:
  var a:=float(j)*TAU/7.
  var p:=at+Vector3(cos(a)*.26,.86,sin(a)*.26)
  _sphere(self,p,Vector3(.23,.18,.23),m.lantern)
 for j in 3:
  var n:=_sphere(self,at+Vector3((j-1)*.13,1.04+.08*sin(j*2),.045*sin(j)),Vector3(.23,.47+.14*sin(j),.23),m.lantern)
  n.rotation.z=.14*sin(j*2.0)
 _light(self,at+Vector3.UP*1.12,Color("#ffb765"),3.55,10.4)
 _source_halo(self,at+Vector3.UP*1.02,Color("#ffb765"),2.45,.27)
func _local_ritual_lights()->void:
 for p:Vector3 in [Vector3(-4.7,0,.7),Vector3(4.8,0,5.9),Vector3(-4.7,0,17.8),Vector3(4.8,0,14.7),Vector3(-5.5,0,28.1),Vector3(5.5,0,28.1),Vector3(-4.1,0,36.2),Vector3(4.3,0,36.2)]:
  _brazier(p)
 # Real limited-distance sources just under the moving glowing liquid. The
 # scene lights the nearest rock ribs, not an invisible all-room fill.
 for p:Vector3 in [Vector3(-8,0,7.5),Vector3(8,0,8.4),Vector3(-9.5,0,17.5),Vector3(9.2,0,19.3),Vector3(-9.4,0,30.1),Vector3(9.6,0,34.1),Vector3(-15.8,0,22.2),Vector3(16.4,0,31.5),Vector3(0,0,50.2)]:
  var col:=Color("#d69843") if int(absf(p.x))%3 else Color("#a86ed0")
  var lamp:=_light(self,Vector3(p.x,water_height-.16,p.z),col,4.6,12.1)
  under_honey_lights.append(lamp)
func _beyond_vault()->void:
 # Far terraces are scenery only. Their roofs reveal distance and staggered
 # carved walkways while a true flooded channel leads beneath the giant head.
 # Replace generic repeated scenic temple meshes with original owner kit
 # structures including their sculpted supporting bedrock and UV atlas.
 _pack_fit(self,PACK_BALCONY,Vector3(-22,2.3,19.5),Vector3(7.8,10.6,8.1),PI*.50)
 _pack_fit(self,PACK_PAGODA,Vector3(23,4.9,29.2),Vector3(9.4,12.0,8.6),-PI*.46)
 _scenic_temple(Vector3(-15,4.6,44.3),1.20,true)
 _scenic_temple(Vector3(12.3,5.5,49.8),1.27,true)
 _scenic_temple(Vector3(0,1.1,55.8),1.48,true)
 for entry in [[Vector3(-18.3,4.5,19.2),false],[Vector3(19.7,7.0,28.9),true]]:
  _lantern(self,entry[0],entry[1])
 for pair in [[Vector3(-18.4,2.1,32.),-1],[Vector3(19.2,3.8,39.),1],[Vector3(-7.1,2.5,49.),-1]]:
  var p:Vector3=pair[0];var side:int=pair[1]
  _rock_fit(self,LEDGE_MESH,p-Vector3.UP*1.2,Vector3(7.7,3.7,6.8),float(side)*.5,m.rock)
  _donor(self,ARCH_DONOR,p+Vector3(0,.08,0),Vector3(2.4,2.1,2.1),float(side)*.9)
  _donor(self,CLIFF,p+Vector3(0,.38,1.6),Vector3.ONE*5.3,float(side)*.4)
 # Actual elevated springs flow over deeply overhanging cliffs into the
 # connected reservoir. Water begins in real sculpted rock cracks.
 var sources:Array[Vector3]=[Vector3(-24,8.7,25.0),Vector3(23.6,11.4,37.2),Vector3(-11.5,13.3,54.0)]
 for i in range(sources.size()):
  var p:=sources[i];var sign_:float=-1. if p.x<0 else 1.
  _rock_fit(self,LEDGE_MESH,p+Vector3(sign_*1.9,.65,.8),Vector3(7.2,5.4,7.0),sign_*.53,m.wetrock)
  _fall(p,1.45+i*.22)
 for i in 7:
  var p:=Vector3(-18.0+(i%4)*11.7,1.5+.4*sin(i),40.+(i/4)*13.)
  _mist_pad(self,p,9.4,3.7,.18,i*3.1)
 # Use the exact owner-provided modeled honey asset and authentic original
 # Bee-latis honey optics. These thicker amber trickles are on visible scenic
 # cliff faces; the three main falling mouths remain actual water.
 var honey_mat:=ShaderMaterial.new();honey_mat.shader=AUTHENTIC_HONEY_SHADER;honey_mat.set_shader_parameter("clarity",.84);honey_mat.set_shader_parameter("flow_speed",.68);honey_breath_materials.append(honey_mat)
 _rock_fit(self,AUTHENTIC_HONEY,Vector3(-21.0,2.10,29.4),Vector3(3.6,8.2,3.4),.25,honey_mat)
 _rock_fit(self,AUTHENTIC_HONEY,Vector3(20.9,4.0,43.5),Vector3(3.9,12.6,3.2),-.61,honey_mat)
 _light(self,Vector3(-20.9,2.6,29.4),Color("#e3ae5a"),3.1,10.5)
 for p:Vector3 in [Vector3(-17.5,8.9,29.4),Vector3(23.0,10.8,43.6),Vector3(-8.9,11.5,51.8)]:
  var crystal:=_sphere(self,p,Vector3(.48,.88,.36),m.jade_lamp);crystal.rotation.z=.21
  _light(self,p,Color("#9bcdb9"),1.85,6.7)
  _source_halo(self,p,Color("#9bcdb9"),1.4,.12)
 _light(self,Vector3(20.9,4.0,43.5),Color("#e3ae5a"),3.1,10.5)

func _sweep(p:Node3D,points:Array[Vector3],radii:Array[float],mat:Material)->MeshInstance3D:
 # Organic tapered loft, ring roughness and smooth normals, independent from the Hall.
 var s:=SurfaceTool.new();s.begin(Mesh.PRIMITIVE_TRIANGLES);var rings:Array=[]
 for i in points.size():
  var d:Vector3=(points[mini(points.size()-1,i+1)]-points[maxi(0,i-1)]).normalized()
  var u:=d.cross(Vector3.FORWARD).normalized()
  if u.length_squared()<.1:u=d.cross(Vector3.UP).normalized()
  var v:=d.cross(u).normalized();var row:Array=[]
  for j in 16:
   var a:=j*TAU/16.;var rad:=radii[i]*(1.+.07*sin(a*3.+i*.4))
   row.append(points[i]+rad*(cos(a)*u+sin(a)*v))
  rings.append(row)
 for i in range(rings.size()-1):
  for j in 16:
   var k:=(j+1)%16
   for vv:Vector3 in [rings[i][j],rings[i+1][j],rings[i+1][k],rings[i][j],rings[i+1][k],rings[i][k]]:
    s.set_uv(Vector2(vv.x+vv.z,vv.y)*.7);s.add_vertex(vv)
 s.generate_normals()
 var mm:StandardMaterial3D=mat.duplicate();mm.cull_mode=BaseMaterial3D.CULL_DISABLED
 return _mesh(p,s.commit(),Vector3.ZERO,mm)
func _dragon(at:Vector3,s:float,arch:bool,twist:float)->void:
 var p:=Node3D.new();add_child(p);p.position=at;p.scale=Vector3.ONE*s;p.rotation.y=twist
 # Serpentine neck and sculpted dragon head with separate cheeks, jaw, crest, horns, brows and whiskers.
 if not arch:
  var pts:Array[Vector3]=[];var rr:Array[float]=[]
  for i in 19:
   var t:=i/18.;pts.append(Vector3(.45*sin(t*4.0),t*2.28,.45*cos(t*3.0)));rr.append(lerpf(.69,.38,t))
  _sweep(p,pts,rr,m.dragon)
  for i in 12:
   var t:=i/12.;var q:=Vector3(.45*sin(t*4.),t*2.28,.45*cos(t*3.)-.42)
   _sphere(p,q,Vector3(lerpf(1.12,.66,t),.23,.28),m.scale)
 # Overlapping carved relief plates follow the curved neck, not a tiled flat surface.
  for ring in range(2,15):
   var t:=ring/18.;var cx:=.45*sin(t*4.);var cz:=.45*cos(t*3.);var rad:=lerpf(.69,.38,t)
   for j in 9:
    var a:=j*TAU/9.+.17*float(ring%2)
    var stone:=_sphere(p,Vector3(cx+rad*cos(a),t*2.28,cz+rad*sin(a)),Vector3(.26,.32,.12),m.scale)
    stone.rotation=Vector3(.20,a+PI*.5,.11*sin(j*2+ring))
 var h:=2.40 if arch else 2.43
 var q:=Vector3(0,h,0)
 _sphere(p,q,Vector3(1.55,1.26,1.18),m.dragon)
 _sphere(p,q+Vector3(0,-.12,-.64),Vector3(1.38,.66,.81),m.dragon)
 _sphere(p,q+Vector3(0,-.57,-.49),Vector3(1.2,.34,.89),m.scale)
 _sphere(p,q+Vector3(0,-.39,-.61),Vector3(1.01,.36,.22),m.dark)
 _sphere(p,q+Vector3(0,.09,-.90),Vector3(.60,.35,.43),m.scale)
 _light(p,q+Vector3(0,.21,-.80),Color("#ffc16d"),3.3,5.4)
 for side in [-1,1]:
  _sphere(p,q+Vector3(side*.53,-.10,-.36),Vector3(.66,.82,.91),m.scale)
  for j in 5:
   var a:=j*.17
   var pos:=q+Vector3(side*(.52+.05*sin(j)),.02-a*.42,-.80+.06*j)
   var n:=_sphere(p,pos,Vector3(.22,.14,.14),m.dragon);n.rotation.z=side*(.22+j*.12)
  _sphere(p,q+Vector3(side*.32,.19,-.56),Vector3(.38,.26,.21),m.eyes)
  _sphere(p,q+Vector3(side*.13,.10,-1.01),Vector3(.13,.11,.08),m.dark)
  var brow:Array[Vector3]=[q+Vector3(side*.13,.32,-.64),q+Vector3(side*.37,.42,-.65),q+Vector3(side*.61,.47,-.53),q+Vector3(side*.76,.59,-.35)]
  _sweep(p,brow,[.12,.15,.11,.018],m.dragon)
  var horn:Array[Vector3]=[q+Vector3(side*.38,.52,.14),q+Vector3(side*.63,.77,.17),q+Vector3(side*.66,1.14,.21),q+Vector3(side*.58,1.49,.34)]
  _sweep(p,horn,[.23,.17,.09,.015],m.gold)
  for j in 4:
   var a:=q+Vector3(side*(.52+.06*j),.32-.23*j,.16)
   var fins:Array[Vector3]=[a,a+Vector3(side*.25,.12,.03),a+Vector3(side*(.53-j*.05),.27,.25)]
   _sweep(p,fins,[.19,.14,.012],m.dragon)
  var whisker:Array[Vector3]=[]
  for j in 16:
   var t:=j/15.;whisker.append(q+Vector3(side*(.46+t*.76),-.17+.23*sin(t*PI*1.5),-.89-.14*sin(t*PI)))
  var rr:Array[float]=[]
  for j in 16:rr.append(lerpf(.042,.005,j/15.))
  _sweep(p,whisker,rr,m.gold)
  for j in 4:
   var pos:=q+Vector3(side*(.22+.12*j),-.37,-.94+.085*j)
   _cyl(p,pos,0.035,.008,.18+.05*float(j==3),m.gold,12)
 # Central relief forehead scales and brass brow ring accent.
 for j in 4:
  var n:=_sphere(p,q+Vector3(0,.24+j*.10,-.51+.045*j),Vector3(.26,.19,.13),m.scale)
  n.rotation.z=PI/4.
 for j in 5:
  var a:=q+Vector3(0,.55-.08*j,.27+.12*j)
  var crest:Array[Vector3]=[a,a+Vector3(0,.26,.06),a+Vector3(0,.49-.05*j,.32)]
  _sweep(p,crest,[.18,.13,.01],m.dragon)
 # Water originates beneath the open jaw. At arch the visible waterfall sits
 # behind the passage and does not introduce a hidden obstacle.
 var source:=p.to_global(q+Vector3(0,-.57,-.90))
 if arch:source=p.to_global(q+Vector3(0,-.56,-.92))
 _fall(to_local(source),.9 if arch else 1.10,.04 if arch else -INF)
func _fall(at:Vector3,w:float,floor_:float=-INF)->void:
 var p:=Node3D.new();add_child(p);p.position=at;streams.append(p);stream_bases.append(at);stream_floor.append(floor_)
 for sheet in 3:
  var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
  for j in 24:
   var a:=float(j)/24.;var b:=float(j+1)/24.
   for k in 10:
    var u:=float(k)/10.;var v:=float(k+1)/10.
    for q:Vector2 in [Vector2(u,a),Vector2(v,b),Vector2(v,a),Vector2(u,a),Vector2(u,b),Vector2(v,b)]:
     var width:=w*(.76+.28*q.y*q.y+.06*sin(q.y*8.+sheet))
     var pos:=Vector3((q.x-.5)*width+(sheet-1)*w*.19,.5-q.y,.13*sin(q.y*6.5+sheet*1.4)+sheet*.10)
     st.set_uv(q);st.add_vertex(pos)
  st.generate_normals()
  var mat:=ShaderMaterial.new();mat.shader=FALL_ART;breathing_materials.append(mat)
  mat.set_shader_parameter("phase",float(sheet)*2.1+at.x*.13)
  mat.set_shader_parameter("tint",Color("#a3d9ca") if sheet%2==0 else Color("#8ebfaf"))
  _mesh(p,st.commit(),Vector3.ZERO,mat)
 var impact:=Node3D.new();add_child(impact);impact.position=Vector3(at.x,water_height+.10,at.z);impact_mists.append(impact)
 _mist_pad(impact,Vector3(0,.67,0),w*4.5,1.55,.37,at.x*.21)
 _mist_pad(impact,Vector3(0,.23,0),w*6.2,.75,.21,at.z*.13)
 # A small actual luminous splash/foam source lights the mist and nearby
 # bedrock from the reservoir itself. No external room fill.
 var glow:=Color("#a8d9ca") if streams.size()<=3 else Color("#e0b679")
 _light(impact,Vector3(0,.22,0),glow,2.6,5.6)
 _source_halo(impact,Vector3(0,.22,0),glow,w*2.35,.21)
 # Native existing SmokePlume controller and billow atlas: real moving puff
 # particles, locally recolored as cool water vapor, never a scene overlay.
 var vapor=AUTHENTIC_SMOKE.new().build(Vector3(at.x,water_height+.15,at.z),"kiln")
 vapor.how=vapor.how.duplicate()
 vapor.how.from=.52*w;vapor.how.up=.31;vapor.how.hot=.22;vapor.how.cool=.36
 vapor.how.grow=.20;vapor.how.thick=.52;vapor.how.thin=.60;vapor.how.life=5.1
 vapor.tint=Color("#a7d1c7") if streams.size()%3 else Color("#c2b3d0")
 add_child(vapor);vapor_sources.append(vapor)
func _sluice(at:Vector3,title:String)->void:
 _cyl(self,at+Vector3.UP*.34,.34,.47,.64,m.jade)
 var rotor:=Node3D.new();add_child(rotor);rotor.position=at+Vector3.UP*1.06
 var t:=_torus(rotor,Vector3.ZERO,.47,.075,m.gold);t.rotation.x=PI/2.
 for i in 6:
  var a:=i*TAU/6.;_rod(rotor,Vector3.ZERO,Vector3(cos(a)*.48,sin(a)*.48,0),.055,m.gold)
 _sphere(rotor,Vector3.ZERO,Vector3.ONE*.22,m.dragon)
 rotors.append(rotor)
 var label:=Label3D.new();label.text=title;label.font_size=45;label.pixel_size=.006;label.outline_size=8;label.billboard=BaseMaterial3D.BILLBOARD_ENABLED;label.modulate=Color("#f2dfb1");add_child(label);label.position=at+Vector3.UP*1.91;notices.append(label)
func _altar(at:Vector3)->void:
 _cyl(self,at+Vector3.UP*.08,.91,1.17,.16,m.stone,8)
 _cyl(self,at+Vector3.UP*.27,.66,.87,.25,m.gold,12)
 for i in 8:
  var a:=i*TAU/8.;var e:=Vector3(cos(a),0,sin(a))
  var path:Array[Vector3]=[at+Vector3.UP*.32+e*.28,at+Vector3.UP*.47+e*.68,at+Vector3.UP*.86+e*.64,at+Vector3.UP*1.14+e*.40]
  _sweep(self,path,[.12,.15,.085,.012],m.gold)
 pearl=Node3D.new();add_child(pearl);pearl.position=at+Vector3.UP*1.32
 pearl_globe=_sphere(pearl,Vector3.ZERO,Vector3.ONE*1.25,m.pearl)
 for i in 3:
  var ring:=_torus(pearl,Vector3.ZERO,.74+.09*i,.014,m.gold);ring.rotation=Vector3(.34+i*.62,i*.5,.55*i)
 pearl_light=_light(self,at+Vector3.UP*1.42,Color("#ffe8aa"),2.8,5.6)
 _source_halo(pearl,Vector3.ZERO,Color("#ffe8aa"),2.6,.24)
 var l:=Label3D.new();l.text="DRAGON PEARL";l.font_size=45;l.pixel_size=.006;l.outline_size=8;l.billboard=BaseMaterial3D.BILLBOARD_ENABLED;pearl.add_child(l);l.position.y=1.03

## Presentation only: restrained brass detent and local water release.
func play_valve_audio(index:int)->void:
 if index<0 or index>1:return
 var at:=A if index==0 else B
 MECHANISM_AUDIO.play(self,"valve",index,at+Vector3.UP*.9,1.0 if index==0 else .89)
 MECHANISM_AUDIO.play(self,"sluice",index,at+Vector3.UP*.25,1.0 if index==0 else .87)
