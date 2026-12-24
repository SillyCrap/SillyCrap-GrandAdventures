extends CharacterBody3D
## Actual owner-supplied Pom-Eye / General Pom-Kai. Local pack members use
## Pet.get_hit / Pet.knocked; no new economy, player HUD or narrative reward.
const EYE := preload("res://assets/models/folk/snow_enemies/pom_eye/pom_eye.gltf")
const GENERAL := preload("res://assets/models/folk/snow_enemies/general_pom_kai/general_pom_kai.gltf")
var controller: Node3D
var commander := false
var life := 2
var mesh_root: Node3D
var anim: AnimationPlayer
var puff: CPUParticles3D
var origin := Vector3.ZERO
var clock := 0.0
var emerge_left := 0.90
var ready_at := 1.8
var windup_until := 0.0
var cooldown_until := 0.0
var defeated_until := 0.0
var last_hit := {}
var target: Node3D
var scale_visual := 1.0
var pace := 3.2
var reach := 1.35
var attack_force := 0.80

func build(owner_: Node3D, at: Vector3, is_commander: bool) -> Node3D:
 controller=owner_
 commander=is_commander
 life=4 if commander else 2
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
 mesh_root.position.y=-1.5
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
 _snow_puff()
 _play("idle")
 add_to_group("snow_ambush_enemy")
 return self

func _snow_puff() -> void:
 puff=CPUParticles3D.new()
 puff.emitting=false
 puff.one_shot=true
 puff.amount=24 if commander else 15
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
 flake.radius=.072
 flake.height=.144
 flake.radial_segments=5
 flake.rings=3
 var mat:=StandardMaterial3D.new()
 mat.albedo_color=Color(.87,.93,1.0)
 mat.roughness=.96
 flake.material=mat
 puff.mesh=flake
 add_child(puff)

func _ready() -> void:
 if is_instance_valid(puff):puff.emitting=true

func _play(clip: String) -> void:
 if not is_instance_valid(anim) or not anim.has_animation(clip):
  return
 if not anim.is_playing() or anim.current_animation!=clip:
  anim.play(clip,.10)
 anim.speed_scale=1.15 if clip=="run" else 1.0

func _physics_process(dt: float) -> void:
 clock+=dt
 if not is_instance_valid(controller):
  queue_free()
  return
 if emerge_left>0.0:
  emerge_left=maxf(0.0,emerge_left-dt)
  mesh_root.position.y=-1.5*smoothstep(0.0,.90,emerge_left)
  if emerge_left==0.0:
   collision_layer=1
   mesh_root.position.y=0.0
  return
 if life<=0:
  velocity=Vector3.ZERO
  if clock>defeated_until-.60:mesh_root.position.y-=dt*2.2
  if clock>=defeated_until:queue_free()
  return
 target=controller.closest_target(global_position)
 var aim:=Vector3.ZERO
 if is_instance_valid(target):
  var d:Vector3=(target.global_position-global_position).slide(Vector3.UP)
  if d.length()>0.10:
   mesh_root.rotation.y=lerp_angle(mesh_root.rotation.y,atan2(d.x,d.z),minf(1.0,dt*12.0))
  if windup_until>0.0:
   if clock>=windup_until:
    windup_until=0.0
    cooldown_until=clock+.70
    ready_at=clock+(3.20 if commander else 2.25)
    if d.length()<reach and absf(target.global_position.y-global_position.y)<1.25 and controller.clear_strike(self,target):
     target.knocked(d.normalized()*attack_force)
  elif clock>=cooldown_until:
   if d.length()>reach*.80:
    aim=d.normalized()*pace
    if global_position.distance_to(origin)>12.0 and aim.dot(global_position-origin)>0.0:aim=Vector3.ZERO
    if aim.length()>.1 and not controller.safe_movement(global_position,aim):aim=Vector3.ZERO
    _play("run" if aim.length()>2.5 else "walk" if aim.length()>.1 else "idle")
   elif clock>=ready_at:
    windup_until=clock+(.74 if commander else .48)
    _play("attack")
   else:
    _play("idle")
 else:
  _play("idle")
 velocity.x=move_toward(velocity.x,aim.x,dt*10.0)
 velocity.z=move_toward(velocity.z,aim.z,dt*10.0)
 velocity.y-=18.0*dt
 move_and_slide()
 if global_position.y<origin.y-4.5:
  queue_free()

func can_be_hit_by(source: Node3D) -> bool:
 return emerge_left<=0.0 and life>0 and is_instance_valid(controller) and controller.is_local_player(source)

func get_hit(direction: Vector3, force: float, source: Node3D=null) -> void:
 if not can_be_hit_by(source) or force<.65:return
 var id:=source.get_instance_id()
 if clock-float(last_hit.get(id,-10.0))<.70:return
 last_hit[id]=clock
 life-=1
 windup_until=0.0
 cooldown_until=clock+.65
 ready_at=clock+1.8
 velocity=direction.slide(Vector3.UP).normalized()*2.0+Vector3.UP*1.1
 if life>0:
  _play("hit")
 else:
  set_deferred("collision_layer",0)
  defeated_until=clock+1.4
  _play("defeated")
