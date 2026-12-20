extends SceneTree
## Run with a fresh, disposable XDG_DATA_HOME. Never uses an existing save.

func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var save = load("res://scripts/save_game.gd")
	if OS.get_environment("GRAND_ADVENTURE_TEST_SAVE") != "isolated" or save.exists():
		push_error("Refusing to use a non-isolated adventure save")
		quit(2)
		return
	var game = load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget = true
	root.add_child(game)
	current_scene = game
	var autoload = root.get_node("Game")
	game.start(1, -1)
	await process_frame
	var p1 = game.player(1).pet
	var p2 = game.player(2).pet
	assert(p1 != p2 and not p1.frozen and not p2.frozen)
	game.win()
	assert(not game.story.beaten and not game._bear_victory_screen and not save.exists())
	assert(game.win_label.text.contains("climb again"))
	for p in game.all_pets():
		p.frozen = false
		p.celebrating = false
	game.win_box.visible = false
	game.state = game.State.PLAYING
	# A legacy save with the whole map still must not count as the true ending.
	var legacy := {"version": 1, "story_map_scraps": 7, "honey": 8, "gold": 13}
	for pot in get_nodes_in_group("honey"):
		if not legacy.has("honey_left"):
			legacy["honey_left"] = []
		legacy["honey_left"].append([pot.global_position.x,pot.global_position.z])
	var f := FileAccess.open(save.SAVE,FileAccess.WRITE)
	f.store_string(JSON.stringify(legacy))
	f.close()
	assert(save.load_into(game) and game.story.has_map() and not game.story.beaten)
	assert(game.story.at_summit() and game.story.fight)
	for k in game.story.BEAR_HUNGER:
		game.story.fed_t = 0.0
		assert(game.story.bonk(p1))
	assert(game.story.beaten and game._bear_victory_screen and p1.frozen and p2.frozen)
	assert(game.win_label.text.contains("save and keep exploring"))
	var poses := [p1.global_position, p2.global_position]
	# Use the same input action as the phone and the owning P1 controller.
	Input.action_press("p1_jump")
	game._process(0.0)
	Input.action_release("p1_jump")
	assert(game.is_playing() and not game.win_box.visible and not game._bear_victory_screen)
	assert(not p1.frozen and not p2.frozen and not p1.celebrating and not p2.celebrating)
	assert(p1.global_position == poses[0] and p2.global_position == poses[1])
	assert(game.player(1).pet == p1 and game.player(2).pet == p2)
	game._check_summit()
	assert(game.is_playing())
	var saved = JSON.parse_string(FileAccess.get_file_as_string(save.SAVE))
	assert(saved.bear_ending_completed == true and saved.honey == 3 and saved.gold == 13)
	# Reload the actual data, without replaying the victory screen.
	game.story.restore_bear_ending(false)
	assert(save.load_into(game))
	assert(game.story.beaten and not game.story.at_summit() and not game.story.fight)
	assert(game.story.bear.state == "sleep" and game.is_playing() and not game.win_box.visible)
	# Guest continuation must not write to the host's local adventure file.
	var before := FileAccess.get_file_as_string(save.SAVE)
	game.guest = true
	autoload.honey = 100
	game.bear_beaten()
	game._continue_after_bear()
	assert(FileAccess.get_file_as_string(save.SAVE) == before)
	game.guest = false
	game.story.reset()
	save.wipe()
	assert(not save.exists() and not game.story.beaten)
	print("BEAR ENDING PASS: photo and legacy save stay locked; five feeds; two live seats continue in place; save restores sleep without replay; guest leaves save untouched; new game clears flag")
	game.queue_free()
	await process_frame
	quit()
