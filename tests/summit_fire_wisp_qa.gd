extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	game.set("force_mobile_budget",true)
	root.add_child(game)
	current_scene=game
	while game.pause==null or not game.is_processing(): await process_frame
	game.start(0,0)
	for id in game.story.checkpoint_bear.required_ids(): game.story.checkpoint_bear.receipts[id] = true      # (or the Bear drops in at a new fire, and it's lit once he's had his match)
	for i in 10: await physics_frame
	if not game.player(2): game.join(2,101)
	for i in 5: await physics_frame
	var level: Node3D=game.get("level")
	var fires:=["SummitCampFire","LanternPassFire"]
	var summit = level.get_node_or_null(fires[0])
	var lantern = level.get_node_or_null(fires[1])
	if summit==null or lantern==null or summit.lit or lantern.lit:
		printerr("Invalid native starting state");quit(1);return
	var p2=game.player(2).pet
	p2.revive(summit.position+Vector3(0.12,0.3,-5.0))                    # (put down beside it, it has to be walked up to: a fire's only yours if you came to it)
	for i in 30: await physics_frame
	p2.forced={"move":Vector3(0,0,0.8)}
	for i in 240:
		await physics_frame
		if summit.lit: break
	p2.forced={"move":Vector3.ZERO}
	for i in 48: await physics_frame
	if not summit.lit or not summit.is_processing() or summit.light.light_energy<=0.0:      # (the wisp this was named for went when the fires became tea braziers, Dec 20)
		printerr("P2 walked up to the camp's fire and it didn't light");quit(2);return
	var saved: Vector3 = root.get_node("Game").checkpoint_for(2)
	if saved.distance_to(summit.checkpoint_position())>.05:
		printerr("Real checkpoint entry failed ",saved);quit(3);return
	if lantern.lit:
		printerr("Another fire lit along with it");quit(4);return
	print("SUMMIT FIRE PASS: P2 walked up to it, it lit, the checkpoint is saved for them, and no other fire with it")
	quit(0)
