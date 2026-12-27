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
	await main._finish_title_adventure({"fresh":false,"devices":[-1],"host":false})
	await frames(45)
	p=main.player(1).pet;buddy=main.larry
	check(game.opening_chapter.stage()=="walk_to_cave","genuine saved post-Mayor stage resumes via title")
	# Start at prior actual achieved town position, then genuine continuous
	# player movement supplies all ordered physical cave route milestones.
	p.global_position=Vector3(-117.3422,-31.47998,-98.58208);p.velocity=Vector3.ZERO
	buddy.global_position=Vector3(-118.8,-31.48,-94.4);buddy.velocity=Vector3.ZERO
	aim(p.global_position);await frames(30)
	for at in route.ESCORT_TO_CAVE:
		if at.distance_to(p.global_position)<2.:continue
		if not await walk(at,1.0,1600):quit(1);return
		await frames(20)
	print("CAVE ARRIVAL ",game.opening_chapter.stage()," ",p.global_position," cast=",cast.blocker)
	check(game.opening_chapter.stage()=="cave_reveal" and p.is_on_floor(),"actual physical journey grants ordered cave arrival")
	var mid_save=load("res://scripts/save_game.gd");mid_save.save(main,"user://opening_story_reveal_resume.json")
	if not await scene("cave_reveal","opening_complete"):quit(1);return
	var save=load("res://scripts/save_game.gd")
	check(save.save(main,"user://opening_story_live_qa.json"),"actual chapter save")
	var parsed=JSON.parse_string(FileAccess.get_file_as_string("user://opening_story_live_qa.json"))
	check(parsed.opening_chapter.stage=="opening_complete","actual saved final opening stage")
	print("STORY LIVE QA ",checks-failures,"/",checks)
	quit(1 if failures else 0)
