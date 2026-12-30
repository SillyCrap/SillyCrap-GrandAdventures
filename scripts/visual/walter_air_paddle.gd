extends SkeletonModifier3D
## Local additive sculling on Walter's existing feet. No effect on physics or walking.
var flyer: Node3D
var animator: AnimationPlayer
var _legs: Array[Vector3i] = []
var _tips: Array[Vector2i] = []
var _scarf := Vector2i(-1,-1)
var _trail := Vector2.ZERO
const FLUTTER_HZ := 5.8
# Direction from the ankle pivot to the forward tip of Walter's webbed foot.
const TOE_DIRECTION := Vector3(0.0, -0.185, 0.060)
var flutter_cycles := 0.0


func _ready() -> void:
	var sk := get_skeleton()
	_scarf = Vector2i(sk.find_bone("walter_scarf_tail"),sk.find_bone("walter_scarf_tip"))
	for side: String in ["L","R"]:
		var thigh := sk.find_bone("thigh."+side)
		var shin := sk.find_bone("shin."+side)
		var foot := sk.find_bone("foot."+side)
		if mini(mini(thigh,shin),foot)>=0:
			_legs.append(Vector3i(thigh,shin,foot))
			_tips.append(Vector2i(sk.find_bone("walter_web_toes."+side),sk.find_bone("walter_flipper_tip."+side)))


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
		_trail = Vector2.ZERO
		return
	var sk := get_skeleton()
	flutter_cycles += maxf(0.0,delta)*FLUTTER_HZ
	var stroke := animator.current_animation_position*TAU/maxf(.1,animator.current_animation_length)
	var lean = flyer.get("lean")
	var bank := clampf(float(lean),-.44,.44) if lean!=null and not flyer.get("puppet") else 0.0
	var open := smoothstep(.0,.58,flutter_cycles)*strength
	# The scarf turns after the breast and the tip trails the knot.
	# Use the real flap phase so a change in clip speed follows the wings.
	_trail.x = lerpf(_trail.x,bank,1.0-exp(-18.0*delta))
	_trail.y = lerpf(_trail.y,_trail.x,1.0-exp(-10.0*delta))
	for i in 2:
		if _scarf[i]<0: continue
		_rotate(sk,_scarf[i],Vector3.UP,(-.72*_trail[i]+.065*sin(stroke-.84*i))*open)
		_rotate(sk,_scarf[i],Vector3.RIGHT,(.10+.16*sin(stroke-1.12*i-.56))*open)
	for i in _legs.size():
		var chain := _legs[i]
		# A swimming-style flutter: alternating hips, soft knees, and loose, pointed feet.
		# Keep the cadence independent of the wing clip speed or aerial physics.
		var phase := flutter_cycles*TAU + i*PI
		_rotate(sk,chain.x,Vector3.RIGHT,(.09+.54*sin(phase))*strength)
		_rotate(sk,chain.y,Vector3.RIGHT,-.26*sin(phase+.42)*strength)
		# The foot trails the leg, then flicks down and rebounds without pointing up.
		var toe := sk.get_bone_global_pose(chain.z).basis * TOE_DIRECTION
		var current_pitch := atan2(-toe.y, -toe.z)
		var target_pitch := deg_to_rad(44.0 + 23.0*sin(phase-1.25) + 5.0*sin(phase*2.0-1.0))
		_rotate(sk,chain.z,Vector3.RIGHT,-wrapf(target_pitch-current_pitch,-PI,PI)*strength)
		_rotate(sk,chain.z,Vector3.UP,.10*cos(phase)*strength*(-1.0 if i==0 else 1.0))
		var toes := _tips[i].x
		if toes >= 0:
			_rotate(sk,toes,Vector3.RIGHT,-.08*sin(phase-.6)*strength)
		var wing_tip := _tips[i].y
		if wing_tip >= 0:
			var side := -1.0 if i==0 else 1.0
			_rotate(sk,wing_tip,Vector3.FORWARD,(.13*side*sin(stroke-.64)-.46*bank)*open)
			_rotate(sk,wing_tip,Vector3.RIGHT,(.08*cos(stroke-1.06)+side*.22*bank)*open)


func _rotate(sk: Skeleton3D, bone: int, axis: Vector3, angle: float) -> void:
	var local := sk.get_bone_global_pose(bone).basis.orthonormalized().transposed()*axis
	sk.set_bone_pose_rotation(bone,sk.get_bone_pose_rotation(bone)*Quaternion(local.normalized(),angle))
