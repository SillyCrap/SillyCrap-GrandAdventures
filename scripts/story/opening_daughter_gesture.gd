extends SkeletonModifier3D
## Actual source-fitted right-hand conversational acting layered on authored
## idle, not an invented replacement clip. Left staff/hand and feet stay
## under source animation. Each story cue has anticipation, accent, release.
var model: Node3D
var style := ""
var elapsed := 0.0
var duration := 0.0
var last_gesture := 0.0

func cue(kind: String, seconds: float) -> bool:
	var sk := get_skeleton()
	if sk == null or not is_instance_valid(model) or kind not in ["translate","encourage","cave"]:
		return false
	for bone in ["clavicle.R","upper_arm.R","forearm.R","hand.R"]:
		if sk.find_bone(bone)<0:return false
	style=kind;elapsed=0.0;duration=clampf(seconds,1.15,5.5)
	return true

func clear() -> void:
	style="";elapsed=0.;duration=0.;last_gesture=0.

func _process_modification_with_delta(dt: float) -> void:
	if style.is_empty() or not is_instance_valid(model) or dt<=0.0:return
	elapsed += minf(0.15,dt)
	if elapsed>=duration:
		clear();return
	var sk:=get_skeleton()
	if sk==null:clear();return
	var p:=elapsed/duration
	var envelope:=smoothstep(0.,.22,p)*(1.-smoothstep(.72,1.,p))
	var accent:=exp(-pow((p-.36)/.13,2.0))
	var second:=exp(-pow((p-.57)/.10,2.0))
	var gesture:=envelope*(.78+.22*accent+.10*second)
	var x:=model.global_basis.x.normalized()
	var y:=model.global_basis.y.normalized()
	var z:=model.global_basis.z.normalized()
	var reach:=.18
	var elbow:=.31
	var out:=.10
	var wrist:=.055
	match style:
		"encourage":reach=.23;elbow=.24;out=.07;wrist=.035
		"cave":reach=.13;elbow=.22;out=.09;wrist=.075
	# A genuine right palm presentation. Modest source-specific angles, not
	# broad swing through the attached backpack/left-side jade shaft.
	_add_world(sk,"clavicle.R",z,-.045*gesture)
	_add_world(sk,"upper_arm.R",x,-reach*gesture)
	_add_world(sk,"upper_arm.R",z,-out*gesture)
	_add_world(sk,"forearm.R",x,-elbow*gesture)
	_add_world(sk,"hand.R",y,wrist*gesture)
	last_gesture=gesture

func _add_world(sk: Skeleton3D, name_: String, direction: Vector3, angle: float) -> void:
	var i:=sk.find_bone(name_)
	if i<0:return
	var basis:=(sk.global_transform.basis*sk.get_bone_global_pose(i).basis).orthonormalized()
	var axis:=(basis.inverse()*direction).normalized()
	if axis.length_squared()>.8:
		sk.set_bone_pose_rotation(i,(sk.get_bone_pose_rotation(i)*Quaternion(axis,angle)).normalized())
