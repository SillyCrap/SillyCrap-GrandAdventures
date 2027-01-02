extends RefCounted
## Finish only the measured gaps between authored clips. The mixer holds a
## missing channel at its last sample, even after a crossfade has ended.
## Bake once per installed library, after the role's gait replacements.
const JOINTS := {
	"cat_frantic": ["tail.mid", "tail.tip"],
	"cat_honey": ["tail.mid", "tail.tip"],
	"ratkid": ["tail.mid", "tail.tip"],
	"gomez": ["tail.mid", "tail.tip", "forearm.L", "forearm.R"],
	"medusa": ["tail.mid", "tail.tip", "coil", "spine1", "spine2"],
	"rat": ["toe_pad.L", "toe_pad.R", "spine"],
	"yak": ["frontfetlock.L", "frontfetlock.R", "backfetlock.L", "backfetlock.R", "chest", "hips"],
	"walter_playable": ["spine", "chest"],
}
static var _cache := {}

# Walk -> run shifts in 64ths of the cycle. Measured with the weighted
# soles on the installed player gaits. NPCs use their own clips and timing.
const PLAYER_SHIFT := {
	"larry": -6, "carl": 31, "casey": -3, "cheeks": -3, "walter": -10,
	"gomez": -3, "cat_frantic": -3,
}

static func player_phase(key: String, to: String, cycle: float) -> float:
	var shift := float(PLAYER_SHIFT.get(key, 0)) / 64.0
	return fposmod(cycle + (shift if to == "run" else -shift), 1.0)


static func apply(player: AnimationPlayer, key: String) -> void:
	if not JOINTS.has(key) or not player or not player.has_animation_library(&""):
		return
	var original := player.get_animation_library(&"")
	var cache_key := [key, original]
	if not _cache.has(cache_key):
		var root := player.get_node_or_null(player.root_node)
		if not root or not original.has_animation(&"idle") or not original.has_animation(&"walk"):
			return
		var replacement := _bake(root, original, key)
		_cache[cache_key] = replacement
		if replacement != original:
			_cache[[key, replacement]] = replacement
	if _cache[cache_key] != original:
		player.remove_animation_library(&"")
		player.add_animation_library(&"", _cache[cache_key])


static func _bake(root: Node, original: AnimationLibrary, key: String) -> AnimationLibrary:
	var result := original
	for source in [&"idle", &"walk", &"run"]:
		if not original.has_animation(source): continue
		var from := original.get_animation(source)
		for i in from.get_track_count():
			var path := from.track_get_path(i)
			if path.get_subname_count() != 1 or from.track_get_key_count(i) == 0: continue
			var bone := String(path.get_subname(0))
			var snake := key == "medusa" and (bone.begins_with("serpent.") or bone.begins_with("serpent_tip."))
			var jaw := key == "medusa" and bone.begins_with("SerpentJaw.")
			if not snake and not jaw and not JOINTS[key].has(bone): continue
			var kind := from.track_get_type(i)
			var expected := Animation.TYPE_ROTATION_3D
			if key == "yak" and bone == "hips": expected = Animation.TYPE_POSITION_3D
			if key == "walter_playable" and bone == "chest": expected = Animation.TYPE_SCALE_3D
			if kind != expected: continue
			var sk := root.get_node_or_null(NodePath(path.get_concatenated_names())) as Skeleton3D
			var joint := sk.find_bone(bone) if sk else -1
			if joint < 0: continue
			var rest := sk.get_bone_rest(joint)
			for label in original.get_animation_list():
				if label == &"RESET": continue
				var clip := result.get_animation(label)
				if clip.find_track(path, kind) >= 0: continue
				if result == original: result = original.duplicate() as AnimationLibrary
				if clip == original.get_animation(label):
					clip = clip.duplicate() as Animation
					result.remove_animation(label)
					result.add_animation(label, clip)
				var track := clip.add_track(kind)
				clip.track_set_path(track, path)
				if kind == Animation.TYPE_POSITION_3D:
					clip.position_track_insert_key(track, 0., rest.origin)
				elif kind == Animation.TYPE_SCALE_3D:
					clip.scale_track_insert_key(track, 0., rest.basis.get_scale())
				elif not jaw and source == &"idle" and label in [&"walk", &"run"]:
					_carry(clip, track, from, i, snake, bone)
				else:
					clip.rotation_track_insert_key(track, 0., rest.basis.orthonormalized().get_rotation_quaternion())
	return result


## Carry the sculpt's own side-specific curls and elbow bend into the gait.
## A delayed tip follows each root. Wrap explicitly so the seam is exact.
static func _carry(clip: Animation, track: int, idle: Animation, i: int, snake: bool, bone: String) -> void:
	var delay := .09 if bone.ends_with(".tip") or bone.begins_with("serpent_tip.") else 0.
	var strength := .56 if snake else .76
	var frames := 24
	var first := idle.rotation_track_interpolate(i, 0.)
	for frame in frames + 1:
		var u := fposmod(float(frame % frames) / frames - delay, 1.)
		var pose := idle.rotation_track_interpolate(i, u * idle.length)
		clip.rotation_track_insert_key(track, clip.length * frame / frames, first.slerp(pose, strength).normalized())
