extends RefCounted
## Paired frog hops and playable Gomez's lope. Bake once on each compatible
## native library, preserving all role-specific actions and the locomotion state machine.

static var _libraries: Dictionary = {}
static var _grounded: Dictionary = {}

# Blender sole fit on the ordinary Ralph mesh, in local metres. Each web
# fans in a different direction. X is pitch, Y is bank about Godot -Z,
# Z is the height of the ankle pivot above the whole sole.
const SOLE := [Vector3(-.042, .031, .041), Vector3(.370, .167, .045)]
const HOP_DISTANCE := Vector2(.80, 1.23)


static func ground_ralph(player: AnimationPlayer, sk: Skeleton3D, npc: bool) -> bool:
	if not player or not sk or sk.find_bone("gesture_tip.L") < 0 or not player.has_animation_library(&""):
		return false
	for side in ["L", "R"]:
		var foot := sk.find_bone("foot." + side)
		var toe := sk.find_bone("webbed_toes." + side)
		if foot < 0 or toe < 0 or sk.get_bone_parent(toe) != foot:
			return false
		var expected := Vector3(-.16 if side == "L" else .16, .04, .02)
		if sk.get_bone_global_rest(foot).origin.distance_to(expected) > .0001:
			return false
	if npc:
		apply(player, sk, "ralph")
	var source := player.get_animation_library(&"")
	if not source.has_animation("idle"):
		return false
	# Bog residents extend the library with fishing, floating and perch poses.
	var role_key := [source, npc]
	if not _grounded.has(role_key):
		# Idle retains his breathing, shoulders, face and rude hand pose.
		var idle := source.get_animation("idle").duplicate() as Animation
		var prefix := String(player.get_node(player.root_node).get_path_to(sk)) + ":"
		for i in 2:
			var name := "foot.L" if i == 0 else "foot.R"
			var path := NodePath(prefix + name)
			var track := idle.find_track(path, Animation.TYPE_ROTATION_3D)
			if track >= 0:
				idle.remove_track(track)
			track = idle.add_track(Animation.TYPE_ROTATION_3D)
			idle.track_set_path(track, path)
			var foot := sk.find_bone(name)
			var shin := sk.get_bone_global_rest(sk.get_bone_parent(foot)).basis.orthonormalized()
			var local := shin.inverse() * _flat(i) * sk.get_bone_global_rest(foot).basis.orthonormalized()
			for time in [0., idle.length]:
				idle.rotation_track_insert_key(track, time, local.get_rotation_quaternion())
		var library := source.duplicate() as AnimationLibrary
		library.remove_animation(&"idle")
		library.add_animation(&"idle", idle)
		_grounded[role_key] = library
	player.remove_animation_library(&"")
	player.add_animation_library(&"", _grounded[role_key])
	return true


static func _flat(side: int) -> Basis:
	var sole: Vector3 = SOLE[side]
	return Basis(Vector3.FORWARD, sole.y) * Basis(Vector3.RIGHT, sole.x)


static func apply(player: AnimationPlayer, skeleton: Skeleton3D, model_key: String) -> void:
	if player == null or skeleton == null or model_key not in ["ralph", "gomez"] \
			or not player.has_animation_library(&""):
		return
	var lib := player.get_animation_library(&"")
	if not _libraries.has(lib):
		var replacement := lib.duplicate() as AnimationLibrary
		var replaced := false
		for key in [&"walk", &"run"]:
			if not lib.has_animation(key):
				continue
			var clip := _bake(lib.get_animation(key), skeleton, model_key == "ralph", key == &"run")
			if clip != null:
				replacement.remove_animation(key)
				replacement.add_animation(key, clip)
				replaced = true
		if not replaced:
			return
		_libraries[lib] = replacement
	player.remove_animation_library(&"")
	player.add_animation_library(&"", _libraries[lib])


static func _bake(source: Animation, skeleton: Skeleton3D, frog: bool, fast: bool) -> Animation:
	var clip := Animation.new()
	clip.resource_name = ("Ralph spring-hop" if frog else "Gomez sled-dog lope") if fast \
			else ("Ralph frog-hop" if frog else "Gomez patient walk")
	clip.length = (.48 if frog else .57) if fast else (.67 if frog else .91)
	clip.loop_mode = Animation.LOOP_LINEAR
	var prefix := ""
	for i in source.get_track_count():
		var path := source.track_get_path(i)
		if path.get_subname_count() == 1 and path.get_subname(0) == &"hips":
			prefix = String(path).get_slice(":", 0) + ":"
			break
	if prefix.is_empty():
		return null
	var probe := Skeleton3D.new()
	for i in skeleton.get_bone_count():
		probe.add_bone(skeleton.get_bone_name(i))
		probe.set_bone_parent(i, skeleton.get_bone_parent(i))
		probe.set_bone_rest(i, skeleton.get_bone_rest(i))
	var hips := probe.find_bone(&"hips")
	var torso := probe.find_bone(&"chest")
	var head := probe.find_bone(&"head")
	var tail := probe.find_bone(&"tail")
	var legs: Array[Vector3i] = []
	var arm_bones: Array[int] = []
	for sign_name in ["L", "R"]:
		var leg := Vector3i(probe.find_bone("thigh." + sign_name), probe.find_bone("shin." + sign_name),
				probe.find_bone("foot." + sign_name))
		if mini(leg.x, mini(leg.y, leg.z)) < 0 or hips < 0 or torso < 0 or head < 0:
			probe.free()
			return null
		legs.append(leg)
		arm_bones.append(probe.find_bone("upperarm." + sign_name))
	var hip_track := clip.add_track(Animation.TYPE_POSITION_3D)
	clip.track_set_path(hip_track, NodePath(prefix + "hips"))
	var tracks := {}
	var joints: Array[int] = [torso, head, tail]
	joints.append_array(arm_bones)
	var toe_bones: Array[int] = []
	for side_name in ["L", "R"]:
		toe_bones.append(probe.find_bone("webbed_toes."+side_name) if frog else -1)
	joints.append_array(toe_bones)
	for leg in legs:
		joints.append_array([leg.x, leg.y, leg.z])
	for joint in joints:
		if joint < 0:
			continue
		var track := clip.add_track(Animation.TYPE_ROTATION_3D)
		clip.track_set_path(track, NodePath(prefix + probe.get_bone_name(joint)))
		tracks[joint] = track
	for frame in 49:
		probe.reset_bone_poses()
		var u := fposmod(frame / 48.0, 1.0)
		var angle := TAU * u
		var hip := probe.get_bone_rest(hips).origin
		if frog:
			# Both feet land, coil down, then kick out and rise as a pair.
			var support := .25 if fast else .29
			var air := pow(sin(PI * clampf((u - support) / (1.0 - support), 0., 1.)), 2.)
			var coil := pow(sin(PI * clampf(u / support, 0.0, 1.0)), 2.0)
			# The imported wrapper turns the hip axes. Squat in model space.
			var parent := probe.get_bone_global_rest(probe.get_bone_parent(hips)).basis
			var rise := -.048 - .014 * coil + air * (.102 if fast else .085)
			hip += parent.inverse() * Vector3(0., rise, -.013 * coil)
			_rotate(probe, torso, Vector3.RIGHT, .16 * coil + .08 * air)
			_rotate(probe, head, Vector3.RIGHT, -.12 * coil - .06 * air)
		else:
			# Gomez keeps his center of mass over the near paw. His head
			# and tail counterbalance rather than swinging with the boots.
			hip += Vector3(.013 * sin(angle), -.041 + .013 * cos(2.0 * angle), 0.0)
			_rotate(probe, torso, Vector3.RIGHT, -.13 if fast else -.06)
			_rotate(probe, torso, Vector3.BACK, -.050 * sin(angle))
			_rotate(probe, head, Vector3.RIGHT, .060 * cos(2.0 * angle - .4))
			if tail >= 0:
				_rotate(probe, tail, Vector3.UP, .16 * sin(angle - .6))
		probe.set_bone_pose_position(hips, hip)
		for side in 2:
			var leg := legs[side]
			var phase := u if frog else fposmod(u + .5 * side, 1.0)
			var duty := (.25 if fast else .29) if frog else (.49 if fast else .60)
			var swing := clampf((phase - duty) / (1.0 - duty), 0.0, 1.0)
			var step := (HOP_DISTANCE.y if fast else HOP_DISTANCE.x) * duty * .5 if frog else (.135 if fast else .095)
			var foot := probe.get_bone_global_rest(leg.z).origin
			var ground_speed := -2.0 * step / duty
			var tangent := ground_speed * (1.0 - duty)
			var smooth := swing * swing * (3.0 - 2.0 * swing)
			foot.z += step + ground_speed * phase if phase <= duty else -step + tangent * swing + (2.0 * step - tangent) * smooth
			var flight := pow(sin(PI * swing), 2.0)
			if frog:
				# The wide web blends into a bent shin. Its forward half
				# rises on touchdown unless the ankle settles into it.
				var front := smoothstep(-.45, .70, (foot.z - .02) / step)
				var settle := .0005 if side == 0 else -.008 * front
				foot.y = SOLE[side].z + settle * (1. - flight) + flight * (.150 if fast else .117)
			else:
				foot.y += flight * (.110 if fast else .079)
			_plant(probe, leg, foot)
			var toe := toe_bones[side]
			if frog:
				# Match the measured sole during support and let the tips curl as
				# the feet leave the ground. Both ankles move on the same beat.
				var parent := _pose(probe, leg.y).basis.orthonormalized()
				var rest := probe.get_bone_global_rest(leg.z).basis.orthonormalized()
				var level := _flat(side)
				var tuck := Basis(Vector3.RIGHT, .14 * sin(TAU * swing) * flight)
				probe.set_bone_pose_rotation(leg.z, (parent.inverse() * tuck * level * rest).get_rotation_quaternion())
			if toe >= 0:
				_rotate(probe,toe,Vector3.BACK,(1.0 if side==0 else -1.0)*sin(PI*swing)*(.12 if fast else .085))
			var arm := arm_bones[side]
			if arm >= 0:
				_rotate(probe, arm, Vector3.RIGHT, (.16 if frog else .27) * sin(TAU * phase))
		var time := (frame / 48.0) * clip.length
		clip.position_track_insert_key(hip_track, time, hip)
		for joint: int in tracks:
			clip.rotation_track_insert_key(tracks[joint], time, probe.get_bone_pose_rotation(joint))
	probe.free()
	return clip


static func _plant(sk: Skeleton3D, leg: Vector3i, target: Vector3) -> void:
	var thigh := _pose(sk, leg.x).origin
	var knee := _pose(sk, leg.y).origin
	var ankle := _pose(sk, leg.z).origin
	var a := Vector2(knee.z - thigh.z, knee.y - thigh.y).length()
	var b := Vector2(ankle.z - knee.z, ankle.y - knee.y).length()
	var reach := Vector2(target.z - thigh.z, target.y - thigh.y)
	var distance := clampf(reach.length(), .025, a + b - .003)
	var forward := reach.normalized()
	var to_knee := forward.rotated(acos(clampf((a * a + distance * distance - b * b) / (2.0 * a * distance), -1.0, 1.0))) * a
	_aim(sk, leg.x, leg.y, to_knee)
	_aim(sk, leg.y, leg.z, forward * distance - to_knee)
	# Keep the foot approximately level through the stance and tuck.
	var parent_basis := _pose(sk, leg.y).basis.orthonormalized()
	var rest_basis := sk.get_bone_global_rest(leg.z).basis.orthonormalized()
	sk.set_bone_pose_rotation(leg.z, (parent_basis.inverse() * rest_basis).get_rotation_quaternion())


static func _aim(sk: Skeleton3D, joint: int, next: int, target: Vector2) -> void:
	var arm := _pose(sk, next).origin - _pose(sk, joint).origin
	_rotate(sk, joint, Vector3.RIGHT, wrapf(Vector2(arm.z, arm.y).angle() - target.angle(), -PI, PI))


static func _rotate(sk: Skeleton3D, joint: int, axis: Vector3, radians: float) -> void:
	var local := (_pose(sk, joint).basis.orthonormalized().inverse() * axis).normalized()
	sk.set_bone_pose_rotation(joint, (sk.get_bone_pose_rotation(joint) * Quaternion(local, radians)).normalized())


static func _pose(sk: Skeleton3D, joint: int) -> Transform3D:
	var result := Transform3D.IDENTITY
	while joint >= 0:
		result = Transform3D(Basis(sk.get_bone_pose_rotation(joint)), sk.get_bone_pose_position(joint)) * result
		joint = sk.get_bone_parent(joint)
	return result
