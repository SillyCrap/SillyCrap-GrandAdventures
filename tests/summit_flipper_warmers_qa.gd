extends "res://tests/summit_ferry_qa.gd"
## Real camp checkpoint, terrain and controller seats. Disposable XDG_DATA_HOME.
func require(ok: bool, problem: String) -> bool:
	if not ok:
		push_error(problem)
		quit(1)
	return ok

func frames(n: int) -> void:
	for _i in n: await process_frame

func run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget = true
	root.add_child(game)
	current_scene = game
	while game.pause == null or not game.is_processing():
		await process_frame
	game.start(1,0)
	for id in game.story.checkpoint_bear.required_ids(): game.story.checkpoint_bear.receipts[id] = true      # (or the Bear drops in at a new fire, and it's lit once he's had his match)
	await frames(24)
	var fire = game.level.get_node_or_null("SummitCampFire")
	var stage = fire.get_node_or_null("SummitFlipperWarmers") if fire else null
	if not require(stage and stage.ready_pair and stage.warmers.is_empty() and not stage.active and not fire.lit,
			"Camp shoulder not fitted, or distant scene spawned/changed fire"):
		return
	var g = root.get_node("Game")
	var p1: Vector3 = g.checkpoint
	var p2: CharacterBody3D = game.player(2).pet
	place(p2,Vector3(4.0,13.12,-171.0)) # normal landing's exit line
	await frames(24)
	if not require(stage.active and stage.warmers.size()==2 and stage.clips.size()==2 and not fire.lit and not "crouch" in stage.names,
			"Nearby P2 should wake both animated penguins without igniting the fire"):
		return
	if not require(stage.find_children("*","CollisionObject3D",true,false).is_empty(),
			"Scenic penguins should not block the path"):
		return
	for point: Vector2 in [Vector2(1.31,-180.0),Vector2(1.31,-184.0),Vector2(.79,-188.0)]:
		if not await walk(p2,point,"SUMMIT WARMERS"):
			quit(2)
			return
	if not require(fire.lit and g.checkpoint_for(2) == fire.checkpoint_position() and g.checkpoint == p1,
			"Normal foot traffic no longer lights only its own campfire checkpoint"):
		return
	var seen := {}
	for _i in 400:
		await process_frame
		for key: String in stage.names:
			seen[key] = true
	if not require(seen.has("crouch") and seen.has("brush") and seen.has("idle"),
			"Existing native warm, idle, and shake animations didn't run"):
		return
	place(p2,Vector3(-14,.20,20))
	await frames(22)
	var stopped: float = stage.clock
	await frames(34)
	if not require(not stage.active and not stage.visible and stage.clock==stopped and fire.lit,
			"Distant scenery did not sleep, or sleeping extinguished the campfire"):
		return
	print("SUMMIT WARMERS PASS: original landing walk, P2-only checkpoint, two existing rigs crouch/brush, props dormant beyond ",stage.distance_limit,"m")
	game.queue_free()
	await process_frame
	quit()
