extends SkeletonModifier3D
## Local additive sculling on Walter's existing feet. No effect on physics or walking.
var flyer: Node3D
var animator: AnimationPlayer
var _legs: Array[Vector3i] = []
const FLUTTER_HZ := 5.8
var flutter_cycles := 0.0


func _ready() -> void:
	var sk := get_skeleton()
	for side: String in ["L","R"]:
		var thigh := sk.find_bone("thigh."+side)
		var shin := sk.find_bone("shin."+side)
		var foot := sk.find_bone("foot."+side)
		if mini(mini(thigh,shin),foot)>=0:
			_legs.append(Vector3i(thigh,shin,foot))


func paddle_strength() -> float:
	if not is_instance_valid(flyer) or not is_instance_valid(animator) or not animator.is_playing():
		return 0.0
	if flyer.get("puppet"):
		return 1.0 if flyer.get("net_anim") == "flap" else 0.0
	var time_left: float = flyer.get("walter_flight")
	return smoothstep(.01,.12,time_left) if time_left>0.0 else 0.0


func _process_modification_with_delta(delta: float) -> void:
	var strength := paddle_strength()
	if strength<=0.0 or animator.current_animation!="flap":
		flutter_cycles = 0.0
		return
	var sk := get_skeleton()
	flutter_cycles += maxf(0.0,delta)*FLUTTER_HZ
	for i in _legs.size():
		var chain := _legs[i]
		# A swimming-style flutter: alternating hips, soft knees, and fast ankle flicks.
		# Keep the cadence independent of the wing clip speed or aerial physics.
		var phase := flutter_cycles*TAU + i*PI
		_rotate(sk,chain.x,Vector3.RIGHT,(.09+.54*sin(phase))*strength)
		_rotate(sk,chain.y,Vector3.RIGHT,-.26*sin(phase+.42)*strength)
		_rotate(sk,chain.z,Vector3.RIGHT,.42*sin(phase+.76)*strength)
		_rotate(sk,chain.z,Vector3.UP,.10*cos(phase)*strength*(-1.0 if i==0 else 1.0))


func _rotate(sk: Skeleton3D, bone: int, axis: Vector3, angle: float) -> void:
	var local := sk.get_bone_global_pose(bone).basis.orthonormalized().transposed()*axis
	sk.set_bone_pose_rotation(bone,sk.get_bone_pose_rotation(bone)*Quaternion(local.normalized(),angle))
