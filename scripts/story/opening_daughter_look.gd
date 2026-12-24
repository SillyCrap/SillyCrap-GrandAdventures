extends SkeletonModifier3D
## A brief, restrained native head/neck glance to the actual seat camera.
## Source facial expressions and body animation remain authoritative; no
## invented eye tracking or lip-sync, and no permanent joint transform.
var actor_model: Node3D
var target := Vector3.INF
var yaw := 0.0
var pitch := 0.0
var weight_ := 0.0
var look_enabled := false
var last_head_angle := 0.0

func _process_modification_with_delta(dt: float) -> void:
	if dt <= 0.0 or not is_instance_valid(actor_model):
		return
	var sk := get_skeleton()
	if sk == null:
		return
	var head := sk.find_bone("head")
	var neck := sk.find_bone("neck")
	if head < 0:
		return
	var desired_yaw := 0.0
	var desired_pitch := 0.0
	if look_enabled and target.is_finite():
		var from := sk.global_transform*sk.get_bone_global_pose(head).origin
		var forward := actor_model.global_basis.z
		forward.y = 0.0
		var toward := target-from
		var flat := Vector3(toward.x,0,toward.z)
		if flat.length() > 0.35 and forward.length() > 0.1:
			desired_yaw = clampf(forward.normalized().signed_angle_to(flat.normalized(),Vector3.UP),-0.36,0.36)
			desired_pitch = clampf(-atan2(toward.y,flat.length()),-0.07,0.07)
	weight_ = move_toward(weight_,1.0 if look_enabled else 0.0,dt*4.5)
	yaw = lerpf(yaw,desired_yaw,minf(1.0,dt*6.0))
	pitch = lerpf(pitch,desired_pitch,minf(1.0,dt*6.0))
	var before := sk.get_bone_pose_rotation(head)
	if neck >= 0:
		_add_world(sk,neck,Vector3.UP,yaw*0.23*weight_)
	_add_world(sk,head,Vector3.UP,yaw*0.77*weight_)
	_add_world(sk,head,actor_model.global_basis.x.normalized(),pitch*weight_)
	last_head_angle = before.angle_to(sk.get_bone_pose_rotation(head))

func _add_world(sk: Skeleton3D, i: int, world_axis: Vector3, angle: float) -> void:
	var world_basis := (sk.global_transform.basis*sk.get_bone_global_pose(i).basis).orthonormalized()
	var axis := (world_basis.inverse()*world_axis).normalized()
	if axis.length_squared() > 0.8:
		sk.set_bone_pose_rotation(i,(sk.get_bone_pose_rotation(i)*Quaternion(axis,angle)).normalized())
