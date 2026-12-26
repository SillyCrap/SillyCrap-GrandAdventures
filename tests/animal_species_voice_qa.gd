extends SceneTree
## Run in assembled project after importing the two public-domain WAV assets.
var checks := 0
var fails := 0
func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		push_error(message)

func is_cat(call: AudioStream) -> bool:
	return call != null and call.resource_path in ["res://assets/sfx/species/cat_chirp.wav", "res://assets/sfx/species/cat_chirp_b.wav", "res://assets/sfx/species/cat_snore.wav"]
func is_legacy_cat(call: AudioStream) -> bool:
	return call != null and call.resource_path in ["res://assets/sfx/voices/cat_1.wav", "res://assets/sfx/voices/cat_2.wav"]

func run() -> void:
	var chars = load("res://scripts/characters.gd")
	var npc = load("res://scripts/npc.gd")
	var pet = load("res://scripts/pet.gd")
	var folk = load("res://scripts/folk.gd")
	var scene := Node3D.new()
	root.add_child(scene)
	current_scene = scene
	for i in range(5):
		check(is_legacy_cat(folk.voice("cat")), "Original licensed cat call not preserved")
	check(chars.species_voice("goat", "ram") == "goat", "Goat remapping failed")
	check(chars.species_voice("belton", "belton") == "bull", "Bull remapping failed")
	check(chars.species_voice("yak","ram").is_empty(),"Unrecorded yak gets no unrelated animal sound")
	check(chars.species_voice("badger","rat")=="badger","Badger actual source not mapped")
	check(chars.species_voice("alf","rat")=="alpaca","Alpaca actual source not mapped")
	check(chars.species_voice("llama","rat")=="llama","Llama actual source not mapped")
	check(chars.species_voice("rat", "rat") == "rat", "Rat voice wrongly replaced")
	check(chars.species_voice("medusa", "medusa") == "medusa", "Supernatural voice was remapped")
	var pairs := [["cat_frantic", "rat"], ["cat_honey", "gomez"], ["cat_frantic", "cat"]]
	for i in pairs.size():
		# Test exact NPC construction and say path. Streamed representation is
		# kept lazy; the logical actor mounts no heavy geometry in this audio QA.
		var speaker = npc.new().setup({"name":"QA Cat %d" % i, "role":"keeper", "model":pairs[i][0], "height":.95, "at":Vector3.ZERO, "voice":pairs[i][1], "stream_visual":true},null)
		speaker.stream_visual = false
		speaker.process_mode = Node.PROCESS_MODE_DISABLED
		scene.add_child(speaker)
		check(speaker.voice_name == "cat" and is_cat(speaker.voice), "NPC setup accepted incorrect authored species")
		speaker.say("Whoa! A fish.")
		check(is_cat(speaker.speech.voice.stream) and speaker.speech.syllables == 0 and speaker.speech.label.text == "Whoa! A fish.", "Actual NPC say() missed the meow")
		speaker.queue_free()
	var chef_def: Dictionary = chars.named("Chef Whiskers")
	check(chef_def.get("voice") == "cat", "Playable Chef definition was not corrected")
	var chef = pet.new()
	chef.setup(chef_def, "p1_")
	chef.process_mode = Node.PROCESS_MODE_DISABLED
	scene.add_child(chef)
	check(chef.folk_voice == "cat" and chef.speech != null and chef.speech.species_bank == "cat" and chef.speech.streams.is_empty(), "Playable Chef did not load both takes")
	chef.speech.say("Found it!")
	check(is_cat(chef.speech.voice.stream) and chef.speech.syllables == 0, "Playable Chef speech missed actual meow")
	check(chef.speech.reaction_kind == "sparkle", "Playable Chef reaction regressed")
	print("ANIMAL SPECIES VOICE QA ", checks-fails, "/", checks)
	scene.queue_free()
	await process_frame
	quit(0 if fails==0 else 1)
