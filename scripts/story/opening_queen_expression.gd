extends SkeletonModifier3D
## Additive cinematic acting, preserving the Queen's loaded body, cloth and wing motion.
var elapsed := 0.0
var length := 0.0
var text_line := ""
var reaction := false
var acting_style := ""
var call_length := 0.0
var listener_target: Node3D

func cue(line: String, seconds: float, style: String = "", voice_seconds := -1.0) -> void:
	text_line = line
	reaction = line.begins_with("Right.")
	acting_style = style if style in ["plea", "resolve", "concern", "exasperated", "reveal", "listen"] else ("exasperated" if reaction else "")
	elapsed = 0.0
	length = maxf(0.3, seconds - 0.25)
	listener_target = null
	call_length = minf(length, voice_seconds if voice_seconds >= 0.0 else length) if not line.is_empty() else 0.0

func _beat(p: float, start: float, peak: float, end: float) -> float:
	return smoothstep(start, peak, p) * (1.0 - smoothstep(peak, end, p))

## The body driver owns the existing eyelid morph. Give it one blink
## just before the change of thought, independent of the wing cadence.
func blink_weight() -> float:
	if length <= 0.0 or elapsed >= length:return 0.0
	var peak := -1.0
	match acting_style:
		"plea": peak = length * .57
		"concern": peak = length * .46
		"resolve": peak = length * .27
	return _beat(elapsed, peak - .07, peak, peak + .115)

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
	var gaze := 0.0
	match acting_style:
		"plea":
			# A quick appeal, a catch of breath, then look up for an answer.
			var ask := _beat(progress, .01, .22, .47)
			var lift := _beat(progress, .41, .66, 1.0)
			pitch = .065 * ask - .054 * lift
			roll = -.044 * ask + .021 * lift
			neck = .029 * ask - .017 * lift
			antenna = -.080 * _beat(progress, .08, .30, .56) + .044 * lift
		"concern":
			# The daughter asks about the missing pots. Eyes lead the head
			# to the speaker, drop at the mention of Bear, then acknowledge.
			var glance := _beat(progress, .0, .13, .63)
			var dip := _beat(progress, .25, .46, .71)
			var answer := _beat(progress, .67, .76, .89)
			if is_instance_valid(listener_target) and listener_target.is_inside_tree():
				var toward := sk.to_local(listener_target.global_position)
				gaze = clampf(atan2(toward.x, toward.z), -.48, .48)
			yaw = gaze * .23 * _beat(progress, .04, .25, .83)
			pitch = -.032 * glance + .077 * dip + .044 * answer
			neck = .029 * dip
			roll = -.048 * glance + .021 * dip
			antenna = -.076 * _beat(progress, .30, .53, .76) - .038 * answer
			gaze *= .12 * glance
		"resolve":
			# Back from the Bear's memory. A slower lift, no repeat bow.
			var sink := _beat(progress, .0, .21, .50)
			var rise := _beat(progress, .24, .62, 1.0)
			pitch = .033 * sink - .062 * rise
			neck = -.024 * rise
			roll = .032 * rise
			antenna = -.037 * sink + .062 * _beat(progress, .38, .71, 1.0)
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
	if elapsed < call_length and acting_style not in ["listen", "concern"]:
		# Both calls are shorter than the held close-up. Finish the jaw
		# with the recording, then leave the remaining beat to the eyes.
		var buzz := pow(.5+.5*sin(elapsed*TAU*4.1),1.4)
		var mouth := smoothstep(0.0, .064, elapsed) * (1.0 - smoothstep(call_length - .095, call_length, elapsed))
		_add(sk,"QueenJaw",Vector3.RIGHT,mouth*(.016+.042*buzz)*(.72 if acting_style=="resolve" else 1.0))

	var amount := env if acting_style in ["plea","concern","resolve"] else env * .29
	_add(sk,"QueenHead",Vector3.RIGHT,amount*pitch)
	_add(sk,"QueenHead",Vector3.BACK,amount*roll)
	_add(sk,"QueenHead",Vector3.UP,amount*yaw)
	_add(sk,"QueenNeck",Vector3.RIGHT,amount*neck)
	_add(sk,"QueenNeck",Vector3.UP,env*0.006*sin(elapsed*1.7))
	# Base, middle and tip movement progressively lag the crown; asymmetric, not mirrored metronomes.
	for side in ["L","R"]:
		if gaze != 0.0:_add(sk,"QueenEye."+side,Vector3.UP,env*gaze)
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
