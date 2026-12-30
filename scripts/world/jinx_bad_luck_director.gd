extends Node3D
## Future resident-local owner of the curse after a certified actual Jinx hit.
## The real creature and Main registration are intentionally not supplied by
## this review pass. No user/guest input can issue a curse. A real path warning
## is called by that encounter only, never by idle ambient narration.
const STATE=preload("res://scripts/world/jinx_bad_luck_state.gd")
const PLAN=preload("res://scripts/world/jinx_drop_planner.gd")
const DROP=preload("res://scripts/world/jinx_weighted_drop.gd")
const RAT=preload("res://scripts/world/jinx_cleanup_worker.gd")
const TOW=preload("res://scripts/world/jinx_heavy_tow_worker.gd")
const GATE=preload("res://scripts/story/voice_scene_gate.gd")
const LAN=preload("res://scripts/world/jinx_lan_wire.gd")
const SOURCE_ACTOR="res://scripts/world/jinx_encounter.gd" # future genuine owner model
const PROPS={"piano":"res://scripts/world/jinx_piano_asset.gd","anchor":"res://scripts/world/jinx_anchor_asset.gd"}
const WARNING_TIME:=.75
const MAX_WORLD_DROPS:=6
var main:Node
var state=STATE.new()
var pending:Dictionary={}
var live:Array=[]
var _last_kind:Dictionary={}
var _seat_leases:Dictionary={}
var _npc_targets:Dictionary={}
var _rng:=RandomNumberGenerator.new()
var _drops_started:=0
var _cleanup_workers:=0
var _actual_hits:=0
var lan_directional:=false
var _wire_serial:=0

func setup(host:Node)->Node3D:
 main=host
 name="JinxBadLuckDirector"
 _rng.randomize()
 return self

func _ordinary_world()->bool:
 if not is_instance_valid(main) or not main.is_playing():return false
 if "guest" in main and main.guest:return false
 # Guest simulations remain inert. Resident host only, exact directional
 # sprite presentation, with per-entity admission; streamed transport stays off.
 if "net" in main and is_instance_valid(main.net) and int(main.net.mode)!=0:
  if int(main.net.mode)!=1 or not lan_directional or not LAN.resident(main.net) or main.net.get("jinx_wire")==null:return false
 if main.has_method("streamed_lan_guest") and main.streamed_lan_guest():return false
 return true

func _seat(slot:int):
 if not is_instance_valid(main):return null
 for pl in main.players:
  if pl.slot==slot and not pl.leaving:
   if pl.remote and (not is_instance_valid(main.net) or LAN.remote_peer(main.net,slot,pl.pet,false)<=0):return null
   return pl
 return null

func _player(slot:int):
 var pl=_seat(slot)
 return pl.pet if pl!=null else null

func slot_for(source:Node3D)->int:
 if not is_instance_valid(source) or not is_instance_valid(main):return 0
 for pl in main.players:
  if not pl.leaving and pl.pet==source and _seat(pl.slot)==pl:return int(pl.slot)
 return 0

func _seat_id(slot:int)->Array:
 var pl=_seat(slot)
 var p=_player(slot)
 if not is_instance_valid(pl) or not is_instance_valid(p):return []
 var peer:int=LAN.remote_peer(main.net,slot,p,false) if pl.remote else 0
 return [pl.get_instance_id(),p.get_instance_id(),peer]

func _player_lease_ok(slot:int)->bool:
 return not _seat_leases.has(slot) or _seat_leases[slot]==_seat_id(slot)

func _npc_identity(n)->bool:
 if not is_instance_valid(main) or not is_instance_valid(n) or not n is CharacterBody3D:return false
 if n.get_script()==null or n.get_script().resource_path!="res://scripts/npc.gd" or not n.is_in_group("folk"):return false
 if not "folk" in main or not is_instance_valid(main.folk) or n.folk!=main.folk or not n in main.folk.all:return false
 if n.role in ["bear","queenbee","ram","ratkid","chick","camp_chick","dimension_guide","mayor_chuanshan","medusa","keeper","gomez","farm_cat"]:return false
 if n.extra.has("checkpoint_bear_controller") or n.extra.has("opening_story_target") or n.extra.has("hide_seek_mode") or n.is_in_group("pit_sparrer"):return false
 return not n.puppet

func _npc_eligible(n,require_power:=false)->bool:
 if not _ordinary_world() or GATE.cinematic(main) or not _npc_identity(n) or n.hidden_for_player or not n.is_visible_in_tree() or is_instance_valid(n.riding):return false
 if n.has_method("has_visual") and not n.has_visual():return false
 if require_power and (n.power not in ["honey","giant"] or n.power_t>n.power_until or n.state in ["flung","down","listen"] or is_instance_valid(n.listening_to)):return false
 # Do not spend native physics or create unseen mishaps beyond players.
 for pl in main.players:
  if not pl.leaving and _eligible(pl.slot,pl.pet) and pl.pet.global_position.distance_to(n.global_position)<40.:return true
 return false

func _target(key:Variant):
 if key is int:
  return _player(key) if _player_lease_ok(key) else null
 var ref=_npc_targets.get(key)
 return ref.get_ref() if ref is WeakRef else null

func _target_eligible(key:Variant,p)->bool:
 return _eligible(key,p) if key is int else _npc_eligible(p)

func _face(p)->Vector3:
 if p.facing is Vector3:return p.facing
 return Vector3(sin(float(p.facing)),0.,cos(float(p.facing)))

func _eligible(slot:int,p)->bool:
 if not _ordinary_world() or GATE.cinematic(main) or not is_instance_valid(p) or not p.is_visible_in_tree() or main.menu_for(slot)!=null:return false
 for flag in ["fainted","roster_dormant","bubble_visit","frozen","puppet","death_active"]:
  if flag in p and p.get(flag)==true:return false
 var pl=_seat(slot)
 if pl==null or pl.pet!=p:return false
 if pl.remote and LAN.remote_peer(main.net,slot,p,true)<=0:return false
 if not _player_lease_ok(slot):return false
 if "controlled" in p and not p.controlled:return false
 if "menu_input_blocked" in p and p.menu_input_blocked:return false
 if p.has_method("can_return_to_checkpoint") and not p.can_return_to_checkpoint():return false
 if main.has_method("dungeon_has_visit") and main.dungeon_has_visit(slot):return false
 for key in ["niu_mirror_review","fengxi_mirror_review","xianhe_mirror_review","dev_encounter_practice"]:
  if p.has_meta(key):return false
 return true

## Only the future authenticated creature's actual hit callback calls this.
## That source must verify the direct collision/attack, then atomically spend
## the rare encounter. Presently no such source/mesh exists, so fails closed.
func claim_actual_hit(actor:Node3D,slot:int,incident:int)->bool:
 if not _ordinary_world() or not is_instance_valid(actor) or actor.get_script()==null or actor.get_script().resource_path!=SOURCE_ACTOR:return false
 var p=_player(slot)
 if not _eligible(slot,p) or state.active.has(slot) or not actor.has_method("consume_jinx_hit") or not _remote_visual_ready(slot,p,"actor:%d"%incident):return false
 if not actor.consume_jinx_hit(p,incident):return false
 if not state.begin(slot,incident,_rng.randi()):return false
 _seat_leases[slot]=_seat_id(slot)
 return true

## An ambient powered aggressor claims its own ObjectID, never P1 or the
## nearest observer. The NPC need not still have power when the mishaps land.
func claim_actual_npc_hit(actor:Node3D,source:CharacterBody3D,incident:int)->bool:
 if not _ordinary_world() or not is_instance_valid(actor) or actor.get_script()==null or actor.get_script().resource_path!=SOURCE_ACTOR:return false
 if not _npc_eligible(source,true) or not actor.has_method("consume_jinx_hit"):return false
 var key:=STATE.npc_key(source.get_instance_id())
 if state.active.has(key):return false
 var n:=0
 for k in state.active:
  if k is String:n+=1
 if n>=3:return false
 if not actor.consume_jinx_hit(source,incident):return false
 if not state.begin_npc(source.get_instance_id(),incident,_rng.randi()):return false
 _npc_targets[key]=weakref(source)
 return true

func warn_actual_crossing(actor:Node3D,slot:int,incident:int,before:Vector3,after:Vector3)->bool:
 if not _ordinary_world() or not is_instance_valid(actor) or actor.get_script()==null or actor.get_script().resource_path!=SOURCE_ACTOR:return false
 var p=_player(slot)
 if not _eligible(slot,p) or not state.crosses_path(p.global_position,p.velocity,before,after):return false
 var pl=_seat(slot)
 if pl.remote:
  if not _remote_visual_ready(slot,p,"actor:%d"%incident):return false
  return state.warning_once(slot,incident,true) and main.net.jinx_wire.host_warn(main.net,slot,p,"actor:%d"%incident,incident)
 if not "narrator" in main or not is_instance_valid(main.narrator) or not main.narrator.can_warn_jinx():return false
 return state.warning_once(slot,incident,true) and main.narrator.warn_jinx(p)

func _exclude(p)->Array[RID]:
 var out:Array[RID]=[]
 if p is CollisionObject3D:out.append(p.get_rid())
 return out

func _shadow(at:Vector3,size:Vector2)->MeshInstance3D:
 var n:=MeshInstance3D.new()
 n.name="JinxIncomingShadow"
 var mesh:=CylinderMesh.new();mesh.height=.012;mesh.top_radius=.5;mesh.bottom_radius=.5;mesh.radial_segments=32
 var m:=StandardMaterial3D.new();m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;m.albedo_color=Color(.06,.03,.08,.50)
 mesh.material=m;n.mesh=mesh;n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(n);n.global_position=at+Vector3.UP*.035;n.scale=Vector3(size.x*.3,1.,size.y*.3)
 return n

func _dispose_pending(slot:Variant)->void:
 if not pending.has(slot):return
 var r:Dictionary=pending[slot]
 if is_instance_valid(r.shadow):r.shadow.queue_free()
 if is_instance_valid(r.data.art) and r.data.art.get_parent()==null:r.data.art.free()
 pending.erase(slot)

func _prepare(slot:Variant,p)->void:
 if pending.has(slot) or live.size()>=MAX_WORLD_DROPS:return
 for row in live:
  var d=row.drop.get_ref()
  if row.slot==slot and is_instance_valid(d) and not d._impact:return
 var kinds:Array=PROPS.keys()
 var prior=_last_kind.get(slot,"")
 if kinds.size()>1 and _rng.randi_range(0,1)==1:kinds.reverse()
 if kinds.size()>1 and kinds[0]==prior:kinds.reverse()
 for kind in kinds:
  var path:String=PROPS[kind]
  if not ResourceLoader.exists(path):continue
  var data:Dictionary=load(path).build()
  if data.is_empty():continue
  var bounds:AABB=data.bounds
  # Conservative yaw envelope for the intact object.
  var radius:=Vector2(bounds.size.x,bounds.size.z).length()
  var size:=Vector3(radius,bounds.size.y,radius)
  var plan:=PLAN.choose(get_world_3d().direct_space_state,p.global_position,p.velocity,size,_exclude(p),7.0)
  if plan.is_empty():
   data.art.free();continue
  _wire_serial+=1
  pending[slot]={"data":data,"kind":kind,"plan":plan,"size":size,"left":WARNING_TIME,"target":weakref(p),"facing":_face(p),"shadow":_shadow(plan.ground,plan.footprint),"wire_key":"drop:%d"%_wire_serial,"admitted":false,"wait":2.0}
  _last_kind[slot]=kind
  return

func _drop_now(slot:Variant,r:Dictionary,p)->void:
 if live.size()>=MAX_WORLD_DROPS or not _hazard_ready(slot,p,r) or not PLAN.still_clear(get_world_3d().direct_space_state,r.plan,r.size,_exclude(p)):
  _dispose_pending(slot);return
 var drop:=DROP.new()
 var data:Dictionary=r.data
 if not drop.configure(r.kind,data.art,data.shape,p,data.fragments):
  drop.free();_dispose_pending(slot);return
 if data.has("center_of_mass") and data.center_of_mass is Vector3:
  drop.center_of_mass_mode=RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
  drop.center_of_mass=data.center_of_mass
 drop.lan_key=r.wire_key
 drop.lan_guard=func(body:PhysicsBody3D):_protect_body(body,r.wire_key)
 add_child(drop)
 drop.global_position=r.plan.spawn
 _protect_body(drop,r.wire_key)
 drop.rotation.y=_rng.randf_range(-PI,PI)
 drop.angular_velocity=Vector3(0.0,_rng.randf_range(-.55,.55),0.0)
 var ref:WeakRef=weakref(drop)
 live.append({"drop":ref,"slot":slot,"kind":r.kind,"facing":r.facing,"ring":data.get("ring_local",Vector3.ZERO),"age":0.0,"wire_key":r.wire_key,"plan":r.plan})
 _drops_started+=1
 var facing:Vector3=r.facing
 var ring:Vector3=data.get("ring_local",Vector3.ZERO)
 drop.actual_target_contact.connect(func(target,speed,mass):_hit(slot,target,drop,speed,mass))
 drop.material_impact.connect(func(kind,speed,mass,energy,at,broke):_impact_audio(kind,mass,at,broke))
 drop.cleanup_ready.connect(func(at,parts):_cleanup(drop,at,facing,ring,parts))
 if is_instance_valid(r.shadow):r.shadow.queue_free()
 pending.erase(slot)
 var s=get_node_or_null("/root/Sfx")
 if is_instance_valid(s):s.play("whoosh",drop.global_position,-12.0,.85,.1)

func _hit(slot:Variant,target:Node3D,drop:Node3D,speed:float,mass:float)->void:
 if target!=_target(slot) or not _target_eligible(slot,target):return
 if slot is int and not _remote_visual_ready(slot,target,drop.lan_key):return
 var d:Vector3=(target.global_position-drop.global_position).slide(Vector3.UP)
 if d.length_squared()<.001:d=_face(target)
 if slot is int:
  if not target.has_method("knocked"):return
  target.knocked(d.normalized()*clampf(speed*.18,1.3,2.5))
 else:
  if not target.has_method("get_hit") or target.state=="down":return
  # Native townfolk impact response, wild heavy object, no player grudge.
  target.get_hit(d.normalized(),clampf(.5+mass/160.+speed*.035,.9,1.5),null)
 _actual_hits+=1
 if main.has_method("feel"):main.feel(target.global_position,clampf(mass/160.,.25,1.),6.0)

func _impact_audio(kind:String,mass:float,at:Vector3,broke:bool)->void:
 if not _ordinary_world() or GATE.cinematic(main):return
 var s=get_node_or_null("/root/Sfx")
 if not is_instance_valid(s):return
 var cue:="metal" if kind=="anchor" else "ceramic_break" if kind=="pot" and broke else "wood_metal"
 var has_contact:bool=s.play_contact(cue,at,-7.0,.75 if kind=="anchor" else .90) if s.has_method("play_contact") else false
 if not has_contact:
  s.play("thud",at,-6.0,.75,clampf(mass/160.,.15,.95))
 elif s.has_method("rumble_at"):
  s.rumble_at(at,clampf(mass/160.,.15,.95),12.)

func _cleanup(drop:RigidBody3D,at:Vector3,facing:Vector3,ring:Vector3,parts:Array)->void:
 if not _ordinary_world():return
 var worker:Node3D
 if parts.size()==1 and parts[0]==drop and drop.mass>40 and drop.kind=="anchor":
  worker=TOW.new()
  add_child(worker)
  if not worker.begin(drop,at,facing,ring):worker.queue_free();return
 else:
  worker=RAT.new()
  add_child(worker)
  if not worker.begin(drop,at,facing,parts):worker.queue_free();return
 _cleanup_workers+=1
 _wire_serial+=1
 worker.set_meta("jinx_wire_key","rat:%d"%_wire_serial)

func _clear()->void:
 for slot in pending.keys():_dispose_pending(slot)
 for row in live:
  var d=row.drop.get_ref()
  if is_instance_valid(d):d.queue_free()
 live.clear()
 for child in get_children():
  if is_instance_valid(child) and not child.is_queued_for_deletion():child.queue_free()
 state.clear()
 _last_kind.clear()
 _seat_leases.clear()
 _npc_targets.clear()

func _physics_process(delta:float)->void:
 if not _ordinary_world():
  if not pending.is_empty() or not live.is_empty() or not state.active.is_empty() or get_child_count()>0:_clear()
  return
 refresh_lan_collisions()
 var eligible:Array=[]
 for slot in state.active.keys():
  var p=_target(slot)
  if not is_instance_valid(p) or (slot is String and not _npc_identity(p)):
   state.cancel_target(slot)
  elif slot is String:
   # NPC clocks finish in ordinary world time even when nobody is nearby;
   # skip their unsafe/offscreen drop rather than build a backlog.
   if not GATE.cinematic(main):eligible.append(slot)
  elif _target_eligible(slot,p):eligible.append(slot)
 for slot in pending.keys():
  var r:Dictionary=pending[slot]
  var p=_target(slot)
  if not _target_eligible(slot,p) or p!=r.target.get_ref():
   _dispose_pending(slot);continue
  if not _hazard_ready(slot,p,r):
   if r.admitted:_dispose_pending(slot);continue
   r.wait-=delta
   if r.wait<=0.:_dispose_pending(slot)
   continue
  r.admitted=true
  r.left-=delta
  var k:=clampf(1.0-r.left/WARNING_TIME,0.0,1.0)
  r.shadow.scale=Vector3(r.plan.footprint.x*lerpf(.3,1.,k),1.,r.plan.footprint.y*lerpf(.3,1.,k))
  if r.left<=0.:_drop_now(slot,r,p)
 for event in state.advance(delta,eligible):
  var p=_target(event.target)
  if _target_eligible(event.target,p):_prepare(event.target,p)
 var remaining:Array=[]
 for row in live:
  var d=row.drop.get_ref()
  if not is_instance_valid(d) or d.is_queued_for_deletion():continue
  row.age+=delta
  if row.age>35.0:
   var near:=false
   for pl in main.players:
    if not pl.leaving and is_instance_valid(pl.pet) and pl.pet.global_position.distance_to(d.global_position)<40.0:
     near=true;break
   if not near:d.queue_free();continue
  remaining.append(row)
 live=remaining
 # Preserve the target lease for the final in-flight prop, and then release.
 for key in _seat_leases.keys():
  if not state.active.has(key) and not pending.has(key) and not live.any(func(row):return row.slot==key):_seat_leases.erase(key)
 for key in _npc_targets.keys():
  if not state.active.has(key) and not pending.has(key) and not live.any(func(row):return row.slot==key):_npc_targets.erase(key)

func _exit_tree()->void:
 for r in pending.values():
  if is_instance_valid(r.data.art) and r.data.art.get_parent()==null:r.data.art.free()
 pending.clear()

func _remote_visual_ready(slot:int,p:Node,key:String)->bool:
 var pl=_seat(slot)
 if pl==null or pl.pet!=p:return false
 if not pl.remote:return true
 return is_instance_valid(main.net) and main.net.jinx_wire.ready_for(main.net,slot,p,key)

func _hazard_ready(slot:Variant,p:Node,r:Dictionary)->bool:
 if not "net" in main or not is_instance_valid(main.net) or int(main.net.mode)==0:return true
 if not _ordinary_world():return false
 if slot is int and not _remote_visual_ready(slot,p,r.wire_key):return false
 return main.net.jinx_wire.clear_for_nearby(main.net,r.plan.ground,r.wire_key,40.)

func _protect_body(body:PhysicsBody3D,key:String)->void:
 if not is_instance_valid(main) or not "net" in main or not is_instance_valid(main.net) or main.net.get("jinx_wire")==null:return
 main.net.jinx_wire.protect_body(main.net,body,key)

func refresh_lan_collisions()->void:
 for row in live:
  var d=row.drop.get_ref()
  if not is_instance_valid(d):continue
  _protect_body(d,row.wire_key)
  for piece in d.pieces:
   if is_instance_valid(piece):_protect_body(piece,row.wire_key)

func network_entities()->Dictionary:
 var out:Dictionary={}
 for r in pending.values():
  out[r.wire_key]=["drop",r.plan.ground,0,"warn",[r.kind,Transform3D(Basis.IDENTITY,r.plan.spawn),r.plan.ground,r.plan.footprint,lerpf(.3,1.,clampf(1.-r.left/WARNING_TIME,0.,1.)),PackedFloat32Array(),r.plan.ground,false]]
 for row in live:
  var d=row.drop.get_ref()
  if not is_instance_valid(d) or d.is_queued_for_deletion():continue
  var packet:Array=d.network_row(row.plan)
  if not packet.is_empty():out[row.wire_key]=packet
 for child in get_children():
  if not child.has_meta("jinx_wire_key") or child.is_queued_for_deletion() or not child.has_method("network_row"):continue
  var packet:Array=child.network_row()
  if not packet.is_empty():out[str(child.get_meta("jinx_wire_key"))]=packet
 return out
