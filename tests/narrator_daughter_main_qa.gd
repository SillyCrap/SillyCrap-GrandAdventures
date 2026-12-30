extends SceneTree
const TRAVEL=preload("res://scripts/narrator_daughter_travel.gd")
## Pending assembled Main verification with disposable save data. Actual game
## startup, real P1/P2, actual terrain. Position setup simulates intertown arrival,
## not a claim that a player walked the full mountain route.
func _initialize()->void:call_deferred("run")
func wait_for(done:Callable,limit:=720)->bool:
	for i in limit:
		if done.call():return true
		await physics_frame
	return false
func floor_point(game,at:Vector3)->Vector3:
	var space:PhysicsDirectSpaceState3D=game.level.get_world_3d().direct_space_state
	var hit:Dictionary=space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*2.,at-Vector3.UP*2.,1))
	return Vector3.INF if hit.is_empty() else hit.position+Vector3.UP*.08
func run()->void:
	var game=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true;root.add_child(game);current_scene=game
	while game.pause==null or not game.is_processing():await process_frame
	var daughter=game.get_node_or_null("NarratorDaughter")
	if daughter==null or not daughter.can_prepare_story() or daughter.body.visible:
		printerr("DAUGHTER MAIN FAIL title rig/hidden");quit(2);return
	game.start(1,0)
	if not await wait_for(func():return game.player(1)!=null and game.is_playing() and not game.in_cutscene and not game.player(1).pet.frozen):
		printerr("DAUGHTER MAIN no eligible P1 after opening");quit(3);return
	var p1=game.player(1).pet
	var point:=floor_point(game,Vector3(0.,0.,3.))
	if not point.is_finite():printerr("No assembled Lantern floor");quit(4);return
	p1.global_position=point;p1.velocity=Vector3.ZERO;p1.forced={"move":Vector3.ZERO}
	if not await wait_for(func():return daughter.travel.town=="lantern_town" and daughter.body.visible and daughter.travel.phase==TRAVEL.Phase.PRESENT):
		printerr("DAUGHTER MAIN no actual Lantern arrival");quit(5);return
	var id:int=daughter.body.get_instance_id()
	if daughter.body.collision_layer!=0 or daughter.body.global_position.distance_to(p1.global_position)<3.2:
		printerr("DAUGHTER MAIN unsafe arrival");quit(6);return
	var point2:=floor_point(game,Vector3(-97.,112.,-521.))
	if not point2.is_finite():printerr("No actual Wind-Bell floor");quit(7);return
	p1.global_position=point2;p1.velocity=Vector3.ZERO
	if not await wait_for(func():return daughter.travel.town=="wind_bell" and daughter.travel.phase==TRAVEL.Phase.PRESENT,960):
		printerr("DAUGHTER MAIN no actual Wind-Bell arrival");quit(8);return
	if daughter.body.get_instance_id()!=id or daughter.ink_fx.visible or daughter.shadow_active:
		printerr("DAUGHTER MAIN duplicate/ghost");quit(9);return
	print("DAUGHTER MAIN PASS actual title, Lantern and Wind-Bell arrival, one character and no residual FX")
	game.queue_free();await process_frame;quit()
