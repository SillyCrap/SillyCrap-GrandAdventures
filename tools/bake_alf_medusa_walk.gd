extends SceneTree
## Generate two character-specific walk overrides. Use the imported models as
## source and leave their skinning, all other clips and gameplay data intact.
## godot --headless --path . --script res://tools/bake_alf_medusa_walk.gd

const SAMPLE_COUNT := 48
const ALF_SOLES := {
	"frontlower.L": Vector3(0.0378, 0.2144, -0.0509),
	"frontlower.R": Vector3(-0.0077, 0.2080, 0.0092),
}


func _initialize() -> void:
	_bake.call_deferred()


func _bake() -> void:
	for key in ["alf", "medusa"]:
		var scene := load("res://assets/models/folk/%s.glb" % key) as PackedScene
		var actor := scene.instantiate()
		root.add_child(actor)
		var sk := actor.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var player := actor.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		var src := player.get_animation(&"walk")
		var out := src.duplicate() as Animation
		out.loop_mode = Animation.LOOP_LINEAR
		var changes := {}
		if key == "alf":
			for name: String in ALF_SOLES:
				changes[name] = []
				changes[name.replace("lower", "upper")] = []
		else:
			for name: String in ["coil", "spine1", "spine2", "chest", "head", "tail"]:
				changes[name] = []
		player.play(&"walk")
		player.advance(0.0)
		var min_reach := [INF, INF]
		var max_reach := [-INF, -INF]
		var min_y := [INF, INF]
		var diff_y := 0.0
		for i in SAMPLE_COUNT + 1:
			var ratio := float(i) / SAMPLE_COUNT
			player.seek(src.length * ratio, true)
			sk.force_update_all_bone_transforms()
			if key == "alf":
				var side := 0
				for name: String in ALF_SOLES:
					var solved := _alf_foreleg(sk, name, ALF_SOLES[name])
					var upper := sk.find_bone(name.replace("lower", "upper"))
					var lower := sk.find_bone(name)
					changes[name.replace("lower", "upper")].append(sk.get_bone_pose_rotation(upper).slerp(solved.upper, 0.55))
					changes[name].append(sk.get_bone_pose_rotation(lower).slerp(solved.lower, 0.55))
					min_reach[side] = minf(min_reach[side], solved.end.z)
					max_reach[side] = maxf(max_reach[side], solved.end.z)
					min_y[side] = minf(min_y[side], solved.end.y)
					diff_y = maxf(diff_y, absf(solved.end.y - solved.before.y))
					side += 1
			else:
				# A grounded base with a lazy motion that travels up the
				# body. The head counterturns instead of following the coil.
				var phase := TAU * ratio
				_add_wave(sk, changes, "coil", 0.072 * sin(phase))
				_add_wave(sk, changes, "spine1", 0.060 * sin(phase - 0.45))
				_add_wave(sk, changes, "spine2", 0.045 * sin(phase - 0.95))
				_add_wave(sk, changes, "chest", -0.06 * sin(phase - 0.35))
				_add_wave(sk, changes, "head", -0.068 * sin(phase - 0.45))
				_add_wave(sk, changes, "tail", -0.105 * sin(phase + 0.65))
		var prefix := sk.get_parent().name + "/" + sk.name + ":"
		for name: String in changes:
			var track := out.find_track(NodePath(prefix + name), Animation.TYPE_ROTATION_3D)
			if track < 0:
				track = out.add_track(Animation.TYPE_ROTATION_3D)
				out.track_set_path(track, NodePath(prefix + name))
			while out.track_get_key_count(track) > 0:
				out.track_remove_key(track, 0)
			for i in SAMPLE_COUNT + 1:
				var index := posmod(i, SAMPLE_COUNT)
				var q: Quaternion = changes[name][index]
				if key == "alf":
					var prior: Quaternion = changes[name][posmod(index - 2, SAMPLE_COUNT)]
					var next: Quaternion = changes[name][(index + 2) % SAMPLE_COUNT]
					q = q.slerp(prior.slerp(next, 0.5), 0.28)
				out.rotation_track_insert_key(track, out.length * float(i) / SAMPLE_COUNT, q)
		var target := "res://animations/walk/%s.res" % key
		assert(ResourceSaver.save(out, target, ResourceSaver.FLAG_COMPRESS) == OK)
		print("BAKE ", key, " ", changes.size(), " tracks")
		actor.free()
	quit()


func _add_wave(sk: Skeleton3D, changes: Dictionary, name: String, angle: float) -> void:
	var bone := sk.find_bone(name)
	var parent := sk.get_bone_global_rest(sk.get_bone_parent(bone)).basis.orthonormalized()
	var up_in_parent := parent.transposed() * Vector3.UP
	changes[name].append((Quaternion(up_in_parent, angle) * sk.get_bone_pose_rotation(bone)).normalized())


func _alf_foreleg(sk: Skeleton3D, name: String, marker: Vector3) -> Dictionary:
	var ui := sk.find_bone(name.replace("lower", "upper"))
	var li := sk.find_bone(name)
	var a := sk.get_bone_global_pose(ui)
	var b := sk.get_bone_global_pose(li)
	var c := b * marker
	var parent := sk.get_bone_global_pose(sk.get_bone_parent(ui)).basis.orthonormalized().get_rotation_quaternion()
	var q1 := a.basis.orthonormalized().get_rotation_quaternion()
	var q2 := b.basis.orthonormalized().get_rotation_quaternion()
	var rest_tip := sk.get_bone_global_rest(li) * marker
	var target := c
	# Pull the planted foot back and reach slightly further in the swing.
	# The ankle point was sampled from Alf's skinned hoof, not the knee.
	target.z += clampf((c.z - rest_tip.z) * 0.42, -0.065, 0.065)
	var l1 := a.origin.distance_to(b.origin)
	var l2 := b.origin.distance_to(c)
	var axis := a.origin.direction_to(target)
	var bend := (b.origin - a.origin).slide(axis)
	if bend.length_squared() < 0.00001:
		return {"upper": sk.get_bone_pose_rotation(ui), "lower": sk.get_bone_pose_rotation(li), "end": c, "before": c}
	var reach := clampf(a.origin.distance_to(target), absf(l1-l2)+0.001, l1+l2-0.0001)
	var land := a.origin + axis * reach
	var adjacent := (l1*l1 + reach*reach - l2*l2) / (2.0*reach)
	var knee := a.origin + axis*adjacent + bend.normalized()*sqrt(maxf(0.0,l1*l1-adjacent*adjacent))
	var upper_rot := Quaternion(a.origin.direction_to(b.origin),a.origin.direction_to(knee)) * q1
	var lower_rot := Quaternion(b.origin.direction_to(c),knee.direction_to(land)) * q2
	return {"upper":(parent.inverse()*upper_rot).normalized(), "lower":(upper_rot.inverse()*lower_rot).normalized(), "end":land, "before":c}
