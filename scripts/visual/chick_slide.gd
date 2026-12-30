extends RefCounted
## The little slider has no crouch in its GLB. Give just this instance a
## glide on both feet, with wings out for balance. Fixed plays it at .35x.
const LENGTH := .73
const KEYS := 24

static func install(player: AnimationPlayer, sk: Skeleton3D) -> bool:
	if not sk or player.has_animation(&"crouch") or not player.has_animation(&"idle"):
		return false
	var idle := player.get_animation(&"idle")
	var joints := {}
	for name in ["hips", "chest", "head", "thigh.L", "shin.L", "foot.L", "thigh.R", "shin.R", "foot.R", "upperarm.L", "upperarm.R", "tail"]:
		var id := sk.find_bone(name)
		if id < 0:return false
		joints[name] = id
	var path := NodePath()
	for t in idle.get_track_count():
		var track := idle.track_get_path(t)
		if track.get_subname_count() == 1 and track.get_subname(0) == &"hips":
			path = NodePath(track.get_concatenated_names())
			break
	if path.is_empty() or player.get_node(player.root_node).get_node_or_null(path) != sk:return false
	var slide := Animation.new()
	slide.length = LENGTH
	slide.loop_mode = Animation.LOOP_LINEAR
	var hip_track := slide.add_track(Animation.TYPE_POSITION_3D)
	slide.track_set_path(hip_track, NodePath(str(path) + ":hips"))
	var tracks := {}
	for name in joints:
		if name == "hips":continue
		var t := slide.add_track(Animation.TYPE_ROTATION_3D)
		slide.track_set_path(t, NodePath(str(path) + ":" + name))
		tracks[name] = t
	var hip_rest := sk.get_bone_rest(joints.hips)
	var parent := sk.get_bone_parent(joints.hips)
	var down := sk.get_bone_global_rest(parent).basis.inverse() * Vector3.DOWN
	for k in KEYS + 1:
		var u := float(k) / KEYS
		var time := LENGTH * u
		var bank := sin(u * TAU)
		var tuck := .040 + .008 * cos(u * TAU * 2.0)
		slide.position_track_insert_key(hip_track, time, hip_rest.origin + down * tuck)
		var angles := {
			"chest": Vector3(.17, 0, -.11 * bank),
			"head": Vector3(-.155, .12 * sin(u * TAU + .55), .068 * bank),
			"tail": Vector3(.20, -.18 * sin(u * TAU - .64), 0),
		}
		for side: String in [".L", ".R"]:
			var thigh := "thigh" + side
			var shin := "shin" + side
			var foot := "foot" + side
			# Match the imported +Z knee bend in the sagittal plane. Leave
			# the mirrored lateral offsets alone and cancel pitch at the toes.
			var hip := sk.get_bone_global_rest(joints[thigh]).origin
			var knee := sk.get_bone_global_rest(joints[shin]).origin
			var ankle := sk.get_bone_global_rest(joints[foot]).origin
			var upper := Vector2(hip.y - knee.y, knee.z - hip.z)
			var lower := Vector2(knee.y - ankle.y, ankle.z - knee.z)
			var span := upper + lower - Vector2(tuck, 0)
			var a := upper.length()
			var b := lower.length()
			var d := span.length()
			if d <= absf(a - b) or d >= a + b:return false
			var bend := acos(clampf((a*a + d*d - b*b) / (2.0*a*d), -1, 1))
			var high := span.angle() + bend
			var low := (span - Vector2.from_angle(high) * a).angle()
			var f := upper.angle() - high
			var g := lower.angle() - low
			angles[thigh] = Vector3.RIGHT * f
			angles[shin] = Vector3.RIGHT * (g - f)
			angles[foot] = -Vector3.RIGHT * g
			var wing := -1.0 if side == ".L" else 1.0
			angles["upperarm" + side] = Vector3(.08, wing * .19, wing * .58 + .20 * bank)
		for name in tracks:
			var id: int = joints[name]
			var basis := sk.get_bone_global_rest(id).basis.orthonormalized()
			var delta := basis.inverse() * Basis.from_euler(angles[name]) * basis
			var rotation := sk.get_bone_rest(id).basis * delta
			slide.rotation_track_insert_key(tracks[name], time, rotation.get_rotation_quaternion())
	var library := player.get_animation_library(&"").duplicate() as AnimationLibrary
	if library.add_animation(&"crouch", slide) != OK:return false
	player.remove_animation_library(&"")
	player.add_animation_library(&"", library)
	return true
