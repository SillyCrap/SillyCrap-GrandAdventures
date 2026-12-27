extends Node3D
## Lazy, death-only whole-body physics. Each anatomical joint uses the
## authentic current source bone pose, scaled into metres; no editing of
## imported meshes, skins or clips. Ordinary PetRig knockdowns are separate.
## Rigid bodies live in unscaled world space; a final modifier maps their
## transforms back into the original skeleton. Guests receive only poses.
class PoseModifier extends SkeletonModifier3D:
 var driver:Node3D
 func _process_modification()->void:
  if is_instance_valid(driver):driver.apply_pose()

const DURATION:=1.45
const POSE_STRIDE:=15 # bone id + seven signed 16-bit components
var pet:Node3D
var sk:Skeleton3D
var modifier:PoseModifier
var bones:Array[int]=[]
var bodies:Dictionary={}
var joints:Array[Joint3D]=[]
var world_scales:Dictionary={}
var local_scales:Dictionary={}
var rest_local:Dictionary={}
var disabled_modifiers:Dictionary={}
var cached_pose:Dictionary={}
var network_target:Dictionary={}
var anchor_bone:=-1
var replica:=false
var previous_playing:=false
var previous_clip:StringName=&""
var previous_time:=0.
var previous_speed:=1.
var _stopped:=false

## Broad anatomical inclusion, measured per source bone. Facial expression
## controllers (eyes/lids/brows), rigid accessories and tiny duplicate prop
## deformers inherit their moving anatomical parent. No loose hat/weapon.
static func anatomical(name_:String)->bool:
 var n:=name_.to_lower()
 if n in ["hips","pelvis","spine","chest","neck","head","jaw","tail"]:return true
 if n.begins_with("eye") or n.begins_with("lid") or n.begins_with("brow"):return false
 if n.contains("prop") or n.contains("bottle") or n.contains("bell") or n.contains("hat") or n.contains("bird") or n.contains("badge") or n.contains("ribbon") or n.contains("bouquet") or n.contains("chime.hang") or n.contains("spectacles"):return false
 for token in ["_upper","_lower","_hoof","upperarm","forearm","thigh","shin","foot","hoof","frontupper","frontlower","backupper","backlower","frontcarpus","frontfetlock","backhock","backfetlock","hindstifle","hindhock","hindfetlock","hindpastern","hindcoffin","forescapula","foreelbow","forefetlock","forepastern","forecoffin","wrist","paw_digits","toe","hand","fingers","thumb","gesture_finger","gesture_tip","tail","ear.","_ear","ear_tip","jaw","tongue","stalk","flipper_tip","lumbar","withers","upper_neck","shoulder","cape","scarf","jiggle"]:
  if n.contains(token):return true
 return false

static func _part_kind(n:String)->String:
 var lo:=n.to_lower()
 if lo in ["hips","pelvis","spine","chest"] or lo.contains("lumbar") or lo.contains("withers"):return "core"
 if lo=="head":return "head"
 if lo=="neck" or lo.contains("upper_neck"):return "neck"
 if lo.contains("tail") or lo.contains("ear") or lo.contains("tongue") or lo.contains("jaw") or lo.contains("stalk") or lo.contains("cape") or lo.contains("scarf") or lo.contains("digits") or lo.contains("finger") or lo.contains("thumb") or lo.contains("toe") or lo.contains("jiggle"):return "appendage"
 return "limb"

func setup(owner:Node3D,skeleton:Skeleton3D,remote:=false)->Node3D:
 pet=owner;sk=skeleton;replica=remote
 name="DeathRagdoll"
 top_level=true
 if not is_instance_valid(sk):return self
 for i in sk.get_bone_count():
  rest_local[i]=sk.get_bone_pose(i)
  if anatomical(String(sk.get_bone_name(i))):
   bones.append(i)
   local_scales[i]=sk.get_bone_global_pose(i).basis.get_scale()
 anchor_bone=sk.find_bone("hips")
 if anchor_bone<0:anchor_bone=sk.find_bone("pelvis")
 if anchor_bone<0 and not bones.is_empty():anchor_bone=bones[0]
 return self

func enable_pose()->void:
 if not is_instance_valid(sk):return
 for child in sk.get_children():
  if child is SkeletonModifier3D:
   disabled_modifiers[child]=child.active
   child.active=false
 if is_instance_valid(pet.anim):
  previous_clip=pet.anim.assigned_animation
  previous_playing=pet.anim.is_playing()
  previous_time=pet.anim.current_animation_position if previous_clip!=&"" else 0.
  previous_speed=pet.anim.speed_scale
  pet.anim.pause()
 modifier=PoseModifier.new();modifier.name="DeathPose";modifier.driver=self
 sk.add_child(modifier)

func _ancestor(i:int)->int:
 var p:=sk.get_bone_parent(i)
 while p>=0 and not bones.has(p):p=sk.get_bone_parent(p)
 return p

func _child_to_measure(i:int,poses:Dictionary)->int:
 var name_:=String(sk.get_bone_name(i)).to_lower()
 var preferred:=[ "spine","chest" ] if name_ in ["hips","pelvis"] else ["chest","neck","casey_upper_neck","head"] if name_=="spine" or name_=="chest" or name_=="neck" or name_.contains("lumbar") or name_.contains("withers") or name_.contains("upper_neck") else []
 for tag in preferred:
  var child:=sk.find_bone(tag)
  if child>=0 and _ancestor(child)==i:return child
 var best:=-1
 var longest:=0.
 if name_=="head":return -1
 for child in bones:
  if _ancestor(child)!=i:continue
  var dist:float=poses[i].origin.distance_to(poses[child].origin)
  if dist>longest:best=child;longest=dist
 return best

func _geometry(i:int,poses:Dictionary)->Dictionary:
 var name_:=String(sk.get_bone_name(i))
 var kind:=_part_kind(name_)
 var at:Transform3D=poses[i]
 var child:=_child_to_measure(i,poses)
 var h:float=pet.body_h*maxf(pet.model_root.scale.x,.4)
 var direction:=Vector3.UP*h*.08
 if child>=0:direction=poses[child].origin-at.origin
 elif _ancestor(i)>=0:
  var base:Transform3D=poses[_ancestor(i)]
  direction=(at.origin-base.origin)*.46
 var length:=direction.length()
 if length<.018:direction=Vector3.UP*h*.035;length=direction.length()
 var radius:=clampf(length*.27,h*.018,h*.075)
 var mass:=.32
 var offset:=direction*.5
 match kind:
  "core":
   radius=h*.115
   mass=2.8
  "head":
   radius=h*.135
   mass=1.45
   # Head joint is the skull pivot; use a bounded shape centred on it.
   offset=Vector3.UP*h*.035
   length=h*.12
  "neck":
   radius=clampf(length*.22,h*.045,h*.085)
   mass=.65
  "appendage":
   radius=clampf(length*.20,h*.009,h*.035)
   mass=.10
 return {"kind":kind,"radius":maxf(radius,.009),"length":length,"direction":direction,"offset":offset,"mass":mass}

## Preserve the last authentic pre-death pose, including old physical
## knockdown bodies if death happens during an unassisted fall.
func build_physics(push:Vector3,velocity_:Vector3,old_world:Dictionary)->bool:
 if replica or not is_instance_valid(sk) or bones.is_empty():return false
 global_transform=Transform3D.IDENTITY
 var source:Dictionary={}
 var posed:Dictionary={}
 sk.force_update_all_bone_transforms()
 for i in sk.get_bone_count():
  var original:=sk.global_transform*sk.get_bone_global_pose(i)
  source[i]=original
  var parent:=sk.get_bone_parent(i)
  var effective:=original
  if old_world.has(i):
   var previous:Transform3D=old_world[i]
   effective=Transform3D(previous.basis.orthonormalized().scaled_local(original.basis.get_scale()),previous.origin)
  elif parent>=0 and posed.has(parent):
   effective=posed[parent]*source[parent].affine_inverse()*original
  posed[i]=effective
 var launch:=velocity_.limit_length(13.0)+push.limit_length(5.5)
 if launch.length()<.65:launch=-pet.facing*1.4+Vector3.UP*.55
 var planar:=launch.slide(Vector3.UP)
 var spin_axis:Vector3=planar.normalized().cross(Vector3.UP) if planar.length()>.1 else pet.facing.cross(Vector3.UP)
 var exclusions:Array[Node]=get_tree().get_nodes_in_group("pet")
 exclusions.append_array(get_tree().get_nodes_in_group("snow_ambush_enemy"))
 for i in bones:
  var pose:Transform3D=posed[i]
  var spec:=_geometry(i,posed)
  var body:=RigidBody3D.new()
  body.name="DeathBone_%d"%i
  body.collision_layer=0 # cosmetic-only to every other player/interaction
  body.collision_mask=1 # genuine static world collision
  body.mass=spec.mass
  body.linear_damp=.35;body.angular_damp=1.6
  body.can_sleep=false
  body.continuous_cd=true
  if not pet.death_impact_kind.is_empty() and spec.kind in ["core","head"]:
   body.contact_monitor=true
   body.max_contacts_reported=2
  var material:=PhysicsMaterial.new();material.friction=.8;material.bounce=.08;body.physics_material_override=material
  var collision:=CollisionShape3D.new()
  var capsule:=CapsuleShape3D.new()
  capsule.radius=spec.radius
  capsule.height=maxf(float(spec.radius)*2.05,float(spec.length)+float(spec.radius)*.50)
  collision.shape=capsule
  # Body origin is the actual joint; orient the capsule toward the
  # measured next source joint, not an assumed local +Y bone axis.
  var unit_basis:=pose.basis.orthonormalized()
  var local_direction:=unit_basis.inverse()*(spec.direction as Vector3)
  collision.basis=Basis(Quaternion(Vector3.UP,local_direction.normalized()))
  collision.position=unit_basis.inverse()*(spec.offset as Vector3)
  body.add_child(collision)
  add_child(body)
  body.global_transform=Transform3D(unit_basis,pose.origin)
  for other in exclusions:
   if is_instance_valid(other) and other is PhysicsBody3D:body.add_collision_exception_with(other)
  world_scales[i]=pose.basis.get_scale()
  bodies[i]=body
  body.linear_velocity=launch+spin_axis.cross(pose.origin-(posed[anchor_bone] as Transform3D).origin)*.8
  body.angular_velocity=spin_axis*(2.7+.16*float(i%5))+Vector3(.15*float(i%3-1),.12*float(i%5-2),.15*float(i%7-3))
 for i in bones:
  var parent:=_ancestor(i)
  if parent<0:continue
  var body:RigidBody3D=bodies[i]
  var ancestor:RigidBody3D=bodies[parent]
  var joint:=ConeTwistJoint3D.new()
  joint.name="DeathJoint_%d"%i
  joint.exclude_nodes_from_collision=true
  var kind:=_part_kind(String(sk.get_bone_name(i)))
  # ConeTwistJoint3D displays degrees in the editor, but the properties
  # are radians. Keep the authored ranges on real physics joints.
  joint.swing_span=deg_to_rad(24.0 if kind=="core" else 48.0 if kind=="neck" or kind=="head" else 54.0 if kind=="limb" else 65.0)
  joint.twist_span=deg_to_rad(12.0 if kind=="core" else 25.0 if kind=="neck" or kind=="head" else 28.0 if kind=="limb" else 35.0)
  add_child(joint)
  joint.global_transform=Transform3D(body.global_basis,body.global_position)
  joint.node_a=joint.get_path_to(ancestor);joint.node_b=joint.get_path_to(body)
  joints.append(joint)
 enable_pose()
 return true

## Hard death only: central physical-body contact with actual world
## support; cosmetic shapes never create another gameplay hit.
func impact_contact()->bool:
 for i in bodies:
  var body:RigidBody3D=bodies[i]
  if not is_instance_valid(body) or not body.contact_monitor:continue
  for other in body.get_colliding_bodies():
   if other is StaticBody3D and not other is AnimatableBody3D:return true
 return false

func anchor()->Vector3:
 var body:RigidBody3D=bodies.get(anchor_bone)
 if is_instance_valid(body):return body.global_position
 if cached_pose.has(anchor_bone) and is_instance_valid(sk):return sk.global_transform*cached_pose[anchor_bone].origin
 return pet.global_position+Vector3.UP*pet.body_h*.4

## Cloth ticks outside SkeletonModifier3D evaluation, where the skeleton
## has its animated pose again. Read one physical or replicated anchor
## directly, without building another full pose dictionary for each pin.
func attachment_pose(i:int)->Transform3D:
 var body:RigidBody3D=bodies.get(i)
 if is_instance_valid(body):
  var world:=Transform3D(body.global_basis.scaled_local(world_scales[i]),body.global_position)
  return sk.global_transform.affine_inverse()*world
 if cached_pose.has(i):return cached_pose[i]
 return sk.get_bone_global_pose(i)

func live_pose()->Dictionary:
 if not is_instance_valid(sk):return {}
 if bodies.is_empty():return cached_pose
 var result:Dictionary={}
 var inv:=sk.global_transform.affine_inverse()
 for i in bones:
  var body:RigidBody3D=bodies[i]
  if not is_instance_valid(body):continue
  var physical:=Transform3D(body.global_basis.scaled_local(world_scales[i]),body.global_position)
  var local:=inv*physical
  if local.is_finite():result[i]=local
 return result

func apply_pose()->void:
 if _stopped or not is_instance_valid(sk):return
 if replica and not network_target.is_empty():
  var blend:=1.-exp(-maxf(get_process_delta_time(),1./120.)*24.)
  for i in network_target:
   cached_pose[i]=(cached_pose[i] as Transform3D).interpolate_with(network_target[i],blend) if cached_pose.has(i) else network_target[i]
 var pose:=live_pose()
 for i in bones:
  if pose.has(i):sk.set_bone_global_pose(i,pose[i])

## During streamed checkpoint arrival wait, retain the last coherent corpse
## pose without keeping even one extra simulated body alive.
func hold()->void:
 if bodies.is_empty():return
 cached_pose=live_pose()
 for joint in joints:
  if is_instance_valid(joint):joint.queue_free()
 joints.clear()
 for body in bodies.values():
  if is_instance_valid(body):body.freeze=true;body.queue_free()
 bodies.clear()

func stop()->void:
 if _stopped:return
 _stopped=true
 hold()
 if is_instance_valid(modifier):modifier.active=false;modifier.queue_free()
 for child in disabled_modifiers:
  if is_instance_valid(child):child.active=disabled_modifiers[child]
 disabled_modifiers.clear()
 if is_instance_valid(sk):
  for i in rest_local:sk.set_bone_pose_position(i,rest_local[i].origin);sk.set_bone_pose_rotation(i,rest_local[i].basis.get_rotation_quaternion());sk.set_bone_pose_scale(i,rest_local[i].basis.get_scale())
 if is_instance_valid(pet.anim) and previous_clip!=&"" and pet.anim.has_animation(previous_clip):
  pet.anim.play(previous_clip,0.0,previous_speed)
  pet.anim.seek(previous_time,true)
  if not previous_playing:pet.anim.pause()
 queue_free()

## Bounded visual packet per dead hero, no gameplay events or node paths.
## Each joint: local x/y/z millimetres and normalized rotation quaternion.
func packet()->PackedByteArray:
 var packet_:=PackedByteArray()
 var pose:=live_pose()
 for i in bones:
  if not pose.has(i) or i>255:continue
  var at:Transform3D=pose[i]
  var q:=at.basis.orthonormalized().get_rotation_quaternion().normalized()
  var start:=packet_.size();packet_.resize(start+POSE_STRIDE)
  packet_[start]=i
  var values:=[at.origin.x*1000.,at.origin.y*1000.,at.origin.z*1000.,q.x*32767.,q.y*32767.,q.z*32767.,q.w*32767.]
  for j in 7:packet_.encode_s16(start+1+j*2,clampi(roundi(values[j]),-32767,32767))
 return packet_

func receive_packet(data:PackedByteArray)->bool:
 if not replica or data.is_empty() or data.size()%POSE_STRIDE!=0 or data.size()!=bones.size()*POSE_STRIDE:return false
 var next:Dictionary={}
 for n in range(0,data.size(),POSE_STRIDE):
  var i:int=data[n]
  if not bones.has(i) or next.has(i):return false
  var position:=Vector3(data.decode_s16(n+1),data.decode_s16(n+3),data.decode_s16(n+5))*.001
  var rotation:=Quaternion(data.decode_s16(n+7)/32767.,data.decode_s16(n+9)/32767.,data.decode_s16(n+11)/32767.,data.decode_s16(n+13)/32767.)
  if rotation.length_squared()<.8 or rotation.length_squared()>1.2:return false
  next[i]=Transform3D(Basis(rotation.normalized()).scaled_local(local_scales[i]),position)
 network_target=next
 if cached_pose.is_empty():cached_pose=next.duplicate()
 if not is_instance_valid(modifier):enable_pose()
 return true
