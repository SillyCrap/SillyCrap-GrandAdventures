extends "res://tests/chick_camp_training_qa.gd"
## Assembled Main with actual P1/P2 and the six new camp trainees. The
## base camp's original road roundtrip is covered by chick_camp_qa.
var coach_starts:Dictionary={}
var coach_moved:Dictionary={}
func run()->void:
	game=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true
	root.add_child(game);current_scene=game
	while not game.is_processing() or game.pause==null:await process_frame
	game.start(0,0)
	if game.player(2)==null:game.join(2,101)
	for i in 20:await physics_frame
	var camp=game.level.get_node_or_null("CheeksChickCamp")
	var course=load("res://scripts/chick_camp_training_landform.gd")
	var plan=load("res://scripts/chick_camp_landform.gd")
	var trainers:=["Sergeant Peep","Cadet Buttons","Coach Cluck","Cadet Pancake","Range Marshal","Cadet Cricket"]
	for nm in trainers:
		if not game.folk.by_name.has(nm):
			printerr("Training trainer missing ",nm);quit(1);return
		coach_starts[nm]=game.folk.by_name[nm].global_position
	if game.folk.all.filter(func(n):return n.role=="chick" and n.leader==game.folk.by_name["Cheeks"]).size()!=10:
		printerr("Original squad duplicated or lost");quit(2);return
	var training=camp.get_node("CheeksTrainingTerraces")
	var fire=game.level.get_node_or_null("CheeksChickCampFire")
	if fire==null or fire.seat_pads.size()!=5:
		printerr("Original new camp checkpoint no longer safe");quit(3);return
	print("MAIN TRAINING PASS six actual instructors/cadets and unchanged ten squad & five checkpoint pads")
	var pets:Array[CharacterBody3D]=[game.player(1).pet,game.player(2).pet]
	for k in 2:
		pets[k].global_position=plan.ORIGIN+Vector3(-3. if k else 0.,.24,15. if k else 12.)
		pets[k].velocity=Vector3.ZERO
		pets[k].frozen=false
		pets[k].set("forced",{"move":Vector3.ZERO})
	for i in 8:await physics_frame
	for k in 2:
		pets[1-k].frozen=true
		pets[k].frozen=false
		if k==1 and not await walk_one(pets[k],Vector2(64,-480),95):quit(4);return
		if not await exercise(pets[k],training,course,k):quit(5);return
		if k==0 and not await walk_one(pets[k],Vector2(68,-477),96):quit(6);return
	if coach_moved.size()!=coach_starts.size():
		printerr("Trainer patrol did not move ",coach_moved.keys());quit(7);return
	print("MAIN TRAINING COMPLETE both live players, timed hurdles, native no-jump bypasses, all obstacles and six active trainer patrols")
	game.queue_free();await process_frame;quit(0)

func walk_one(p:CharacterBody3D,goal:Vector2,index:int)->bool:
	var reached:=await super.walk_one(p,goal,index)
	for nm in coach_starts:
		if game.folk.by_name[nm].global_position.distance_to(coach_starts[nm])>1.0:
			coach_moved[nm]=true
	return reached
