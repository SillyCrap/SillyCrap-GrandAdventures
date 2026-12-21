extends SceneTree
## XDG_DATA_HOME=$(mktemp -d -t named-save-qa.XXXXXX) godot --headless \
##   --path . --script res://tests/named_saves_qa.gd
## Re-run with the same test profile and `-- --reopen` to check disk recovery
## in an independent Godot process.
const FIRST_CHECK := Vector3(4.0, 1.2, 2.0)
const FIFTH_CHECK := Vector3(-65.1, 10.0, -95.0)

func _initialize() -> void:
	run.call_deferred()


func check(condition: bool, why: String) -> bool:
	if not condition:
		push_error(why)
		quit(1)
	return condition


func run() -> void:
	var saves = load("res://scripts/save_game.gd")
	if not check(OS.get_user_data_dir().contains("named-save-qa."),
			"Use a named-save-qa.XXXXXX XDG_DATA_HOME (this test writes saves)."):
		return
	if "--reopen" in OS.get_cmdline_user_args():
		await reopen(saves)
		return
	if not check(saves.list_slots().is_empty(), "Use a fresh profile or pass --reopen."):
		return
	var f := FileAccess.open(saves.SAVE, FileAccess.WRITE)
	f.store_string('{"version":1,"honey":3,"gold":5,"checkpoint":[2,0,1]}')
	f.close()
	var legacy_bytes := FileAccess.get_file_as_bytes(saves.SAVE)
	var old: Array[Dictionary] = saves.list_slots()
	if not check(old.size() == 1 and old[0].id == "legacy" and old[0].has_save, "Legacy does not appear as a loadable adventure."):
		return
	if not check(saves.create_slot("   ").has("error") and saves.create_slot("bad\nname").has("error")
			and saves.create_slot("x".repeat(33)).has("error") and saves.create_slot("lEgAcY").has("error"),
			"Invalid, overlong or reserved names were accepted."):
		return
	var a: Dictionary = saves.create_slot("  First Trail  ")
	var b: Dictionary = saves.create_slot("Snow / Honey")
	if not check(a.has("id") and b.has("id") and a.name == "First Trail" and a.id != b.id and saves.active_slot() == "legacy"
			and saves.create_slot("FIRST TRAIL").has("error") and not saves.activate_slot("../save"),
			"Creation did not validate duplicate names, preserve selection, or reject an invalid ID."):
		return
	var slots: Array[Dictionary] = saves.list_slots()
	if not check(slots.size() == 3 and slots[1].name == "First Trail" and not slots[1].has_save
			and slots[2].name == "Snow / Honey" and not slots[2].has_save, "Empty named saves are missing."):
		return

	# Initialize the real game, then exercise regular save/load endpoints and
	# the existing five-seat checkpoint state rather than simulating payloads.
	var game = load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget = true
	root.add_child(game)
	current_scene = game
	while game.pause == null or not game.is_processing():
		await process_frame
	var g := root.get_node("Game")
	if not check(saves.load_into(game) and g.gold == 5 and g.honey == 3, "Legacy save did not load."):
		return
	if not check(saves.activate_slot(a.id) and not saves.exists() and not saves.load_into(game), "Blank First Trail loaded unrelated progress."):
		return

	g.gold = 17
	g.honey = 23
	g.restore_checkpoints([FIRST_CHECK.x,FIRST_CHECK.y,FIRST_CHECK.z],{"5":[FIFTH_CHECK.x,FIFTH_CHECK.y,FIFTH_CHECK.z]})
	if not check(saves.save(game) and saves.exists() and saves.save(game), "First Trail could not save and atomically replace its contents."):
		return

	if not check(saves.activate_slot(b.id) and not saves.exists(), "Snow / Honey inherited First Trail's save."):
		return
	g.gold = 37
	g.honey = 41
	g.restore_checkpoints(null,{})
	if not check(saves.save(game), "Snow / Honey could not save."):
		return
	var extra_path := "user://test-custom.json"
	g.gold = 43
	if not check(saves.save(game, extra_path) and saves.load_into(game,extra_path) and g.gold == 43, "Explicit paths were not retained."):
		return

	var renamed: Dictionary = saves.rename_slot(a.id,"Lantern Tour")
	if not check(renamed.get("id") == a.id and renamed.get("name") == "Lantern Tour"
			and saves.rename_slot(b.id,"LANTERN TOUR").has("error") and saves.rename_slot("legacy","other").has("error"),
			"Rename changed a save ID, allowed a duplicate, or renamed Legacy."):
		return
	if not check(saves.activate_slot(a.id) and saves.load_into(game) and g.gold == 17 and g.honey == 23
			and g.checkpoint_for(1).is_equal_approx(FIRST_CHECK) and g.checkpoint_for(5).is_equal_approx(FIFTH_CHECK),
			"Renamed slot failed to reload its original values or seat checkpoints."):
		return

	# A failed replacement cannot erase the last committed save.
	var b_path: String = saves.SLOT_DIR.path_join(b.id+".json")
	if not check(DirAccess.make_dir_absolute(ProjectSettings.globalize_path(b_path+".tmp")) == OK, "Could not simulate a blocked temp write."):
		return
	g.gold = 999
	if not check(saves.activate_slot(b.id) and not saves.save(game) and saves.load_into(game)
			and g.gold == 37 and g.honey == 41, "Failed save changed the previous contents."):
		return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(b_path+".tmp"))

	if not check(saves.wipe() and not saves.exists()
			and saves.activate_slot(a.id) and saves.load_into(game) and g.gold == 17
			and FileAccess.get_file_as_bytes(saves.SAVE) == legacy_bytes, "Reset touched other profiles or Legacy."):
		return
	var reopened: Array[Dictionary] = saves.list_slots()
	if not check(reopened.size() == 3 and reopened[1].name == "Lantern Tour" and reopened[1].has_save
			and reopened[2].name == "Snow / Honey" and not reopened[2].has_save, "Reset dropped the slot's reusable name."):
		return
	print("NAMED SAVE QA PASS: legacy, isolated slots, stable rename, five-seat checkpoints, blocked write, active-slot reset")
	game.queue_free()
	await process_frame
	quit()


func reopen(saves) -> void:
	var slots: Array[Dictionary] = saves.list_slots()
	if not check(saves.active_slot() == "legacy" and slots.size() == 3
			and slots[0].name == "Legacy Adventure" and slots[0].has_save
			and slots[1].name == "Lantern Tour" and slots[1].has_save
			and slots[2].name == "Snow / Honey" and not slots[2].has_save,
			"Reloaded process did not enumerate both saved and empty named adventures."):
		return
	if not check(saves.activate_slot(slots[1].id), "Named save could not be selected in a new process."):
		return
	var game = load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget = true
	root.add_child(game)
	current_scene = game
	while game.pause == null or not game.is_processing():
		await process_frame
	var g := root.get_node("Game")
	if not check(saves.load_into(game) and g.gold == 17 and g.honey == 23
			and g.checkpoint_for(5).is_equal_approx(FIFTH_CHECK), "Selected save did not restore in a new process."):
		return
	print("NAMED SAVE REOPEN QA PASS: legacy and named slots survive an independent process")
	game.queue_free()
	await process_frame
	quit()
