extends RefCounted
## Playable chef only. Swap two baked cycles, leaving the original NPC cats and
## the shared imported action/air/idle clips untouched.
const WALK := preload("res://animations/walk/chef_whiskers_player_walk.res")
const RUN := preload("res://animations/walk/chef_whiskers_player_run.res")
static var _cache: Dictionary = {}


static func apply(player: AnimationPlayer) -> void:
	if player == null or not player.has_animation_library(&""):
		return
	var original := player.get_animation_library(&"")
	if not _cache.has(original):
		var library := original.duplicate() as AnimationLibrary
		library.remove_animation(&"walk")
		library.remove_animation(&"run")
		library.add_animation(&"walk",preload("res://scripts/visual/chef_elbow_rebase.gd").rebased(player,WALK))
		library.add_animation(&"run",preload("res://scripts/visual/chef_elbow_rebase.gd").rebased(player,RUN))
		_cache[original] = library
	player.remove_animation_library(&"")
	player.add_animation_library(&"",_cache[original])
