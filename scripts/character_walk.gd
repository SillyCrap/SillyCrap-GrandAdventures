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


static func apply(player: AnimationPlayer, model_key: String) -> void:
	if player == null or not CLIPS.has(model_key) or not player.has_animation(&"walk") \
			or not player.has_animation_library(&""):
		return
	var lib := player.get_animation_library(&"")
	if not _libraries.has(lib):
		var replacement := lib.duplicate() as AnimationLibrary
		replacement.remove_animation(&"walk")
		replacement.add_animation(&"walk", CLIPS[model_key])
		_libraries[lib] = replacement
	player.remove_animation_library(&"")
	player.add_animation_library(&"", _libraries[lib])
