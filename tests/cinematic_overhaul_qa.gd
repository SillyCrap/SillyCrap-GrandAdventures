extends SceneTree
## Headless checks for cinematic lines, attract clip list, and unchanged bounce.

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
	var lines = load("res://scripts/story/cinematic_lines.gd")
	expect(lines.text_for("start").contains("Larry"), "existing narrator start line is available")
	expect(lines.has_recording("start"), "existing narrator start recording is present")
	expect(lines.has_recording("storm1") and lines.has_recording("fire1") and lines.has_recording("map1"), "storm, campfire, and map recordings exist")
	expect(lines.has_recording("dolphin") and lines.has_recording("badjui"), "dolphin and bad jui jui recordings exist")
	expect(lines.text_for("cine_attract_toll").contains("six gold"), "toll attract subtitle names the fare")
	expect(lines.text_for("cine_attract_stomp").contains("head"), "stomp attract subtitle teases the head bounce")
	expect(lines.missing_recordings().is_empty(), "new cinematic narrator lines have recordings")
	var reel = load("res://scripts/story/attract_reel.gd")
	expect(reel.CLIPS.has("toll") and reel.CLIPS.has("jui") and reel.CLIPS.has("stomp"), "attract reel includes toll, jui jui, and head-stomp clips")
	var pet_src := FileAccess.get_file_as_string("res://scripts/pet.gd")
	expect(not pet_src.contains("_head_bounce_gag"), "normal play bounce behavior is unchanged")
	expect(pet_src.contains("velocity.y = _bounce_launch_base * 1.45"), "original bounce launch remains")
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	expect(main_src.contains("video_intro.gd") and not main_src.contains("grand_intro.gd"), "startup opening waits for the owner's trailer film")
	expect(ResourceLoader.exists("res://assets/video/opening.ogv"), "the short opening trailer is the opening asset")
	expect(not FileAccess.file_exists("res://assets/video/opening_cues.json"), "the short trailer has no narration cues")
	print("CINEMATIC QA ", passed, " passed / ", failed, " failed")
	quit(0 if failed == 0 else 1)
