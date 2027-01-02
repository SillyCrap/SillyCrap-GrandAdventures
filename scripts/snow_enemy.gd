extends CharacterBody3D
## Actual owner-supplied Pom-Eye / General Pom-Kai. Local pack members use
## Pet.get_hit / Pet.knocked; no new economy, player HUD or narrative reward.
const EYE_PATH := "res://assets/models/folk/snow_enemies/pom_eye/pom_eye.gltf"
const GENERAL_PATH := "res://assets/models/folk/snow_enemies/general_pom_kai/general_pom_kai.gltf"
const MODEL_PATHS := [EYE_PATH,GENERAL_PATH]
static var _warm_users:Dictionary={}
static var _warm_requests:Dictionary={}
static var _warm_scenes:Dictionary={}

## Keep the engine's threaded lease alive only while it really exists.
## SceneTree owns this short-lived poll, not a removable encounter director.
## No pending load is joined or retried from the cleanup heartbeat.
static func _collect_warm_requests()->void:
 for id in _warm_users.keys():
  var owner=_warm_users[id].get_ref()
  if not is_instance_valid(owner) or not owner.is_inside_tree():_warm_users.erase(id)
 for path in _warm_requests.keys():
  var status:=ResourceLoader.load_threaded_get_status(path)
  if status==ResourceLoader.THREAD_LOAD_LOADED or status==ResourceLoader.THREAD_LOAD_FAILED:
   var scene:=ResourceLoader.load_threaded_get(path) as PackedScene
   _warm_requests.erase(path)
   if scene and not _warm_users.is_empty():_warm_scenes[path]=scene
  elif status==ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:_warm_requests.erase(path)
 if _warm_users.is_empty():_warm_scenes.clear()

static func _poll_warm_frame(tree:SceneTree)->void:
 _collect_warm_requests()
 if _warm_requests.is_empty():
  var callback:=_poll_warm_frame.bind(tree)
  if tree.process_frame.is_connected(callback):tree.process_frame.disconnect(callback)

static func _watch_warm_requests(tree:SceneTree)->void:
 if tree==null or _warm_requests.is_empty():return
 var callback:=_poll_warm_frame.bind(tree)
 if not tree.process_frame.is_connected(callback):tree.process_frame.connect(callback)

## Actual approach directors retain only the two authored scenes while at
## least one real local player is near an encounter. Never preload at boot.
static func _release_warm_owner(id:int)->void:
 _warm_users.erase(id)
 _collect_warm_requests()

static func prefetch_for(owner:Node,wanted:bool)->void:
 if wanted and owner.is_inside_tree():
  var id:=owner.get_instance_id()
  _warm_users[id]=weakref(owner)
  var callback:=_release_warm_owner.bind(id)
  if not owner.tree_exiting.is_connected(callback):owner.tree_exiting.connect(callback,CONNECT_ONE_SHOT)
 else:_warm_users.erase(owner.get_instance_id())
 _collect_warm_requests()
 if not _warm_users.is_empty():
  for path in MODEL_PATHS:
   if not _warm_scenes.has(path) and not _warm_requests.has(path):
    if ResourceLoader.load_threaded_request(path,"PackedScene")==OK:_warm_requests[path]=true
 if owner.is_inside_tree():_watch_warm_requests(owner.get_tree())

static func _model_scene(big:bool)->PackedScene:
 var path:String=GENERAL_PATH if big else EYE_PATH
 if _warm_scenes.has(path):return _warm_scenes[path]
 if _warm_requests.has(path):
  var warmed:=ResourceLoader.load_threaded_get(path) as PackedScene
  _warm_requests.erase(path)
  if warmed:
   if not _warm_users.is_empty():_warm_scenes[path]=warmed
   return warmed
 return load(path) as PackedScene
const COMMANDER_LIDS := preload("res://scripts/commander_blink_driver.gd")
const POM_EYE_LIDS := preload("res://scripts/pom_eye_eyelids.gd")
const GENERAL_SECONDARY := preload("res://scripts/general_secondary_motion.gd")
const POM_EYE_SECONDARY := preload("res://scripts/pom_eye_secondary_motion.gd")
const COMMANDER_SNOW_FIT := preload("res://scripts/commander_snow_fit.gd")
const DIMENSION_ANIME_FX := preload("res://scripts/dimension_anime_fx.gd")
const DEFEAT_SNOW := preload("res://scripts/effects/snow_defeat_splat.gd")
static var commander_snow_meshes:Array[ArrayMesh]=[]
var network_replica := false
var _network_revision := -1
var _combat_camera_received_ms := -100000
var combat_camera_member := false
var _network_position := Vector3.ZERO
var _network_mesh := Transform3D.IDENTITY
var controller: Node3D
var commander := false
var life := 2
var maximum_life := 2
var hits_taken := 0
var ram_epochs := {}
var stagger_until := 0.0
# Stomps are harmless throws, not ram damage. A separate stun deadline
# cannot be shortened by a follow-up deliberate hit or refreshed every tick.
const STOMP_SECONDS := 1.4
const TOP_NORMAL := .74
var stomp_until := 0.0
var stomp_count := 0
var crown_collision: CollisionShape3D
var _stomp_marker: Sprite3D
var _stomp_visual_on := false
var zone_id := ""
var retire_after_defeat := false
# Retreat is visual only. The encounter ledger and its hit permissions
# are reset immediately by the owning ordinary director.
const BURROW_SECONDS := .64
var burrow_left := 0.0
var burrow_from := 0.0
var burrow_to := 0.0
var snow_cap: BoneAttachment3D
var cap_attachments:Array[BoneAttachment3D]=[]
var commander_fx_skeleton:Skeleton3D
var commander_claw_anchor:BoneAttachment3D
var commander_claw_tip:Node3D
var commander_claw_plume:CPUParticles3D
var commander_claw_strokes:=0
var commander_first_scrape_at:=-1.0
var commander_last_claw_at:=Vector3.ZERO
var commander_last_claw_gap:=0.0
var commander_has_claw_sample:=false
var commander_source_emerge:=false
var shed_chunks: Array[Dictionary] = []
var head_flakes: CPUParticles3D
var shed_done := false
var emerge_depth := 1.5
var mesh_root: Node3D
var dimensional_fx: Node3D
var anim: AnimationPlayer
var _stride_match := preload("res://scripts/visual/stride_match.gd").new()
var _stride_rig: Skeleton3D
var puff: CPUParticles3D
var origin := Vector3.ZERO
var clock := 0.0
var emerge_left := 0.90
var emerge_duration := .90
var eye_source_emerge := false
var eye_lids:Node
var eye_secondary:Node
var commander_lids:Node
var eye_stroke_index := 0
var eye_claw_tips:Array[BoneAttachment3D]=[]
var eye_claw_plumes:Array[CPUParticles3D]=[]
var ready_at := 1.8
var windup_until := 0.0
var cooldown_until := 0.0
var defeated_until := 0.0
var defeat_splat_at:=Vector3.INF
var defeat_splat_normal:=Vector3.UP
var defeat_splat_direction:=Vector3.FORWARD
var defeat_splat_started:=-1.
var defeat_splat_seen:=false
var target: Node3D
var scale_visual := 1.0
var pace := 3.2
var reach := 1.35
var attack_force := 0.80
# Pom-Eye-only spring attack. The existing single .48s damage marker is
# authoritative; the visible follow-through is never an extra attack.
const EYE_WINDUP := .48
const EYE_LEAP_AT := .145
const EYE_LEAP_SPEED := 3.05
var eye_attack_at := -10.0
var eye_finish_at := -10.0
var eye_leap_fired := false
var eye_airborne := false
var eye_lunge_direction := Vector3.ZERO
var eye_spring_phase := 0.0
# Medium roll is a separate committed ground attack; the close scratch
# and weighted pounce still use their original native action and timing.
const ROLL_MIN := 2.10
const ROLL_MAX := 3.85
const ROLL_WINDUP := .34
const ROLL_TRAVEL := .55
const ROLL_RECOVERY := .60
const ROLL_SPEED := 5.4
const ROLL_MAX_DISTANCE := 2.65
var roll_started := -10.0
var roll_direction := Vector3.ZERO
var roll_origin := Vector3.ZERO
var roll_yaw := 0.0
var roll_hit_checked := false
var roll_stopped := false
var roll_pivot := Vector3(0.,.65,0.)
var roll_radius := .50
var roll_previous_center := Vector3.INF
# Two exact rigid staff source vertices from general_pom_kai_motion_contact.json.
# Their 1.91239 m source length remains the actual shaft length after skinning.
const STAFF_BASE_VERTEX := Vector3(-.554970502853,0.,.061747647822)
const STAFF_TIP_VERTEX := Vector3(-.678474545479,1.898501753807,.255868375302)
const STAFF_CONTACT_RADIUS := .10
var staff_mesh:MeshInstance3D
var staff_skeleton:Skeleton3D
var staff_bone := -1
var staff_bind := -1
var staff_started := -10.0
var staff_yaw := 0.0
var staff_previous:Array[Vector3]=[]
var staff_hit_checked := false
var staff_origin := Vector3.ZERO
var roll_attack_count := 0
var staff_direction := Vector3.ZERO
var staff_swing_count := 0
# Physical, finite evasions; never invulnerability. One gesture per
# attacker, modest enemy-local cooldown and a punishable planted recovery.
const EVADE_COOLDOWN := 2.7
const EVADE_RECOVERY := .55
var evade_started := -10.0
var evade_until := -10.0
var evade_recover_until := -10.0
var evade_next := 0.0
var evade_dir := Vector3.ZERO
var evade_face := Vector3.ZERO
var evade_origin := Vector3.ZERO
var evade_travel := 0.0
var evade_count := 0
var evade_epochs:Dictionary={}
# Deliberate defense has an anticipation and a vulnerable recovery. A
# planted guard can deflect precisely one incoming, physically verified
# frontal ram; no blanket invulnerability, not even during a dodge.
const GUARD_LEAD:=.14
const GUARD_HOLD:=.64
const GUARD_RECOVER:=.52
const GUARD_COOLDOWN:=4.8
var guard_started:=-10.
var guard_until:=-10.
var guard_recover_until:=-10.
var guard_recoil_until:=-10. # Presentation only: confirmed block, not a missed guard.
var guard_next:=0.
var guard_attacker:=0
var guard_epoch:=0
var guard_face:=Vector3.ZERO
var guard_count:=0
var guard_block_count:=0
var _defense_probe_after:=0.
# Stable short footwork plans; current step support is still checked every
# physics update. Never replace the real attack lane or recovery timings.
var _pressure_next:=0.
var _pressure_aim:=Vector3.ZERO
var _pressure_side:=0.

# A dodge or surviving hit colours the next actual strike against its source.
# No new attack, target change, immunity, damage or collision event.
var _answer_target := 0
var _answer_until := -1.

func _remember_attacker(who:Node3D)->void:
 _answer_target=who.get_instance_id() if is_instance_valid(who) else 0
 _answer_until=clock+2.75

func _can_answer()->bool:
 return clock<_answer_until and is_instance_valid(target) and target.get_instance_id()==_answer_target

func _strike_pose()->String:
 var cue:="counter" if _can_answer() else "attack"
 _answer_until=-1.
 return cue


# A single encounter berry belongs to a physically approaching contender.
# A guest receives the host's visual state only, never a pickup authority.
const POWER_VIS=preload("res://scripts/snow_enemy_power_visual.gd")
const PUNCH_WINDUP:=.46
const PUNCH_OUT:=.20
const PUNCH_RECOVER:=.58
const PUNCH_RADIUS:=.245
var contest_kind:=""
var contest_at:=Vector3.ZERO
var contest_until:=0.
var contest_visual:Node3D
var buff_kind:=""
var buff_until:=0.
var buff_visual:Node3D
var buff_age:=0.
var punch_started:=-10.
var punch_dir:=Vector3.BACK
var punch_side:=0
var punch_checked:=false
var punch_previous:=Vector3.INF
var punch_count:=0
var _net_punch_age:=-1.
var contest_interrupted_until:=0.
func punch_live()->bool:
 return punch_started>=0. and clock-punch_started<PUNCH_WINDUP+PUNCH_OUT+PUNCH_RECOVER
func offer_power(kind:String,at:Vector3)->void:
 contest_kind=kind;contest_at=at;contest_until=clock+10.
 _refresh_power_visual()
func clear_contest()->void:
 contest_kind=""
 _refresh_power_visual()
func _grant_enemy_power(kind:String)->void:
 clear_contest()
 buff_kind=kind;buff_until=clock+float(Powers.TIME[kind]);buff_age=0.
 ready_at=maxf(ready_at,clock+.5)
 _refresh_power_visual()
 Sfx.play("bell",global_position,-10.,1.2)
func _clear_buff()->void:
 buff_kind="";punch_started=-10.;_net_punch_age=-1.
 _refresh_power_visual()
func _interrupt_contest()->void:
 contest_interrupted_until=clock+1.0
 punch_started=-10.;punch_previous=Vector3.INF
func _refresh_power_visual()->void:
 if contest_kind=="":
  if is_instance_valid(contest_visual):contest_visual.free()
  contest_visual=null
 elif not is_instance_valid(contest_visual):
  contest_visual=POWER_VIS.pickup(contest_kind)
  add_child(contest_visual);contest_visual.top_level=true
  contest_visual.global_position=contest_at
 if buff_kind=="":
  if is_instance_valid(buff_visual):buff_visual.free()
  buff_visual=null
 elif not is_instance_valid(buff_visual):
  buff_visual=POWER_VIS.glove_rig() if buff_kind=="gloves" else POWER_VIS.honey_aura()
  add_child(buff_visual)
func _power_pose(dt:float)->void:
 buff_age+=dt
 if is_instance_valid(contest_visual):
  contest_visual.global_position=contest_at
  contest_visual.rotation.y+=dt*1.2
 if not is_instance_valid(buff_visual):return
 var yaw:float=mesh_root.rotation.y
 buff_visual.rotation.y=yaw
 if buff_kind=="honey":
  for i in buff_visual.get_child_count():
   var a:=buff_age*4.+i*TAU/5.
   var child:=buff_visual.get_child(i) as Node3D
   child.position=Vector3(cos(a)*.68,.72+sin(a*2.)*.28,sin(a)*.68)
  return
 var age:=_net_punch_age if network_replica else clock-punch_started if punch_live() else -1.
 if network_replica and _net_punch_age>=0.:_net_punch_age+=dt
 for i in buff_visual.get_child_count():
  var h:=buff_visual.get_child(i) as Node3D
  var sign_:= -1. if i==0 else 1.
  var pose:=Vector3(sign_*.73,.61+sin(buff_age*5.+i)*.055,.14)
  if age>=0. and age<PUNCH_WINDUP+PUNCH_OUT+PUNCH_RECOVER and i==punch_side:
   if age<PUNCH_WINDUP:
    var k:=smoothstep(0.,PUNCH_WINDUP,age)
    pose=pose.lerp(Vector3(sign_*.85,.76,-.36),k)
   else:
    var t:=age-PUNCH_WINDUP
    var k:=smoothstep(0.,PUNCH_OUT*.65,t) if t<PUNCH_OUT else 1.-smoothstep(0.,PUNCH_RECOVER,t-PUNCH_OUT)
    pose=pose.lerp(Vector3(sign_*.20,.66,1.65),k)
  h.position=pose
func _begin_punch(dir:Vector3)->void:
 punch_started=clock;punch_dir=dir.normalized();punch_side=punch_count%2
 punch_count+=1;punch_checked=false;punch_previous=Vector3.INF
 mesh_root.rotation.y=atan2(dir.x,dir.z)
 _play("idle",_strike_pose())
 Sfx.play("whoosh",global_position,-14.,.8)
func _punch_step(dt:float)->void:
 _power_pose(dt)
 if not is_instance_valid(target) or not is_instance_valid(buff_visual) or buff_visual.get_child_count()<2:return
 var age:=clock-punch_started
 var h:=buff_visual.get_child(punch_side) as Node3D
 var center:=h.global_position
 var from:=punch_previous if punch_previous.is_finite() else center
 punch_previous=center
 if age<PUNCH_WINDUP or age>PUNCH_WINDUP+PUNCH_OUT or punch_checked:return
 var col:=_target_shape(target)
 if not is_instance_valid(col):return
 var inv:=col.global_transform.affine_inverse()
 for i in 5:
  var q:=inv*from.lerp(center,float(i)/4.)
  var touch:=false
  if col.shape is BoxShape3D:
   var half:Vector3=col.shape.size*.5
   touch=q.distance_squared_to(q.clamp(-half,half))<=PUNCH_RADIUS*PUNCH_RADIUS
  else:
   var cap:=col.shape as CapsuleShape3D
   var span:=maxf(0.,cap.height*.5-cap.radius)
   touch=q.distance_squared_to(Vector3(0.,clampf(q.y,-span,span),0.))<=pow(PUNCH_RADIUS+cap.radius,2.)
  if touch:
   punch_checked=true
   if controller.accept_enemy_strike(self,target,punch_dir,1.3):
    Sfx.play("punch",center,0.,.92)
   return

func is_evading()->bool:
 return life>0 and clock<evade_until

func _cancel_evasion()->void:
 evade_until=-10.
 evade_recover_until=-10.
 evade_dir=Vector3.ZERO

func is_guarding()->bool:
 return life>0 and clock<guard_until

func defense_recovering()->bool:
 return is_guarding() or clock<guard_recover_until

func _cancel_guard()->void:
 guard_until=-10.
 guard_recover_until=-10.
 guard_recoil_until=-10.
 guard_attacker=0
 guard_epoch=0
 guard_face=Vector3.ZERO

func _begin_guard(player:Node3D,epoch:int,toward:Vector3)->bool:
 if clock<guard_next or not is_instance_valid(player) or not is_on_floor():return false
 var distance:=global_position.distance_to(player.global_position)
 var front:=Vector3(sin(mesh_root.rotation.y),0.,cos(mesh_root.rotation.y))
 # The held pose must be close, readable and already facing the threat.
 # No instant rear guard, long-range guard, or defensive leap.
 if distance>3.25 or front.dot(toward)<.65:return false
 guard_attacker=player.get_instance_id()
 guard_epoch=epoch
 guard_face=toward
 guard_started=clock
 guard_until=clock+GUARD_HOLD
 guard_recover_until=guard_until+GUARD_RECOVER
 guard_recoil_until=-10.
 guard_next=clock+GUARD_COOLDOWN
 evade_next=clock+EVADE_COOLDOWN
 guard_count+=1
 _pressure_aim=Vector3.ZERO
 _play("idle","guard")
 return true

func _guard_blocks(source:Node3D,direction:Vector3,epoch:int)->bool:
 if not is_guarding() or clock<guard_started+GUARD_LEAD or not is_on_floor() or not is_instance_valid(source) or source.get_instance_id()!=guard_attacker or epoch!=guard_epoch:return false
 var toward:Vector3=(source.global_position-global_position).slide(Vector3.UP)
 var incoming:=direction.slide(Vector3.UP)
 if toward.length()<.10 or incoming.length()<.10:return false
 # A guard faces one attacker and one physical gesture only. Side/rear
 # approaches (including that same attacker circling) are punishable.
 return guard_face.dot(toward.normalized())>=.72 and (-guard_face).dot(incoming.normalized())>=.67

func _guard_step(dt:float)->void:
 mesh_root.rotation.y=lerp_angle(mesh_root.rotation.y,atan2(guard_face.x,guard_face.z),minf(1.,dt*14.))
 velocity.x=0.;velocity.z=0.
 _play("idle","guard")

func _try_evasion()->bool:
 if network_replica or life<=0 or emerge_left>0. or burrow_left>0. or clock<evade_next or clock<evade_recover_until or defense_recovering() or clock<cooldown_until or clock<eye_finish_at or not is_on_floor() or windup_until>0. or _roll_live() or _staff_live() or is_stomp_stunned():return false
 if clock<_defense_probe_after or not controller.has_method("visible_threat"):return false
 _defense_probe_after=clock+.08
 var threat:Dictionary=controller.visible_threat(self)
 if threat.is_empty():return false
 var player:Node3D=threat.player
 var id:=player.get_instance_id()
 if int(evade_epochs.get(id,-1))>=int(threat.epoch):return false
 # A committed visible threat provokes one decision, even if there is
 # no safe lane. No expensive repeated ray tests every frame.
 evade_epochs[id]=threat.epoch
 var toward:Vector3=threat.toward
 # First defence remains the authentic moving evade. Alternate with a
 # visible planted frontal defence if the actual direction is suitable.
 if (evade_count+guard_count)%2==1 and _begin_guard(player,int(threat.epoch),toward):return true
 var side:=toward.cross(Vector3.UP)
 if (evade_count+int(absf(origin.x*3.+origin.z*7.)))%2==0:side=-side
 var length:=1.45 if commander else 1.65
 var choices:Array=[
  (side*.82-toward*.57).normalized(),(-side*.82-toward*.57).normalized()] if commander else [side,-side]
 for choice in choices:
  var direction:Vector3=choice
  if not controller.safe_evasion(self,direction,length):continue
  evade_dir=direction
  evade_face=toward
  evade_origin=global_position
  evade_travel=length
  evade_started=clock
  evade_until=clock+(.40 if commander else .37)
  evade_recover_until=evade_until+EVADE_RECOVERY
  ready_at=minf(ready_at,evade_recover_until)
  evade_next=clock+EVADE_COOLDOWN
  evade_count+=1
  _remember_attacker(player)
  # Genuine low hop for the rounded eye; general keeps feet/support.
  if not commander:velocity.y=2.2
  _play("walk" if commander else "run")
  if is_instance_valid(puff):
   puff.restart();puff.emitting=true
  return true
 # Unsafe lateral terrain is never a teleport excuse. One close frontal
 # threatening gesture may receive a planted readable defence instead.
 return _begin_guard(player,int(threat.epoch),toward)

func _evade_step(dt:float)->Vector3:
 var traveled:float=(global_position-evade_origin).slide(Vector3.UP).length()
 var left:=maxf(0.,evade_travel-traveled)
 if left<.04 or not controller.safe_movement(self,evade_dir):
  evade_until=clock
  velocity.x=0.;velocity.z=0.
  return Vector3.ZERO
 # Eye turns into the side hop; general keeps its staff between the
 # hero and the diagonal retreat, using authored legs and coat motion.
 var face:=evade_face.lerp(evade_dir,.72 if commander else .90).normalized()
 mesh_root.rotation.y=lerp_angle(mesh_root.rotation.y,atan2(face.x,face.z),minf(1.,dt*18.))
 _play("walk" if commander else "run")
 return evade_dir*minf(5.0 if commander else 6.1,left/maxf(dt,.001))

var opening_stone_emergence := false
const OPENING_FISSURE := preload("res://scripts/opening_ambush_fissure.gd")

func build(owner_: Node3D, zone: String, at: Vector3, is_commander: bool, roster_size: int, opening_stone := false) -> Node3D:
 controller=owner_
 commander=is_commander
 zone_id=zone
 opening_stone_emergence=opening_stone and zone=="opening_lowland_approach"
 maximum_life=(3 if commander else 2)+clampi(roster_size,1,5)-1
 life=maximum_life
 emerge_depth=2.25 if commander else 1.5
 scale_visual=1.05 if commander else .83
 pace=2.3 if commander else 3.65
 reach=1.85 if commander else 1.25
 attack_force=1.1 if commander else .7
 name="GeneralPomKai" if commander else "PomEye"
 origin=at
 position=at
 collision_layer=0
 collision_mask=1
 floor_snap_length=.38
 var shape:=CapsuleShape3D.new()
 shape.radius=.40 if commander else .37
 shape.height=1.72 if commander else 1.05
 crown_collision=CollisionShape3D.new()
 crown_collision.shape=shape
 crown_collision.position.y=shape.height*.5
 add_child(crown_collision)
 mesh_root=_model_scene(commander).instantiate()
 var skeletons:=mesh_root.find_children("*","Skeleton3D",true,false)
 if skeletons.size()==1:_stride_rig=skeletons[0]
 mesh_root.scale=Vector3.ONE*scale_visual
 # Start below the snow and rise over the short burst with no hitbox.
 mesh_root.position.y=-emerge_depth
 add_child(mesh_root)
 for item in mesh_root.find_children("*","AnimationPlayer",true,false):
  var ap:=item as AnimationPlayer
  if not ap.has_animation("idle"):continue
  anim=ap
  var clips:=ap.get_animation_library(&"").duplicate() as AnimationLibrary
  for key in ["idle","walk","run"]:
   var clip:=clips.get_animation(key).duplicate() as Animation
   clip.loop_mode=Animation.LOOP_LINEAR
   clips.remove_animation(key)
   clips.add_animation(key,clip)
  ap.remove_animation_library(&"")
  ap.add_animation_library(&"",clips)
  break
 if is_instance_valid(anim) and anim.has_animation("emerge"):
  emerge_duration=anim.get_animation("emerge").length
  emerge_left=emerge_duration
  eye_source_emerge=not commander and emerge_duration>1.20
  commander_source_emerge=commander and _embedded_commander_emerge(anim.get_animation("emerge"))
  ready_at=maxf(1.70,emerge_duration+.40)
 _snow_puff()
 _head_snow()
 if eye_source_emerge:_eye_claw_snow()
 if commander:
  _commander_claw_snow()
  commander_lids=COMMANDER_LIDS.new();commander_lids.name="CommanderIndependentBlink";add_child(commander_lids);commander_lids.setup(self,mesh_root)
  GENERAL_SECONDARY.attach(mesh_root,self,anim)
 else:
  eye_lids=POM_EYE_LIDS.new();eye_lids.name="PomEyeIndependentLids";add_child(eye_lids);eye_lids.setup(self,mesh_root)
  eye_secondary=POM_EYE_SECONDARY.attach(mesh_root,self)
 preload("res://scripts/visual/combat_performance.gd").attach(mesh_root,self,anim,"general_pom_kai" if commander else "pom_eye")
 dimensional_fx=DIMENSION_ANIME_FX.install(mesh_root,commander)
 preload("res://scripts/visual/cast_material_motion.gd").install(mesh_root,self,"general_pom_kai" if commander else "pom_eye")
 if is_instance_valid(dimensional_fx):dimensional_fx.set_phase("buried")
 _play("emerge" if is_instance_valid(anim) and anim.has_animation("emerge") else "idle")
 add_to_group("snow_ambush_enemy")
 add_to_group("combat_camera_threat")
 return self

func _snow_puff() -> void:
 puff=CPUParticles3D.new()
 puff.emitting=false
 puff.one_shot=true
 puff.amount=18 if commander else 19
 puff.lifetime=.65
 puff.explosiveness=.92
 puff.position.y=.06
 puff.direction=Vector3.UP
 puff.spread=80.
 puff.initial_velocity_min=1.9
 puff.initial_velocity_max=3.8
 puff.gravity=Vector3(0,-8.0,0)
 puff.scale_amount_min=.35 if commander else .55
 puff.scale_amount_max=.92 if commander else 1.3
 var flake:=SphereMesh.new()
 flake.radius=.048 if commander else .044
 flake.height=flake.radius*2.
 flake.radial_segments=5
 flake.rings=3
 var mat:=StandardMaterial3D.new()
 mat.albedo_color=Color(.38,.36,.31) if opening_stone_emergence else Color(.87,.93,1.0)
 mat.roughness=.96
 flake.material=mat
 puff.mesh=flake
 add_child(puff)

func _embedded_commander_emerge(clip:Animation) -> bool:
 # Structural Commander v1.50 was floor-grounded. The new dedicated crawl
 # contains an actually buried first native root position; only that source
 # receives direct source seeking, preventing a duplicate vertical lift.
 for t in clip.get_track_count():
  if clip.track_get_type(t)!=Animation.TYPE_POSITION_3D or not String(clip.track_get_path(t)).ends_with(":root") or clip.track_get_key_count(t)<1:continue
  var first=clip.track_get_key_value(t,0)
  if first is Vector3 and first.y<-.35:return true
 return false

func _ready() -> void:
 if eye_source_emerge or commander_source_emerge:
  # This owner-specific clip contains the actual below-ground source root
  # path. Apply frame zero before showing the rig so it never flashes up.
  anim.play("emerge",0.0)
  anim.seek(0.0,true)
  anim.pause()
  mesh_root.position.y=0.0
 if commander:
  _sync_commander_fx_attachments()
  _fit_staff_contact()
 else:_fit_roll_pivot()
 if is_instance_valid(puff):puff.emitting=true
 if opening_stone_emergence:OPENING_FISSURE.install(self,emerge_duration)

func _eye_claw_snow() -> void:
 var rigs:=mesh_root.find_children("*","Skeleton3D",true,false)
 if rigs.is_empty():return
 var sk:=rigs[0] as Skeleton3D
 var points:=[Vector3(.170828,.319449,.943336),Vector3(-.151619,.305023,.931966)]
 for i in 2:
  var bone_name:="claw.L" if i==0 else "claw.R"
  var index:=sk.find_bone(bone_name)
  if index<0:continue
  var tip:=BoneAttachment3D.new();tip.name="SnowScrapeTip"+str(i);tip.bone_name=bone_name;sk.add_child(tip)
  # BoneAttachment3D itself is the joint pivot. The fitted original
  # vertex-cluster point is a child in the claw's local rest space.
  var at:=Node3D.new();at.name="Contact";at.position=sk.get_bone_global_rest(index).affine_inverse()*points[i];tip.add_child(at)
  eye_claw_tips.append(tip)
  var plume:=CPUParticles3D.new();plume.name="ClawSnowScrape"+str(i);plume.emitting=false;plume.one_shot=true;plume.amount=24
  plume.lifetime=.52;plume.explosiveness=.9;plume.direction=Vector3(0,.9,1.).normalized();plume.spread=75.
  plume.initial_velocity_min=1.1;plume.initial_velocity_max=2.8;plume.gravity=Vector3(0,-6.5,0)
  plume.scale_amount_min=.30;plume.scale_amount_max=1.1
  var flake:=SphereMesh.new();flake.radius=.032;flake.height=.064;flake.radial_segments=6;flake.rings=3
  var snow:=StandardMaterial3D.new();snow.albedo_color=Color(.45,.41,.34) if opening_stone_emergence else Color(.90,.95,1.0);snow.roughness=.93;flake.material=snow;plume.mesh=flake;add_child(plume)
  eye_claw_plumes.append(plume)

func _eye_scrape_snow(side:int) -> void:
 if side>=eye_claw_tips.size() or side>=eye_claw_plumes.size():return
 var tip:=eye_claw_tips[side].get_node_or_null("Contact") as Node3D
 if not is_instance_valid(tip):return
 var plume:=eye_claw_plumes[side]
 var at:=tip.global_position
 # Spray where the real paw reaches the snow surface, never in midair.
 if controller.has_method("_ground"):
  var hit:Dictionary=controller._ground(at,1.6,false)
  at.y=float(hit.position.y) if not hit.is_empty() else global_position.y
 else:at.y=global_position.y
 plume.global_position=at+Vector3.UP*.045
 plume.restart();plume.emitting=true

func _play(clip: String, cue := "") -> void:
 # Keep the existing clip names for feet, cape, lids and shaft sampling.
 # The host already transmits the presentation phase in field 9.
 if is_instance_valid(dimensional_fx) and emerge_left<=0. and not network_replica:
  if cue=="" and clip=="attack":
   cue="counter" if dimensional_fx.phase=="counter" else "attack"
  elif cue=="" and clip in ["idle","walk","run"]:
   if is_evading():cue="slip"
   elif is_guarding():cue="guard"
   else:cue="idle"
  if cue!="" and dimensional_fx.phase!=cue:dimensional_fx.set_phase(cue)
 if not is_instance_valid(anim) or not anim.has_animation(clip):
  return
 if not anim.is_playing() or anim.current_animation!=clip:
  if is_instance_valid(commander_lids):commander_lids.before_source_clip(clip)
  if is_instance_valid(eye_lids):eye_lids.before_source_clip(clip)
  # Only the source picks the next step. Replica snapshots carry its
  # elapsed time. Preserve every attack and independent eyelid clock.
  var match_gait:=not network_replica and clip in ["walk","run"] and is_instance_valid(_stride_rig)
  var phase:=0.
  if match_gait:
   phase=_stride_match.entry(_stride_rig,"general_pom_kai" if commander else "pom_eye",anim,clip)
  anim.play(clip,.025 if not commander and clip=="attack" else .10)
  if match_gait:anim.seek(phase*anim.current_animation_length,false)
 anim.speed_scale=1.15 if clip=="run" else 1.0

# These fitted crown samples came from the actual source mesh's top surface.
# The eye and Commander plume stay readable; snow is a temporary accessory.
func _head_snow() -> void:
 var rigs:=mesh_root.find_children("*","Skeleton3D",true,false)
 if rigs.is_empty():return
 var sk:=rigs[0] as Skeleton3D
 var head:=sk.find_bone("head")
 if head<0:return
 snow_cap=BoneAttachment3D.new()
 snow_cap.name="EmergingCrownSnow"
 snow_cap.bone_name="head"
 sk.add_child(snow_cap)
 cap_attachments.append(snow_cap)
 var mat:=StandardMaterial3D.new()
 mat.albedo_color=Color(.34,.32,.29) if opening_stone_emergence else Color(.91,.96,1.)
 mat.roughness=.95
 if commander:
  _commander_crown(sk,mat)
 else:
  var inverse:=sk.get_bone_global_rest(head).affine_inverse()
  var points: Array=[Vector3(-.13,1.075,.12),Vector3(.13,1.09,.12),Vector3(0,1.17,.19),Vector3(-.07,1.02,.01),Vector3(.07,1.03,.01)]
  for i in points.size():
   var chunk:=MeshInstance3D.new()
   chunk.name="CrownSnow%d"%i
   var lump:=SphereMesh.new()
   lump.radius=.137
   lump.height=lump.radius*2.
   lump.radial_segments=8
   lump.rings=4
   lump.material=mat
   chunk.mesh=lump
   chunk.transform=Transform3D(inverse.basis*Basis(Vector3.UP,float(i)*.78).scaled(Vector3(1.0+float(i%2)*.18,.56,.85)),inverse*points[i])
   snow_cap.add_child(chunk)
 head_flakes=CPUParticles3D.new()
 head_flakes.name="LooseCrownFlakes"
 head_flakes.emitting=false
 head_flakes.one_shot=true
 head_flakes.amount=34 if commander else 19
 head_flakes.lifetime=.72
 head_flakes.explosiveness=.95
 head_flakes.direction=Vector3.UP
 head_flakes.spread=110.
 head_flakes.initial_velocity_min=.7
 head_flakes.initial_velocity_max=2.0
 head_flakes.gravity=Vector3(0,-7.,0)
 head_flakes.scale_amount_min=.38
 head_flakes.scale_amount_max=.85
 var flake:=SphereMesh.new()
 flake.radius=.027 if commander else .043
 flake.height=flake.radius*2.
 flake.radial_segments=5
 flake.rings=3
 flake.material=mat
 head_flakes.mesh=flake
 add_child(head_flakes)

func _fit_point(values:Array)->Vector3:
 return Vector3(values[0],values[1],values[2])

func _commander_patch_mesh(index:int,patch:Dictionary)->ArrayMesh:
 while commander_snow_meshes.size()<=index:commander_snow_meshes.append(null)
 if is_instance_valid(commander_snow_meshes[index]):return commander_snow_meshes[index]
 var vertices:=PackedVector3Array()
 var normals:=PackedVector3Array()
 for v in patch.vertices:vertices.append(_fit_point(v))
 for n in patch.normals:normals.append(_fit_point(n))
 var indices:=PackedInt32Array()
 for i in range(0,patch.indices.size(),3):
  # Source glTF winding is counter-clockwise; Godot faces clockwise.
  indices.append(int(patch.indices[i]))
  indices.append(int(patch.indices[i+2]))
  indices.append(int(patch.indices[i+1]))
 var arrays:=[];arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=vertices;arrays[Mesh.ARRAY_NORMAL]=normals;arrays[Mesh.ARRAY_INDEX]=indices
 var mesh:=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 commander_snow_meshes[index]=mesh
 return mesh

func _commander_crown(sk:Skeleton3D,material:StandardMaterial3D) -> void:
 commander_fx_skeleton=sk
 # Real connected owner helmet/plume surface triangles form thin irregular
 # snow crusts. Every patch's bottom hugs the source surface and each crown
 # attachment follows the fitted head/plume joint, not an arbitrary sphere.
 var attachments:Dictionary={"head":snow_cap}
 material.cull_mode=BaseMaterial3D.CULL_DISABLED
 var patches:Array=COMMANDER_SNOW_FIT.DATA.patches
 for i in patches.size():
  var patch:Dictionary=patches[i]
  var bone_name:String=patch.bone
  var index:=sk.find_bone(bone_name)
  if index<0:continue
  if not attachments.has(bone_name):
   var anchor:=BoneAttachment3D.new();anchor.name="FittedSnow_"+bone_name;anchor.bone_name=bone_name;sk.add_child(anchor)
   attachments[bone_name]=anchor;cap_attachments.append(anchor)
  var inverse:=sk.get_bone_global_rest(index).affine_inverse()
  var piece:=MeshInstance3D.new();piece.name="SurfaceSnowCrust"+str(i)
  piece.mesh=_commander_patch_mesh(i,patch);piece.material_override=material
  piece.transform=Transform3D(inverse.basis,inverse*_fit_point(patch.anchor))
  piece.set_meta("source_snow_patch",i)
  attachments[bone_name].add_child(piece)

func _commander_claw_snow() -> void:
 var rigs:=mesh_root.find_children("*","Skeleton3D",true,false)
 if rigs.is_empty():return
 var sk:=rigs[0] as Skeleton3D
 var fit:Dictionary=COMMANDER_SNOW_FIT.DATA.free_claw
 var index:=sk.find_bone(fit.bone)
 if index<0:return
 var anchor:=BoneAttachment3D.new();anchor.name="CommanderClawSnowContact";anchor.bone_name=fit.bone;sk.add_child(anchor)
 commander_fx_skeleton=sk;commander_claw_anchor=anchor
 commander_claw_tip=Node3D.new();commander_claw_tip.name="FittedDistalClaw"
 commander_claw_tip.position=sk.get_bone_global_rest(index).affine_inverse()*_fit_point(fit.point)
 anchor.add_child(commander_claw_tip)
 commander_claw_plume=CPUParticles3D.new();commander_claw_plume.name="CommanderClawPowder"
 commander_claw_plume.emitting=false;commander_claw_plume.one_shot=true
 commander_claw_plume.amount=22;commander_claw_plume.lifetime=.46;commander_claw_plume.explosiveness=.88
 commander_claw_plume.direction=Vector3(.2,1.,.1).normalized();commander_claw_plume.spread=78.
 commander_claw_plume.initial_velocity_min=.65;commander_claw_plume.initial_velocity_max=1.9;commander_claw_plume.gravity=Vector3(0,-6.5,0)
 commander_claw_plume.scale_amount_min=.28;commander_claw_plume.scale_amount_max=.85
 var flake:=SphereMesh.new();flake.radius=.029;flake.height=.058;flake.radial_segments=5;flake.rings=3
 var mat:=StandardMaterial3D.new();mat.albedo_color=Color(.45,.41,.34) if opening_stone_emergence else Color(.90,.95,1.);mat.roughness=.95;flake.material=mat
 commander_claw_plume.mesh=flake;add_child(commander_claw_plume)

func _sync_commander_fx_attachments() -> void:
 # Manual animation seeking happens in physics, before the normal
 # Skeleton/BoneAttachment notification. Force the native bone pose
 # update now so both attached snow and contact particles use this frame.
 if not is_instance_valid(commander_fx_skeleton):return
 commander_fx_skeleton.force_update_all_bone_transforms()
 for cap in cap_attachments:
  if not is_instance_valid(cap):continue
  var idx:=commander_fx_skeleton.find_bone(cap.bone_name)
  if idx>=0:cap.transform=commander_fx_skeleton.get_bone_global_pose(idx)
 if is_instance_valid(commander_claw_anchor):
  var idx:=commander_fx_skeleton.find_bone(commander_claw_anchor.bone_name)
  if idx>=0:commander_claw_anchor.transform=commander_fx_skeleton.get_bone_global_pose(idx)

func _commander_claw_contact(elapsed:float) -> void:
 if not is_instance_valid(commander_claw_tip) or not is_instance_valid(commander_claw_plume):return
 var at:=commander_claw_tip.global_position
 var surface_y:=global_position.y
 if controller.has_method("_ground"):
  var hit:Dictionary=controller._ground(at,1.7,false)
  if not hit.is_empty():surface_y=hit.position.y
 var gap:=at.y-surface_y
 # The actual skinned distal claw has to emerge and be close to the
 # surface. First snow break and a following pull/descending stroke only;
 # no fake dust while submerged, no spray at readiness or during attacks.
 var early:=elapsed<emerge_duration*(.72 if commander_source_emerge else .88)
 var scrape:=false
 if early and commander_claw_strokes==0 and gap>=.012 and gap<.19:
  scrape=true
 elif early and commander_claw_strokes==1 and elapsed>commander_first_scrape_at+.11 and commander_has_claw_sample and gap>-.015 and gap<.20:
  scrape=gap<commander_last_claw_gap-.002 or at.slide(Vector3.UP).distance_to(commander_last_claw_at.slide(Vector3.UP))>.025
 if scrape:
  commander_claw_strokes+=1
  if commander_first_scrape_at<0.:commander_first_scrape_at=elapsed
  commander_claw_plume.global_position=Vector3(at.x,surface_y+.025,at.z)
  commander_claw_plume.restart();commander_claw_plume.emitting=true
 commander_last_claw_at=at;commander_last_claw_gap=gap;commander_has_claw_sample=true

func _release_crown_snow() -> void:
 if shed_done:return
 shed_done=true
 if not is_instance_valid(snow_cap):return
 var chunks:Array[Node]=[]
 for cap in cap_attachments:
  if is_instance_valid(cap):chunks.append_array(cap.get_children())
 if not chunks.is_empty():
  var release_at:Node3D=chunks[mini(2,chunks.size()-1)] as Node3D
  if commander:
   for chunk in chunks:
    var part:=chunk as Node3D
    if part.global_position.y>release_at.global_position.y:release_at=part
  head_flakes.global_position=release_at.global_position
  head_flakes.restart()
  head_flakes.emitting=true
 for i in chunks.size():
  var piece:=chunks[i] as MeshInstance3D
  piece.reparent(self,true)
  var lateral:=Vector3(cos(i*2.4),0,sin(i*2.4))
  shed_chunks.append({"mesh":piece,"vel":lateral*(.65+i*.11)+Vector3.UP*(.65+i*.09),"age":0.0,"scale":piece.scale,"axis":Vector3(.4,1.,.25).normalized()})
 for cap in cap_attachments:
  if is_instance_valid(cap):cap.queue_free()
 cap_attachments.clear()

func _snow_step(dt: float) -> void:
 for i in range(shed_chunks.size()-1,-1,-1):
  var item:Dictionary=shed_chunks[i]
  var piece:MeshInstance3D=item.mesh
  if not is_instance_valid(piece):
   shed_chunks.remove_at(i)
   continue
  item.age+=dt
  item.vel.y-=7.5*dt
  piece.position+=item.vel*dt
  piece.rotate(item.axis,dt*3.1)
  piece.scale=item.scale*(1.0-smoothstep(.40,.85,item.age))
  if item.age>=.85 or piece.position.y<.025:
   piece.queue_free()
   shed_chunks.remove_at(i)

func _fit_roll_pivot() -> void:
 # Derive the actual round body's rotation center from the original
 # visible mesh in its own coordinates, not a substitute sphere.
 var largest:MeshInstance3D
 var volume:=0.
 for item in mesh_root.find_children("*","MeshInstance3D",true,false):
  var mi:=item as MeshInstance3D
  var box:=mi.get_aabb()
  var v:=box.size.x*box.size.y*box.size.z
  if v>volume:
   volume=v
   largest=mi
 if is_instance_valid(largest):
  var center:=mesh_root.to_local(largest.to_global(largest.get_aabb().get_center()))
  if center.is_finite() and center.y>.12:
   roll_pivot=center
   var box:=largest.get_aabb()
   # Exclude the much longer tail extent by taking the actual shorter
   # body axes. The rolling sphere is not the oversized whole-model box.
   roll_radius=minf(box.size.x,box.size.y)*.5*scale_visual

func _roll_live() -> bool:
 return not commander and clock-roll_started < ROLL_WINDUP+ROLL_TRAVEL+ROLL_RECOVERY

func _begin_roll(direction:Vector3) -> void:
 _eye_cancel_attack()
 roll_started=clock
 roll_direction=direction.slide(Vector3.UP).normalized()
 roll_yaw=atan2(roll_direction.x,roll_direction.z)
 roll_origin=global_position
 roll_hit_checked=false
 roll_stopped=false
 roll_previous_center=Vector3.INF
 roll_attack_count+=1
 windup_until=clock+ROLL_WINDUP+ROLL_TRAVEL
 _play("attack",_strike_pose())

func _target_shape(player:Node3D) -> CollisionShape3D:
 for child in player.get_children():
  if child is CollisionShape3D and not child.disabled and (child.shape is BoxShape3D or child.shape is CapsuleShape3D):return child
 return null

func _roll_touches_player(player:Node3D) -> bool:
 var col:=_target_shape(player)
 if not is_instance_valid(col):return false
 var center:=mesh_root.to_global(roll_pivot)
 var from:=roll_previous_center if roll_previous_center.is_finite() else center
 var inv:=col.global_transform.affine_inverse()
 # Real body-sized sphere versus the actual oriented hero collision box.
 # Sample the short continuous step; no broad circular strike range.
 for i in 4:
  var q:=inv*from.lerp(center,float(i)/3.)
  if col.shape is BoxShape3D:
   var half:Vector3=(col.shape as BoxShape3D).size*.5
   var nearest:=q.clamp(-half,half)
   if q.distance_squared_to(nearest)<=pow(roll_radius+.035,2):return true
  else:
   var capsule:=col.shape as CapsuleShape3D
   var span:=maxf(0.,capsule.height*.5-capsule.radius)
   var axis_pt:=Vector3(0.,clampf(q.y,-span,span),0.)
   if q.distance_squared_to(axis_pt)<=pow(roll_radius+capsule.radius+.035,2):return true
 return false

func _fit_staff_contact() -> void:
 for sk in mesh_root.find_children("*","Skeleton3D",true,false):
  var bone:int=sk.find_bone("staff")
  if bone<0:continue
  for m in mesh_root.find_children("*","MeshInstance3D",true,false):
   if not is_instance_valid(m.skin) or m.get_node_or_null(m.skeleton)!=sk:continue
   for i in m.skin.get_bind_count():
    var b:int=m.skin.get_bind_bone(i)
    if b<0:b=sk.find_bone(m.skin.get_bind_name(i))
    if b==bone:
     staff_mesh=m;staff_skeleton=sk;staff_bone=bone;staff_bind=i
     return

func _staff_segment() -> Array[Vector3]:
 if not is_instance_valid(staff_mesh) or not is_instance_valid(staff_skeleton) or staff_bind<0:return []
 staff_skeleton.force_update_all_bone_transforms()
 var pose:=staff_skeleton.get_bone_global_pose(staff_bone)*staff_mesh.skin.get_bind_pose(staff_bind)
 return [staff_mesh.to_global(pose*STAFF_BASE_VERTEX),staff_mesh.to_global(pose*STAFF_TIP_VERTEX)]

func _staff_touches_player(player:Node3D,current:Array[Vector3]) -> bool:
 var col:=_target_shape(player)
 if not is_instance_valid(col) or current.size()!=2:return false
 var inv:=col.global_transform.affine_inverse()
 var prior:=staff_previous if staff_previous.size()==2 else current
 # Sweep only between consecutive sampled rigid source shaft poses,
 # including both endpoints and three intermediate segment positions.
 for i in 5:
  var t:=float(i)/4.
  var a:=inv*prior[0].lerp(current[0],t)
  var b:=inv*prior[1].lerp(current[1],t)
  if col.shape is BoxShape3D:
   var half:Vector3=(col.shape as BoxShape3D).size*.5
   var box:=AABB(-half,half*2.).grow(STAFF_CONTACT_RADIUS)
   if box.intersects_segment(a,b)!=null:return true
  else:
   var capsule:=col.shape as CapsuleShape3D
   var span:=maxf(0.,capsule.height*.5-capsule.radius)
   var close:=Geometry3D.get_closest_points_between_segments(a,b,Vector3(0.,-span,0.),Vector3(0.,span,0.))
   if close.size()==2 and close[0].distance_squared_to(close[1])<=pow(capsule.radius+STAFF_CONTACT_RADIUS,2):return true
 return false

func _roll_step(dt:float) -> Vector3:
 var elapsed:=clock-roll_started
 if elapsed<ROLL_WINDUP:return Vector3.ZERO
 if elapsed>=ROLL_WINDUP+ROLL_TRAVEL:
  if windup_until>0.:
   windup_until=0.
   cooldown_until=roll_started+ROLL_WINDUP+ROLL_TRAVEL+ROLL_RECOVERY
   ready_at=clock+1.40
  roll_hit_checked=true
  return Vector3.ZERO
 var aim:=roll_direction*ROLL_SPEED
 var traveled:float=(global_position-roll_origin).slide(Vector3.UP).length()
 var left:=ROLL_MAX_DISTANCE-traveled
 var safe_motion:bool=controller.safe_combat_advance(self,aim,target) if controller.has_method("safe_combat_advance") else controller.safe_movement(self,aim)
 if left<=.03 or not safe_motion:roll_stopped=true
 if is_instance_valid(target):
  var delta:=target.global_position-global_position
  var flat:=delta.slide(Vector3.UP)
  # No homing, no rear/side hits, and only one damage marker.
  var front:=flat.length()<.1 or roll_direction.dot(flat.normalized())>.55
  if front and flat.length()<=reach+.13 and absf(delta.y)<.9 and not roll_hit_checked and _roll_touches_player(target):
   roll_hit_checked=true
   if controller.accept_enemy_strike(self,target,delta,attack_force):
    if is_instance_valid(dimensional_fx):dimensional_fx.pulse(.65)
  if front and _roll_touches_player(target):roll_stopped=true
 roll_previous_center=mesh_root.to_global(roll_pivot)
 if roll_stopped:return Vector3.ZERO
 return roll_direction*minf(ROLL_SPEED,maxf(0.,left/dt))

func _roll_visual() -> void:
 var elapsed:=clock-roll_started
 var phase:=clampf((elapsed-ROLL_WINDUP)/ROLL_TRAVEL,0.,1.)
 # One short cartoon tumble around the measured body center. Only this
 # visual subtree rotates; collision, floor and authoritative hit stay
 # on the original upright CharacterBody3D.
 var pitch:=TAU*smoothstep(0.,1.,phase)
 var yaw_basis:=Basis(Vector3.UP,roll_yaw)
 var pose:=yaw_basis*Basis(Vector3.RIGHT,pitch)
 mesh_root.basis=pose.scaled(Vector3.ONE*scale_visual)
 mesh_root.position=yaw_basis*(roll_pivot*scale_visual)-pose*(roll_pivot*scale_visual)

func _staff_live() -> bool:
 return commander and clock-staff_started<1.0

func _begin_staff_swing(direction:Vector3) -> void:
 staff_direction=direction.slide(Vector3.UP).normalized()
 staff_yaw=atan2(staff_direction.x,staff_direction.z)
 staff_started=clock
 staff_origin=global_position
 staff_previous.clear()
 staff_hit_checked=false
 staff_swing_count+=1
 windup_until=clock+.80
 _play("attack",_strike_pose())

func _staff_step() -> Vector3:
 var elapsed:=clock-staff_started
 # Swing the genuine shaft through a short whole-body pivot, preserving
 # the original source arm and staff clip. Turn toward the player only at
 # anticipation; the sweep thereafter is committed, not a homing turret.
 var angle:float=-.42*smoothstep(0.,.40,elapsed)+1.82*smoothstep(.43,.73,elapsed)-1.40*smoothstep(.79,1.,elapsed)
 mesh_root.rotation.y=staff_yaw+angle
 var points:=_staff_segment()
 if elapsed>=.64 and elapsed<=.80 and not staff_hit_checked and is_instance_valid(target):
  var delta:=target.global_position-global_position
  if _staff_touches_player(target,points) and controller.accept_enemy_strike(self,target,delta,attack_force):
   staff_hit_checked=true
   if is_instance_valid(dimensional_fx):dimensional_fx.pulse(.65)
 staff_previous=points
 if elapsed>=.80 and windup_until>0.:
  windup_until=0.
  cooldown_until=clock+.70
  ready_at=clock+1.85
 if elapsed>=.50 and elapsed<.73 and not staff_hit_checked and (global_position-staff_origin).slide(Vector3.UP).length()<.30:
  var advance:=staff_direction*2.15
  if controller.has_method("safe_combat_advance") and controller.safe_combat_advance(self,advance,target):return advance
 return Vector3.ZERO

func _eye_begin_attack(d:Vector3) -> void:
 eye_attack_at=clock
 eye_finish_at=clock+.93
 eye_leap_fired=false
 eye_lunge_direction=d.normalized()
 windup_until=clock+EYE_WINDUP
 _play("attack",_strike_pose())

func _eye_cancel_attack() -> void:
 if _roll_live() and is_instance_valid(mesh_root):
  mesh_root.rotation=Vector3(0.,roll_yaw,0.)
  mesh_root.position=Vector3.ZERO
 roll_started=-10.
 roll_direction=Vector3.ZERO
 roll_hit_checked=false
 roll_stopped=false
 eye_attack_at=-10.0
 eye_finish_at=-10.0
 eye_leap_fired=false
 eye_lunge_direction=Vector3.ZERO
 eye_spring_phase=0.0
 mesh_root.scale=Vector3.ONE*scale_visual
 mesh_root.position.x=0.;mesh_root.position.z=0.

func _eye_spring(dt:float, aim:Vector3) -> void:
 # Restrained foot-pivot torso compression is cosmetic; actual hips and toes push, never collision
 # scaling. The real body stays on its own capsule/terrain physics.
 var x:=1.0
 var y:=1.0
 var lean_back:=0.0
 if clock<eye_finish_at:
  var t:=clock-eye_attack_at
  # Native weighted hock/pelvis action now does the visible compression,
  # extension and landing. No duplicate root-scale squash. Keep a tiny
  # airborne-initiated source-face clearance held through strike/catch.
  # Exact native posed Stiffles muzzle/eye surface audit showed the
  # earlier fade permitted face penetration; collision reach unchanged.
  lean_back=.265*smoothstep(.145,.215,t)*(1.-smoothstep(.60,.92,t))
  # Elevated source face aligns with the hero muzzle in midair. A
  # smoothly delayed airborne recoil preserves geometry separation while
  # the true collision-body trajectory and .48 reach remain unchanged.
  lean_back+=.18*smoothstep(.235,.305,t)*(1.-smoothstep(.43,.53,t))
 elif aim.length()>.1:
  # Independent stride rhythm: planted tiny legs push a huge round
  # body. Maintain the source clip's real paw contact and don't alter
  # the collision root or add a fake weapon hit.
  eye_spring_phase=fmod(eye_spring_phase+dt*(12.0 if aim.length()>2.5 else 8.0),TAU)
  var step:=sin(eye_spring_phase)
  x=1.-.055*step
  y=1.+.105*step
 else:
  eye_spring_phase=0.
 mesh_root.scale=Vector3.ONE*scale_visual*Vector3(x,y,x)
 var rear:=global_transform.basis.inverse()*eye_lunge_direction*(-lean_back)
 mesh_root.position.x=rear.x;mesh_root.position.z=rear.z

func is_stomp_stunned() -> bool:
 return life>0 and emerge_left<=0. and burrow_left<=0. and clock<stomp_until

## Validate the exact solved collision from the player's real native slide.
## A near-air pass, side glance, underside or climbing into the capsule is
## never a top contact. Previous feet are sampled before move_and_slide.
func is_player_top_contact(source:CharacterBody3D, slide:int, contact:int, previous_feet:Vector3, approach_y:float) -> bool:
 if not is_instance_valid(source) or not is_instance_valid(crown_collision) or not previous_feet.is_finite() or not is_finite(approach_y):return false
 if approach_y>.05 or not source.is_on_floor() or slide<0 or slide>=source.get_slide_collision_count():return false
 var hit:=source.get_slide_collision(slide)
 if contact<0 or contact>=hit.get_collision_count() or hit.get_collider(contact)!=self:return false
 if hit.get_collider_shape(contact)!=crown_collision or hit.get_normal(contact).y<TOP_NORMAL:return false
 var at:=hit.get_position(contact)
 var top:float=(crown_collision.shape as CapsuleShape3D).height*.5
 # Upper hemisphere only, relative to the actual fitted collision shape.
 if crown_collision.to_local(at).y<top-.16:return false
 return previous_feet.y>=at.y-.08 and source.global_position.y>=at.y-.10

func accept_player_stomp(source:CharacterBody3D, slide:int, contact:int, previous_feet:Vector3, approach_y:float) -> bool:
 if network_replica or not is_instance_valid(controller):return false
 return controller.accept_player_stomp(self,source,slide,contact,previous_feet,approach_y)

func _set_stomp_visual(active:bool) -> void:
 if _stomp_visual_on==active:return
 _stomp_visual_on=active
 if not active:
  if is_instance_valid(_stomp_marker):_stomp_marker.hide();_stomp_marker.queue_free()
  _stomp_marker=null
  return
 _stomp_marker=Anime.emote(self,"dizzy",STOMP_SECONDS)
 if is_instance_valid(_stomp_marker):
  # Unlike a general comic bubble, the star must not show through a mine wall.
  _stomp_marker.no_depth_test=false
  _stomp_marker.position.y=(crown_collision.shape as CapsuleShape3D).height+.32

## One validated front parry buys time for a real follow-up. It cannot
## mint a stomp, hit, quest receipt or damage. Keep the contact target valid
## until the calling roll/staff sample finishes.
var _parried_by:WeakRef
var _assist_until := -1.

func assist_open(p:Node3D)->bool:
 if network_replica or _parried_by==null or clock>=_assist_until or life<=0:return false
 var partner := _parried_by.get_ref() as Node3D
 return is_instance_valid(partner) and partner!=p and combat_camera_threat(partner,false) and combat_camera_threat(p,false)

func parried(source:Node3D) -> void:
 if network_replica or life<=0:return
 _parried_by=weakref(source)
 _assist_until=clock+.54
 stagger_until=maxf(stagger_until,clock+.83)
 cooldown_until=maxf(cooldown_until,stagger_until+.12)
 ready_at=maxf(ready_at,stagger_until+.20)
 _answer_until=-1.
 windup_until=0.
 staff_started=-10.
 staff_hit_checked=true
 punch_checked=true
 if not commander:_eye_cancel_attack()
 velocity.x=0.
 velocity.z=0.
 _play("hit")

func take_stomp() -> bool:
 if network_replica or life<=0 or emerge_left>0. or burrow_left>0. or is_stomp_stunned():return false
 stomp_until=clock+STOMP_SECONDS
 stomp_count+=1
 _answer_until=-1.
 _cancel_evasion()
 _cancel_guard()
 target=null
 windup_until=0.
 staff_started=-10.
 staff_previous.clear()
 staff_hit_checked=true
 if not commander:_eye_cancel_attack()
 velocity=Vector3(0.,minf(velocity.y,0.),0.)
 cooldown_until=maxf(cooldown_until,stomp_until+.20)
 ready_at=maxf(ready_at,stomp_until+.35)
 _interrupt_contest()
 if is_instance_valid(dimensional_fx):dimensional_fx.set_phase("impact")
 _play("hit")
 _set_stomp_visual(true)
 return true

func begin_retreat(floor_y: float) -> void:
 if burrow_left > 0.0:return
 if is_instance_valid(dimensional_fx):dimensional_fx.set_phase("buried")
 _answer_until=-1.
 _cancel_evasion()
 _cancel_guard()
 clear_contest();_clear_buff()
 stomp_until=0.
 _set_stomp_visual(false)
 # Stop becoming a target or triggering a ram while the rig sinks.
 target=null
 windup_until=0.0
 velocity=Vector3.ZERO
 set_deferred("collision_layer",0)
 set_deferred("collision_mask",0)
 remove_from_group("snow_ambush_enemy")
 if not is_instance_valid(mesh_root):
  queue_free()
  return
 burrow_left=BURROW_SECONDS
 burrow_from=mesh_root.position.y
 burrow_to=minf(burrow_from,-emerge_depth-maxf(0.,global_position.y-floor_y))
 if is_instance_valid(anim):anim.pause()
 if is_instance_valid(puff):
  puff.position.y=floor_y-global_position.y+.06
  puff.restart()
  puff.emitting=true

func _attack_window(duration:float)->bool:
 return not controller.has_method("claim_attack_window") or controller.claim_attack_window(self,target,duration)

## Pressure footwork while another pack member owns the per-seat attack
## lane, or during a noncommitted readiness pause. Prefer a bounded tangential
## arc and a small radial correction; no direct damage or lane reservation.
func _pressure_safe(aim:Vector3)->bool:
 if aim.length_squared()<.01:return false
 return controller.safe_tactical_movement(self,aim) if controller.has_method("safe_tactical_movement") else controller.safe_movement(self,aim)

func _pressure_move(toward:Vector3,dt:float,retreat:bool=false)->Vector3:
 if toward.length()<.05 or not is_on_floor():
  _pressure_aim=Vector3.ZERO
  _play("idle")
  return Vector3.ZERO
 var gap:=toward.length()
 var face:=toward/gap
 if _pressure_side==0.:
  _pressure_side=1. if int(absf(origin.x*3.+origin.z*7.))%2==0 else -1.
 # Pick one direction every short beat; recheck its current support once
 # per tick as the actor advances. If now blocked, pause until next beat.
 if clock>=_pressure_next:
  _pressure_next=clock+.32
  var side:=face.cross(Vector3.UP)*_pressure_side
  var radial:=clampf((gap-(2.75 if commander else 2.45))*.62,-.83,.82)
  if retreat:radial=minf(radial,-.16)
  var speed:=2.25 if commander else 2.90
  _pressure_aim=Vector3.ZERO
  for sign_ in [1.,-1.]:
   var aim:Vector3=(side*sign_+face*radial).normalized()*speed
   if _pressure_safe(aim):
    _pressure_aim=aim
    if sign_<0.:_pressure_side*=-1.
    break
  # On a narrow road a short longitudinal step is better than piling up;
  # never force a radial approach into a close physical target.
  if _pressure_aim==Vector3.ZERO and absf(radial)>.22:
   var fallback:=face*signf(radial)*speed*.70
   if _pressure_safe(fallback):_pressure_aim=fallback
 elif not _pressure_safe(_pressure_aim):
  _pressure_aim=Vector3.ZERO
 if _pressure_aim==Vector3.ZERO:
  _play("idle")
  return Vector3.ZERO
 var look:=face.lerp(_pressure_aim.normalized(),.42 if commander else .70).normalized()
 mesh_root.rotation.y=lerp_angle(mesh_root.rotation.y,atan2(look.x,look.z),minf(1.,dt*12.))
 _play("run" if _pressure_aim.length()>2.5 else "walk")
 return _pressure_aim

func _wait_for_attack_lane(toward:Vector3,dt:float)->Vector3:
 return _pressure_move(toward,dt)

func _physics_process(dt: float) -> void:
 if network_replica:
  # Visual interpolation only; never move_and_slide or run AI/damage.
  global_position=global_position.lerp(_network_position,minf(1.,dt*22.))
  mesh_root.transform=mesh_root.transform.interpolate_with(_network_mesh,minf(1.,dt*22.))
  _snow_step(dt)
  _power_pose(dt)
  return
 clock+=dt
 if buff_kind!="" and clock>=buff_until:_clear_buff()
 if contest_kind!="" and clock>=contest_until:clear_contest()
 if not punch_live():_power_pose(dt)
 if _stomp_visual_on and not is_stomp_stunned():_set_stomp_visual(false)
 if burrow_left>0.0:
  # The original visible pose descends into the same real snow surface.
  # No attack, movement, ramming, reset credit, or new gameplay collision.
  burrow_left=maxf(0.,burrow_left-dt)
  if is_instance_valid(mesh_root):
   mesh_root.position.y=lerpf(burrow_from,burrow_to,smoothstep(0.,1.,1.-burrow_left/BURROW_SECONDS))
  if burrow_left==0.0:
   hide()
   queue_free()
  return
 if not is_instance_valid(controller) or not controller._playing():
  queue_free()
  return
 _snow_step(dt)
 if emerge_left>0.0:
  emerge_left=maxf(0.0,emerge_left-dt)
  var elapsed:=emerge_duration-emerge_left
  if eye_source_emerge or commander_source_emerge:anim.seek(elapsed,true)
  if eye_source_emerge:
   # Separate snow sprays at the real left and right pull strokes,
   # followed by a two-paw kick as the head bursts above the snow.
   var cues:=[.22,.46,.80]
   while eye_stroke_index<cues.size() and elapsed>=float(cues[eye_stroke_index]):
    if eye_stroke_index<2:_eye_scrape_snow(eye_stroke_index)
    else:
     _eye_scrape_snow(0);_eye_scrape_snow(1)
    eye_stroke_index+=1
  elif not commander_source_emerge:
   mesh_root.position.y=-emerge_depth*smoothstep(0.0,emerge_duration,emerge_left)
  if commander:
   _sync_commander_fx_attachments()
   _commander_claw_contact(elapsed)
  if emerge_left<=(.44 if eye_source_emerge else .25):
   _release_crown_snow()
  if is_instance_valid(dimensional_fx):dimensional_fx.update_emergence(global_position.y)
  if emerge_left==0.0:
   collision_layer=1
   mesh_root.position.y=0.0
   _play("idle")
  return
 if life<=0:
  if not visible:
   if retire_after_defeat:queue_free()
   return
  # If rammed in the jump, the real capsule still settles on terrain;
  # the defeated model never freezes in midair.
  velocity.x=0.;velocity.z=0.
  if not is_on_floor() and not defeat_splat_seen:
   velocity.y-=18.*dt
   move_and_slide()
  else:
   velocity=Vector3.ZERO
  if not defeat_splat_seen and clock>=defeated_until-.58:
   # Finish the authentic fall, then compress into the snow only when
   # the real encounter-approved floor supports the fallen capsule.
   var hit:Dictionary=controller._ground(global_position,3.5,false)
   if not hit.is_empty() and absf(global_position.y-hit.position.y)<.24 and hit.normal.y>.40:
    var squash:=smoothstep(defeated_until-.58,defeated_until-.30,clock)
    mesh_root.scale=Vector3(scale_visual*(1.+.24*squash),scale_visual*(1.-.80*squash),scale_visual*(1.+.24*squash))
    if clock>=defeated_until-.30:_splat_defeat(hit)
  # Give at least three host snapshot intervals after the actual splat.
  # Detached residue outlives the rig, and a retreat never enters here.
  if (defeat_splat_seen and clock>=maxf(defeated_until,defeat_splat_started+.28)) or clock>=defeated_until+2.5:
   hide()
   if retire_after_defeat:queue_free()
  return
 if clock<stagger_until or is_stomp_stunned():
  velocity.x=0.0;velocity.z=0.0;velocity.y-=18.0*dt
  move_and_slide()
  return
 if windup_until<=0.0 and not _roll_live() and not _staff_live() and not punch_live() and not is_evading() and not defense_recovering():target=controller.closest_target(zone_id,global_position)
 if not is_evading() and clock>=evade_recover_until and not defense_recovering() and contest_kind=="" and not punch_live():_try_evasion()
 var aim:=Vector3.ZERO
 if is_evading():
  aim=_evade_step(dt)
 elif is_guarding():
  _guard_step(dt)
 elif clock<guard_recover_until or clock<evade_recover_until:
  velocity.x=0.;velocity.z=0.
  _play("idle","guard_recoil" if clock<guard_recoil_until else "idle") # planted, counterattackable pause; no defensive chain
 elif punch_live():
  _punch_step(dt)
  if clock-punch_started>=PUNCH_WINDUP+PUNCH_OUT+PUNCH_RECOVER-dt:
   ready_at=clock+.50;cooldown_until=clock+.5
 elif contest_kind!="" and clock>=contest_interrupted_until and windup_until<=0. and not _roll_live() and not _staff_live():
  var to_berry:= (contest_at-global_position).slide(Vector3.UP)
  if to_berry.length()>.32:
   aim=to_berry.normalized()*pace*.90
   if not controller.safe_movement(self,aim):aim=Vector3.ZERO
   mesh_root.rotation.y=lerp_angle(mesh_root.rotation.y,atan2(to_berry.x,to_berry.z),minf(1.,dt*10.))
   _play("run" if aim.length()>2.5 else "walk" if aim.length()>.1 else "idle")
  else:_play("idle")
 elif _roll_live():
  aim=_roll_step(dt)
  _roll_visual()
 elif _staff_live():
  aim=_staff_step()
 elif is_instance_valid(target):
  var delta:=target.global_position-global_position
  var d:=delta.slide(Vector3.UP)
  if d.length()>0.10 and (not commander or windup_until<=0.0):
   mesh_root.rotation.y=lerp_angle(mesh_root.rotation.y,atan2(d.x,d.z),minf(1.0,dt*12.0))
  if windup_until>0.0:
   if not commander and not eye_leap_fired and clock-eye_attack_at>=EYE_LEAP_AT:
    eye_leap_fired=true
    # Launch only from actual support. Stored direction cannot steer
    # the attack through an obstacle or follow a dodging player's turn.
    var leap_aim:=eye_lunge_direction*3.9
    if is_on_floor() and controller.safe_movement(self,leap_aim):
     velocity.y=EYE_LEAP_SPEED
     eye_airborne=true
   if not commander and eye_airborne:
    # Plant before the round fur body overlaps the hero. Reserve the
    # last bit of reach for the swiping claws rather than body clipping.
    if d.length()<=1.23:
     velocity.x=0.;velocity.z=0.
    elif clock-eye_attack_at<.38:
     var leap_aim:=eye_lunge_direction*minf(3.9,maxf(0.,(d.length()-1.23)/dt))
     if controller.safe_movement(self,leap_aim):aim=leap_aim
   if clock>=windup_until:
    windup_until=0.0
    cooldown_until=clock+.70
    ready_at=clock+(1.85 if commander else 1.45)
    if d.length()<reach and absf(delta.y)<1.25 and (not commander or d.length()<.10 or staff_direction.dot(d.normalized())>.43):
     if controller.accept_enemy_strike(self,target,d,attack_force) and is_instance_valid(dimensional_fx):dimensional_fx.pulse(.65)
  elif clock>=cooldown_until:
   # Deliberate bounded pounce begins from just outside existing reach;
   # range for accepting damage is unchanged and still checked at .48s.
   if buff_kind=="gloves" and clock>=ready_at and d.length()<=2.05 and absf(delta.y)<.8 and is_on_floor():
    if _attack_window(PUNCH_WINDUP+PUNCH_OUT+PUNCH_RECOVER):_begin_punch(d)
    else:aim=_wait_for_attack_lane(d,dt)
   elif not commander and clock>=ready_at and d.length()>=ROLL_MIN and d.length()<=ROLL_MAX and is_on_floor() and absf(delta.y)<.85 and controller.safe_movement(self,d):
    if _attack_window(ROLL_WINDUP+ROLL_TRAVEL+ROLL_RECOVERY):_begin_roll(d)
    else:aim=_wait_for_attack_lane(d,dt)
   elif not commander and clock>=ready_at and d.length()<=2.05 and is_on_floor() and absf(delta.y)<.75 and controller.safe_movement(self,d):
    if _attack_window(.93):_eye_begin_attack(d)
    else:aim=_wait_for_attack_lane(d,dt)
   elif d.length()>(reach*.95 if commander else 1.20):
    if clock<ready_at and d.length()<4.2:
     aim=_pressure_move(d,dt)
    else:
     var heading:Vector3=controller.pursuit_direction(self,target,d) if controller.has_method("pursuit_direction") else d
     aim=heading.normalized()*pace*(1.32 if buff_kind=="honey" else 1.)
     if heading.length_squared()>.01:mesh_root.rotation.y=lerp_angle(mesh_root.rotation.y,atan2(heading.x,heading.z),minf(1.,dt*9.))
     if not controller.safe_movement(self,aim):aim=_pressure_move(d,dt)
     else:_play("run" if aim.length()>2.5 else "walk")
   elif clock>=ready_at:
    if commander:
     if _attack_window(1.0):_begin_staff_swing(d)
     else:aim=_wait_for_attack_lane(d,dt)
    elif _attack_window(.93):_eye_begin_attack(d)
    else:aim=_wait_for_attack_lane(d,dt)
   else:
    aim=_pressure_move(d,dt)
  else:
   if not commander and clock<eye_finish_at:_play("attack")
   elif clock<cooldown_until-.30:_play("idle","idle")
   else:aim=_pressure_move(d,dt,true)
 else:
  windup_until=0.0
  if not commander:_eye_cancel_attack()
  _play("idle")
 if not commander and not _roll_live():
  if roll_started>-9.:
   mesh_root.rotation=Vector3(0.,roll_yaw,0.)
   mesh_root.position=Vector3.ZERO
   roll_started=-10.
  _eye_spring(dt,aim)
 var accel:=65.0 if is_evading() else 40.0 if _roll_live() or clock<evade_recover_until else 10.0
 velocity.x=move_toward(velocity.x,aim.x,dt*accel)
 velocity.z=move_toward(velocity.z,aim.z,dt*accel)
 velocity.y-=18.0*dt
 move_and_slide()
 if not commander and eye_airborne and is_on_floor():eye_airborne=false
 # No silent deletion that could fake a pack clear. Recover the same live
 # member if a dynamic obstacle pushes it below its safe authored approach.
 if global_position.y<origin.y-4.5:
  global_position=origin
  velocity=Vector3.ZERO

# Pet's real slide-contact _hit_folk branch supplies deliberate ram authority.
# Generic swipes, explosions, NPC bumps, or direct get_hit calls never win.
func accept_player_ram(source: Node3D, direction: Vector3, force: float, epoch: int) -> bool:
 if network_replica:return false
 return is_instance_valid(controller) and controller.accept_player_ram(self,source,direction,force,epoch)

func get_hit(_direction: Vector3, _force: float, _source: Node3D=null) -> void:
 pass

# Scale only surviving members; preserve damage already taken and never
# resurrect a defeated member or lower health when somebody leaves.
func set_roster_size(roster_size: int) -> void:
 if life<=0:return
 maximum_life=maxi(maximum_life,(3 if commander else 2)+clampi(roster_size,1,5)-1)
 life=maximum_life-hits_taken

func take_ram(source: Node3D, direction: Vector3, epoch: int) -> bool:
 if network_replica:return false
 var id:=source.get_instance_id()
 if life<=0 or epoch<=int(ram_epochs.get(id,0)):return false
 ram_epochs[id]=epoch
 # A verified real contact can deflect exactly one telegraphed frontal
 # gesture. Consume its epoch as usual; preserve the actual HP/ram ledger.
 return _resolve_contact(source,direction,_guard_blocks(source,direction,epoch))

# No melee epoch: this is called only on a redeemed seed. An already
# raised guard can deflect a frontal seed, never one from the sides.
func take_seed(source:Node3D,direction:Vector3)->bool:
 if network_replica or life<=0 or emerge_left>0. or burrow_left>0.:return false
 var guarded:=is_guarding() and clock>=guard_started+GUARD_LEAD and is_on_floor() and guard_face.dot(-direction.normalized())>=.67
 return _resolve_contact(source,direction,guarded)

func _resolve_contact(source:Node3D,direction:Vector3,blocked:bool)->bool:
 if blocked:
  guard_block_count+=1
  guard_until=clock
  guard_recover_until=clock+GUARD_RECOVER
  guard_recoil_until=guard_recover_until
  _remember_attacker(source)
  _play("idle","guard_recoil") # Use the existing replicated presentation phase.
  # The existing actual Pet contact path already plays the impact audio.
  # Do not double it or add an unrelated power-contest sound.
  return true
 _assist_until=-1.
 hits_taken+=1
 _interrupt_contest()
 _cancel_evasion()
 _cancel_guard()
 if hits_taken>=maximum_life:
  defeat(direction)
 else:
  life=maximum_life-hits_taken
  _remember_attacker(source)
  windup_until=0.0
  staff_started=-10.0
  staff_previous.clear()
  stagger_until=clock+.38
  cooldown_until=clock+.70
  ready_at=clock+1.10
  if not commander:_eye_cancel_attack()
  if is_instance_valid(dimensional_fx):dimensional_fx.set_phase("impact")
  _play("hit")
 return true

func defeat(direction: Vector3) -> void:
 if network_replica or life<=0:return
 life=0
 _answer_until=-1.
 _cancel_evasion()
 _cancel_guard()
 clear_contest();_clear_buff()
 stomp_until=0.
 _set_stomp_visual(false)
 staff_started=-10.0
 staff_previous.clear()
 windup_until=0.0
 if not commander:_eye_cancel_attack()
 velocity=Vector3.ZERO
 if direction.length()>.1:
  mesh_root.rotation.y=atan2(direction.x,direction.z)+PI
 set_deferred("collision_layer",0)
 defeated_until=clock+1.4
 var flat:=direction.slide(Vector3.UP)
 defeat_splat_direction=flat.normalized() if flat.length()>.1 else Vector3.FORWARD
 if is_instance_valid(dimensional_fx):dimensional_fx.set_phase("defeat")
 _play("defeated")






func _splat_defeat(hit:Dictionary)->void:
 if network_replica or defeat_splat_seen or life>0:return
 defeat_splat_at=hit.position;defeat_splat_normal=hit.normal.normalized()
 defeat_splat_started=clock;defeat_splat_seen=true
 mesh_root.hide()
 DEFEAT_SNOW.spawn(get_parent(),defeat_splat_at,defeat_splat_normal,defeat_splat_direction,commander)

func _splat_wire()->Array:
 if not defeat_splat_seen or not defeat_splat_at.is_finite() or clock-defeat_splat_started>=DEFEAT_SNOW.LIFE:return []
 return [defeat_splat_at,defeat_splat_normal,defeat_splat_direction,maxf(0.,clock-defeat_splat_started)]

func _apply_splat_wire(event:Variant)->void:
 if defeat_splat_seen or life>0 or burrow_left>0. or not event is Array or event.size()!=4:return
 for i in 3:
  if not event[i] is Vector3 or not event[i].is_finite():return
 if not event[3] is float and not event[3] is int:return
 var age:=float(event[3])
 if age<0. or age>=DEFEAT_SNOW.LIFE or not is_finite(age):return
 # A trusted host provides the real impact surface, not an interpolated
 # guest actor location or a guess from the currently loaded guest floor.
 var fx:=DEFEAT_SNOW.spawn(get_parent(),event[0],event[1],event[2],commander,age)
 if fx==null:return
 defeat_splat_seen=true
 mesh_root.hide()


## Read-only camera presentation: a guest sees only its authenticated vicinity
## replica and expires a stale visual. Host must actually own its encounter seat.
func combat_camera_threat(p:Node3D,guest:bool)->bool:
 if life<=0 or burrow_left>0. or emerge_left>emerge_duration*.65 or not visible:return false
 if network_replica:
  if not guest or _network_revision<0 or Time.get_ticks_msec()-_combat_camera_received_ms>1500:return false
  if is_instance_valid(controller) and controller.has_method("camera_threat_for"):
   return controller.camera_threat_for(self,p,true)
  return false
 if guest or not is_instance_valid(controller) or not controller.has_method("camera_threat_for"):return false
 return controller.camera_threat_for(self,p,false)

## Host visual state. One small Variant row per actor; no arbitrary resource paths.
func network_row() -> Array:
 var clip:String=anim.assigned_animation if is_instance_valid(anim) else ""
 var elapsed:float=anim.current_animation_position if is_instance_valid(anim) and clip!="" else 0.
 return [global_position,mesh_root.transform,clip,elapsed,life,maximum_life,visible,
  emerge_left,burrow_left,"stunned" if is_stomp_stunned() else (dimensional_fx.phase if is_instance_valid(dimensional_fx) else ""),
  anim.is_playing() if is_instance_valid(anim) else false, shed_done,[contest_kind,contest_at,buff_kind,buff_age,clock-punch_started if punch_live() else -1.,punch_side],_splat_wire()]


func make_network_replica() -> void:
 network_replica=true
 collision_layer=0
 collision_mask=0
 for item in find_children("*","CollisionShape3D",true,false):
  item.disabled=true
 remove_from_group("snow_ambush_enemy")


## Always supplied by host; stale reordered UDP rows never resurrect an
## actor. The first reliable row installs pose immediately before exposure.
func apply_network_row(row:Array, revision:int, camera_member:=false) -> bool:
 if not network_replica or revision<=_network_revision or row.size()!=14:return false
 if not row[0] is Vector3 or not row[1] is Transform3D or not row[0].is_finite() or not row[1].is_finite():return false
 var first:=_network_revision<0
 var was_burrowing:=burrow_left>0.
 _network_revision=revision
 _combat_camera_received_ms=Time.get_ticks_msec()
 combat_camera_member=camera_member
 _network_position=row[0]
 _network_mesh=row[1]
 if first:
  global_position=_network_position
  mesh_root.transform=_network_mesh
 life=int(row[4])
 maximum_life=int(row[5])
 visible=bool(row[6])
 emerge_left=float(row[7])
 burrow_left=float(row[8])
 if is_instance_valid(anim):
  var clip:=str(row[2])
  if anim.has_animation(clip):
   if anim.assigned_animation!=clip:
    _play(clip)
   if bool(row[10]):
    if not anim.is_playing():anim.play(clip)
   else:anim.pause()
   var elapsed:=clampf(float(row[3]),0.,anim.get_animation(clip).length)
   if first or not bool(row[10]) or absf(anim.current_animation_position-elapsed)>.13:anim.seek(elapsed,true)
 if bool(row[11]) and not shed_done:_release_crown_snow()
 # Preserve existing base fields; append bounded power visual state. The host's visual
 # phase conveys the harmless stun; replicas never gain gameplay contact.
 var power=row[12]
 if power is Array and power.size()==6 and power[1] is Vector3 and power[1].is_finite():
  var next_contest:=str(power[0]);var next_buff:=str(power[2])
  if next_contest!=contest_kind:clear_contest()
  if next_buff!=buff_kind:_clear_buff()
  contest_kind=next_contest if next_contest in ["gloves","honey"] else ""
  contest_at=power[1]
  buff_kind=next_buff if next_buff in ["gloves","honey"] else ""
  buff_age=float(power[3]);_net_punch_age=float(power[4]);punch_side=clampi(int(power[5]),0,1)
  _refresh_power_visual()
 var phase:=str(row[9])
 _set_stomp_visual(phase=="stunned" and life>0 and emerge_left<=0. and burrow_left<=0.)
 if phase=="stunned":phase="impact"
 if is_instance_valid(dimensional_fx) and phase!="" and dimensional_fx.phase!=phase:
  dimensional_fx.set_phase(phase)
 # Joining midway through a swipe must not replay the charge-up flash.
 if is_instance_valid(dimensional_fx) and phase in ["attack","counter"] and is_instance_valid(anim):
  if anim.assigned_animation=="attack":dimensional_fx.phase_time=anim.current_animation_position
  elif _net_punch_age>=0.:dimensional_fx.phase_time=_net_punch_age
 if is_instance_valid(dimensional_fx) and emerge_left>0.:dimensional_fx.update_emergence(global_position.y)
 if burrow_left>0. and not was_burrowing and is_instance_valid(puff):
  puff.restart()
  puff.emitting=true
 _apply_splat_wire(row[13])
 return true

