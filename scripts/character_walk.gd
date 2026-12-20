extends RefCounted
## Shared baked overrides, for specific gait and joint improvements.
## No filters or extra skeleton updates during gameplay.

const CLIPS := {
	"cheeks": preload("res://animations/walk/cheeks.res"),
	"walter": preload("res://animations/walk/walter.res"),
	"cat_frantic": preload("res://animations/walk/cat_frantic.res"),
	"cat_honey": preload("res://animations/walk/cat_honey.res"),
	"alf": preload("res://animations/walk/alf.res"),
	"medusa": preload("res://animations/walk/medusa.res"),
	"stiffles": preload("res://animations/walk/stiffles.res"),
	"larry": preload("res://animations/walk/larry.res"),
	"carl": preload("res://animations/walk/carl.res"),
	"casey": preload("res://animations/walk/casey.res"),
	"ratkid": preload("res://animations/walk/ratkid.res"),
}
static var _libraries: Dictionary = {}


static func apply(player: AnimationPlayer, model_key: String, upgraded: Skeleton3D = null) -> void:
	if player == null or not CLIPS.has(model_key) or not player.has_animation(&"walk") \
			or not player.has_animation_library(&""):
		return
	var lib := player.get_animation_library(&"")
	if not _libraries.has(lib):
		var replacement := lib.duplicate() as AnimationLibrary
		replacement.remove_animation(&"walk")
		var walk := CLIPS[model_key] as Animation
		if model_key=="casey" and upgraded!=null and upgraded.find_bone("foreelbow.L")>=0:
			walk = _rebase_casey_walk(walk,upgraded)
		replacement.add_animation(&"walk",walk)
		_libraries[lib] = replacement
	player.remove_animation_library(&"")
	player.add_animation_library(&"", _libraries[lib])


## Casey's old baked walk has absolute local translations on the original
## limb parents. The upgraded import inserted shoulders, elbows and stifles.
## The embedded GLB clips were rebased during mesh authoring; do the same
## for this separately authored .res, not for the unchanged NPC's clip.
static func _rebase_casey_walk(source: Animation, upgraded: Skeleton3D) -> Animation:
	var original := (load("res://assets/models/folk/casey.glb") as PackedScene).instantiate()
	var found := original.find_children("*","Skeleton3D",true,false)
	if found.is_empty():
		original.free()
		return source
	var stock := found[0] as Skeleton3D
	var result := source.duplicate() as Animation
	for track in result.get_track_count():
		if result.track_get_type(track)!=Animation.TYPE_POSITION_3D:
			continue
		var target := result.track_get_path(track)
		if target.get_subname_count()!=1:
			continue
		var bone: StringName = target.get_subname(0)
		var old := stock.find_bone(bone)
		var new := upgraded.find_bone(bone)
		if old<0 or new<0:
			continue
		var rest_delta := upgraded.get_bone_rest(new).origin-stock.get_bone_rest(old).origin
		if rest_delta.length_squared()<.00000001:
			continue
		for key in result.track_get_key_count(track):
			var at: Vector3 = result.track_get_key_value(track,key)
			result.track_set_key_value(track,key,at+rest_delta)
	original.free()
	return result
