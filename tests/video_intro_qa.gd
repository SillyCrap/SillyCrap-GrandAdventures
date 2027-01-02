extends SceneTree
## Headless checks for the generic opening film, cue subtitles, and club screen.

var failed := 0
var passed := 0

func _initialize() -> void:
	run.call_deferred()

func expect(ok: bool, label: String) -> void:
	if ok:
		passed += 1
		print("PASS ", label)
	else:
		failed += 1
		push_error("FAIL " + label)

func run() -> void:
	var cues = load("res://scripts/story/video_cues.gd")
	var sample := "user://video_intro_cues_qa.json"
	var file := FileAccess.open(sample, FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"lines": [
			{"start": 0.4, "end": 2.0, "text": "Two small shapes stood on the ridge."},
			{"start": 2.2, "end": 4.0, "text": "Stiffles and Larry.", "speaker": "Narrator"},
		]
	}))
	file.close()
	var loaded: Array = cues.load_cues(sample)
	expect(loaded.size() == 2, "cues_v2 lines parse")
	expect(String(cues.cue_at(loaded, 1.0).get("text", "")).contains("ridge"), "cue active inside its window")
	expect(cues.cue_at(loaded, 2.1).is_empty(), "gap between cues stays blank")
	expect(String(cues.cue_at(loaded, 3.0).get("speaker", "")) == "Narrator", "optional speaker is kept")
	expect(cues.load_cues("user://missing_opening_cues.json").is_empty(), "missing cues file yields no subtitles")
	var simple := "user://video_intro_simple_cues.json"
	var simple_file := FileAccess.open(simple, FileAccess.WRITE)
	simple_file.store_string(JSON.stringify({"cues": [{"start": 0.0, "end": 1.5, "text": "Trailer sting."}]}))
	simple_file.close()
	expect(cues.load_cues(simple).size() == 1, "simple cues array parses")

	var intro = load("res://scripts/story/video_intro.gd")
	expect(intro.available(), "owner trailer is the opening film")
	expect(ResourceLoader.exists("res://assets/video/opening.ogv"), "1080p opening trailer is present")
	expect(ResourceLoader.exists("res://assets/video/opening_720.ogv"), "720p opening trailer is present")
	expect(not FileAccess.file_exists("res://assets/video/opening_cues.json"), "trailer has no narration cue sheet")
	var full := load("res://assets/video/opening.ogv") as VideoStream
	var light := load("res://assets/video/opening_720.ogv") as VideoStream
	expect(full != null and light != null, "both trailer streams import")
	var player_src := FileAccess.get_file_as_string("res://scripts/story/video_intro.gd")
	expect(player_src.contains("volume_db = -1.0"), "trailer playback is leveled to the loading film")
	expect(player_src.contains("create_timer(0.35)"), "natural end holds the final title and chord")
	expect(ResourceLoader.exists("res://assets/video/intro.ogv"), "original illustrated intro remains for the club screen")
	expect(ResourceLoader.exists("res://assets/video/intro_screen.ogg"), "club screen has a separate quiet audio clip")

	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	expect(main_src.contains("video_intro.gd"), "startup opening uses the generic film player")
	var staged_reveal := main_src.get_slice("func _reveal_staged_title", 1).get_slice("func _physical_stream_refused", 0)
	expect(staged_reveal.contains("await _play_grand_intro()"), "staged title plays the trailer before showing the menu")
	expect(not main_src.contains("grand_intro.gd"), "in-engine ridge cinematic is retired from the startup path")
	expect(main_src.contains("claim_opening_voice"), "game narrator is held silent over the baked film")

	var club_src := FileAccess.get_file_as_string("res://scripts/boots_pants_club.gd")
	expect(club_src.contains("boots_pants_screen.gd"), "club builds the big screen")
	var screen = load("res://scripts/boots_pants_screen.gd").new()
	root.add_child(screen)
	screen.build()
	expect(screen.get_node_or_null("ClubScreenPicture") != null, "club screen has a picture mesh")
	expect(screen.get_node_or_null("ClubScreenAudio") is AudioStreamPlayer3D, "club screen audio is positional")
	expect(screen.playing == false, "club screen stays idle until a player is nearby")
	screen.force_active = true
	screen._set_active(true)
	expect(screen.playing, "club screen can wake for playback")
	screen.queue_free()

	var pet_src := FileAccess.get_file_as_string("res://scripts/pet.gd")
	expect(pet_src.contains("velocity.y = _bounce_launch_base * 1.45"), "original bounce launch remains")
	print("VIDEO INTRO QA ", passed, " passed / ", failed, " failed")
	quit(0 if failed == 0 else 1)
