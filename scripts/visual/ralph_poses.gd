extends RefCounted
## What a Ralph can do besides standing about: sit with their feet over the edge, lie back in something soft or in a hammock, float on their
## back, fall over laughing, swim, climb out, fish, play the banjo. And give you the finger while they're at it.
## Worked out from the rig here rather than drawn by hand, and put into the model's own library, so they play like any other clip.
##
##   apply(anim, skeleton)       (frogs.gd does this)       then  n.hold("float", 3.0)
##
## A clip is a function of the time that says how far each bone is turned from how the model was made: degrees round x (tips it forward),
## y and z, as seen standing in front of it. "root" can have a second number: where it is. The model was made giving you the finger with its
## left (the arm without .R), so an arm at rest is one that's been turned DOWN.
## The seat of "perch", and the middle of whoever's lying down, is where the model's feet were.

const FPS := 15.0
const DOWN := Vector3(28, 20, 58)                  # the finger arm, put down by the side
## name: [how long, does it go round]. What comes after the _ is laid over what's before it.
const CLIPS := {"perch": [2.4, true], "perch_flip": [2.2, false], "perch_laugh": [2.4, true], "fish": [3.2, true], "loll": [3.6, true], "loll_flip": [2.2, false], "loll_laugh": [2.4, true], "strum": [3.3333, true],
	"float": [4.0, true], "float_flip": [2.4, false], "float_laugh": [2.4, true], "sling": [3.6, true], "sling_flip": [2.4, false], "sling_laugh": [2.4, true], "topple": [1.1, false], "swim": [1.1, true], "climb": [0.9, false]}


static func apply(anim: AnimationPlayer, skel: Skeleton3D) -> void:
	if anim == null or skel == null or skel.find_bone("gesture_finger.L") < 0 or not anim.has_animation_library(&""): return
	var lib := anim.get_animation_library(&"")
	if lib.has_animation(&"float"): return                                        # (every Ralph has the same one)
	var path := str(anim.get_node(anim.root_node).get_path_to(skel))
	for name in CLIPS: lib.add_animation(name, _bake(name, skel, path))


static func _bake(name: String, skel: Skeleton3D, path: String) -> Animation:
	var a := Animation.new(); var long: float = CLIPS[name][0]; var steps := roundi(long * FPS); a.length = long; a.loop_mode = Animation.LOOP_LINEAR if CLIPS[name][1] else Animation.LOOP_NONE; a.step = 1.0 / FPS; var tracks := {}
	for i in skel.get_bone_count(): var t := a.add_track(Animation.TYPE_ROTATION_3D); a.track_set_path(t, "%s:%s" % [path, skel.get_bone_name(i)]); tracks[i] = t
	var hip := skel.find_bone("root"); var move := a.add_track(Animation.TYPE_POSITION_3D); a.track_set_path(move, "%s:root" % path)
	for k in steps + 1:
		var t := minf(k / FPS, long); var pose := _pose(name.get_slice("_", 0), t, long); if "_" in name: _over(pose, name, t, long)
		for i in skel.get_bone_count():
			var turn: Variant = pose.get(skel.get_bone_name(i), Vector3.ZERO); var where := Vector3.ZERO
			if turn is Array: where = turn[1]; turn = turn[0]
			var rest := skel.get_bone_global_rest(i).basis.orthonormalized(); var by := Basis.from_euler(turn * PI / 180.0, EULER_ORDER_YXZ); a.rotation_track_insert_key(tracks[i], t, (skel.get_bone_rest(i).basis.orthonormalized() * (rest.inverse() * by * rest)).get_rotation_quaternion())
			if i == hip: a.position_track_insert_key(move, t, skel.get_bone_rest(i).origin + where)
	return a


## The finger, or a fit of the giggles, on top of whatever they were doing.
static func _over(p: Dictionary, name: String, t: float, long: float) -> void:
	var on := name.get_slice("_", 0); var lying := on in ["float", "sling"]; var w := TAU * t / long
	if name.ends_with("_flip"):
		var up := smoothstep(0.0, 0.18, t) * (1.0 - smoothstep(long - 0.3, long, t)); var jab := absf(sin(t * 11.0)) * up * (1.0 - smoothstep(1.0, 1.4, t))
		p["upperarm.L"] = (p["upperarm.L"] as Vector3).lerp(Vector3(-70 - 12 * jab, 0, 0) if lying else Vector3(-30 - 14 * jab, 0, -6) if on == "loll" else Vector3(-14 * jab, 0, -10 - 16 * jab), up); p["forearm.L"] = Vector3.ZERO; p["head"] = (p["head"] as Vector3) + Vector3(16 if lying else 6 if on == "loll" else -6, 0 if lying else -8, 0) * up
	else:
		var ha := sin(t * TAU * 5.0); p["jaw"] = Vector3(14 + 6 * ha, 0, 0); p["chest"] = Vector3(4 * ha, 0, 0)
		if lying: p["head"] = Vector3(22 + 6 * ha, 0, 5 * sin(w)); p["thigh.L"] = Vector3(-46 + 24 * sin(w * 4.0), 0, -14); p["thigh.R"] = Vector3(-46 - 24 * sin(w * 4.0), 0, 14); p["shin.L"] = Vector3(52, 0, 0); p["shin.R"] = Vector3(52, 0, 0); p["upperarm.L"] = Vector3(-50, 0, 40); p["upperarm.R"] = Vector3(-60, 0, 10)
		else: p["spine"] = (p["spine"] as Vector3) + Vector3(7 + 10 * sin(w) + 3 * ha, 0, 0); p["head"] = Vector3((-12 if on == "perch" else 8) + 5 * ha, 0, 6 * sin(w)); p["thigh.L"] = (p["thigh.L"] as Vector3) + Vector3(-6 + 6 * ha, 0, 0)


static func _pose(name: String, t: float, long: float) -> Dictionary:
	var w := TAU * t / long; var breath := sin(w); var p := {}
	match name:
		"perch", "fish":
			# On the edge of something. The feet swing, not together.
			p = {"root": [Vector3(-6, 0, 0), Vector3(0, -0.27, 0)], "thigh.L": Vector3(-78, 0, -8), "thigh.R": Vector3(-78, 0, 8), "shin.L": Vector3(62 + 12 * sin(w), 0, 0), "shin.R": Vector3(62 + 12 * sin(w + 2.4), 0, 0), "foot.L": Vector3(10 * sin(w + 0.6), 0, 0), "foot.R": Vector3(10 * sin(w + 3.0), 0, 0),
				"spine": Vector3(5 + 1.5 * breath, 0, 0), "head": Vector3(-2 + 1.5 * sin(w + 1.0), 6 * breath, 3 * breath), "upperarm.L": DOWN, "forearm.L": Vector3(0, 0, 8)}
			if name == "fish": p["spine"] = Vector3(14, 0, 0); p["upperarm.L"] = Vector3(10, 10, 22 + 3 * breath); p["upperarm.R"] = Vector3(-52 + 3 * breath, 0, -14); p["head"] = Vector3(8 + 2 * breath, 0, 0)
		"loll", "strum":
			# Sunk back into something soft, knees up.
			p = {"root": [Vector3(-34 + 1.2 * breath, 0, 0), Vector3(0, -0.20, 0.02)], "thigh.L": Vector3(-62 + 4 * breath, 0, -16), "thigh.R": Vector3(-56, 0, 20), "shin.L": Vector3(74, 0, 0), "shin.R": Vector3(64, 0, 0), "foot.L": Vector3(8, 0, 0), "foot.R": Vector3(8, 0, 0), "spine": Vector3(8, 0, 0), "chest": Vector3(6 - 1.5 * breath, 0, 0), "head": Vector3(12 + 2 * breath, 8 * sin(w), 5 * sin(w)), "upperarm.L": Vector3(-8, 10, 46 + 3 * breath), "forearm.L": Vector3(0, 0, 14)}
			if name == "strum": var beat := sin(w * 4.0); p["upperarm.L"] = Vector3(-18, 6, 14 + 2 * sin(w * 2.0)); p["upperarm.R"] = Vector3(-34 + 9 * beat, 0, -20); p["forearm.R"] = Vector3(14 * beat, 0, 0); p["head"] = Vector3(10 + 5 * absf(beat), 6 * sin(w), 8 * sin(w * 2.0)); p["shin.R"] = Vector3(64 - 10 * absf(beat), 0, 0); p["jaw"] = Vector3(4 + 4 * sin(w * 2.0), 0, 0)
		"float", "sling":
			# Flat on their back, belly up, arms out.
			p = {"root": [Vector3(-88 + 1.5 * breath, 0, 2.5 * breath), Vector3(0, 0.02 + 0.012 * breath, 0.46)], "thigh.L": Vector3(-10 + 5 * breath, 0, -20), "thigh.R": Vector3(-10 - 5 * breath, 0, 20), "shin.L": Vector3(14, 0, 0), "shin.R": Vector3(18, 0, 0),
				"foot.L": Vector3(34, 0, 0), "foot.R": Vector3(34, 0, 0), "upperarm.L": Vector3(0, 0, 34 + 5 * breath), "upperarm.R": Vector3(0, 0, 46 + 5 * breath), "forearm.R": Vector3(0, 0, 18), "head": Vector3(16 + 2 * breath, 5 * sin(w), 0), "chest": Vector3(-2 * breath, 0, 0)}
			if name == "sling": p["root"] = [Vector3(-80, 0, 6 * breath), Vector3(0, 0.18, 0.46)]; p["spine"] = Vector3(12, 0, 0); p["chest"] = Vector3(10, 0, 0); p["head"] = Vector3(22 + 2 * breath, 8, 4); p["thigh.L"] = Vector3(-30, 0, -8); p["thigh.R"] = Vector3(-24, 0, 6); p["shin.L"] = Vector3(46, 0, 0); p["upperarm.L"] = Vector3(-30, 0, 62); p["jaw"] = Vector3(5 + 5 * breath, 0, 0)
		"topple":
			# Over backwards, arms going round, laughing all the way down. (Whoever's moving them does the falling.)
			var over := smoothstep(0.10, 1.0, t / long); var ha := sin(t * TAU * 5.0); p = {"root": [Vector3(-88 * over, 0, 4 * sin(t * 9.0)), Vector3(0, 0.02 * over, 0.46 * over)], "thigh.L": Vector3(-70 * over, 0, -16 * over), "thigh.R": Vector3(-52 * over, 0, 16 * over), "shin.L": Vector3(40 * over, 0, 0), "shin.R": Vector3(66 * over, 0, 0), "upperarm.L": Vector3(-90 * sin(t * 12.0) * (1.0 - over), 0, -30 + 60 * over),
				"upperarm.R": Vector3(-90 * sin(t * 12.0 + 1.6), 0, 80), "head": Vector3(14 * over + 5 * ha, 0, 0), "jaw": Vector3(16 + 5 * ha, 0, 0)}
		"swim":
			# On their front, head up out of it: a frog kick, and a glide.
			var kick := pow(maxf(0.0, sin(w)), 0.7); var pull := sin(w); p = {"root": [Vector3(74 - 5 * pull, 0, 0), Vector3(0, 0.0 + 0.025 * pull, -0.50)], "thigh.L": Vector3(-74 * kick, 0, -30 * kick - 8), "thigh.R": Vector3(-74 * kick, 0, 30 * kick + 8), "shin.L": Vector3(96 * kick, 0, 0), "shin.R": Vector3(96 * kick, 0, 0), "foot.L": Vector3(40 - 60 * kick, 0, 0), "foot.R": Vector3(40 - 60 * kick, 0, 0),
				"upperarm.L": Vector3(-70 + 60 * kick, 0, 20 + 30 * kick), "upperarm.R": Vector3(-150 + 110 * kick, 0, 18 + 40 * kick), "head": Vector3(-52 + 5 * pull, 0, 0), "chest": Vector3(-10, 0, 0)}
		"climb":
			# Up over an edge on their belly, and onto their feet.
			var up := smoothstep(0.1, 1.0, t / long); p = {"root": [Vector3(70 * (1.0 - up), 0, 0), Vector3(0, 0.02, -0.5 * (1.0 - up))], "thigh.L": Vector3(-80 * sin(PI * up), 0, -14), "thigh.R": Vector3(-60 * sin(PI * minf(up * 1.3, 1.0)), 0, 14), "shin.L": Vector3(90 * sin(PI * up), 0, 0), "shin.R": Vector3(80 * sin(PI * minf(up * 1.3, 1.0)), 0, 0), "upperarm.L": Vector3(-60 * (1.0 - up), 0, 0) + DOWN * up, "upperarm.R": Vector3(-140 * (1.0 - up), 0, 10), "head": Vector3(-44 * (1.0 - up), 0, 0)}
	return p
