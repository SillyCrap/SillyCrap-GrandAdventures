extends SkeletonModifier3D
## Per-instance follow-through over the authored clips. All transforms are
## additive for one skeleton update. Never integrate the previous bone pose.
const LOOKS := [Vector2(.88,.04), Vector2(.16,.45), Vector2(-.94,.21), Vector2(-.21,-.19)]
const BELL := [&"carl_bell_neck_swing", &"carl_bell_chest_swing", &"carl_bell_left_swing", &"carl_bell_right_swing"]
const BLOOMS := [&"carl_bouquet_head_sway", &"carl_bouquet_jaw_sway"]
var actor: CharacterBody3D
var jump: SkeletonModifier3D
var bones := {}
var axes: Array[Basis] = []
var clock := 0.0
var closure := 0.0
var gaze := Vector2.ZERO
var airborne := 0.0
var bird_height := 0.0
var _look := 0
var _timer := 0.0
var _time_aloft := 0.0
var _speed := Vector3.ZERO
var _direction := Vector3.ZERO
var _started := false
var _angle := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _rate := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]


static func attach(sk: Skeleton3D, owner_actor: CharacterBody3D, offset: float) -> void:
	if not owner_actor or sk.has_node("CarlMotion") or sk.find_bone("carl_wing.L") < 0:
		return
	var motion = load("res://scripts/visual/carl_motion.gd").new()
	motion.name = "CarlMotion"
	motion.actor = owner_actor
	motion.jump = sk.get_node_or_null("CarlJump")
	motion.clock = fposmod(offset, 3.41)
	for i in sk.get_bone_count():
		motion.bones[sk.get_bone_name(i)] = i
		motion.axes.append(sk.get_bone_global_rest(i).basis.orthonormalized())
	sk.add_child(motion)
	# Only the little bird can travel outside its imported bounds.
	var bird := sk.find_child("CarlBlueBird", true, false) as MeshInstance3D
	if bird and motion.jump:
		bird.extra_cull_margin = 3.1


func _turn(sk: Skeleton3D, joint: StringName, angles: Vector3) -> void:
	var i: int = bones[joint]
	var local := axes[i].transposed() * Basis.from_euler(angles) * axes[i]
	sk.set_bone_pose_rotation(i, (sk.get_bone_pose_rotation(i) * local.get_rotation_quaternion()).normalized())


func _face(sk: Skeleton3D, dt: float, phase: int, speed: float) -> void:
	_timer -= dt
	if _timer <= 0.0:
		_look = (_look+1) % LOOKS.size()
		_timer = [.8, .55, 1.15, .47][_look]
	var goal: Vector2 = LOOKS[_look]
	var b := fposmod(clock, 3.41)
	var blink := smoothstep(.0, .07, b) * (1.0 - smoothstep(.096, .205, b))
	if phase == 2:
		goal = Vector2(0, .97)
		blink = 0.0
	elif phase == 1 or phase == 3:
		goal = Vector2(-.21, -.56)
		blink = maxf(blink, .78 * (1.0 - smoothstep(.05, .15, jump.age)))
	elif jump and actor.dozing:
		blink = 1.0
	elif jump and actor.cur_anim == "moves/double_buck":
		goal = Vector2(-.95, -.12)
	elif jump and actor.rig and actor.rig.look and actor.rig.look.influence > .12:
		var focus := sk.to_local(actor.rig.look_target.global_position) - sk.get_bone_global_pose(bones[&"head"]).origin
		goal = Vector2(focus.x, focus.y).limit_length(1.0)
	elif speed > .52:
		goal *= .27
	gaze = gaze.lerp(goal, 1.0 - exp(-17.0 * dt))
	closure = move_toward(closure, blink, dt * 17.0)
	var head: int = bones[&"head"]
	var skull := sk.get_bone_global_pose(head) * sk.get_bone_global_rest(head).affine_inverse()
	var squint := 1.0 - .915 * closure + (.12 if phase == 2 else 0.0)
	for side in [-1, 1]:
		var eye: int = bones[&"carl_eye.L" if side < 0 else &"carl_eye.R"]
		var base := sk.get_bone_global_rest(eye)
		base.origin += Vector3(gaze.x, gaze.y - .5 * closure, -side * gaze.x) * .0075
		base.basis = Basis.from_scale(Vector3(1.0, squint, 1.0)) * base.basis
		sk.set_bone_global_pose(eye, skull * base)


func _spring(i: int, dt: float, goal: Vector3, omega: float, damping: float, impulse: Vector3) -> Vector3:
	var q: Vector3 = _angle[i]
	var v: Vector3 = _rate[i] + impulse
	var steps := maxi(1, ceili(dt * 100.0))
	var h := dt / steps
	for k in steps:
		v += ((goal - q) * omega * omega - v * (2.0 * omega * damping)) * h
		q += v * h
	_angle[i] = q.limit_length(.65)
	_rate[i] = v.limit_length(12.0)
	return _angle[i]


func _accessories(sk: Skeleton3D, dt: float, phase: int, forward: Vector3, speed: float) -> void:
	var right := Vector3.UP.cross(forward)
	var change := actor.velocity - _speed if _started else Vector3.ZERO
	var turn := clampf(_direction.signed_angle_to(forward, Vector3.UP) / dt, -6., 6.) if _started else 0.0
	_started = true
	_direction = forward
	_speed = actor.velocity
	var impulse := Vector3(change.dot(forward) - .66*change.y, 0, -change.dot(right)).limit_length(11.)
	var flap := sin(clock * 17.) * speed
	var load := Vector3(.26*speed + .085*flap, -.038*turn, .042*turn)
	if phase == 2:
		load.x -= .48
	var silk := _spring(0, dt, load, 14., .32, impulse*.76)
	var brass := _spring(1, dt, load*.56, 11., .42, impulse*.48)
	var stems := _spring(2, dt, load*.47, 21., .45, impulse*.43)
	var tag := _spring(3, dt, load*.85, 18., .34, impulse*.61)
	var flick := pow(maxf(0., sin(clock * 2.8)), 19.)
	for side in [-1, 1]:
		var ear := .07*sin(clock*3.43+float(side)) + .42*silk.x + .20*flap
		if side < 0:
			ear += .32*flick
		if phase == 2:
			ear -= .26
		_turn(sk, &"carl_ear.L" if side < 0 else &"carl_ear.R", Vector3(.06*flap, -.18*side*speed, side*ear))
	_turn(sk, &"carl_ribbon_flutter", silk + Vector3(.055*sin(clock*4.3), 0, -.11*flick))
	_turn(sk, &"carl_ear_tag_swing", tag)
	for joint in BELL:
		_turn(sk, joint, brass)
	_turn(sk, &"carl_bell_clapper_swing", (silk - brass) * 1.28)
	for joint in BLOOMS:
		_turn(sk, joint, stems + Vector3(.06*sin(clock*3.9), 0, 0))
	var swish := .22 * sin(clock*3.8) + .45*silk.z
	_turn(sk, &"carl_tail_mid", Vector3(-.54*silk.x, swish, .18*flap))
	_turn(sk, &"carl_tail_tip", Vector3(-.55*tag.x, .27*sin(clock*3.8-.77), swish))


func _bird(sk: Skeleton3D, dt: float, phase: int, forward: Vector3) -> void:
	# Follow the real seat in world space. The original bird mesh sits
	# under the same skeleton, so a respawn or dismount cannot strand it.
	if phase == 2:
		_time_aloft = jump.age
		airborne = smoothstep(.0, .105, jump.age)
	elif phase == 3:
		_time_aloft += dt
		airborne = 1.0 - smoothstep(.012, .175, jump.age)
	else:
		_time_aloft = 0.0
		airborne = 0.0
	var id: int = bones[&"carl_bird_head_bob"]
	var perch := sk.get_bone_global_pose(id)
	var world := sk.global_transform * perch
	var scale: float = jump.body.scale.y * actor.power_scale if jump else 1.0
	if airborne > 0.0:
		var beat := _time_aloft * TAU * 6.6
		var upright := Basis.looking_at(-forward, Vector3.UP)
		var drift := Vector3(-.14 * sin(_time_aloft*6.), 1.46 + .045*sin(beat), .18 + .15*cos(_time_aloft*6.))
		var target := actor.global_position + upright * drift * scale
		var tilt := Basis.from_euler(Vector3(.34 + .1*sin(beat-.5), -.15, .14*sin(_time_aloft*9.)))
		var aim := upright * tilt * axes[id]
		world.basis = world.basis.orthonormalized().slerp(aim, airborne).scaled(Vector3.ONE * scale)
		world.origin = world.origin.lerp(target, airborne)
		sk.set_bone_global_pose(id, sk.global_transform.affine_inverse() * world)
		var flap := (.44 + .69*sin(beat)) * airborne
		_turn(sk, &"carl_wing.L", Vector3(.16*flap, -.39*flap, -flap))
		_turn(sk, &"carl_wing.R", Vector3(.16*flap, .39*flap, flap))
		_turn(sk, &"carl_bird_look", Vector3(.21*airborne, .23*sin(_time_aloft*7.), 0))
	elif phase == 3:
		var bounce := sin(PI * clampf((jump.age - .175) / .075, 0., 1.))
		world.origin.y += .053 * scale * bounce
		sk.set_bone_global_pose(id, sk.global_transform.affine_inverse() * world)
	else:
		_turn(sk, &"carl_bird_look", Vector3(.10*sin(clock*5.25), -.27*gaze.x, -.13*gaze.y))
		_turn(sk, &"carl_bird_tail_flick", Vector3(.25*sin(clock*7.7), .1*gaze.x, 0))
	bird_height = world.origin.y - actor.global_position.y


func _process_modification_with_delta(delta: float) -> void:
	if delta <= 0.0 or not is_instance_valid(actor) or not actor.is_visible_in_tree():
		return
	if jump and (actor.fainted or actor.death_active or (actor.rig and actor.rig.ragdolling)):
		_started = false
		airborne = 0.0
		return
	var sk := get_skeleton()
	var dt := minf(.06667, delta)
	clock += dt
	var phase: int = jump.phase if jump else 0
	var speed := minf(1., Vector2(actor.velocity.x, actor.velocity.z).length() / 6.)
	var forward: Vector3 = actor.model_root.global_basis.z
	forward.y = 0.0
	forward = forward.normalized()
	if forward.is_zero_approx():
		forward = Vector3.BACK
	_face(sk, dt, phase, speed)
	_accessories(sk, dt, phase, forward, speed)
	_bird(sk, dt, phase, forward)
