extends SceneTree
## Use a disposable XDG_DATA_HOME. Native monastery layout + split/mobile envelope.
func _initialize() -> void: run.call_deferred()

func frames(n: int) -> void:
	for _i in n: await process_frame

func require(ok: bool, message: String) -> bool:
	if not ok:
		push_error(message)
		quit(1)
	return ok

func run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget = true
	root.add_child(game)
	current_scene = game
	while game.pause == null or not game.is_processing():
		await process_frame
	game.start(1,0)
	await frames(24)
	var stage = game.level.high.towns.get_node_or_null("FrostbiteSnowballYard")
	if not require(stage and stage.ready_yard and stage.actors.size()==2 and stage.anims.size()==2,"Two penguins did not mount on the surveyed Frostbite shoulder"):
		return
	if not require(not stage.active and not stage.visible and stage.catches==0 and stage.find_children("*","CollisionObject3D",true,false).is_empty(),
			"Scenery active far away or it can block a player"):
		return
	var p1: CharacterBody3D = game.player(1).pet
	var p2: CharacterBody3D = game.player(2).pet
	var anchor: Vector3 = stage.to_global((stage.feet[0]+stage.feet[1])*.5)
	var a: Vector3 = stage.to_global(stage.feet[0])
	var b: Vector3 = stage.to_global(stage.feet[1])
	if not require(a.distance_to(b)>2.1 and a.distance_to(b)<3.7,"Unexpected staging geometry"):
		return
	# P1 stays at the town while only P2 sees the monastery yard.
	p2.global_position = anchor + Vector3(2.,.15,.7)
	p2.velocity = Vector3.ZERO
	p2.set("forced",{"move":Vector3.ZERO})
	await frames(22)
	if not require(stage.active and stage.visible and p1.global_position.distance_to(anchor) > 26.,
			"Nearby second seat failed to activate mobile-budget scenery"):
		return
	var observed := {}
	var highest := 0.
	for _i in 330:
		await process_frame
		observed[stage.thrower] = true
		highest = maxf(highest,stage.ball.global_position.y)
	if not require(stage.catches>=2 and observed.size()==2 and highest>anchor.y+1.0,
			"Ball did not visibly arc and trade hands both ways"):
		return
	p1.global_position = Vector3(-32,.5,32)
	p2.global_position = Vector3(-35,.5,34)
	await frames(20)
	var done: int = stage.catches
	var pose: float = stage.time
	await frames(40)
	if not require(not stage.active and not stage.visible and not stage.puff.emitting and done==stage.catches and pose==stage.time,
			"Offscreen mountain skit continued to animate or emit"):
		return
	print("FROSTBITE SNOW PLAY PASS: two grounded penguins at ",a," and ",b,"; ",done," alternating catches; ",highest-anchor.y," m visible arc; only nearby P2 activates; mobile distance freeze")
	game.queue_free()
	await process_frame
	quit()
