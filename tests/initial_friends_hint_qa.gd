extends SceneTree
## XDG_DATA_HOME=<test-temp> godot --headless --fixed-fps 60 --script tests/initial_friends_hint_qa.gd
func _initialize() -> void: run.call_deferred()

func check(ok: bool, message: String) -> bool:
	if not ok:
		push_error(message)
		quit(1)
	return ok

func make_game() -> Node:
	var game = load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget = true
	root.add_child(game)
	current_scene = game
	while game.pause == null or not game.is_processing():
		await process_frame
	return game

func run() -> void:
	var game = await make_game()
	if not check(not game.hint_label.visible,"Friends hint visible in the title"):
		return
	game.start(0,0)
	if not check(game.hint_label.visible and game.hint_label.text.contains("Friends:") and game.hint_label.text.contains("Hold Back"),"Initial bottom hints missing"):
		return
	if not check(game._initial_hint_left == 60.0,"A new session did not start at 60 seconds"):
		return
	await process_frame
	await process_frame
	if not check(game._initial_hint_left < 60.0 and game._initial_hint_left > 59.8,"Live game does not tick hint clock"):
		return
	game._tick_initial_hint(game._initial_hint_left - .025)
	if not check(game.hint_label.visible and absf(game._initial_hint_left-.025) < .0001,"Banner disappeared before 60 seconds"):
		return
	var seat = game.join(2,101)
	var left: float = game._initial_hint_left
	if not check(seat != null and left < .026 and game.hint_label.visible and not game.hint_label.text.contains("Y switch"),"Join reset the hint or failed to update its wording"):
		return
	await process_frame
	await process_frame
	await process_frame
	if not check(game._initial_hint_left == 0.0 and not game.hint_label.visible,"Banner still visible after 60s of gameplay"):
		return
	game._gone(seat)
	game.join(2,101)
	game.join(3,102)
	game._hint()
	if not check(not game.hint_label.visible and game._initial_hint_left == 0.0,"A join, leave, or refresh reopened the banner"):
		return
	print("INITIAL FRIENDS HINT PASS: title hidden, 60s gameplay cutoff, joins and leaves do not restart, fresh session shows again")
	game.queue_free()
	await process_frame
	quit()
