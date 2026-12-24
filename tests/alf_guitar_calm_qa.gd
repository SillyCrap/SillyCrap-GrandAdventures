extends SceneTree
## Headless Main fixture, ordinary backing script and player-owned Alf coexist.

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, why: String) -> bool:
	if not ok:
		push_error(why)
		quit(1)
	return ok

func run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget = true
	root.add_child(game)
	current_scene = game
	while game.pause == null or not game.is_processing():
		await process_frame
	game.start(0, 9)
	game.join(2, 10)
	seed(19)
	var folk = game.folk
	var alf = folk.by_name["Alf"]
	var ralph = folk.by_name["Ralph"]
	var cheeks = folk.by_name["Cheeks"]
	var walter = folk.by_name["Walter"]
	var p1 = game.player(1).pet
	var p2 = game.player(2).pet
	for n in 6: await physics_frame
	p2.global_position = Vector3(4.0,0.10,37.6)
	p2.velocity = Vector3.ZERO
	p2.set("forced",{"move":Vector3.ZERO})
	ralph.global_position = Vector3(4.0,0.15,38.9)
	cheeks.global_position = Vector3(6.0,0.15,37.0)
	ralph.extra["mischief_until"] = ralph.clock+100.0
	ralph.extra["grudge"] = p2
	ralph.extra["grudge_until"] = ralph.clock+100.0
	cheeks.victim = p2
	cheeks.extra["mischief_until"] = cheeks.clock+100.0
	walter.extra["grudge"] = p1
	walter.extra["grudge_until"] = walter.clock+100.0
	for n in 5: await physics_frame
	if not check(ralph.state=="fight","The real NPC grudge did not become a fight"):
		return
	var account := root.get_node("Game")
	account.add_gold(3, 2)                                      # (his own purse: it's P2 who's buying)
	var before_gold: int = account.gold
	if not check(folk.sell_as(alf,"song",p2) and account.gold == before_gold-1,"Alf's actual song sale didn't take one gold"):
		return
	for n in 24: await physics_frame
	if not check(alf.state=="play" and folk.guitar_player==alf and ralph.state=="listen" and
			not ralph.extra.has("grudge") and cheeks.state=="listen" and cheeks.victim==null and
			not cheeks.mischief() and walter.extra.get("grudge")==p1, "The old shop overwrite/nearby grudge regression still occurs"):
		return
	for n in 850: await physics_frame
	if not check(alf.state=="idle" and folk.guitar_player==null and not ralph.extra.has("grudge"),
		"Market routine failed to resume after the temporary song"):
		return
	alf.routine_i=1
	alf.extra.erase("at_stop")
	alf.global_position=alf.routine[1][0]+Vector3.UP*0.12         # (wherever his pitch is in today's town)
	alf.velocity=Vector3.ZERO
	for n in 24: await physics_frame
	if not check(alf.state=="play" and folk.guitar_player==alf and not alf.extra.get("guitar_override",false),
		"Normal scheduled busking lost its guitar trigger"):
		return
	print("ALF REAL FIGHT PASS: real paid song and scheduled busking; nearby retaliation halted; far NPC unaffected; market routine returned")
	game.queue_free()
	await process_frame
	quit()
