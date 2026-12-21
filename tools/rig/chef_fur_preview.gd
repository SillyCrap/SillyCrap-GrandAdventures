extends RefCounted
## Small damped springs for Chef's two wrist tufts per side.
## Only the preview uses this while the replacement rig stays out of production.

var _previous: Dictionary = {}
var _angles: Dictionary = {}
var _velocity: Dictionary = {}
var _rest: Dictionary = {}

func step(rig: Skeleton3D, frame_delta: float) -> void:
	if frame_delta <= 0.0:
		return
	var dt := clampf(frame_delta, 1.0 / 240.0, 1.0 / 30.0)
	for side: String in ["L", "R"]:
		var wrist := rig.find_bone("chef_wrist." + side)
		if wrist < 0:
			continue
		var pose := rig.global_transform * rig.get_bone_global_pose(wrist)
		var previous: Transform3D = _previous.get(side, pose)
		_previous[side] = pose
		var delta := (pose.origin - previous.origin)
		for i: int in 2:
			var bone := rig.find_bone("chef_fur%d.%s" % [i, side])
			if bone < 0:
				continue
			if not _rest.has(bone):
				_rest[bone] = rig.get_bone_pose_rotation(bone)
			var angle: Vector2 = _angles.get(bone, Vector2.ZERO)
			var velocity: Vector2 = _velocity.get(bone, Vector2.ZERO)
			if delta.length() > .22:
				angle = Vector2.ZERO
				velocity = Vector2.ZERO
			else:
				var local := pose.basis.orthonormalized().inverse() * delta / dt
				var target := Vector2(-local.z, local.y) * (.33 + .13 * i)
				target = target.limit_length(.50)
				velocity += ((target - angle) * (168.0 - 19.0 * i) - velocity * 13.0) * dt
				angle = (angle + velocity * dt).limit_length(.53)
			_angles[bone] = angle
			_velocity[bone] = velocity
			var base: Quaternion = _rest[bone]
			rig.set_bone_pose_rotation(bone, base * Quaternion(Vector3.RIGHT, angle.x) * Quaternion(Vector3.FORWARD, angle.y))
