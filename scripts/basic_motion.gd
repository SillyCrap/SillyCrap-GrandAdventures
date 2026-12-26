extends RefCounted
## Native-authoring-only idle/walk deltas. Apply once, after the role's
## existing gait override. All unselected pose tracks and every other action
## stay owned by the original animation library. No runtime retarget solver.
const APPROVED := {
	"playable/larry": "res://animations/basic/playable_larry.res",
	"npc/yak": "res://animations/basic/npc_yak.res",
	"npc/rat": "res://animations/basic/npc_rat.res",
}
static var _libraries: Dictionary = {}
static var _cache_mutex := Mutex.new()

static func apply(player: AnimationPlayer, skeleton: Skeleton3D, model_key: String, role: String) -> bool:
	var path: String = APPROVED.get(role + "/" + model_key, "")
	if path.is_empty():
		return false
	var payload := load(path) as AnimationLibrary
	if payload == null or not compatible(player, skeleton, model_key, role, payload):
		return false
	var original := player.get_animation_library(&"")
	var cache_key := [original, payload]
	_cache_mutex.lock()
	if not _libraries.has(cache_key):
		var replacement := original.duplicate() as AnimationLibrary
		for action in [&"idle", &"walk"]:
			var clip := original.get_animation(action).duplicate() as Animation
			var delta := payload.get_animation(action)
			for track in delta.get_track_count():
				var old := clip.find_track(delta.track_get_path(track), delta.track_get_type(track))
				if old >= 0:
					clip.remove_track(old)
				delta.copy_track(track, clip)
			# Preserve the original time/cadence and force the authored loop.
			clip.loop_mode = Animation.LOOP_LINEAR
			replacement.remove_animation(action)
			replacement.add_animation(action, clip)
		_libraries[cache_key] = replacement
	var cached: AnimationLibrary = _libraries[cache_key]
	_cache_mutex.unlock()
	player.remove_animation_library(&"")
	player.add_animation_library(&"", cached)
	return true

static func compatible(player: AnimationPlayer, skeleton: Skeleton3D, model_key: String, role: String, payload: AnimationLibrary) -> bool:
	if player == null or skeleton == null or payload == null or not player.has_animation_library(&""):
		return false
	if payload.get_meta("basic_motion_schema", 0) != 1 or payload.get_meta("model_key", "") != model_key or payload.get_meta("role", "") != role:
		return false
	var expected: Variant = payload.get_meta("rig_census", [])
	if not expected is Array or expected.size() != skeleton.get_bone_count():
		return false
	for id in skeleton.get_bone_count():
		var row: Variant = expected[id]
		if not row is Array or row.size() != 3 or not row[2] is Transform3D:
			return false
		if String(skeleton.get_bone_name(id)) != row[0] or skeleton.get_bone_parent(id) != row[1] or not skeleton.get_bone_rest(id).is_equal_approx(row[2]):
			return false
	if payload.get_animation_list().size() != 2:
		return false
	var animation_root := player.get_node_or_null(player.root_node)
	if animation_root == null:
		return false
	for action in [&"idle", &"walk"]:
		if not player.has_animation(action) or not payload.has_animation(action):
			return false
		var base := player.get_animation(action)
		var delta := payload.get_animation(action)
		if delta.get_track_count() == 0 or delta.loop_mode != Animation.LOOP_LINEAR or not is_equal_approx(delta.length, base.length):
			return false
		var seen := {}
		for track in delta.get_track_count():
			var path := delta.track_get_path(track)
			var type := delta.track_get_type(track)
			if type not in [Animation.TYPE_POSITION_3D, Animation.TYPE_ROTATION_3D] or path.get_subname_count() != 1 or skeleton.find_bone(path.get_subname(0)) < 0:
				return false
			if animation_root.get_node_or_null(NodePath(String(path).get_slice(":", 0))) != skeleton:
				return false
			var token := [path, type]
			if seen.has(token):
				return false
			seen[token] = true
			var count := delta.track_get_key_count(track)
			if count < 2 or not is_zero_approx(delta.track_get_key_time(track, 0)) or not is_equal_approx(delta.track_get_key_time(track, count-1), delta.length):
				return false
			var a: Variant = delta.track_get_key_value(track, 0)
			var b: Variant = delta.track_get_key_value(track, count-1)
			if not a.is_equal_approx(b):
				return false
	return true
