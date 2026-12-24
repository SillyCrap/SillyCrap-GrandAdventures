extends SkeletonModifier3D
## Additive cinematic acting, preserving the Queen's loaded body, cloth and wing motion.
var elapsed := 0.0
var length := 0.0
var text_line := ""
var reaction := false
var acting_style := ""

func cue(line: String, seconds: float, style: String = "") -> void:
	text_line = line
	reaction = line.begins_with("Right.")
	acting_style = style if style in ["plea", "exasperated", "reveal", "listen"] else ("exasperated" if reaction else "")
	elapsed = 0.0
	length = maxf(0.3, seconds - 0.25)

func _process_modification_with_delta(dt: float) -> void:
	if dt <= 0.0 or length <= 0.0 or elapsed >= length:
		return
	elapsed = minf(length, elapsed + dt)
	var sk := get_skeleton()
	if sk == null:
		return
	var env := smoothstep(0.0, 0.22, elapsed) * (1.0 - smoothstep(maxf(0.05,length-0.35),length,elapsed))
	var progress := elapsed / length
	var nod := sin(progress * TAU)
	var emphasis := sin(PI * clampf(progress * 1.65, 0.0, 1.0))
	var pitch := 0.021 * sin(elapsed * 4.1) - 0.017
	var roll := 0.0
	var yaw := 0.0
	var neck := 0.0
	var antenna := 0.0
	match acting_style:
		"plea":
			# Bow toward the heroes, then lift her crown as the request becomes urgent.
			pitch = 0.083 * emphasis - 0.025 * sin(progress * PI)
			roll = -0.025 * nod
			neck = 0.033 * emphasis
			antenna = -0.040 * emphasis
		"exasperated":
			# A momentary head cock, sharply checked by the antennae.
			pitch = -0.061 * emphasis + 0.026 * nod
			roll = 0.081 * emphasis
			yaw = -0.032 * emphasis
			neck = -0.026 * emphasis
			antenna = 0.064 * emphasis
		"reveal":
			# Crown rises, then a restrained nod punctuates the warning.
			pitch = -0.073 * emphasis + 0.035 * sin(TAU * progress)
			roll = -0.018 * nod
			yaw = 0.031 * emphasis
			neck = -0.029 * emphasis
			antenna = 0.052 * emphasis
		"listen":
			# Silent attention and a slow acknowledgement, never simulated speech.
			pitch = 0.038 * sin(progress * PI) + 0.018 * nod
			roll = -0.055 * emphasis
			yaw = 0.026 * emphasis
			neck = 0.018 * emphasis
			antenna = -0.028 * emphasis
	if acting_style != "listen" and not text_line.is_empty():
		var step := clampi(int(progress * text_line.length()),0,text_line.length()-1)
		var letter := text_line.substr(step,1).to_lower()
		var jaw := 0.0 if letter in [" ", ".", ",", "!", "?", "m", "b", "p"] else (0.060 if letter in ["a","e","i","o","u"] else 0.028)
		var syllable := pow(0.5 + 0.5 * sin(elapsed * TAU * 3.4),1.4)
		_add(sk,"QueenJaw",Vector3.RIGHT,env*jaw*(0.45+0.55*syllable))
	_add(sk,"QueenHead",Vector3.RIGHT,env*pitch*0.29)
	_add(sk,"QueenHead",Vector3.BACK,env*roll*0.29)
	_add(sk,"QueenHead",Vector3.UP,env*yaw*0.29)
	_add(sk,"QueenNeck",Vector3.RIGHT,env*neck*0.29)
	_add(sk,"QueenNeck",Vector3.UP,env*0.006*sin(elapsed*1.7))
	# Base, middle and tip movement progressively lag the crown; asymmetric, not mirrored metronomes.
	for side in ["L","R"]:
		var phase := 0.0 if side == "L" else 0.52
		var sign_side := 1.0 if side == "L" else -1.0
		_add(sk,"QueenAntenna."+side,Vector3.RIGHT,env*(antenna + 0.012*sin(elapsed*3.7+phase)))
		_add(sk,"QueenAntenna."+side,Vector3.BACK,env*sign_side*0.024*sin(elapsed*3.2+phase))
		_add(sk,"QueenAntennaMid."+side,Vector3.RIGHT,env*(antenna*0.42+0.014*sin(elapsed*3.7+phase-0.65)))
		_add(sk,"QueenAntennaTip."+side,Vector3.UP,env*sign_side*0.028*sin(elapsed*3.7+phase-1.2))

func _add(sk: Skeleton3D,named: String,axis: Vector3,angle: float) -> void:
	var i := sk.find_bone(named)
	if i >= 0:
		sk.set_bone_pose_rotation(i,(sk.get_bone_pose_rotation(i)*Quaternion(axis,angle)).normalized())
