extends SkeletonModifier3D
## Planted takeoff, folded catch, alternating kick and soft ankles.
## Walter's delayed feet are the timing reference, not his flight mechanics.
enum Beat { REST, HOP, GATHER, REBOUND, LAND, BABY_LEAP }
var beat: Beat = Beat.REST
var age := 0.0
var legs: Array[Vector3i] = []
var wings: Array[Vector2i] = []
var toes: Array[int] = []
var _pitch_offset := 0.0
var _running_land := -1.0
var torso := -1
var tail := -1


func _ready() -> void:
	var sk := get_skeleton()
	torso = sk.find_bone("spine")
	tail = sk.find_bone("tail")
	for side: String in ["L", "R"]:
		legs.append(Vector3i(sk.find_bone("thigh." + side), sk.find_bone("shin." + side), sk.find_bone("foot." + side)))
		wings.append(Vector2i(sk.find_bone("upperarm." + side), sk.find_bone("forearm." + side)))
		toes.append(sk.find_bone("toe_fan." + side))


func enter(next: Beat) -> void:
	# The player can call Baby at any point in the first hop. Carry the
	# current angle into the catch even if the hop was cut short.
	_pitch_offset = pitch()-body_pitch(next,0.0) if next in [Beat.GATHER,Beat.REBOUND,Beat.LAND] else 0.0
	_running_land = -1.0
	beat = next
	age = 0.0


func sample(next: Beat, at: float) -> void:
	_pitch_offset = 0.0
	_running_land = -1.0
	beat = next
	age = maxf(0.0, at)


func step(dt: float, grounded: bool, moving: bool, allowed: bool) -> void:
	if not allowed:
		enter(Beat.REST)
		return
	age += dt
	if _running_land>=0.0:
		_running_land += dt
		if not grounded or _running_land>.21:
			_running_land = -1.0
	match beat:
		Beat.HOP, Beat.REBOUND:
			if grounded and age > .10:
				enter(Beat.LAND if not moving else Beat.REST)
				if moving:
					_running_land = 0.0
			elif age > 1.6:
				enter(Beat.REST)
		Beat.LAND:
			if age > .18 or moving or not grounded:
				enter(Beat.REST)


static func body_pitch(phase: Beat, t: float) -> float:
	match phase:
		Beat.HOP:
			return -.34 * _pulse(t, .0, .075, .23) + .20 * smoothstep(.13, .39, t)
		Beat.GATHER:
			return -.09 + .43 * smoothstep(.01, .23, t)
		Beat.REBOUND:
			return .34 - .84 * smoothstep(.00, .12, t) + .55 * smoothstep(.16, .42, t)
		Beat.LAND:
			return .28 * _pulse(t, .0, .045, .18)
		Beat.BABY_LEAP:
			return .30 - .70 * smoothstep(.0, .072, t)
	return 0.0


func pitch() -> float:
	return body_pitch(beat, age)+_pitch_offset*(1.0-smoothstep(.0,.085,age))


func _process_modification_with_delta(_delta: float) -> void:
	if beat == Beat.REST:
		if _running_land>=0.0:
			# Leave the planted run cycle in charge of the legs. Absorb
			# the landing in the breast, then let the two horns dip in turn.
			var sk := get_skeleton()
			var load := _pulse(_running_land,.0,.054,.19)
			_rotate(sk,torso,Vector3.RIGHT,.16*load)
			_raise(sk,torso,-.018*load)
			for i in wings.size():
				_rotate(sk,wings[i].y,Vector3.RIGHT,-.28*_pulse(_running_land-i*.024,.0,.071,.185))
		return
	var sk := get_skeleton()
	var t := age
	var tuck := 0.0
	var kick := 0.0
	var paddle := 0.0
	var wing := 0.0
	var chain_lift := 0.0
	match beat:
		Beat.HOP:
			tuck = .68 * _pulse(t, .035, .16, .36)
			kick = .41 * _pulse(t, .0, .045, .15)
			paddle = .14 * _pulse(t, .07, .16, .36)
			wing = .31 * _pulse(t, .015, .10, .34)
		Beat.GATHER:
			tuck = .74 * smoothstep(.0, .16, t) * (1.0 - .87 * smoothstep(.17, .23, t))
			kick = .36 * smoothstep(.17, .23, t)
			wing = -.12 + .31 * sin(clampf(t / .23, 0.0, 1.0) * PI)
		Beat.REBOUND:
			kick = .84 * _pulse(t, .0, .064, .26)
			tuck = .46 * _pulse(t, .12, .26, .48)
			paddle = .52 * _pulse(t, .055, .16, .47)
			wing = -.32 * _pulse(t, .0, .065, .17) + .35 * _pulse(t, .11, .26, .55)
			# Move the chest and chin together: the necklace is fused into
			# this scan. Do not bend the beak or peel the chain from its UVs.
			chain_lift = .064 * _pulse(t, .025, .142, .33) - .014 * _pulse(t, .29, .38, .50)
		Beat.LAND:
			tuck = .68 * _pulse(t, .0, .048, .18)
			wing = .15 * _pulse(t, .013, .055, .17)
		Beat.BABY_LEAP:
			tuck = .59 * _pulse(t, .005, .05, .16)
			kick = .65 * _pulse(t, .0, .024, .069)
			wing = .32 * _pulse(t, .01, .057, .14)
	_rotate(sk, torso, Vector3.RIGHT, .11 * tuck - .06 * kick - 2.0 * maxf(0.0, chain_lift))
	_raise(sk, torso, chain_lift)
	_rotate(sk, tail, Vector3.RIGHT, .24 * tuck + .23 * paddle * sin(t * TAU * 4.4 - .55))
	for i in legs.size():
		var chain := legs[i]
		var a := t * TAU * 4.8 + float(i) * PI
		var flick := sin(a)
		var lag := sin(a - .85)
		var handed := 1.0 if i == 0 else -1.0
		_rotate(sk, chain.x, Vector3.RIGHT, tuck * (.80 + .13 * handed) - kick * (.89 + .16 * handed) + paddle * flick)
		_rotate(sk, chain.y, Vector3.RIGHT, -tuck * 1.01 + kick * .19 - paddle * .47 * sin(a + .32))
		_rotate(sk, chain.z, Vector3.RIGHT, tuck * .25 - kick * .48 - paddle * .77 * lag)
		_rotate(sk, chain.z, Vector3.UP, handed * (.14 * tuck + .15 * paddle * lag))
		# The toes trail each kick and fan apart when Baby springs up.
		var fan := _pulse(t,.025,.105,.31) if beat==Beat.REBOUND else 0.0
		_rotate(sk,toes[i],Vector3.RIGHT,.30*tuck-.24*kick+.18*paddle*lag)
		_rotate(sk,toes[i],Vector3.UP,handed*.21*fan)
		var arm := wings[i]
		_rotate(sk, arm.x, Vector3.FORWARD, handed * (wing + .12 * paddle * sin(a - .25)))
		# One horn leads, the other catches up. Fold the actual elbows in
		# the gather, open outward on the boost, and let the grips follow.
		var lag_t := t - float(i) * .036
		match beat:
			Beat.HOP:
				var turn := _pulse(lag_t,.0,.091,.31)
				_rotate(sk, arm.x, Vector3.UP, handed * .18 * turn)
				_rotate(sk, arm.y, Vector3.RIGHT, -.24 * turn)
			Beat.GATHER:
				var close := _pulse(lag_t,.0,.123,.23)
				_rotate(sk, arm.x, Vector3.UP, handed * .24 * close)
				_rotate(sk, arm.y, Vector3.RIGHT, -.43 * close)
			Beat.REBOUND:
				var up := _pulse(lag_t,.025,.155,.40)
				var windup := _pulse(lag_t,.0,.057,.13)
				var settle := _pulse(lag_t,.31,.42,.55)
				_rotate(sk, arm.x, Vector3.UP, handed * (.27 * windup - .39 * up + .16 * settle))
				_rotate(sk, arm.x, Vector3.FORWARD, -.31 * handed * up)
				_rotate(sk, arm.y, Vector3.RIGHT, -.52 * up + .20 * windup + .19 * settle)
			Beat.LAND:
				_rotate(sk, arm.y, Vector3.RIGHT, -.21 * _pulse(lag_t,.0,.053,.18))


static func _pulse(t: float, start: float, high: float, end: float) -> float:
	return smoothstep(start, high, t) * (1.0 - smoothstep(high, end, t))


func _raise(sk: Skeleton3D, bone: int, height: float) -> void:
	if bone < 0 or absf(height) < .0001:
		return
	var parent := sk.get_bone_parent(bone)
	var basis := sk.get_bone_global_pose(parent).basis.orthonormalized() if parent >= 0 else Basis.IDENTITY
	sk.set_bone_pose_position(bone, sk.get_bone_pose_position(bone) + basis.transposed() * Vector3.UP * height)


func _rotate(sk: Skeleton3D, bone: int, axis: Vector3, angle: float) -> void:
	if bone < 0 or absf(angle) < .0001:
		return
	var local := sk.get_bone_global_pose(bone).basis.orthonormalized().transposed() * axis
	sk.set_bone_pose_rotation(bone, sk.get_bone_pose_rotation(bone) * Quaternion(local.normalized(), angle))
