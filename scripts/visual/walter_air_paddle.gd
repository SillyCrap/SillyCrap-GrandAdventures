extends SkeletonModifier3D
## Local additive sculling on Walter's existing feet. No effect on physics or walking.
var flyer: Node3D
var animator: AnimationPlayer
var _legs: Array[Vector3i] = []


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


func _process_modification_with_delta(_delta: float) -> void:
	var strength := paddle_strength()
	if strength<=0.0 or animator.current_animation!="flap":
		return
	var sk := get_skeleton()
	var phase := animator.current_animation_position/maxf(.01,animator.current_animation_length)
	for i in _legs.size():
		var chain := _legs[i]
		var u := fposmod(phase-i*.10,1.0)
		# A fast full-leg push back, then a slower tuck towards the belly.
		# The second leg slightly trails, like paired flippers rather than a run cycle.
		var stroke := smoothstep(.09,.39,u)*(1.0-smoothstep(.46,.92,u))
		var tuck := 1.0-stroke
		_rotate(sk,chain.x,Vector3.RIGHT,lerpf(-.28,.74,stroke)*strength)
		_rotate(sk,chain.y,Vector3.RIGHT,lerpf(.32,-.14,stroke)*strength)
		_rotate(sk,chain.z,Vector3.RIGHT,lerpf(-.30,.39,stroke)*strength)
		_rotate(sk,chain.z,Vector3.UP,(.055+.11*tuck)*strength*(-1.0 if i==0 else 1.0))


func _rotate(sk: Skeleton3D, bone: int, axis: Vector3, angle: float) -> void:
	var local := sk.get_bone_global_pose(bone).basis.orthonormalized().transposed()*axis
	sk.set_bone_pose_rotation(bone,sk.get_bone_pose_rotation(bone)*Quaternion(local.normalized(),angle))
