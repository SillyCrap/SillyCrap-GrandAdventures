extends RefCounted
## Playable Cheeks only: the camp NPC and other chicks keep their imported gait.
const FACE:=preload("res://scripts/visual/cheeks_face.gd")
const RALLY:=preload("res://scripts/visual/cheeks_rally_pose.gd")
const WALK := preload("res://animations/walk/cheeks_player_walk.res")
const RUN := preload("res://animations/walk/cheeks_player_run.res")
static var _libraries: Dictionary = {}

static func apply(player: AnimationPlayer) -> void:
	if player==null or not player.has_animation_library(&""):
		return
	var scene_root:=player.get_node_or_null(player.root_node)
	var face:=FACE.attach(scene_root) if scene_root!=null else null
	var face_path:=NodePath(str(scene_root.get_path_to(face))+":CheeksShout") if face!=null else NodePath()
	var original := player.get_animation_library(&"")
	if not _libraries.has(original):
		var clips := original.duplicate() as AnimationLibrary
		clips.remove_animation(&"walk")
		clips.remove_animation(&"run")
		clips.add_animation(&"walk",WALK)
		clips.add_animation(&"run",RUN)
		if clips.has_animation(&"idle"):
			var rally:=RALLY.make(clips.get_animation(&"idle"))
			if rally!=null:
				if not face_path.is_empty():
					FACE.add_track(rally,face_path,true)
					# A clip without a matching path can leave its previous
					# blend weight latched when the shout is interrupted.
					for name_ in clips.get_animation_list():
						var quiet:=clips.get_animation(name_).duplicate() as Animation
						FACE.add_track(quiet,face_path,false)
						clips.remove_animation(name_)
						clips.add_animation(name_,quiet)
				clips.add_animation(&"chick_rally",rally)
		_libraries[original]=clips
	player.remove_animation_library(&"")
	player.add_animation_library(&"",_libraries[original])
