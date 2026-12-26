extends SceneTree
## Real Main, authored Lantern Town / rat children, actual Pet input,
## real physics travel between three piles and wallet/SaveGame.
var tests:=0
var failures:=0
const ID:="tiny_snowman"
func _initialize():
	create_timer(420.0).timeout.connect(quit.bind(2))
	run.call_deferred()
func check(ok:bool, label:String)->void:
	tests+=1
	if not ok:failures+=1
	print("SNOWMAN JOB ", "PASS " if ok else "FAIL ",label)
func frames(n:int)->void:
	for i in n:await physics_frame
func at(p,spot:Vector3)->void:
	p.global_position=spot+Vector3.UP*.15
	p.velocity=Vector3.ZERO
	p.forced={"move":Vector3.ZERO}
	await frames(12)
func press(q,p)->void:
	# Powers.steer consumes the actual one-shot Pet input, not a test
	# increment of the quest phase or injected accepted state.
	p.forced={"move":Vector3.ZERO,"interact":true}
	await frames(3)
	q._process(.05)
	await frames(4)
func walk(p,target:Vector3)->bool:
	for i in 240:
		var delta:Vector3=target-p.global_position
		delta.y=0.0
		if delta.length()<.43:
			p.forced={"move":Vector3.ZERO};await frames(4)
			return Vector2(target.x-p.global_position.x,target.z-p.global_position.z).length()<.6 and absf(target.y-p.global_position.y)<.65
		p.forced={"move":delta.normalized()*.45}
		await physics_frame
	p.forced={"move":Vector3.ZERO}
	print("WALK STUCK ", p.global_position," -> ",target)
	return false
func run()->void:
	var main=load("res://scenes/main.tscn").instantiate()
	main.force_mobile_budget=true
	root.add_child(main);current_scene=main
	for i in 600:
		if main.is_processing() and main.pause!=null and is_instance_valid(main.level.town.snowman) and main.folk.by_name.has("Tiny"):break
		await process_frame
	var q=main.quests
	var sm=main.level.town.snowman
	var tiny=main.folk.by_name.get("Tiny")
	var bean=main.folk.by_name.get("Bean")
	var dot=main.folk.by_name.get("Dot")
	check(is_instance_valid(sm) and tiny.role=="ratkid" and bean.extra.job=="snowman" and dot.extra.job=="snowman","existing actual Lantern rat children and Snowman")
	await frames(2)
	var shape:=BoxShape3D.new();shape.size=Vector3(1.10,.92,1.10)
	var query:=PhysicsShapeQueryParameters3D.new();query.shape=shape;query.collision_mask=1
	var clear:int=0
	for offset:Vector2 in q.SNOWMAN_PATS:
		var spot:Vector3=sm.global_position+Vector3(offset.x,0,offset.y)
		spot.y=main.level.terrain.ground_y(spot.x,spot.z)+.58
		query.transform=Transform3D(Basis.IDENTITY,spot)
		if main.level.get_world_3d().direct_space_state.intersect_shape(query,8).is_empty():clear+=1
	check(sm.global_position.distance_to(Vector3(-2.9,sm.global_position.y,52.7))<.05 and clear==3,"same snowman relocated to shop-free verge; three full-width pile access checks")
	if not is_instance_valid(sm):quit(1);return
	main.start(0,0)
	var g=root.get_node("Game")
	g.restore_wallets({})
	var p1=main.player(1).pet
	var p2=main.join(2,101).pet
	var compass=main.quest_compass
	q.set_process(false)
	# Normal seeded offer algorithm, not a forced claim or fake giver.
	for seed_ in range(1,101):
		q.schedule._seed=seed_
		if q.schedule.offer("Tiny",true,true)==ID:break
	check(q.schedule.offer("Tiny",true,true)==ID and q.schedule.offer("Tiny",false,true)=="" and q.schedule.offer("Tiny",true,false)=="","deterministic eligible real offer, guarded authority/locality")
	# Reproduce the already existing snowman gag; this fixture deliberately
	# calls its native knock-down API rather than altering any quest phase.
	sm.work(1.0)
	var built:int=sm.built;var knocked:int=sm.knocked
	sm.knock_down()
	check(sm.progress==0.0 and sm.knocked==knocked+1 and sm.built==built,"ambient knockdown remains original real prop behavior")
	# Approach from the open, street-facing verge, not the old shop rear.
	var side:=Vector3(1.75,0,0)
	await at(p2,tiny.global_position+side)
	tiny.ensure_visual()
	tiny.set_physics_process(false)
	await press(q,p2)
	check(q.state[ID]=="on" and q.carrier_seat[ID]==2 and q.snowman_phase()==0 and q.snowman_target(2)!=null,"P2 claims Tiny's genuine nearby offer and gets real first pile")
	if q.state[ID]!="on" or q.snowman_target(2)==null:quit(1);return
	check(tiny.anim!=null and tiny.anim.has_animation("act") and tiny.act_until>tiny.clock,"existing Tiny rat rig patting action played on offer")
	tiny.set_physics_process(true)
	compass.credit_story(0,p2)
	check(compass.can_track(2,ID) and compass.select_quest(2,ID) and compass.available_fragments(2)==0 and not compass.target_position(1,ID).is_finite(),"paid physical compass targets only P2's active pile")
	var journal=load("res://scripts/pause_adventure.gd").snapshot(main,2)
	check(journal.jobs.any(func(j):return j.id==ID and "0/3" in j.detail and "Player 2" in j.detail),"journal identifies owner and physical task stage")
	var first:Vector3=q.snowman_target(2).global_position
	await at(p1,first)
	await press(q,p1)
	check(q.snowman_phase()==0 and g.gold_for(1)==0,"unassigned seat cannot pack snow")
	await at(p1,sm.global_position+Vector3(0,0,-6.0))
	var return_spot:Vector3=tiny.global_position+side
	if return_spot.distance_to(first)<1.2:return_spot=tiny.global_position+Vector3(1.4,0,1.2)
	return_spot.y=main.level.terrain.ground_y(return_spot.x,return_spot.z)
	await at(p2,return_spot)
	await press(q,p2)
	check(q.snowman_phase()==0 and g.gold_for(2)==0,"giver-only return cannot bypass actual pile")
	var lane:Vector3=sm.global_position+Vector3(2.4,0,-1.3)
	lane.y=main.level.terrain.ground_y(lane.x,lane.z)
	check(await walk(p2,lane) and await walk(p2,first),"real P2 walks from street to first physical loose snow pile")
	var before:float=sm.progress
	await press(q,p2)
	check(q.snowman_phase()==1 and sm.progress>before+.30,"first input packs actual existing snowman")
	var second:Vector3=q.snowman_target(2).global_position
	check(first.distance_to(second)>1.7 and compass.target_position(2,ID).distance_to(second)<.05,"compass follows distinct next objective")
	await press(q,p2)
	check(q.snowman_phase()==1,"fresh press at old pile cannot advance")
	# Save native JSON and restore exact phase and growth (simulate the
	# fresh prop state of rebuilt Lantern Town), then switch P2's character.
	var saver=load("res://scripts/save_game.gd")
	var progress:float=sm.progress
	check(saver.save(main,"user://snowman_job_qa.json"),"actual SaveGame writes accepted job")
	var saved=JSON.parse_string(FileAccess.get_file_as_string("user://snowman_job_qa.json"))
	check(saved.side_jobs[ID].seat==2 and saved.side_jobs._schedule.accepted[ID].phase==1 and saved.side_jobs[ID].snow_progress>=.34,"serialized seat, pat proof and growth")
	sm.knock_down()
	q.restore({})
	check(saver.load_into(main,"user://snowman_job_qa.json") and q.snowman_phase()==1 and q.carrier_seat[ID]==2 and sm.progress>=progress-.001 and compass.saved_quest(2)==ID,"real load restores phase, physical growth, paid seat guide")
	check(main.play_as(main.player(2),"Chef Whiskers"),"switch assigned seat's actual playable character")
	p2=main.player(2).pet
	check(q.snowman_target(2)!=null and q._snowman_owner(p2),"quest ownership follows same numbered seat")
	second=q.snowman_target(2).global_position
	# Travel around the actual solid snow body, then press at second pile.
	var around:Vector3=sm.global_position+Vector3(2.4,0,-1.3)
	around.y=main.level.terrain.ground_y(around.x,around.z)
	check(await walk(p2,around) and await walk(p2,second),"Chef walks around snowman to second pile")
	await press(q,p2)
	check(q.snowman_phase()==2 and sm.progress>=.67,"second distinct pat further builds existing prop")
	var third:Vector3=q.snowman_target(2).global_position
	around=sm.global_position+Vector3(2.4,0,1.3)
	around.y=main.level.terrain.ground_y(around.x,around.z)
	check(await walk(p2,around) and await walk(p2,third),"Chef walks around snowman to third pile")
	await press(q,p2)
	check(q.snowman_phase()==3 and sm.progress>=1.0 and sm.face.visible and sm.built>=built+1,"third actual pat finishes real three-ball snowman")
	check(q.snowman_target(2)==tiny and compass.target_position(2,ID).distance_to(tiny.global_position)<.05,"guide now points to actual Tiny, not loose snow")
	await at(p1,tiny.global_position+side)
	await press(q,p1)
	check(q.state[ID]=="on" and g.gold_for(1)==0 and g.gold_for(2)==0,"another seat cannot collect completed job")
	await at(p1,sm.global_position+Vector3(0,0,-6))
	await at(p2,tiny.global_position+side)
	await press(q,p2)
	check(q.state[ID]=="done" and q.schedule.accepted(ID).is_empty() and g.gold_for(2)==1 and g.gold_for(1)==0,"actual Tiny return pays exactly 1 gold to claimant")
	check(not is_instance_valid(q._snowman_anchor) or q._snowman_anchor.is_queued_for_deletion(),"physical quest pile removed after completion")
	check(saver.save(main,"user://snowman_job_qa.json") and saver.load_into(main,"user://snowman_job_qa.json"),"actual completed save reload")
	await press(q,p2)
	check(q.state[ID]=="done" and g.gold_for(2)==1 and q.schedule.offer("Tiny",true,true)=="" and compass.saved_quest(2)=="","completed reload cannot repay or offer again; guide clears")
	tiny.set_physics_process(true)
	var after:int=sm.knocked
	sm.work(1.0)
	bean.extra["admire_until"]=bean.clock-1.0
	bean._snowman() # actual original Bean routine at end of its admire period
	check(sm.knocked==after+1 and sm.progress==0.0 and bean.extra.job=="snowman","ordinary Bean knockdown remains after completed job")
	# Real existing Tiny circle/animation work logic, with no quest inputs.
	var angle:float=tiny.extra.get("slot",0.0)+tiny.clock*.25
	tiny.global_position=sm.global_position+Vector3(cos(angle),0,sin(angle))
	tiny.extra["next_pat"]=tiny.clock-1.0
	tiny._snowman()
	check(sm.progress>.0 and tiny.extra.job=="snowman" and dot.extra.job=="snowman","original Tiny child routine rebuilds independently after job")
	print("SNOWMAN JOB QA ",tests-failures,"/",tests)
	quit(1 if failures else 0)
