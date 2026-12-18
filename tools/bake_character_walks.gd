extends SceneTree
## Rebuild the walk overrides from the imported rigs:
## godot --headless --path . --script res://tools/bake_character_walks.gd
## Only the walking tracks need these changes; no runtime joint filter.

const SOURCES := {
	"stiffles": "res://assets/models/stiffles.glb",
	"larry": "res://assets/models/larry.glb",
	"carl": "res://assets/models/folk/carl.glb",
	"casey": "res://assets/models/folk/casey.glb",
	"ratkid": "res://assets/models/folk/ratkid.glb",
}


func _initialize() -> void:
	_bake.call_deferred()


func _bake() -> void:
	for tag in SOURCES:
		var packed := load(SOURCES[tag]) as PackedScene
		if packed == null:
			push_error("Missing character rig: " + tag)
			quit(1)
			return
		var actor := packed.instantiate()
		var player := actor.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		var clip := _prepare(player.get_animation(&"walk"))
		actor.free()
		var target := "res://animations/walk/%s.res" % tag
		if clip == null or ResourceSaver.save(clip, target, ResourceSaver.FLAG_COMPRESS) != OK:
			push_error("Walk bake failed: " + tag)
			quit(1)
			return
		print("Baked ", target)
	quit()


static func _prepare(src: Animation) -> Animation:
	if src.length < 0.2:
		return null
	var dst: Animation
	var samples := maxi(12, ceili(src.length * 36.0))
	var step := src.length / samples
	for track in src.get_track_count():
		if src.track_get_type(track) != Animation.TYPE_ROTATION_3D or src.track_get_key_count(track) < 3:
			continue
		var bone := str(src.track_get_path(track).get_concatenated_subnames()).to_lower()
		var limb := bone.contains("lower") or bone.contains("hoof") or bone.begins_with("shin.") \
			or bone.begins_with("foot.") or bone.begins_with("thigh.")
		var keys: Array[Quaternion] = []
		var first := src.rotation_track_interpolate(track, 0.0).normalized()
		var last := src.rotation_track_interpolate(track, src.length).normalized()
		var seam := rad_to_deg(first.angle_to(last))
		var mid := last.slerp(first, 0.5)
		var peak := 0.0
		for i in samples + 1:
			var t := float(i) / samples
			var q := src.rotation_track_interpolate(track, minf(src.length, t * src.length)).normalized()
			if seam > 4.0:
				# Taper the first and last poses into a common boundary.
				# The middle of the swing/stagger remains authored.
				var blend := (1.0 - smoothstep(0.0, 0.24, minf(t, 1.0-t)))
				q = q.slerp(mid, blend)
			if i > 0:
				peak = maxf(peak, rad_to_deg(keys[i-1].angle_to(q)) / step)
			keys.append(q)
		if seam <= 4.0 and (not limb or peak < 255.0):
			continue
		if dst == null:
			dst = src.duplicate() as Animation
			dst.loop_mode = Animation.LOOP_LINEAR
		while dst.track_get_key_count(track) > 0:
			dst.track_remove_key(track, 0)
		var prev := keys
		# Lower high-speed knee/hoof snaps without overwriting the planted
		# parts of the gait or flattening slower, character-specific bends.
		if limb and peak >= 255.0:
			var mix := lerpf(0.24,0.62,smoothstep(255.0,750.0,peak))
			for pass_i in 2:
				var next: Array[Quaternion] = []
				for i in samples:
					var a := prev[posmod(i-1, samples)]
					var b := prev[i]
					var c := prev[(i+1) % samples]
					var rate := maxf(a.angle_to(b),b.angle_to(c))
					var w := mix * smoothstep(120.0, 390.0, rad_to_deg(rate) / step)
					next.append(b.slerp(a.slerp(c, 0.5), w))
				next.append(next[0])
				prev = next
		for i in samples+1:
			dst.rotation_track_insert_key(track, step*i, prev[i])
	return dst
