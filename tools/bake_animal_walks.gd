extends SceneTree
## Offline walk-only enhancement for these original imported biped rigs.
## godot --headless --path . --script res://bake_animal_walks.gd

const MODELS := ["walter", "cat_frantic", "cat_honey"]
const FPS := 48.0

func _initialize() -> void:
	_bake.call_deferred()

func _bake() -> void:
	for tag: String in MODELS:
		var scene := load("res://assets/models/folk/%s.glb" % tag) as PackedScene
		var actor := scene.instantiate()
		var anim := actor.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		var raw := anim.get_animation(&"walk")
		var out := _walk(raw, tag == "walter")
		actor.free()
		var dest := "res://animations/walk/%s.res" % tag
		if ResourceSaver.save(out, dest, ResourceSaver.FLAG_COMPRESS) != OK:
			push_error("Could not write " + dest)
			quit(1)
			return
		print("BAKE ",tag," ",out.length," ",out.get_track_count())
	quit()

static func _cycle_center(clip: Animation, track: int, count: int) -> Quaternion:
	var sum := Vector4.ZERO
	var start := clip.rotation_track_interpolate(track, 0.0).normalized()
	for k in count:
		var q := clip.rotation_track_interpolate(track, clip.length * k / float(count)).normalized()
		if start.dot(q) < 0.0:
			q = -q
		sum += Vector4(q.x,q.y,q.z,q.w)
	return Quaternion(sum.x,sum.y,sum.z,sum.w).normalized()

static func _walk(src: Animation, penguin: bool) -> Animation:
	var dst := src.duplicate() as Animation
	dst.loop_mode = Animation.LOOP_LINEAR
	var frames := maxi(12, ceili(src.length * FPS))
	for i in src.get_track_count():
		if src.track_get_type(i) != Animation.TYPE_ROTATION_3D:
			continue
		var name_ := str(src.track_get_path(i).get_concatenated_subnames())
		var arm := name_.begins_with("upperarm.")
		var elbow := name_.begins_with("forearm.")
		var tail := name_ == "tail" and not penguin
		if not arm and not elbow and not tail:
			continue
		var center := _cycle_center(src, i, frames)
		var first_key := Quaternion.IDENTITY
		while dst.track_get_key_count(i) > 0:
			dst.track_remove_key(i, 0)
		for frame in frames + 1:
			var phase := float(frame) / frames
			var t := phase * src.length
			var authored := src.rotation_track_interpolate(i, t).normalized()
			var q := authored
			if arm:
				# Walter carries short stiff flippers; a cat's arms can still
				# counterbalance the steps but shouldn't flick quite as far.
				q = center.slerp(authored, 0.56 if penguin else 0.74)
			elif elbow:
				# A small hinge movement, lagging shoulder motion. The tail
				# on both cat models uses the same deliberate counter-sway.
				var side := 1.0 if name_.ends_with(".L") else -1.0
				var lag := sin(phase * TAU - 0.50) * side
				q = (authored * Quaternion(Vector3.RIGHT, lag * deg_to_rad(2.6 if penguin else 5.0))).normalized()
			else:
				q = center.slerp(authored, 0.79)
			if frame == 0:
				first_key = q
			elif frame == frames:
				q = first_key
			dst.rotation_track_insert_key(i,t,q)
	return dst
