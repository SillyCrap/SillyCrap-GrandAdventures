extends SceneTree
var checks:=0
var failures:=0
func _initialize():
	create_timer(900.).timeout.connect(quit.bind(2));run.call_deferred()
func check(ok:bool,msg:String)->void:
	checks+=1;if_bad(ok,msg)
func if_bad(ok:bool,msg:String)->void:
	if not ok:failures+=1
	print("OPENING TITLE ","PASS " if ok else "FAIL ",msg)
func run()->void:
	var main=load("res://scenes/main.tscn").instantiate()
	main.force_mobile_budget=true;root.add_child(main);current_scene=main
	while main.pause==null or not main.is_processing() or main.startup_world_pending():await process_frame
	var cast=main.get_node_or_null("OpeningStoryCast")
	var director=main.get_node_or_null("OpeningCinematics")
	var daughter=main.get_node_or_null("NarratorDaughter")
	var producer=main.get_node_or_null("OpeningStoryAmbush")
	var game=root.get_node("Game")
	check(is_instance_valid(cast._mayor()) and is_instance_valid(cast._queen()),"both actual canonical presenters")
	check(daughter.can_prepare_story() and director.can_prepare_story(),"genuine daughter's story rig and native presenter readiness")
	check(producer.preflight_actual_world(),"actual built ambush certificate: "+producer.preflight_status)
	await main._finish_title_adventure({"fresh":true,"devices":[-1],"host":true})
	for i in 45:await physics_frame
	print("OPENING ACTUAL STATE ",game.opening_chapter.stage()," enrolled=",game.opening_chapter.enrolled()," blocker=",cast.blocker," certificate=",producer.preflight_status)
	check(main.net.mode==1,"actual title starts real ENet host")
	check(main.is_playing() and game.opening_chapter.enrolled() and game.opening_chapter.stage()=="initial_ambush","actual hosted fresh title enrolls chapter")
	check(is_instance_valid(main.player(1)) and main.player(1).pet==main.stiffles and main.larry.visible and not main.larry.roster_dormant,"real two original heroes continuity single-seat")
	check(cast._prepared and game.opening_chapter.world_certified(main),"actual cast staged and real world certificate active")
	print("OPENING TITLE QA ",checks-failures,"/",checks)
	quit(1 if failures else 0)
