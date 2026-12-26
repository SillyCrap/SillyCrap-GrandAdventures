extends SceneTree
## Native speech entry and viewport behavior with the real project's recorded voice resources.
var checks := 0
var fails := 0
var beats := []
func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		push_error(message)

func run() -> void:
	var scene := Node3D.new()
	root.add_child(scene)
	current_scene = scene
	var cam := Camera3D.new()
	var other := Camera3D.new()
	var first_view := SubViewport.new()
	first_view.size = Vector2i(640,360)
	first_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var other_view := SubViewport.new()
	other_view.size = Vector2i(360,640)
	other_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	scene.add_child(first_view)
	scene.add_child(other_view)
	first_view.add_child(cam)
	other_view.add_child(other)
	cam.make_current()
	other.make_current()
	cam.add_to_group("player_cam")
	other.add_to_group("player_cam")
	cam.position = Vector3(0, 2, 4)
	other.position = Vector3(0, 2, 44)
	var layer = load("res://scripts/props/lantern_air.gd")
	cam.cull_mask = 1 | layer.private_layer("p1_")
	other.cull_mask = 1 | layer.private_layer("p2_")
	var source = load("res://scripts/speech.gd")
	var takes := [
		preload("res://assets/sfx/voices/carl_1.wav"),
		preload("res://assets/sfx/voices/ralph_1.wav"),
		preload("res://assets/sfx/voices/queenbee_1.wav"),
		preload("res://assets/sounds/stiffles_hello.wav"),
		preload("res://assets/sounds/larry_hello.wav"),
	]
	var lines := ["I love this.", "Uh oh, the pond!", "Thief!", "Whoa!", "Thank you."]
	var reactions := ["hearts", "sweat", "anger", "shock", "sparkle"]
	for i in takes.size():
		var speaker = source.new().setup(1.1, takes[i], 1.0)
		scene.add_child(speaker)
		var previous := beats.size()
		speaker.voice_beat.connect(func(seconds: float, single: bool): beats.append([seconds, single]))
		speaker.say(lines[i])
		speaker._process(.35)
		check(speaker.label.text == lines[i] and speaker.label.visible, "Readable text was lost")
		check(speaker.voice.stream == takes[i] and beats.size() == previous + 1 and beats.back()[1] and beats.back()[0] > 0.0, "Species resource did not emit exactly one nonverbal call")
		check(speaker.syllables == 0 and speaker.reaction_kind == reactions[i] and speaker.reaction.visible, "Animal reaction or one-shot voice failed")
		check(speaker.reaction.layers & cam.cull_mask != 0 and speaker.reaction.layers & other.cull_mask == 0, "Expression leaked to distant camera")
		speaker.say("Not another interruption!", false, "anger")
		check(beats.size() == previous + 1 and not speaker.reaction.visible, "Rapid interruption stacked calls or stale reactions")
		speaker._process(1.4)
		speaker.say("Let's go.", false, "sparkle")
		check(speaker.reaction_kind == "sparkle" and speaker.reaction.visible and beats.size() == previous + 2, "Authored emotional beat after cooldown failed")
		speaker._process(1.4)
		check(speaker.label.visible and not speaker.reaction.visible, "Reaction did not expire independently of text")
		speaker.queue_free()
	var silent = source.new().setup(1.0, null, 1.0)
	scene.add_child(silent)
	var n := beats.size()
	silent.voice_beat.connect(func(seconds: float, single: bool): beats.append([seconds, single]))
	silent.say("I am tired.")
	silent._process(.35)
	check(silent.label.visible and silent.reaction_kind == "zzz" and beats.size() == n, "Missing species recording should not synthesize speech")
	check(source.infer_reaction("I have a glove.") == "", "Neutral line or partial word falsely marked")
	var guide = load("res://scripts/narrator_daughter_speech.gd").new().setup(1.0, null, 1.0)
	scene.add_child(guide)
	guide.city_mask = 1 << 18
	cam.cull_mask |= guide.city_mask
	guide.say("Love this strange adventure!")
	guide._process(.35)
	check(not guide.animal_dialogue and guide.reaction == null and guide.label.layers == layer.private_layer("p1_") and guide.label.text == "Love this strange adventure!", "Narrator guide voice/text presentation changed")
	var far_speaker = source.new().setup(1.0, takes[0], 1.0)
	scene.add_child(far_speaker)
	far_speaker.position.z = 40
	far_speaker.say("Oh no!", false)
	far_speaker._process(.35)
	check(far_speaker.label.layers & other.cull_mask != 0 and far_speaker.label.layers & cam.cull_mask == 0, "Second seat dialogue not private")
	other.position.z = 100
	far_speaker._process(0.1)
	far_speaker._process(.2)
	check(not far_speaker.label.visible and not far_speaker.reaction.visible, "Far actor still visible with no local viewer")
	print("ANIMAL DIALOGUE QA ", checks-fails, "/", checks)
	scene.queue_free()
	await process_frame
	quit(0 if fails==0 else 1)
