extends SceneTree
var main
var game
var p
var buddy
var cast
var director
var producer
var checks:=0
var failures:=0
var route=load("res://scripts/opening_chapter_route.gd")
func _initialize():
	create_timer(1200.).timeout.connect(quit.bind(2));run.call_deferred()
func check(ok:bool,msg:String)->void:
	checks+=1
	if not ok:failures+=1
	print("STORY LIVE ","PASS " if ok else "FAIL ",msg)
func frames(n:int)->void:
	for i in n:await physics_frame
func aim(at:Vector3,press:=false,held:=false)->void:
	var d:Vector3=(at-p.global_position).slide(Vector3.UP)
	p.forced={"move":d.normalized() if d.length()>.18 else Vector3.ZERO,"action":press,"action_held":held,"sprint":false}
func walk(at:Vector3,epsilon:=.7,max_frames:=1100)->bool:
	for i in max_frames:
		if Vector2(at.x-p.global_position.x,at.z-p.global_position.z).length()<=epsilon:
			aim(p.global_position);return true
		aim(at);await physics_frame
	aim(p.global_position)
	print("WALK BLOCK at ",p.global_position," expected ",at," buddy ",buddy.global_position," stage ",game.opening_chapter.stage())
	return false
func scene(name:String,next:String,skip:=false)->bool:
	# Let the autonomous buddy catch up without moving another local seat.
	aim(p.global_position)
	for i in range(240):
		if buddy.global_position.distance_to(p.global_position)<4.5:break
		await physics_frame
	p.forced={}
	print("WAIT SCENE ",name," p=",p.global_position," floor=",p.is_on_floor()," controlled=",p.controlled," frozen=",p.frozen," ready=",cast.ready_for_scene(name)," Queen=",cast._queen().global_position," Mayor=",cast._mayor().global_position)
	var started:=false
	var saw_intro:=false
	var p2_ignored:=false
	for i in range(4200):
		await physics_frame
		if i%300==0:
			print("WAIT ",name," i=",i," p=",p.global_position," floor=",p.is_on_floor()," ready=",cast.ready_for_scene(name)," owner=",game.opening_chapter._owner(main,game,true)," queen=",cast._queen().global_position," mayor=",cast._mayor().global_position," job=",cast._jobs," token=",director.token," forced=",p.forced," claim=",game.opening_chapter._claim)
		if director.token!=0 and is_instance_valid(director.camera):
			if not started:
				started=true
				print("SCENE CAMERA ",name," p=",p.global_position," buddy=",buddy.global_position," companion=",director.scene_companions.size())
			if "I'm his daughter" in director.caption_line:saw_intro=true
			if i%30==0 and not p2_ignored:
				Input.action_press("p2_interact");await physics_frame;Input.action_release("p2_interact")
				p2_ignored=director.token!=0
			if skip and director.time>3.0:
				Input.action_press("p1_interact");await physics_frame;Input.action_release("p1_interact")
		if game.opening_chapter.stage()==next:
			check(started,name+" real active P1 camera")
			if name=="meet_queen":check(saw_intro,"daughter introduction appeared in actual caption")
			check(p2_ignored,name+" P2 input does not skip")
			check(not p.frozen and not buddy.has_meta("opening_companion_token"),name+" restored hero and companion")
			check(main.player(1).vp.get_camera_3d()==main.player(1).cam.cam,name+" actual gameplay camera restored")
			print("SCENE FRAME ",name," hero pair framed ",director.party_framed_beats.get(name,false)," count=",director.party_shot_count)
			check(director.party_framed_beats.get(name,false),name+" real both-hero composition")
			return true
	print("SCENE TIMEOUT ",name," stage=",game.opening_chapter.stage()," cast=",cast.blocker," camera=",director.camera," token=",director.token," failures=",director.failures)
	return false
func run()->void:
	main=load("res://scenes/main.tscn").instantiate()
	main.force_mobile_budget=true;root.add_child(main);current_scene=main
	while main.pause==null or not main.is_processing() or main.startup_world_pending():await process_frame
	cast=main.get_node("OpeningStoryCast"); director=main.get_node("OpeningCinematics");producer=main.get_node("OpeningStoryAmbush");game=root.get_node("Game")
	# This is a clearly synthetic restored-pending stage in a private QA
	# save derived from prior genuine post-Queen gameplay. It does NOT
	# pretend this run earned a new combat clear.
	await main._finish_title_adventure({"fresh":false,"devices":[-1],"host":false})
	await frames(45)
	p=main.player(1).pet;buddy=main.larry
	check(game.opening_chapter.stage()=="meet_queen","restored-pending Queen stage via actual title flow")
	check(cast.ready_for_scene("meet_queen")==false and director.token==0,"far saved checkpoint does not trigger Queen")
	check(producer.pack_for(route.AMBUSH_ID).is_empty(),"restored pending meeting does not replay snow encounter")
	# Fixture starts before actual west gate on physically supported path,
	# then walks through it via the real player movement. No actor position
	# or authority modified globally; only this QA player start is placed.
	for actor in [p,buddy]:
		var at:=Vector3(-143.6,-31.9,-58.4) if actor==p else Vector3(-144.5,-31.9,-58.4)
		var ground:Dictionary=producer._surface_near(at)
		if ground.is_empty():quit(1);return
		actor.global_position=ground.position+Vector3.UP*.1;actor.velocity=Vector3.ZERO
	aim(p.global_position);await frames(45)
	check(not route.queen_gate(p.global_position) and director.token==0,"grounded outside gate no cinematic")
	if not await walk(Vector3(-137.5,-31.55,-57.5)):quit(1);return
	check(p.is_on_floor(),"real hero walked into Jade GateStreet")
	check(route.queen_gate(p.global_position),"real grounded player entered Jade entrance")
	check(route.queen_gate(cast._queen().global_position),"real authentic Queen prestaged at the gate, never market")
	var cleared_at:Vector3=p.global_position
	# Stop movement exactly just after the grounded route entry. Queen must
	# approach this location instead of asking P1 to walk to the market.
	if not await scene("meet_queen","meet_mayor"):quit(1);return
	check(p.global_position.distance_to(cleared_at)<2.,"Queen camera starts at the gate without player travel to the market")
	check(not route.near(p.global_position,route.MARKET_WAYPOINT,10.,3.),"old market anchor is not required")
	check(game.opening_chapter.save_state().stage=="meet_mayor","one-time Queen completion is saved")
	for at in [route.QUEEN_GATE_JUNCTION,route.QUEEN_ANCHOR,Vector3(-118.8,-31.55,-70.),Vector3(-119.5,-31.55,-80.),route.MARKET_WAYPOINT]:
		if not await walk(at):quit(1);return
	var save_mid=load("res://scripts/save_game.gd")
	save_mid.save(main,"user://opening_story_mayor_resume.json")
	# Stage names and cast escort advance from real walking.
	for at in [Vector3(-116.6,-31.55,-95.6),Vector3(-117.4,-31.55,-98.9)]:
		if not await walk(at):quit(1);return
	if not await scene("meet_mayor","walk_to_cave",false):quit(1);return
	check(game.opening_chapter.stage()=="walk_to_cave","Mayor remains separate later scene")
	print("JADE GATE QA ",checks-failures,"/",checks)
	quit(1 if failures else 0)
