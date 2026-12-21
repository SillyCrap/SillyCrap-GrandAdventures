extends RefCounted
## A one-axis soft jaw hinge. Opening is authored relative to the already
## open rest expression. Spring lag is bounded so there is no full ragdoll.
const MIN_HINGE := -.096
const MAX_HINGE := .207
const FIXED := 1.0/60.0

var rig: Skeleton3D
var head: int
var jaw: int
var rest: Quaternion
var axis: Vector3
var previous: Transform3D
var previous_velocity := Vector3.ZERO
var filtered_accel := 0.0
var angle := 0.0
var velocity := 0.0
var carry := 0.0
var resets := 0

func setup(skeleton: Skeleton3D) -> bool:
	rig=skeleton
	head=rig.find_bone("head")
	jaw=rig.find_bone("chef_jaw")
	if head<0 or jaw<0 or rig.get_bone_parent(jaw)!=head:
		return false
	rest=rig.get_bone_rest(jaw).basis.get_rotation_quaternion()
	axis=rig.get_bone_global_rest(jaw).basis.orthonormalized().inverse()*Vector3.RIGHT
	_reset(_head_frame(),0.0)
	return true

func _head_frame() -> Transform3D:
	return rig.global_transform*rig.get_bone_global_pose(head)

func _reset(now: Transform3D, target: float) -> void:
	previous=now
	previous_velocity=Vector3.ZERO
	filtered_accel=0.0
	velocity=0.0
	carry=0.0
	angle=target
	resets+=1
	_apply()

func step(dt: float, open_amount: float) -> void:
	if dt<=0.0: return
	var target := lerpf(-.052,.151,clampf(open_amount,0.0,1.0))
	var now := _head_frame()
	if dt>.16 or now.origin.distance_to(previous.origin)>.30:
		_reset(now,target)
		return
	carry=minf(carry+dt,4*FIXED)
	if carry<FIXED: return
	var prev_basis := previous.basis.orthonormalized()
	var current_basis := now.basis.orthonormalized()
	var pitch_speed := prev_basis.y.signed_angle_to(current_basis.y,current_basis.x)/carry
	var v := (now.origin-previous.origin)/carry
	var a := current_basis.inverse()*(v-previous_velocity)/carry
	filtered_accel=lerpf(filtered_accel,clampf(a.y,-17.0,17.0),.27)
	previous_velocity=v
	previous=now
	var n := int(carry/FIXED)
	carry-=n*FIXED
	for k in n:
		var wobble := clampf(-pitch_speed*.024 + filtered_accel*.004,-.077,.077)
		velocity+=(120.0*(target+wobble-angle)-11.0*velocity)*FIXED
		var step_angle := angle+velocity*FIXED
		angle=clampf(step_angle,MIN_HINGE,MAX_HINGE)
		if angle!=step_angle: velocity=0.0
	_apply()

func _apply() -> void:
	rig.set_bone_pose_rotation(jaw,rest*Quaternion(axis,angle))
