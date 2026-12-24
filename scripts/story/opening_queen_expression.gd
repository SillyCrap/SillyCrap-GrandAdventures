extends SkeletonModifier3D
## Additive performance on the authentic Queen source joints, only while
## showing silent opening-chapter dialogue. Wings, cape, grip and idle
## morphs retain their original ownership. No lip-sync claim/no new voice.
var elapsed := 0.0
var length := 0.0
var text_line := ""
var reaction := false

func cue(line: String, seconds: float) -> void:
	text_line = line
	reaction = line.begins_with("Right.")
	elapsed = 0.0
	length = maxf(0.3, seconds - 0.25)

func _process_modification_with_delta(dt: float) -> void:
	if dt <= 0.0 or length <= 0.0 or elapsed >= length:
		return
	elapsed += dt
	var sk := get_skeleton()
	if sk == null:
		return
	var env := smoothstep(0.0, 0.18, elapsed) * (1.0 - smoothstep(length-0.25, length, elapsed))
	var step := clampi(int(elapsed / length * text_line.length()), 0, maxi(0, text_line.length()-1))
	var letter := text_line.substr(step, 1).to_lower()
	var open := 0.0 if letter in [" ", ".", ",", "!", "?", "m", "b", "p"] else (0.060 if letter in ["a", "e", "i", "o", "u"] else 0.028)
	var syllable := pow(0.5 + 0.5 * sin(elapsed*TAU*3.4), 1.4)
	# Stay near the existing QueenBodyMotion joint envelope; no extreme jaw seam
	# stress or double-drive of loaded spoon/cape props.
	_add(sk, "QueenJaw", Vector3.RIGHT, env * open * (0.45+0.55*syllable))
	_add(sk, "QueenHead", Vector3.RIGHT, env * (0.021*sin(elapsed*4.1)-0.017))
	if reaction:
		# The bemused reply has a distinct short tilt, before returning to her idle.
		var glance := env * sin(PI*clampf(elapsed/0.95,0.0,1.0))
		_add(sk, "QueenHead", Vector3.BACK, 0.043*glance)
		_add(sk, "QueenAntenna.R", Vector3.RIGHT, -0.028*glance)
	_add(sk, "QueenNeck", Vector3.UP, env * 0.013*sin(elapsed*1.7))
	_add(sk, "QueenAntenna.L", Vector3.BACK, env*0.020*sin(elapsed*3.2))
	_add(sk, "QueenAntenna.R", Vector3.BACK, env*0.017*sin(elapsed*3.2+0.6))

func _add(sk: Skeleton3D, named: String, axis: Vector3, angle: float) -> void:
	var i := sk.find_bone(named)
	if i >= 0:
		sk.set_bone_pose_rotation(i, (sk.get_bone_pose_rotation(i)*Quaternion(axis, angle)).normalized())
