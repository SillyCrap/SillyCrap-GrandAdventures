extends SkeletonModifier3D
## Local or authoritative grounded presentation, after HeadLook and before
## springs. Steering and contact windows still belong to Pet / RosterMoves.
## Values are turn lead, braking dip, wall recoil (radians) and spring rate.
const PROFILES := {
	"stiffles": Vector4(.21, .12, .19, 19.),
	"larry": Vector4(.25, .14, .22, 23.),
	"carl": Vector4(.17, .12, .17, 18.),
	"alf": Vector4(.16, .10, .15, 16.),
	"casey": Vector4(.14, .08, .13, 17.),
	"belton": Vector4(.15, .11, .16, 17.),
	"cheeks": Vector4(.29, .18, .25, 31.),
	"walter": Vector4(.23, .16, .20, 25.),
	"ram": Vector4(.17, .09, .16, 16.),
	"ralph": Vector4(.26, .16, .23, 25.),
	"gomez": Vector4(.22, .13, .17, 24.),
	"cat_frantic": Vector4(.25, .16, .20, 27.),
	"super_slug": Vector4(.19, .11, .18, 19.),
}

var _profile: Vector4
var _head := -1
var _neck := -1
var _angle := Vector3.ZERO
var _rate := Vector3.ZERO
var _pace := 0.
var _ticket := -1
var _probe := KinematicCollision3D.new()
var _probe_left := 0.
var _approach := Vector3.ZERO
var _wall := 0.


static func attach(sk: Skeleton3D, key: String):
	var profiles := preload("res://scripts/visual/fighter_pose.gd").POSES
	if not PROFILES.has(key) or sk.get_bone_count() != profiles[key][0] or sk.find_bone("head") < 0:
		return null
	var layer = load("res://scripts/visual/trajectory_response.gd").new()
	layer.name = "TrajectoryResponse"
	layer.active = false
	layer._profile = PROFILES[key]
	layer._head = sk.find_bone("head")
	layer._neck = sk.find_bone("neck")
	sk.add_child(layer)
	var look := sk.get_node_or_null("HeadLook")
	if look:
		sk.move_child(layer, look.get_index() + 1)
	return layer


func _clear() -> void:
	_angle = Vector3.ZERO
	_rate = Vector3.ZERO
	_pace = 0.
	_ticket = -1
	_probe_left = 0.
	_wall = 0.
	active = false


# A short, read-only sweep of the real collision shape. Cache only an
# approaching static face for up to 50 ms. Actual slides take precedence.
func _pressure(body: CharacterBody3D, request: Vector3, dt: float) -> float:
	var speed := request.length()
	var direction := request.normalized()
	if body.is_on_wall() or speed < 2.4:
		_probe_left = 0.
		if body.is_on_wall() and speed > .15:
			return smoothstep(.25, .85, -direction.dot(body.get_wall_normal()))
		return 0.
	_probe_left -= dt
	if _probe_left <= 0. or direction.dot(_approach) < .94:
		_approach = direction
		_probe_left = .05
		_wall = 0.
		var range_m := minf(.65, speed * .105)
		if body.test_move(body.global_transform, direction * range_m, _probe):
			var normal := _probe.get_normal()
			var obstacle := _probe.get_collider()
			if obstacle is StaticBody3D and not obstacle is AnimatableBody3D and absf(normal.y) < .22:
				_wall = .75 * smoothstep(.35, .85, -direction.dot(normal))
	return _wall


func step(body, intent: Vector3, incoming: Vector2, dt: float) -> void:
	var frame := Engine.get_physics_frames()
	if _ticket >= 0 and _ticket < frame - 1:
		_clear()
	var moves = body.moves
	var dodge: bool = moves.evading or body._larry_pose.begins_with("larry_dodge")
	# All direct strikes have finished contact at .60. Other signatures
	# have individual, sometimes much longer sweeps and keep their poses.
	var recovery: bool = moves.clip.begins_with("combat/") and moves.phase() > .60
	var gesture: bool = body.face_pose and body.face_pose.action in ["chew","spicy"] \
			and body.face_pose.action_age < body.face_pose.action_length
	if dt <= 0. or dt > .12 or not body.is_on_floor() or not moves.allowed(body) or gesture \
			or not body.power.is_empty() or body.land_t > 0. or body._step_rise > 0. or body._recovery_shake_left > 0. \
			or moves.defense.braced(body.power_t) or not body.fidget.is_empty() or body.guitar_time > 0. \
			or (is_instance_valid(body._water_shake_motion) and body._water_shake_motion.is_full()) \
			or (body._casey_overdrive and (body._casey_overdrive.footing.active or body._casey_overdrive.blend > .01)) \
			or (body._carl_jump and body._carl_jump.phase != 0) \
			or (body.who == "super_slug" and (body.model.swig > 0. or body.power_t < body._snow_slug_ram_until)) \
			or (not dodge and not recovery and (not moves.clip.is_empty() or body.cur_anim not in ["","idle","walk","run"])):
		_clear()
		return
	_ticket = frame
	var request := Vector3(incoming.x, 0., incoming.y)
	var speed := Vector2(body.velocity.x, body.velocity.z).length()
	var brake := clampf((_pace - speed) / maxf(1., body.speed * .70), 0., 1.)
	_pace = lerpf(_pace, speed, 1. - exp(-7. * dt))
	var wall := _pressure(body, request, dt)
	# Read the next direction during the recovery, even though the
	# dodge or strike can still own the body's facing and displacement.
	var lead := 0.
	if intent.length_squared() > .04 and (not moves.footwork or dodge or recovery):
		var yaw: float = body.model_root.rotation.y
		lead = clampf(angle_difference(yaw, atan2(intent.x,intent.z)) / 1.1, -1., 1.)
		lead *= smoothstep(.2,.78,intent.length())
		if recovery:
			lead *= smoothstep(.60,.84,moves.phase())
	var aim := Vector3(_profile.y * brake * (1. - wall) - _profile.z * wall,
			_profile.x * lead, -.34 * _profile.x * lead)
	# A sideways dodge can hit a wall at full turn. Bound the combined
	# movement too, especially on Cheeks' short neck.
	aim = aim.limit_length(.34)
	# Exact critically damped step. Changing direction retains angular
	# velocity, and extra render frames never integrate the spring twice.
	var offset := _angle - aim
	var spring := _rate + offset * _profile.w
	var decay := exp(-_profile.w * dt)
	_angle = aim + (offset + spring * dt) * decay
	_rate = (_rate - spring * (_profile.w * dt)) * decay
	active = _angle.length_squared() > .000001


func _rotate(sk: Skeleton3D, b: int, amount: float) -> void:
	# Convert the desired turn in skeleton space into this posed joint.
	var axes := sk.get_bone_global_pose(b).basis.orthonormalized()
	var turn := axes.transposed() * Basis.from_euler(_angle * amount) * axes
	var rotation := sk.get_bone_pose_rotation(b) * turn.get_rotation_quaternion()
	sk.set_bone_pose_rotation(b, rotation.normalized())


func _process_modification_with_delta(dt: float) -> void:
	if dt <= 0. or _ticket != Engine.get_physics_frames() or not is_visible_in_tree():
		return
	var sk := get_skeleton()
	if _neck >= 0:
		_rotate(sk, _neck, .38)
	_rotate(sk, _head, .62 if _neck >= 0 else 1.)
