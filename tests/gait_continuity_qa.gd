extends SceneTree
## godot --headless -s tests/gait_continuity_qa.gd
const Finish := preload("res://scripts/visual/gait_continuity.gd")
const Walk := preload("res://scripts/character_walk.gd")
const Basic := preload("res://scripts/basic_motion.gd")
const Dog := preload("res://scripts/visual/frog_dog_gait.gd")
const Chef := preload("res://scripts/visual/chef_gait.gd")
var checks := 0
var failed := 0

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		push_error(label)


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	for key in Finish.JOINTS:
		probe(key, false)
	probe("cat_frantic", true)
	print("Gait continuity ", checks - failed, "/", checks)
	quit(1 if failed else 0)


func probe(key: String, playable_chef: bool) -> void:
	var scene := load("res://assets/models/folk/%s.glb" % key) as PackedScene
	var model := scene.instantiate()
	root.add_child(model)
	var sk := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var anim := model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	if key == "gomez": Dog.apply(anim, sk, key)
	Walk.apply(anim, key)
	if playable_chef: Chef.apply(anim)
	if key == "walter_playable":
		var library := anim.get_animation_library(&"").duplicate() as AnimationLibrary
		for name_ in ["walk", "run"]:
			library.remove_animation(name_)
			library.add_animation(name_, load("res://animations/walk/walter_playable_%s.res" % name_))
		anim.remove_animation_library(&"")
		anim.add_animation_library(&"", library)
	else:
		Basic.apply(anim, sk, key, "npc")
	var original := anim.get_animation_library(&"")
	var counts := {}
	for label in original.get_animation_list():
		counts[label] = original.get_animation(label).get_track_count()
	Finish.apply(anim, key)
	var after := anim.get_animation_library(&"")
	check(after != original, key + " installed")
	Finish.apply(anim, key)
	check(anim.get_animation_library(&"") == after, key + " idempotent")
	for label in counts:
		check(original.get_animation(label).get_track_count() == counts[label], key + " shared source")
		var clip := after.get_animation(label)
		check(clip.length == original.get_animation(label).length, key + " cadence")
		if label == &"walk" and key == "medusa":
			var moving := 0
			for i in range(counts[label], clip.get_track_count()):
				if not String(clip.track_get_path(i)).contains(":serpent"): continue
				var start := clip.rotation_track_interpolate(i, 0.)
				check(start.angle_to(clip.rotation_track_interpolate(i, clip.length)) < .002, "Crown seam")
				for frame in 12:
					if start.angle_to(clip.rotation_track_interpolate(i, clip.length * frame / 12.)) > .005:
						moving += 1
						break
			check(moving == 24, "Medusa root and tip pairs " + str(moving))
	for src in [&"idle", &"walk", &"run", &"act", &"fidget"]:
		for dst in [&"walk", &"run", &"idle", &"act", &"air"]:
			if src == dst or not anim.has_animation(src) or not anim.has_animation(dst): continue
			var expected := {}
			for phase in [.03, .23, .41, .59, .76, .93]:
				anim.stop()
				sk.reset_bone_poses()
				anim.play(src)
				anim.seek(phase * anim.current_animation_length, true)
				anim.play(dst, .14)
				for step in 12: anim.advance(1. / 60.)
				for i in sk.get_bone_count():
					var joint := String(sk.get_bone_name(i))
					if not Finish.JOINTS[key].has(joint) and not joint.to_lower().begins_with("serpent"): continue
					var pose := sk.get_bone_pose(i)
					if not expected.has(i): expected[i] = pose
					var target: Transform3D = expected[i]
					check(pose.is_finite() and pose.is_equal_approx(target), "%s %s %s -> %s" % [key, joint, src, dst])
	model.free()
