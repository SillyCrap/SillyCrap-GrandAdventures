extends RefCounted
## A pinned, two-link soft tongue. It responds to head motion, never drives the
## mouth, and keeps the original tongue UVs and the lips on the head joint.
const STEP := 1.0 / 60.0
const TIP_TRAVEL := .016
const MIDDLE_TRAVEL := .009
const PIN := Vector3(.055,.558,.257)

var rig: Skeleton3D
var head: int
var guides := PackedInt32Array()
var bind := PackedVector3Array()
var points := PackedVector3Array()
var old := PackedVector3Array()
var rope := PackedFloat32Array()
var bind_head: Transform3D
var skull: int
var skull_rest: Transform3D
var frame: Transform3D
var carried := 0.0
var resets := 0

func setup(skeleton: Skeleton3D) -> bool:
	rig=skeleton
	head=rig.find_bone("chef_jaw")
	if head<0: return false
	bind_head=rig.get_bone_global_rest(head)
	skull=rig.find_bone("head")
	if skull<0: return false
	skull_rest=rig.get_bone_global_rest(skull)
	bind.append(bind_head.affine_inverse()*PIN)
	for i in [1,2]:
		var g := rig.find_bone("chef_tongue_%d"%i)
		if g<0 or rig.get_bone_parent(g)!=head: return false
		guides.append(g)
		bind.append(rig.get_bone_rest(g).origin)
		rope.append(bind[i-1].distance_to(bind[i]))
	_reset(_head_frame())
	return true

func _head_frame() -> Transform3D:
	return rig.global_transform*rig.get_bone_global_pose(head)

func _reset(now: Transform3D) -> void:
	frame=now
	carried=0.0
	points=bind.duplicate()
	old=bind.duplicate()
	resets+=1
	_publish()

func step(delta: float) -> void:
	if guides.size()!=2 or delta<=0.0: return
	var now := _head_frame()
	if now.origin.distance_to(frame.origin)>.24 or delta>.15:
		_reset(now)
		return
	carried=minf(carried+delta,STEP*4)
	if carried<STEP: return
	var count := int(carried/STEP)
	carried-=float(count)*STEP
	var into := now.affine_inverse()*frame
	frame=now
	for i in [1,2]:
		points[i]=into*points[i]
		old[i]=into*old[i]
	var gravity := now.basis.inverse()*Vector3.DOWN
	for s in count:
		points[0]=bind[0]
		for i in [1,2]:
			var p := points[i]
			var follow := (bind[i]-p)*(166.0 if i==1 else 113.0)
			points[i]=p+((p-old[i])*.78).limit_length(.016)+(follow+gravity*(.48+.19*i))*STEP*STEP
			old[i]=p
		for pass_id in 5:
			_link(0,1,0.0)
			_link(1,2,.34)
			for i in [1,2]:
				points[i]=_mouth_clearance(i,points[i])
	_publish()

func _link(a: int,b: int,share: float) -> void:
	var d := points[b]-points[a]
	var length := d.length()
	if length<=.00001: return
	var tweak := d*((length-rope[a])/length)
	points[a]+=tweak*share
	points[b]-=tweak*(1.0-share)

func _mouth_clearance(i: int,p: Vector3) -> Vector3:
	p=bind[i]+(p-bind[i]).limit_length(MIDDLE_TRAVEL if i==1 else TIP_TRAVEL)
	var local := bind_head*p
	var base := bind_head*bind[i]
	local.z=maxf(local.z,base.z-(.002 if i==1 else .005))
	# Keep it under the upper bite line as the jaw swings toward the rest bite.
	# Both jaws can move in the world; resolve this contact in skull-rest space.
	var to_skull := skull_rest*rig.get_bone_global_pose(skull).affine_inverse()*rig.get_bone_global_pose(head)
	var from_jaw := bind_head.affine_inverse()*local
	var contact := to_skull*from_jaw
	var ceiling := .551 if i==1 else .534
	if contact.z>.259 and contact.y>ceiling:
		contact.y=ceiling
		return to_skull.affine_inverse()*contact
	return from_jaw

func _publish() -> void:
	for i in [1,2]:
		rig.set_bone_pose_position(guides[i-1],points[i])
		var rest_direction := (bind[i]-bind[i-1]).normalized()
		var tangent := (points[i]-points[i-1]).normalized()
		var turn := Quaternion(rest_direction,tangent)
		rig.set_bone_pose_rotation(guides[i-1],Quaternion.IDENTITY.slerp(turn,.45))

func offset(i: int) -> float:
	return points[i].distance_to(bind[i])
