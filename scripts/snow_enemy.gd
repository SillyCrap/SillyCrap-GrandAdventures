extends CharacterBody3D
## Actual owner-supplied Pom-Eye / General Pom-Kai. Local pack members use
## Pet.get_hit / Pet.knocked; no new economy, player HUD or narrative reward.
const EYE := preload("res://assets/models/folk/snow_enemies/pom_eye/pom_eye.gltf")
const GENERAL := preload("res://assets/models/folk/snow_enemies/general_pom_kai/general_pom_kai.gltf")
var controller: Node3D
var commander := false
var life := 2
var maximum_life := 2
var hits_taken := 0
var ram_epochs := {}
var stagger_until := 0.0
var zone_id := ""
var retire_after_defeat := false
var snow_cap: BoneAttachment3D
var shed_chunks: Array[Dictionary] = []
var head_flakes: CPUParticles3D
var shed_done := false
var emerge_depth := 1.5
var mesh_root: Node3D
var anim: AnimationPlayer
var puff: CPUParticles3D
var origin := Vector3.ZERO
var clock := 0.0
var emerge_left := 0.90
var emerge_duration := .90
var eye_source_emerge := false
var eye_stroke_index := 0
var eye_claw_tips:Array[BoneAttachment3D]=[]
var eye_claw_plumes:Array[CPUParticles3D]=[]
var ready_at := 1.8
var windup_until := 0.0
var cooldown_until := 0.0
var defeated_until := 0.0
var target: Node3D
var scale_visual := 1.0
var pace := 3.2
var reach := 1.35
var attack_force := 0.80
# Pom-Eye-only spring attack. The existing single .48s damage marker is
# authoritative; the visible follow-through is never an extra attack.
const EYE_WINDUP := .48
const EYE_LEAP_AT := .095
const EYE_LEAP_SPEED := 3.05
var eye_attack_at := -10.0
var eye_finish_at := -10.0
var eye_leap_fired := false
var eye_airborne := false
var eye_lunge_direction := Vector3.ZERO
var eye_spring_phase := 0.0

func build(owner_: Node3D, zone: String, at: Vector3, is_commander: bool, roster_size: int) -> Node3D:
 controller=owner_
 commander=is_commander
 zone_id=zone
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
 var body_shape:=CollisionShape3D.new()
 body_shape.shape=shape
 body_shape.position.y=shape.height*.5
 add_child(body_shape)
 mesh_root=(GENERAL if commander else EYE).instantiate()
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
  ready_at=maxf(1.8,emerge_duration+.55)
 _snow_puff()
 _head_snow()
 if eye_source_emerge:_eye_claw_snow()
 _play("emerge" if is_instance_valid(anim) and anim.has_animation("emerge") else "idle")
 add_to_group("snow_ambush_enemy")
 return self

func _snow_puff() -> void:
 puff=CPUParticles3D.new()
 puff.emitting=false
 puff.one_shot=true
 puff.amount=24 if commander else 19
 puff.lifetime=.65
 puff.explosiveness=.92
 puff.position.y=.06
 puff.direction=Vector3.UP
 puff.spread=80.
 puff.initial_velocity_min=1.9
 puff.initial_velocity_max=3.8
 puff.gravity=Vector3(0,-8.0,0)
 puff.scale_amount_min=.55
 puff.scale_amount_max=1.3
 var flake:=SphereMesh.new()
 flake.radius=.072 if commander else .044
 flake.height=flake.radius*2.
 flake.radial_segments=5
 flake.rings=3
 var mat:=StandardMaterial3D.new()
 mat.albedo_color=Color(.87,.93,1.0)
 mat.roughness=.96
 flake.material=mat
 puff.mesh=flake
 add_child(puff)

func _ready() -> void:
 if eye_source_emerge:
  # This owner-specific clip contains the actual below-ground source root
  # path. Apply frame zero before showing the rig so it never flashes up.
  anim.play("emerge",0.0)
  anim.seek(0.0,true)
  anim.pause()
  mesh_root.position.y=0.0
 if is_instance_valid(puff):puff.emitting=true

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
  var snow:=StandardMaterial3D.new();snow.albedo_color=Color(.90,.95,1.0);snow.roughness=.93;flake.material=snow;plume.mesh=flake;add_child(plume)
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

func _play(clip: String) -> void:
 if not is_instance_valid(anim) or not anim.has_animation(clip):
  return
 if not anim.is_playing() or anim.current_animation!=clip:
  anim.play(clip,.10)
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
 var inverse:=sk.get_bone_global_rest(head).affine_inverse()
 var points: Array=[Vector3(-.12,1.63,.07),Vector3(.12,1.63,.06),Vector3(0,1.75,.11),Vector3(-.09,1.74,-.02),Vector3(.09,1.73,-.03)] if commander else [Vector3(-.13,1.075,.12),Vector3(.13,1.09,.12),Vector3(0,1.17,.19),Vector3(-.07,1.02,.01),Vector3(.07,1.03,.01)]
 var mat:=StandardMaterial3D.new()
 mat.albedo_color=Color(.91,.96,1.)
 mat.roughness=.95
 for i in points.size():
  var chunk:=MeshInstance3D.new()
  chunk.name="CrownSnow%d"%i
  var lump:=SphereMesh.new()
  lump.radius=.108 if commander else .137
  lump.height=lump.radius*2.
  lump.radial_segments=8
  lump.rings=4
  lump.material=mat
  chunk.mesh=lump
  # Flatten and vary their silhouettes without altering the source model.
  chunk.transform=Transform3D(inverse.basis*Basis(Vector3.UP,float(i)*.78).scaled(Vector3(1.0+float(i%2)*.18,.48 if commander else .56,.85)),inverse*points[i])
  snow_cap.add_child(chunk)
 head_flakes=CPUParticles3D.new()
 head_flakes.name="LooseCrownFlakes"
 head_flakes.emitting=false
 head_flakes.one_shot=true
 head_flakes.amount=28 if commander else 19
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
 flake.radius=.043
 flake.height=.086
 flake.radial_segments=5
 flake.rings=3
 flake.material=mat
 head_flakes.mesh=flake
 add_child(head_flakes)

func _release_crown_snow() -> void:
 if shed_done:return
 shed_done=true
 if not is_instance_valid(snow_cap):return
 var chunks:=snow_cap.get_children()
 if not chunks.is_empty():
  head_flakes.global_position=chunks[2].global_position
  head_flakes.restart()
  head_flakes.emitting=true
 for i in chunks.size():
  var piece:=chunks[i] as MeshInstance3D
  piece.reparent(self,true)
  var lateral:=Vector3(cos(i*2.4),0,sin(i*2.4))
  shed_chunks.append({"mesh":piece,"vel":lateral*(.65+i*.11)+Vector3.UP*(.65+i*.09),"age":0.0,"scale":piece.scale,"axis":Vector3(.4,1.,.25).normalized()})
 snow_cap.queue_free()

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

func _eye_begin_attack(d:Vector3) -> void:
 eye_attack_at=clock
 eye_finish_at=clock+.93
 eye_leap_fired=false
 eye_lunge_direction=d.normalized()
 windup_until=clock+EYE_WINDUP
 _play("attack")

func _eye_cancel_attack() -> void:
 eye_attack_at=-10.0
 eye_finish_at=-10.0
 eye_leap_fired=false
 eye_lunge_direction=Vector3.ZERO
 eye_spring_phase=0.0
 mesh_root.scale=Vector3.ONE*scale_visual
 mesh_root.position.x=0.;mesh_root.position.z=0.

func _eye_spring(dt:float, aim:Vector3) -> void:
 # Exaggerated foot-pivot squash/extension is cosmetic, never collision
 # scaling. The real body stays on its own capsule/terrain physics.
 var x:=1.0
 var y:=1.0
 var lean_back:=0.0
 if clock<eye_finish_at:
  var t:=clock-eye_attack_at
  # Keep the huge fur body out of the hero muzzle at the apex;
  # the narrow articulated claws lead the lunge. Pivot is cosmetic,
  # bounded and smoothly returned, never used by the hit test.
  lean_back=.24*smoothstep(.045,.19,t)*(1.-smoothstep(.60,.90,t))
  if t<.095:
   var crouch:=smoothstep(0.,.095,t)
   x=1.+.15*crouch
   y=1.-.24*crouch
  elif t<.25:
   var spring:=sin(clampf((t-.095)/.155,0.,1.)*PI*.5)
   x=lerpf(1.15,.88,spring)
   y=lerpf(.76,1.21,spring)
  elif t<.48:
   var land:=smoothstep(.25,.48,t)
   x=lerpf(.88,1.13,land)
   y=lerpf(1.21,.80,land)
  elif t<.75:
   var rebound:=sin(clampf((t-.48)/.27,0.,1.)*PI)
   x=lerpf(1.13,1.,smoothstep(.48,.75,t))-.06*rebound
   y=lerpf(.80,1.,smoothstep(.48,.75,t))+.08*rebound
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

func _physics_process(dt: float) -> void:
 clock+=dt
 if not is_instance_valid(controller) or not controller._playing():
  queue_free()
  return
 _snow_step(dt)
 if emerge_left>0.0:
  emerge_left=maxf(0.0,emerge_left-dt)
  if eye_source_emerge:
   var elapsed:=emerge_duration-emerge_left
   anim.seek(elapsed,true)
   # Separate snow sprays at the real left and right pull strokes,
   # followed by a two-paw kick as the head bursts above the snow.
   var cues:=[.22,.46,.80]
   while eye_stroke_index<cues.size() and elapsed>=float(cues[eye_stroke_index]):
    if eye_stroke_index<2:_eye_scrape_snow(eye_stroke_index)
    else:
     _eye_scrape_snow(0);_eye_scrape_snow(1)
    eye_stroke_index+=1
  else:
   mesh_root.position.y=-emerge_depth*smoothstep(0.0,emerge_duration,emerge_left)
  if emerge_left<=(.44 if eye_source_emerge else .25):
   _release_crown_snow()
  if emerge_left==0.0:
   collision_layer=1
   mesh_root.position.y=0.0
   _play("idle")
  return
 if life<=0:
  # If rammed in the jump, the real capsule still settles on terrain;
  # the defeated model never freezes in midair.
  velocity.x=0.;velocity.z=0.
  if not commander and not is_on_floor():
   velocity.y-=18.*dt
   move_and_slide()
  else:
   velocity=Vector3.ZERO
  if clock>defeated_until-.60:
   mesh_root.position.y=maxf(-emerge_depth,mesh_root.position.y-dt*2.2)
  # A defeated member remains tracked until the pack clears/reset.
  if clock>=defeated_until:
   hide()
   if retire_after_defeat:queue_free()
  return
 if clock<stagger_until:
  velocity.x=0.0;velocity.z=0.0;velocity.y-=18.0*dt
  move_and_slide()
  return
 if windup_until<=0.0:target=controller.closest_target(zone_id,global_position)
 var aim:=Vector3.ZERO
 if is_instance_valid(target):
  var delta:=target.global_position-global_position
  var d:=delta.slide(Vector3.UP)
  if d.length()>0.10:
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
    ready_at=clock+(3.20 if commander else 2.25)
    if d.length()<reach and absf(delta.y)<1.25:
     controller.accept_enemy_strike(self,target,d,attack_force)
  elif clock>=cooldown_until:
   # Deliberate bounded pounce begins from just outside existing reach;
   # range for accepting damage is unchanged and still checked at .48s.
   if not commander and clock>=ready_at and d.length()<=2.05 and is_on_floor() and absf(delta.y)<.75 and controller.safe_movement(self,d):
    _eye_begin_attack(d)
   elif d.length()>(reach*.80 if commander else 1.20):
    aim=d.normalized()*pace
    if not controller.safe_movement(self,aim):aim=Vector3.ZERO
    _play("run" if aim.length()>2.5 else "walk" if aim.length()>.1 else "idle")
   elif clock>=ready_at:
    if commander:
     windup_until=clock+.74
     _play("attack")
    else:_eye_begin_attack(d)
   else:
    _play("idle")
  else:
   if not commander and clock<eye_finish_at:_play("attack")
   else:_play("idle")
 else:
  windup_until=0.0
  if not commander:_eye_cancel_attack()
  _play("idle")
 if not commander:_eye_spring(dt,aim)
 velocity.x=move_toward(velocity.x,aim.x,dt*10.0)
 velocity.z=move_toward(velocity.z,aim.z,dt*10.0)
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
 var id:=source.get_instance_id()
 if life<=0 or epoch<=int(ram_epochs.get(id,0)):return false
 ram_epochs[id]=epoch
 hits_taken+=1
 if hits_taken>=maximum_life:
  defeat(direction)
 else:
  life=maximum_life-hits_taken
  windup_until=0.0
  stagger_until=clock+.38
  cooldown_until=clock+.70
  ready_at=clock+1.65
  if not commander:_eye_cancel_attack()
  _play("hit")
 return true

func defeat(direction: Vector3) -> void:
 if life<=0:return
 life=0
 windup_until=0.0
 if not commander:_eye_cancel_attack()
 velocity=Vector3.ZERO
 if direction.length()>.1:
  mesh_root.rotation.y=atan2(direction.x,direction.z)+PI
 set_deferred("collision_layer",0)
 defeated_until=clock+1.4
 _play("defeated")


