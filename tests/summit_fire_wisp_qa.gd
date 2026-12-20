extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	game.set("force_mobile_budget",true)
	root.add_child(game)
	current_scene=game
	while game.pause==null or not game.is_processing(): await process_frame
	game.start(0,0)
	for i in 10: await physics_frame
	if not game.player(2): game.join(2,101)
	for i in 5: await physics_frame
	var level: Node3D=game.get("level")
	var fires:=["SummitCampFire","LanternPassFire"]
	var summit = level.get_node_or_null(fires[0])
	var lantern = level.get_node_or_null(fires[1])
	if summit==null or lantern==null or summit.lit or summit.has_node("SummitFireWisp"):
		printerr("Invalid native starting state");quit(1);return
	var p2=game.player(2).pet
	p2.revive(summit.position+Vector3(0,0.12,0.12))
	for i in 48: await physics_frame
	var wisp:=summit.get_node_or_null("SummitFireWisp") as MeshInstance3D
	if not summit.lit or wisp==null or summit._ash != null or summit.sparks==null or not summit.flame.emitting or summit.light.light_energy<=0.0:
		printerr("P2 fire failed or smoke not replacing only old ash");quit(2);return
	var saved: Vector3 = root.get_node("Game").checkpoint_for(2)
	if saved.distance_to(summit.checkpoint_position())>.05:
		printerr("Real checkpoint entry failed ",saved);quit(3);return
	lantern.light_up()
	if lantern.has_node("SummitFireWisp") or lantern._ash==null or not is_equal_approx(wisp.visibility_range_end,39.0):
		printerr("Other fire not preserved or plume range changed");quit(4);return
	summit.light_up()
	if summit.find_children("SummitFireWisp","MeshInstance3D",false,false).size()!=1:
		printerr("Wisp duplicated");quit(5);return
	print("SUMMIT FIRE PASS: P2 actual entry lit fire and saved checkpoint, one visual plume, original coals and sparks, Lantern legacy smoke")
	quit(0)
