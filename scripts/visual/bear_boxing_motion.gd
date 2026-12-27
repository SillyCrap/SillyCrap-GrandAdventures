extends RefCounted
## Installs only the independent native animation library authored for the ordinary Bear.
## Keep original source model, skin and all original animation resources unchanged.
const PAYLOAD_PATH := "res://animations/bear_boxing.res"
const CLIPS := {
	"bear_boxing_guard": 0.65,
	"bear_boxing_jab": 0.60,
	"bear_boxing_hook": 0.80,
	"bear_boxing_block": 0.48,
	"bear_boxing_dodge": 0.58,
	"bear_boxing_stagger": 0.42,
	"bear_escape_jump": 1.10,
	"bear_landing": 0.42,
	"bear_boxing_shuffle": 0.80,
	"bear_gorilla_run": 0.68,
}
static var _payload: AnimationLibrary

static func apply(player: AnimationPlayer, skeleton: Skeleton3D, model_key: String = "bear") -> bool:
	if model_key != "bear" or not is_instance_valid(player) or not is_instance_valid(skeleton):
		return false
	if not player.has_animation_library(&""):
		return false
	if _payload == null:
		_payload = load(PAYLOAD_PATH) as AnimationLibrary
	if _payload == null or _payload.get_meta("bear_boxing_schema", 0) != 1 or _payload.get_meta("model_key", "") != model_key:
		return false
	var census: Array = _payload.get_meta("rig_census", [])
	if census.size() != skeleton.get_bone_count():
		return false
	for i in census.size():
		var row: Array = census[i]
		if String(skeleton.get_bone_name(i)) != row[0] or skeleton.get_bone_parent(i) != row[1]:
			return false
		var rest: Transform3D = row[2]
		var actual := skeleton.get_bone_rest(i)
		if actual.origin.distance_to(rest.origin) > 0.0002 or actual.basis.x.distance_to(rest.basis.x) > 0.0002 or actual.basis.y.distance_to(rest.basis.y) > 0.0002 or actual.basis.z.distance_to(rest.basis.z) > 0.0002:
			return false
	var animation_root := player.get_node_or_null(player.root_node)
	if animation_root == null:
		return false
	var original := player.get_animation_library(&"")
	var installed := 0
	for key in CLIPS:
		if not _payload.has_animation(key):
			return false
		var clip := _payload.get_animation(key)
		if key in ["bear_boxing_shuffle", "bear_gorilla_run"] and clip.loop_mode != Animation.LOOP_LINEAR:
			return false
		if absf(clip.length - CLIPS[key]) > 0.0001 or clip.get_track_count() != census.size() * 2:
			return false
		for i in clip.get_track_count():
			var path := clip.track_get_path(i)
			if animation_root.get_node_or_null(NodePath(path.get_concatenated_names())) != skeleton or skeleton.find_bone(String(path.get_concatenated_subnames())) < 0:
				return false
		if original.has_animation(key):
			if original.get_animation(key) != clip:
				return false
			installed += 1
	if installed == CLIPS.size():
		return true
	if installed > 0:
		return false
	var merged := original.duplicate() as AnimationLibrary
	for key in CLIPS:
		merged.add_animation(key, _payload.get_animation(key))
	player.remove_animation_library(&"")
	if player.add_animation_library(&"", merged) != OK:
		player.add_animation_library(&"", original)
		return false
	return true
