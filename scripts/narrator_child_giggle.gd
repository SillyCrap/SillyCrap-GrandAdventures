extends SkeletonModifier3D
## Shared actor-local chuckle. Apply over source idle, never modify the bind,
## pelvis, planted feet, authored clips, or the held staff's local transform.
## Body form can differ; these names resolve anatomical joints on each rig.
const LENGTH := 1.28
var model: Node3D
var running := false
var elapsed := 0.0
var last_pulse := 0.0
var last_head_angle := 0.0
var last_jaw_angle := 0.0
var use_jaw := false
var neck_amplitude := 0.022

func begin() -> bool:
	var sk := get_skeleton()
	if not is_instance_valid(model) or sk == null:
		return false
	for name_ in ["spine","chest","upper_chest","neck","head"]:
		if sk.find_bone(name_) < 0:
			return false
	elapsed = 0.0
	running = true
	return true

func clear() -> void:
	running = false
	elapsed = 0.0
	last_pulse = 0.0
	last_head_angle = 0.0
	last_jaw_angle = 0.0

func _process_modification_with_delta(dt: float) -> void:
	if not running or dt <= 0.0 or not is_instance_valid(model):
		return
	var sk := get_skeleton()
	if sk == null:
		clear()
		return
	elapsed += minf(dt, 0.15)
	if elapsed >= LENGTH:
		clear()
		return
	# Three unequal diaphragm/shoulder pulses, each with a softer release.
	# The head dips with inertia instead of the entire character bouncing.
	var t := elapsed
	var envelope := smoothstep(0.0,0.12,t)*(1.0-smoothstep(1.00,LENGTH,t))
	var pulse := (exp(-pow((t-0.24)/0.11,2.0))+0.85*exp(-pow((t-0.50)/0.10,2.0))+0.60*exp(-pow((t-0.76)/0.12,2.0)))*envelope
	var head_pulse := (exp(-pow((t-0.29)/0.13,2.0))+0.83*exp(-pow((t-0.55)/0.12,2.0))+0.54*exp(-pow((t-0.81)/0.14,2.0)))*envelope
	var pitch_axis := model.global_basis.x.normalized()
	var roll_axis := model.global_basis.z.normalized()
	_add_world(sk,"spine",pitch_axis,0.028*pulse)
	_add_world(sk,"chest",pitch_axis,0.043*pulse)
	_add_world(sk,"upper_chest",pitch_axis,0.026*pulse)
	_add_world(sk,"neck",pitch_axis,-neck_amplitude*head_pulse)
	_add_world(sk,"head",pitch_axis,0.074*head_pulse)
	# On a form without a fitted smile shape, the existing independent
	# mandible supplies a small visible opening; no upper teeth or face
	# are synthesized. Preserve smile-authored daughter behavior.
	if use_jaw and sk.find_bone("jaw")>=0:
		last_jaw_angle=0.047*pulse
		_add_world(sk,"jaw",pitch_axis,last_jaw_angle)
	# Keep head roll unchanged; original hair skin is sensitive to lateral sway.
	_add_world(sk,"clavicle.L",roll_axis,0.060*pulse)
	_add_world(sk,"clavicle.R",roll_axis,-0.060*pulse)
	last_pulse = pulse
	last_head_angle = 0.074*head_pulse

func _add_world(sk: Skeleton3D, name_: String, direction: Vector3, angle: float) -> void:
	var i := sk.find_bone(name_)
	if i < 0:
		return
	var basis := (sk.global_transform.basis*sk.get_bone_global_pose(i).basis).orthonormalized()
	var axis := (basis.inverse()*direction).normalized()
	if axis.length_squared() > 0.8:
		sk.set_bone_pose_rotation(i,(sk.get_bone_pose_rotation(i)*Quaternion(axis,angle)).normalized())
