extends SkeletonModifier3D
## Ja-Wu's original welded pipe was physically recovered. Its authored child's
## contact tracks preserve stock clip poses; after blended source/face poses,
## re-fit only pipe.prop to the actual skin-weighted grip and lip cap.
## This is not a collision/IK controller and does not alter any actor action.
var _anim: AnimationPlayer
var _prop := -1
var _parent := -1
var _rest: Transform3D
var _mouth_local := Vector3.ZERO
var _grip_local := Vector3.ZERO
var _mouth: Array = []
var _grip: Array = []
var _smoke := -1.0
var fit_count := 0

static func attach(model: Node3D, anim: AnimationPlayer) -> SkeletonModifier3D:
 if model == null or anim == null:
  return null
 var pipe := model.find_child("JaWu_Pipe", true, false) as MeshInstance3D
 if pipe == null:
  return null
 var sk := pipe.get_node_or_null(pipe.skeleton) as Skeleton3D
 if sk == null:
  return null
 var prop := sk.find_bone("pipe.prop")
 if prop < 0 or sk.get_bone_name(sk.get_bone_parent(prop)) != "pipe_grip.R":
  return null
 var body: MeshInstance3D
 var surface := -1
 for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
  if mesh == pipe or mesh.skin == null or mesh.mesh == null:
   continue
  for i in mesh.mesh.get_surface_count():
   if mesh.mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX].size() == 39:
    body = mesh
    surface = i
    break
  if surface >= 0:
   break
 if body == null:
  return null
 var arrays: Array = body.mesh.surface_get_arrays(surface)
 var mouth := _sample(body, sk, arrays, Vector3(.1395,.6171,.1686))
 var grip := _sample(body, sk, arrays, Vector3(.299,.534,.177))
 if mouth.size() != 4 or grip.size() != 4:
  return null
 var driver := (load("res://scripts/visual/jawu_pipe_contact.gd") as Script).new() as SkeletonModifier3D
 driver.name = "JaWuPipeContact"
 driver._anim = anim
 driver._prop = prop
 driver._parent = sk.get_bone_parent(prop)
 driver._rest = sk.get_bone_rest(prop)
 driver._mouth = mouth
 driver._grip = grip
 var inv := sk.get_bone_global_rest(prop).affine_inverse()
 driver._mouth_local = inv * driver._point(sk, mouth, true)
 driver._grip_local = inv * driver._point(sk, grip, true)
 sk.add_child(driver)
 return driver

## Read the real imported skin rows of the two reconstructed contact caps once.
## Never deform the body or make assumptions about runtime bone ordering.
static func _sample(body: MeshInstance3D, sk: Skeleton3D, arrays: Array, target: Vector3) -> Array:
 var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
 var joints: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
 var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
 if vertices.is_empty() or joints.size() != 4 * vertices.size() or weights.size() != joints.size():
  return []
 var best := 0
 for i in vertices.size():
  if vertices[i].distance_squared_to(target) < vertices[best].distance_squared_to(target):
   best = i
 if vertices[best].distance_to(target) > .015:
  return []
 var rows := []
 for k in 4:
  var bind := joints[best*4+k]
  var bone := sk.find_bone(body.skin.get_bind_name(bind))
  if bone < 0:
   bone = body.skin.get_bind_bone(bind)
  if bone < 0:
   return []
  rows.append([bone, body.skin.get_bind_pose(bind) * vertices[best], weights[best*4+k]])
 return rows

func _point(sk: Skeleton3D, rows: Array, rest := false) -> Vector3:
 var p := Vector3.ZERO
 for row in rows:
  var t := sk.get_bone_global_rest(row[0]) if rest else sk.get_bone_global_pose(row[0])
  p += (t * row[1]) * row[2]
 return p

func _process_modification_with_delta(dt: float) -> void:
 var sk := get_skeleton()
 if sk == null or _prop < 0 or not is_instance_valid(_anim):
  return
 # Solve against the incoming original parent pose, not our previous result.
 var base := sk.get_bone_global_pose(_parent) * _rest
 var inv := base.affine_inverse()
 var mouth_now := inv * _point(sk, _mouth)
 var grip_now := inv * _point(sk, _grip)
 var old_vector := _mouth_local - _grip_local
 var now_vector := mouth_now - grip_now
 if old_vector.length_squared() < .0001 or now_vector.length_squared() < .0001:
  return
 var clip := _anim.current_animation if not _anim.current_animation.is_empty() else _anim.assigned_animation
 var smoking := clip in ["idle", "walk", "fidget"]
 var target := 1.0 if smoking else 0.0
 if _smoke < 0.0:
  _smoke = target
 else:
  _smoke = move_toward(_smoke, target, maxf(dt,0.0) * 6.0)
 var aim := Quaternion(old_vector.normalized(), now_vector.normalized()).normalized()
 # Hold a gesture in the original hand when not smoking. The branch avoids
 # driving the pipe through the mouth during attack/chase/special actions.
 var limit := deg_to_rad(24.0)
 var aim_angle := aim.get_angle()
 if aim_angle > limit:
  aim = Quaternion.IDENTITY.slerp(aim, limit / aim_angle)
 var q := Quaternion.IDENTITY.slerp(aim,_smoke)
 var slide := clampf(now_vector.length() - old_vector.length(), -.03 if clip=="fidget" else -.022, .017) * _smoke
 var align := grip_now - q * _grip_local
 var local_pos := _rest.origin + _rest.basis * (align + now_vector.normalized() * slide)
 sk.set_bone_pose_rotation(_prop, (_rest.basis.get_rotation_quaternion()*q).normalized())
 sk.set_bone_pose_position(_prop, local_pos)
 fit_count += 1
