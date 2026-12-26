extends SceneTree
## Actual Main, Pet action B, genuine Gomez's sale dispatcher, original barrel,
## nearby existing cart, physical walk segments and actual SaveGame.
const ID:="gomez_barrel"
var FUEL:Script
var tests:=0
var failures:=0
func _initialize():
	create_timer(420.0).timeout.connect(quit.bind(2))
	run.call_deferred()
func check(ok:bool,label:String)->void:
	tests+=1
	if not ok:failures+=1
	print("GOMEZ ", "PASS " if ok else "FAIL ",label)
func frames(n:int)->void:
	for i in n:await physics_frame
func at(p,spot:Vector3)->void:
	p.global_position=spot+Vector3.UP*.15
	p.velocity=Vector3.ZERO
	p.forced={"move":Vector3.ZERO}
	await frames(12)
func press(q,p)->void:
	p.forced={"move":Vector3.ZERO,"interact":true}
	await frames(3)
	q._process(.05)
	await frames(4)
func walk(p,target:Vector3)->bool:
	for i in 280:
		var d:Vector3=target-p.global_position;d.y=0
		if d.length()<.43:
			p.forced={"move":Vector3.ZERO};await frames(4)
			return Vector2(target.x-p.global_position.x,target.z-p.global_position.z).length()<.6 and absf(target.y-p.global_position.y)<.65
		p.forced={"move":d.normalized()*.45};await physics_frame
	p.forced={"move":Vector3.ZERO}
	print("WALK STUCK ",p.global_position," -> ",target)
	return false
func run()->void:
	FUEL=load("res://scripts/quest_gomez_barrel.gd")
	var main=load("res://scenes/main.tscn").instantiate()
	main.force_mobile_budget=true
	root.add_child(main);current_scene=main
	for i in 900:
		if main.is_processing() and main.pause!=null and main.folk.by_name.has("Gomez"):break
		await process_frame
	var q=main.quests
	var gomez=main.folk.by_name.get("Gomez")
	var barrel=main.folk.gomez_barrel
	var cart=main.level.town.get_node_or_null(FUEL.CART)
	check(is_instance_valid(gomez) and gomez.role=="gomez" and is_instance_valid(barrel) and is_instance_valid(cart),"actual chestnut seller, original barrel and cart")
	main.start(0,0)
	var g=root.get_node("Game")
	g.restore_wallets({})
	g.add_gold(3,2)
	var p1=main.player(1).pet
	var p2=main.join(2,101).pet
	var compass=main.quest_compass
	q.set_process(false)
	check(q._gomez_ready(),"actual source eligibility")
	for seed_ in range(1,101):
		q.schedule._seed=seed_
		if q.schedule.offer("Gomez",true,true)==ID:break
	check(q.schedule.offer("Gomez",true,true)==ID and q.schedule.offer("Gomez",false,true)=="" and q.schedule.offer("Gomez",true,false)=="","deterministic real local offer")
	var start:Vector3=FUEL.point(Vector2(8.0,1.4))
	await at(p2,start)
	gomez.ensure_visual()
	print("GOMEZ START p2=",p2.global_position," gomez=",gomez.global_position," contact=",q._gomez_contact(p2,gomez,q.REACH)," seat=",g.wallet_owner(p2)," offer=",q.schedule.offer("Gomez",true,true))
	# Real live shop dispatch consumes the same B that the job sees;
	# never force a claim or directly increment phase.
	await press(q,p2)
	check(q.state[ID]=="on" and q.carrier_seat[ID]==2 and q.gomez_phase()==0 and g.gold_for(2)==3,"P2 accepted actual job, no chestnut charge")
	if q.state[ID]!="on":
		print("GOMEZ FAIL details state=",q.state[ID]," balance=",g.gold_for(2)," press=",p2.last_interact_t," power_t=",p2.power_t," seen=",q._seen.get(p2,-1.0))
		quit(1);return
	check(gomez.anim!=null and gomez.anim.has_animation("act") and gomez.act_until>gomez.clock,"actual Gomez sale/gesture rig did authentic act")
	var source=q.gomez_target(2)
	check(is_instance_valid(source) and source.get_child(0).get_meta("fuel_source","")==FUEL.WOOD and source.global_position.distance_to(cart.global_position)<3.0,"visible real textured split logs by existing cart")
	compass.credit_story(0,p2)
	check(compass.can_track(2,ID) and compass.select_quest(2,ID) and compass.available_fragments(2)==0 and not compass.target_position(1,ID).is_finite(),"physical paid guide owned by P2")
	var journal=load("res://scripts/pause_adventure.gd").snapshot(main,2)
	check(journal.jobs.any(func(j):return j.id==ID and "Collect split logs" in j.detail and "Player 2" in j.detail),"journal offers real task")
	await press(q,p2)
	check(q.gomez_phase()==0 and g.gold_for(2)==3,"cannot claim or deliver without picking up wood")
	var pickup:Vector3=source.global_position
	await at(p1,pickup);await press(q,p1)
	check(q.gomez_phase()==0 and g.gold_for(1)==0,"unassigned P1 can't collect")
	await at(p1,FUEL.point(Vector2(5.5,0.0)))
	check(await walk(p2,FUEL.point(Vector2(8.,4.5))) and await walk(p2,pickup),"Larry actually walks from Gomez to cart logs")
	await press(q,p2)
	check(q.gomez_phase()==1 and q.props.has(ID) and q.props[ID].get_parent()==p2.model_root and q.props[ID].get_meta("fuel_source") == FUEL.WOOD,"actual input collects visible carried fuel")
	journal=load("res://scripts/pause_adventure.gd").snapshot(main,2)
	var other_journal=load("res://scripts/pause_adventure.gd").snapshot(main,1)
	check("Gomez’s split logs" in journal.cargo and not "Gomez’s split logs" in other_journal.cargo,"only actual claimant sees carried fuel")
	var target=q.gomez_target(2)
	check(is_instance_valid(target) and compass.target_position(2,ID).distance_to(target.global_position)<.05 and target.global_position.distance_to(barrel.global_position)<3.1,"guide retargets real barrel approach")
	var saver=load("res://scripts/save_game.gd")
	check(saver.save(main,"user://gomez_job_qa.json"),"real accepted JSON save")
	var data=JSON.parse_string(FileAccess.get_file_as_string("user://gomez_job_qa.json"))
	check(data.side_jobs[ID].seat==2 and data.side_jobs._schedule.accepted[ID].phase==1,"saved claimant and objective proof")
	q.restore({})
	check(saver.load_into(main,"user://gomez_job_qa.json") and q.gomez_phase()==1 and q.carrier_seat[ID]==2 and compass.saved_quest(2)==ID,"save/load preserves carried phase, paid guide, number")
	check(main.play_as(main.player(1),"Chef Whiskers") and main.play_as(main.player(2),"Stiffles"),"switch assigned seat to actual other playable")
	p1=main.player(1).pet;p2=main.player(2).pet
	q._process(.05)
	check(q.props[ID].get_parent()==p2.model_root and q._gomez_pet()==p2,"physical fuel follows same numbered owner")
	target=q.gomez_target(2)
	check(await walk(p2,FUEL.point(Vector2(8.,4.5))) and await walk(p2,target.global_position),"Stiffles walks to actual barrel delivery point")
	await press(q,p2)
	check(q.gomez_phase()==2 and not q.props.has(ID) and g.gold_for(2)==3,"real delivery consumes fuel without premature payout or sale")
	check(is_instance_valid(q._gomez_fuel_fx) and q._gomez_fuel_fx.get_parent()==main.level,"original carried fuel follows physical toss")
	await frames(35)
	check(not is_instance_valid(q._gomez_fuel_fx) and barrel.get_node("WarmLight").light_energy>1.4,"bundle lands in barrel and existing light responds")
	check(q.gomez_target(2)==gomez and compass.target_position(2,ID).distance_to(gomez.global_position)<.05,"guide returns to Gomez")
	check(saver.save(main,"user://gomez_job_qa.json") and saver.load_into(main,"user://gomez_job_qa.json") and q.gomez_phase()==2 and compass.saved_quest(2)==ID and not q.props.has(ID) and g.gold_for(2)==3,"delivered phase and paid guide persist without recreating fuel or rewarding early")
	# Let another local seat approach before reward.
	await at(p1,start);await press(q,p1)
	check(q.state[ID]=="on" and g.gold_for(1)==0,"other seat cannot collect")
	await at(p1,FUEL.point(Vector2(5.5,0.0)))
	check(await walk(p2,start),"Stiffles physically returns to seller")
	await press(q,p2)
	check(q.state[ID]=="done" and q.schedule.accepted(ID).is_empty() and g.gold_for(2)==4 and g.gold_for(1)==0,"claimant receives exactly one gold")
	check(saver.save(main,"user://gomez_job_qa.json") and saver.load_into(main,"user://gomez_job_qa.json"),"actual completed save/load")
	# Another B after completion is a normal chestnut purchase, not repayment.
	var sales:int=main.folk.sales
	await press(q,p2)
	check(q.state[ID]=="done" and q.schedule.offer("Gomez",true,true)=="" and g.gold_for(2)==3 and main.folk.sales==sales+1 and compass.saved_quest(2)=="","cannot repay; guide clears; real normal 1-gold chestnut purchase resumes")
	print("GOMEZ QA ",tests-failures,"/",tests)
	quit(1 if failures else 0)
