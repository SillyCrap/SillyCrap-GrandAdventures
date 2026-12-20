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
static func _rebase_casey_walk(source: Animation, upgraded: Skeleton3D, articulate: bool = true) -> Animation:
	var original := (load("res://assets/models/folk/casey.glb") as PackedScene).instantiate()
	var found := original.find_children("*","Skeleton3D",true,false)
	if found.is_empty():
		original.free()
		return source
	var stock := found[0] as Skeleton3D
	var result := source.duplicate() as Animation
	var skeleton_path := NodePath()
	for track in result.get_track_count():
		var target := result.track_get_path(track)
		if target.get_subname_count()!=1:
			continue
		var bone: StringName = target.get_subname(0)
		if bone == &"frontlower.L":
			skeleton_path = NodePath(String(target).get_slice(":",0))
		if result.track_get_type(track)!=Animation.TYPE_POSITION_3D:
			continue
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
	if articulate and not skeleton_path.is_empty() and upgraded.find_bone("forecoffin.L")>=0:
		_key_casey_articulation(result,upgraded,skeleton_path)
	return result

## Keep the stride reach from the source, but distribute swing through the
## anatomical pivots. At toe-off the leg folds; it extends before touchdown.
static func _key_casey_articulation(clip: Animation, sk: Skeleton3D, path: NodePath) -> void:
	for side in ["L","R"]:
		for stem in ["forescapula","foreelbow","frontlower","forefetlock","forepastern","forecoffin",
				"hindstifle","hindhock","hindfetlock","hindpastern","hindcoffin"]:
			var bone := sk.find_bone(stem+"."+side)
			if bone<0:
				continue
			var track_path := NodePath(String(path)+":"+stem+"."+side)
			var track := clip.find_track(track_path,Animation.TYPE_ROTATION_3D)
			var has_source := track>=0
			if not has_source:
				track = clip.add_track(Animation.TYPE_ROTATION_3D)
				clip.track_set_path(track,track_path)
			clip.track_set_interpolation_type(track,Animation.INTERPOLATION_LINEAR)
			var axis := sk.get_bone_global_rest(bone).basis.orthonormalized().inverse()*Vector3.RIGHT
			var rotations: Array[Quaternion] = []
			for step in 33:
				var t := float(step)/32.0
				var fore: bool = stem.begins_with("fore") or stem.begins_with("front")
				var onset := .27 if side=="L" else .77
				if not fore:
					onset = .76 if side=="L" else .25
				var f := fposmod(t-onset,1.0)
				var lift := smoothstep(.0,.11,f)*(1.0-smoothstep(.18,.39,f))
				var roll := smoothstep(.86,.97,f)*(1.0-smoothstep(.97,1.0,f))
				var load := smoothstep(.40,.48,f)*(1.0-smoothstep(.50,.65,f))
				var degrees := 0.0
				match stem:
					"forescapula": degrees = 8.0*lift
					"foreelbow": degrees = 18.0*lift
					"frontlower": degrees = -34.0*lift
					"forefetlock", "hindfetlock": degrees = 8.0*lift-6.0*load
					"forepastern", "hindpastern": degrees = 10.0*lift+5.0*roll
					"forecoffin", "hindcoffin": degrees = -15.0*lift+14.0*roll+4.0*load
					"hindstifle": degrees = 9.0*lift
					"hindhock": degrees = -17.0*lift
				var base := clip.rotation_track_interpolate(track,t*clip.length) if has_source else sk.get_bone_rest(bone).basis.get_rotation_quaternion()
				rotations.append((base*Quaternion(axis.normalized(),deg_to_rad(degrees))).normalized())
			while clip.track_get_key_count(track)>0:
				clip.track_remove_key(track,clip.track_get_key_count(track)-1)
			for step in 33:
				clip.rotation_track_insert_key(track,float(step)/32.0*clip.length,rotations[step])
