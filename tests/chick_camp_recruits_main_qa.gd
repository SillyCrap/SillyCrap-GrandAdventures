extends SceneTree
## Actual assembled Main, full roster of original and two extra camp platoons.
## Two numbered seats verify repeatable activation without duplicate or
## blocking rigid actors. Scoped recruits QA verifies every patrol stop.
func _initialize()->void:run.call_deferred()
func run()->void:
	var game=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true
	root.add_child(game);current_scene=game
	while not game.is_processing() or game.pause==null:await process_frame
	game.start(0,0)
	if game.player(2)==null:game.join(2,101)
	for i in 25:await process_frame
	var plan=load("res://scripts/chick_camp_landform.gd")
	var budget=game.folk.get_node_or_null("CampusRecruitBudget")
	var boss=game.folk.by_name["Cheeks"]
	var originals:Array=game.folk.all.filter(func(n):return n.role=="chick" and n.leader==boss)
	if budget==null or originals.size()!=10 or budget.recruits.size()!=20:
		printerr("Expected original ten and two extra ten-chick platoons");quit(1);return
	for def in plan.TRAINING.TRAINERS:
		if not game.folk.by_name.has(def[0]):printerr("Missing instructor ",def[0]);quit(2);return
	for squad in plan.TRAINING.SQUADS:
		var instructor:Node=game.folk.by_name[squad["leader"]]
		for nm in squad["members"]:
			if not game.folk.by_name.has(nm) or game.folk.by_name[nm].leader!=instructor or game.folk.by_name[nm].role!="camp_chick":
				printerr("Missing or misassigned recruit ",nm);quit(2);return
	if budget.awake or not budget.recruits.all(func(n):return not n.visible and not n.anim.active and n.collision_layer==0 and n.process_mode==Node.PROCESS_MODE_DISABLED):
		printerr("Camp extras active far from camp");quit(3);return
	var p1:CharacterBody3D=game.player(1).pet
	var p2:CharacterBody3D=game.player(2).pet
	p1.frozen=true;p2.frozen=true
	p2.global_position=plan.ORIGIN+Vector3(0,.18,12)
	for i in 40:await process_frame
	if not budget.awake or not budget.recruits.all(func(n):return n.visible and n.anim.active and n.collision_layer==0 and n.process_mode==Node.PROCESS_MODE_INHERIT):
		printerr("P2 arrival did not wake both ten-chick squads");quit(4);return
	var distinct:Dictionary={}
	var positions:Dictionary={}
	for actor in budget.recruits:
		distinct[actor.get_instance_id()]=true
		positions[actor]=actor.global_position
		if actor.find_children("*","Skeleton3D",true,false).is_empty():
			printerr("Non-rigged recruit ",actor.char_name);quit(5);return
	p1.global_position=plan.ORIGIN+Vector3(5,.18,12)
	p2.global_position=Vector3(2.,1.,3.)
	var moving:Dictionary={}
	for f in 1800:
		await physics_frame
		for actor in budget.recruits:
			if actor.global_position.distance_to(positions[actor])>.7:
				moving[actor]=true
		if moving.size()==20:break
	if not budget.awake or moving.size()!=20:
		printerr("P1 did not retain all moving recruits ",moving.size());quit(6);return
	p1.global_position=Vector3(2.,1.,3.)
	for i in 45:await process_frame
	if budget.awake or not budget.recruits.all(func(n):return not n.visible and not n.anim.active and n.process_mode==Node.PROCESS_MODE_DISABLED):
		printerr("Recruits kept processing after both seats left");quit(7);return
	p1.global_position=plan.ORIGIN+Vector3(2.,.18,12)
	for i in 45:await process_frame
	if not budget.awake or budget.recruits.size()!=20 or not budget.recruits.all(func(n):return distinct.has(n.get_instance_id()) and n.visible and n.anim.active):
		printerr("Return created duplicate actors or failed activation");quit(8);return
	print("MAIN CAMP POPULATION PASS one Cheeks + original 10 + six trainers + two distinct full ten-chick squads; 20/20 real rigs move; P2 wake, P1 transfer, sleep, no duplicates")
	game.queue_free();await process_frame;quit(0)
