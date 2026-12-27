extends SkeletonModifier3D
## Carl's hoof contacts are visual. The controller still owns both impulses,
## platform collisions, camera height and jump-shortening on button release.
const RECOVERY := .25
# Travel from heel-down to toe-off divided by the stance fraction.
# Authoring, contact QA and the player use the same stride distances.
const WALK := Vector2(.136, .64)
const TROT := Vector2(.168, .34)
const SOLES := [
	Vector3(-.0702, 0, .1856), Vector3(.1604, 0, .1238),
	Vector3(-.1949, 0, -.3081), Vector3(.0630, 0, -.3890),
]
const FORE := Vector3(.0451, 0, .1547)
const HIND := Vector3(-.066, 0, -.34855)
const CENTER := Vector3(0, .48, -.055)
var phase := 0 # 1 buck, 2 flip, 3 hind catch and settle
var age := 0.0
var turn_time := .45
var pitch := 0.0
var pose_weight := 0.0
var body: Node3D
var body_home: Vector3
var _actor: CharacterBody3D
var _limbs: Array[PackedInt32Array] = []
var _axes: Array[Vector3] = []
var _hips: int
var _spine: int
var _neck: int
var _root: int
var _floor_y := 0.0
var _drop := 0.0
var _launch_drop := 0.0
var _launch_pitch := 0.0
var _launch_kick := 0.0
var _kick := 0.0
var _cushion := 0.0
var _bounce := 0.0
var _tuck := 0.0
var _catch := 0.0
var _pivot := CENTER
var _ray: PhysicsRayQueryParameters3D

static var _gait_library: AnimationLibrary


func install_gaits(player: AnimationPlayer) -> void:
	if _limbs.size()!=4 or player==null or not player.has_animation_library(&""):
		return
	if _gait_library==null:
		_gait_library=player.get_animation_library(&"").duplicate() as AnimationLibrary
		_gait_library.remove_animation(&"walk")
		_gait_library.remove_animation(&"run")
		_gait_library.add_animation(&"walk",preload("res://animations/walk/carl_playable_walk.res"))
		_gait_library.add_animation(&"run",preload("res://animations/walk/carl_playable_run.res"))
	player.remove_animation_library(&"")
	player.add_animation_library(&"",_gait_library)
	# Clear the extra hock, ankle and shoulder tracks when returning to a
	# shorter clip. Otherwise a leg can freeze halfway through its stride.
	player.deterministic = true


func setup(mesh_root: Node3D, sk: Skeleton3D, actor: CharacterBody3D = null) -> void:
	body = mesh_root
	body_home = body.position
	_actor = actor
	# Never copy the imported surfaces, LODs or bind arrays per player.
	for stem in ["front", "back"]:
		for side in [".L", ".R"]:
			var chain := PackedInt32Array()
			for part in ["upper", "lower", "carpus" if stem == "front" else "hock", "fetlock"]:
				var id := sk.find_bone(stem + part + side)
				if id < 0:
					push_error("Missing Carl joint " + stem + part + side)
					return
				chain.append(id)
			_limbs.append(chain)
	_root = sk.find_bone("root")
	_hips = sk.find_bone("hips")
	_spine = sk.find_bone("chest")
	_neck = sk.find_bone("neck")
	for i in sk.get_bone_count():
		_axes.append(sk.get_bone_global_rest(i).basis.orthonormalized().transposed() * Vector3.RIGHT)
	if _actor:
		_ray = PhysicsRayQueryParameters3D.new()
		_ray.exclude = [_actor.get_rid()]
		_ray.collision_mask = 1


func begin(first: bool, launch: float) -> void:
	_launch_pitch = pitch if phase == 1 else 0.0
	_launch_drop = _drop if phase == 1 else 0.0
	_launch_kick = _kick if phase == 1 else 0.0
	age = 0.0
	phase = 1 if first else 2
	if first:
		_floor_y = _actor.global_position.y if _actor else 0.0
		_drop = 0.0
	else:
		turn_time = clampf(launch / 25.0, .34, .48)


func cancel() -> void:
	if phase == 0:
		return
	phase = 0
	age = 0.0
	pitch = 0.0
	pose_weight = 0.0
	_drop = 0.0
	_kick = 0.0
	body.rotation.x = 0.0
	body.position = body_home


func _support(dt: float) -> void:
	if not _actor:
		return
	var center := _actor.global_position
	# Keep the standing gag over actual support. Never pull the model
	# below a step, or leave his feet glued to an imaginary ledge.
	var front := center + (body.get_parent() as Node3D).global_basis * (FORE * body.scale)
	_ray.from = Vector3(front.x, center.y + .14, front.z)
	_ray.to = Vector3(front.x, maxf(_floor_y - .15, center.y - 1.13), front.z)
	var hit := _actor.get_world_3d().direct_space_state.intersect_ray(_ray)
	var requested := 0.0
	if not hit.is_empty() and hit.normal.y > .55:
		requested = clampf(hit.position.y - center.y, -1.12, .08)
	if requested < _drop or requested > 0.0:
		_drop = requested
	else:
		_drop = move_toward(_drop, requested, 10.0 * dt)


func step(dt: float, floor: bool) -> void:
	if phase == 0:
		return
	age += dt
	if phase == 1 and floor:
		cancel()
		return
	if phase == 2 and floor:
		phase = 3
		age = 0.0
	if phase == 3 and age >= RECOVERY:
		cancel()
		return
	_tuck = 0.0
	_cushion = 0.0
	_bounce = 0.0
	_catch = 0.0
	_kick = 0.0
	pose_weight = 1.0
	if phase == 1:
		_support(dt)
		# Short gather, then a much bigger rear kick. Stagger the hooves.
		_kick = smoothstep(.018, .135, age) * (1.0 - smoothstep(.23, .483, age))
		if _actor and _actor.velocity.y < 0.0:
			# Releasing jump early shortens the buck too. Ease the rear
			# hooves down before the collider actually touches the floor.
			var vy := _actor.velocity.y
			var remaining := (vy + sqrt(vy*vy + 60.0*maxf(-_drop,0.0))) / 30.0
			_kick *= smoothstep(.0, .128, remaining)
		_cushion = sin(PI * clampf(age / .105, 0.0, 1.0))
		pitch = .395 * _kick - .046 * _cushion
		_pivot = FORE
	elif phase == 2:
		if _actor and age < .12 and _actor.velocity.y < 7.0:
			turn_time = minf(turn_time, .365)
		var u := clampf(age / turn_time, 0.0, 1.0)
		var unwind := 1.0 - smoothstep(0.0, .148, age)
		# A tap can roughly halve the time aloft. Finish the somersault
		# before contact and keep a little motion through a long descent.
		_kick = _launch_kick * unwind
		_drop = _launch_drop * unwind
		_tuck = sin(PI * smoothstep(.025, .93, u))
		_catch = smoothstep(.765, 1.0, u)
		pitch = _launch_pitch * unwind - TAU * smoothstep(.016, 1.0, u)
		pitch -= (.59 + .055 * sin((age - turn_time) * 12.0)) * _catch
		_pivot = FORE.lerp(CENTER, smoothstep(0.0, .30, u)).lerp(HIND, _catch)
	else:
		_drop = 0.0
		_cushion = sin(PI * clampf(age / .165, 0.0, 1.0))
		_catch = 1.0 - smoothstep(.032, .214, age)
		_bounce = sin(PI * clampf((age - .158) / .092, 0.0, 1.0))
		pitch = -.59 * _catch - .065 * _cushion
		pose_weight = 1.0 - smoothstep(.15, RECOVERY, age)
		_pivot = HIND
	var pivot := _pivot * body.scale
	body.rotation.x = wrapf(pitch, -PI, PI)
	var down := _drop - .047 * _cushion * body.scale.y
	body.position = body_home + pivot - Basis(Vector3.RIGHT, body.rotation.x) * pivot
	body.position += (body.get_parent() as Node3D).global_basis.inverse() * (Vector3.UP * down)


func _bend(sk: Skeleton3D, bone: int, angle: float) -> void:
	var rest := sk.get_bone_rest(bone)
	var target := rest.basis.get_rotation_quaternion() * Quaternion(_axes[bone], angle)
	sk.set_bone_pose_rotation(bone, sk.get_bone_pose_rotation(bone).slerp(target, pose_weight))
	sk.set_bone_pose_position(bone, sk.get_bone_pose_position(bone).lerp(rest.origin, pose_weight))


func _plant(sk: Skeleton3D, index: int, amount: float) -> void:
	# The two soles have different fore/aft offsets. Lock each to its
	# own point and level its pad, shifting the whole chain a few cm so
	# the knee remains connected. No world-space pin on a moving player.
	var chain := _limbs[index]
	var toe := chain[3]
	var point: Vector3 = SOLES[index]
	var pose := sk.get_bone_global_pose(toe)
	var rest := sk.get_bone_global_rest(toe)
	var flat := Basis(Vector3.RIGHT, -body.rotation.x)
	var goal := _pivot + flat * (point - _pivot + Vector3.UP * .047 * _cushion)
	pose.basis = pose.basis.slerp(flat * rest.basis, amount)
	sk.set_bone_global_pose(toe, pose)
	var sole := pose * (rest.affine_inverse() * point)
	var top := sk.get_bone_global_pose(chain[0])
	top.origin += (goal - sole).limit_length(.097) * amount
	sk.set_bone_global_pose(chain[0], top)


func _process_modification_with_delta(_delta: float) -> void:
	if phase == 0 or _limbs.size() != 4:
		return
	var sk := get_skeleton()
	_bend(sk, _root, 0.0)
	_bend(sk, _hips, -.09 * _tuck - .04 * _cushion)
	_bend(sk, _spine, .31 * _tuck + .15 * _cushion - .088 * _kick - .07 * _catch)
	_bend(sk, _neck, -.36 * _kick + .27 * _tuck + .18 * _catch - .25 * _cushion + .15 * _bounce)
	for i in 4:
		var hind := i >= 2
		var beat := .5 + .5 * sin(age * 22.0 + i * PI)
		var angles := Vector4.ZERO
		if hind:
			angles += Vector4(1.10, -.46, .64, -.33) * _kick * (.85 + .22 * beat)
			angles += Vector4(-.18, -.77, 1.13, -.52) * _tuck * (.92 + .18 * beat)
			angles += Vector4(-.26, .62, -.53, .17) * _cushion
		else:
			angles += Vector4(.22, -.48, .26, -.08) * _cushion
			angles += Vector4(-.43, .91, -1.24, .36) * _tuck * (.86 + .26 * beat)
			angles += Vector4(-.27, .58, -.73, .26) * _catch * (.93 + .14 * beat)
		for j in 4:
			_bend(sk, _limbs[i][j], angles[j])
		if phase == 1 and not hind:
			_plant(sk, i, 1.0)
		elif phase == 1 and _kick < .11:
			_plant(sk, i, 1.0 - smoothstep(.0, .11, _kick))
		elif phase == 2 and not hind and _launch_kick > 0.0:
			_plant(sk, i, 1.0 - smoothstep(0.0, .075, age))
		elif hind and (phase == 3 or _catch > 0.0):
			_plant(sk, i, pose_weight if phase == 3 else _catch)
