extends RefCounted
## Playable Cheeks only: the camp NPC and other chicks keep their imported gait.
const RALLY:=preload("res://scripts/visual/cheeks_rally_pose.gd")
const WALK := preload("res://animations/walk/cheeks_player_walk.res")
const RUN := preload("res://animations/walk/cheeks_player_run.res")
static var _libraries: Dictionary = {}

static func apply(player: AnimationPlayer) -> void:
	if player==null or not player.has_animation_library(&""):
		return
	var original := player.get_animation_library(&"")
	if not _libraries.has(original):
		var clips := original.duplicate() as AnimationLibrary
		clips.remove_animation(&"walk")
		clips.remove_animation(&"run")
		clips.add_animation(&"walk",WALK)
		clips.add_animation(&"run",RUN)
		if clips.has_animation(&"idle"):
			var rally:=RALLY.make(clips.get_animation(&"idle"))
			if rally!=null:clips.add_animation(&"chick_rally",rally)
		_libraries[original]=clips
	player.remove_animation_library(&"")
	player.add_animation_library(&"",_libraries[original])
