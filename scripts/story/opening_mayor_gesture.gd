extends SkeletonModifier3D
## Real ordinary Mayor's silent conversational gesture. Native skin, staff
## grip, feet and idle motion are preserved; no fabricated speech/jaw.
var elapsed:=0.
var length:=0.
var style:=""
func cue(kind:String,seconds:float)->void:
	style=kind if kind in ["mayor_nod","mayor_direction"] else ""
	length=maxf(.35,seconds-.18);elapsed=0.
func _process_modification_with_delta(dt:float)->void:
	if dt<=0. or style.is_empty() or elapsed>=length:return
	elapsed=minf(length,elapsed+dt)
	var sk:=get_skeleton()
	if sk==null:return
	var t:=elapsed/length
	var envelope:=smoothstep(0.,.20,elapsed)*(1.-smoothstep(maxf(.05,length-.28),length,elapsed))
	var accent:=sin(PI*t)*envelope
	if style=="mayor_nod":
		_add(sk,"head",Vector3.RIGHT,.14*accent)
		_add(sk,"neck",Vector3.RIGHT,.055*accent)
		_add(sk,"head",Vector3.UP,.04*sin(TAU*t)*envelope)
	else:
		# Free left arm indicates the route, staff remains attached to
		# unchanged right-hand chain. Bounded and eased into the native idle.
		_add(sk,"head",Vector3.UP,.12*accent)
		_add(sk,"neck",Vector3.UP,.035*accent)
		_add(sk,"upper_arm_l",Vector3.RIGHT,-.13*accent)
		_add(sk,"forearm_l",Vector3.RIGHT,.10*accent)
func _add(sk:Skeleton3D,bone:String,axis:Vector3,amount:float)->void:
	var i:=sk.find_bone(bone)
	if i>=0:sk.set_bone_pose_rotation(i,(sk.get_bone_pose_rotation(i)*Quaternion(axis,amount)).normalized())
