extends SceneTree
## Godot --headless --fixed-fps 60 --script tests/campfire_checkpoint_qa.gd
func _initialize() -> void: run.call_deferred()

func check(ok: bool, problem: String) -> bool:
	if not ok:
		push_error(problem)
		quit(1)
	return ok

func frames(count: int) -> void:
	for _i in count: await physics_frame

func approach(pet, fire, game_state, slot: int) -> bool:
	pet.global_position = fire.global_position + Vector3(0,.08,3.2)
	pet.forced = {"move":Vector3.ZERO}
	pet.velocity = Vector3.ZERO
	await frames(3)
	for _i in 120:
		if game_state.checkpoint_for(slot).is_equal_approx(fire.checkpoint_position()):
			pet.forced = {"move":Vector3.ZERO}
			return true
		var step: Vector3 = fire.global_position-pet.global_position
		pet.forced = {"move":step.slide(Vector3.UP).normalized()*.60}
		await physics_frame
	print("CHECKPOINT WALK NOT REGISTERED: P",slot," fire ",fire.global_position," final ",pet.global_position)
	return false

func run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget = true
	root.add_child(game)
	current_scene = game
	while game.pause == null or not game.is_processing(): await process_frame
	var g = root.get_node("Game")
	var fires: Array = game.level.campfires
	var original: Vector3 = fires[0].checkpoint_position()
	if not check(fires[0].lit and g.checkpoint == original, "Initial prelit campfire did not establish the spawn checkpoint"):
		return
	game.start(0,0)
	var first = game.player(1)
	var second = game.join(2,101)
	second.pet.global_position = Vector3(-12.0,.1,18.0)
	second.pet.forced = {"move":Vector3.ZERO}
	var events: Array = []
	g.seat_checkpoint_changed.connect(func(slot,at): events.append([slot,at]))
	if not check(await approach(first.pet,fires[2],g,1),"Stiffles did not register shelf campfire"):
		return
	if not check(g.checkpoint_for(2) == original,"P1 visit also changed P2 before P2 passes a fire"):
		return
	if not check(await approach(first.pet,fires[3],g,1) and fires[3].global_position.x < fires[2].global_position.x,"Moving to lower X failed to register"):
		return
	if not check(await approach(first.pet,fires[2],g,1),"Previously lit fire did not register on backtracking"):
		return
	var before: Vector3 = first.pet.global_position
	var host: Vector3 = g.checkpoint
	if not check(await approach(second.pet,fires[4],g,2),"Larry did not register a private checkpoint"):
		return
	if not check(g.checkpoint == host and first.pet.global_position.distance_to(before) < .65,"P2 visit changed P1 checkpoint or moved P1"):
		return
	if not check(first.map_notice.text == "Checkpoint updated" and second.map_notice.text == "Checkpoint updated","Owners had no checkpoint toast"):
		return
	first.pet.respawn()
	second.pet.respawn()
	if not check(first.pet.global_position.distance_to(fires[2].checkpoint_position()) < 2.1 and second.pet.global_position.distance_to(fires[4].checkpoint_position()) < 2.1,"Respawn did not respect each player's own fire"):
		return
	if not check(events.size()==4 and events[-1][0]==2,"Campfire events duplicated or assigned incorrect owner"):
		return
	var saves = load("res://scripts/save_game.gd")
	if not check(saves.save(game),"Could not write checkpoint to isolated QA save"):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string("user://save.json"))
	var saved := Vector3(data.checkpoint[0],data.checkpoint[1],data.checkpoint[2])
	if not check(saved.is_equal_approx(host),"Save no longer uses the last host campfire"):
		return
	g.checkpoint = original
	if not check(saves.load_into(game) and g.checkpoint.is_equal_approx(host),"Host campfire did not restore on loading existing save format"):
		return
	print("CAMPFIRE CHECKPOINT PASS: visited lower-X and already-lit fires; P1/P2 checkpoints and respawns independent; host save format preserved")
	game.queue_free()
	await process_frame
	quit()
