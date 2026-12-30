extends RefCounted
## Independent queen facial/body cadence. The existing wing/leg/cape rig
## and its deliberately very fast flight AnimationPlayer remain untouched.
var rig: Skeleton3D
var phase:=0.
var bones: Dictionary={}
var blink_mesh: MeshInstance3D
var blink_index: int=-1
func setup(s: Skeleton3D) -> RefCounted:
	rig=s
	if rig:
		for i in rig.get_bone_count():
			var name:=rig.get_bone_name(i)
			if name.begins_with("Queen"):bones[name]=i
		# The morph is authored on the same original Queen model subtree.
		# Do not search the world or change any other actor’s material.
		for shape: MeshInstance3D in rig.get_parent().find_children("*","MeshInstance3D",true,false):
			var index:=shape.find_blend_shape_by_name(&"QueenBlink")
			if index>=0:
				blink_mesh=shape;blink_index=index
				break
	return self
func _pose(name:String,axis:Vector3,a:float)->void:
	if is_instance_valid(rig) and bones.has(name):
		rig.set_bone_pose_rotation(bones[name],Quaternion(axis,a))
func tick(dt:float, resting:bool)->void:
	if not is_instance_valid(rig) or not bones.has("QueenHead"):return
	phase+=dt
	var sip:=pow(maxf(0.,sin(phase*.67-.9)),8.)
	var blink:=1.-smoothstep(.009,.065,absf(fposmod(phase,3.76)-.09))
	var expression := rig.get_node_or_null("OpeningQueenSilentExpression") as SkeletonModifier3D
	if expression and expression.active and expression.elapsed < expression.length and expression.acting_style in ["plea","concern","resolve"]:
		# Keep the ambient sip and periodic blink out of timed close-ups.
		sip = 0.0
		blink = expression.blink_weight()
	var has_blink:=is_instance_valid(blink_mesh) and blink_index>=0
	if has_blink:blink_mesh.set_blend_shape_value(blink_index,blink)
	# The existing SoftSag/SeatedSpread shape and puddle use body-local
	# anchor coordinates: keep the abdomen/torso rest transforms in live play.
	_pose("QueenNeck",Vector3.RIGHT,-.018*sip)
	_pose("QueenHead",Vector3.UP,.029*sin(phase*.81))
	_pose("QueenJaw",Vector3.RIGHT,0.0 if expression and expression.active else .055*sip+.013*sin(phase*2.2))
	# Real dark antennae articulate without rotating the decorative crown.
	for j in 2:
		var side: String=[".L",".R"][j]
		var delay:=float(j)*.75
		_pose("QueenAntenna"+side,Vector3.BACK,.055*sin(phase*2.1+delay))
		_pose("QueenAntennaMid"+side,Vector3.RIGHT,.045*sin(phase*2.6+delay))
		_pose("QueenAntennaTip"+side,Vector3.UP,.065*sin(phase*3.2+delay))
		_pose("QueenEye"+side,Vector3.UP,.02*sin(phase*.95))
		_pose("QueenLid"+side,Vector3.RIGHT,(-.036*blink if not has_blink else 0.)+.008*sin(phase*1.3+delay))
		# Existing loose-leg physics still owns the proximal legs.
		_pose("QueenFoot"+side,Vector3.RIGHT,.025*sin(phase*3.5+delay)*(0.3 if resting else 1.))
	# Existing SpoonAndGrip/JarAndGrip morphs and real honey anchor own
	# the loaded forelimbs during gameplay. New arm/wrist/prop bones are
	# available for authoring, but do not double-drive these morphs.
	rig.force_update_all_bone_transforms()
