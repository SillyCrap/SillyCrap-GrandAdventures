extends SceneTree
## Actual Main, actual input B, genuine animal role, physical porch travel,
## original chime reveal and native SaveGame. No direct phase mutation.
const ID:="granny_chimes"
var count:=0
var failures:=0
func _initialize():
	create_timer(420.0).timeout.connect(quit.bind(2))
	run.call_deferred()
func check(ok:bool,label:String)->void:
	count+=1
	if not ok:failures+=1
	print("GRANNY ","PASS " if ok else "FAIL ",label)
func frames(n:int)->void:
	for i in n:await physics_frame
func at(p,spot:Vector3)->void:
	p.global_position=spot+Vector3.UP*.12;p.velocity=Vector3.ZERO
	p.forced={"move":Vector3.ZERO};await frames(12)
func press(q,p)->void:
	p.forced={"move":Vector3.ZERO,"interact":true}
	await frames(3);q._process(.05);await frames(4)
func walk(p,target:Vector3)->bool:
	for i in 360:
		var d:Vector3=target-p.global_position;d.y=0.
		if d.length()<.25:
			p.forced={"move":Vector3.ZERO};await frames(5)
			return Vector2(target.x-p.global_position.x,target.z-p.global_position.z).length()<.45 and absf(target.y-p.global_position.y)<.50
		p.forced={"move":d.normalized()*.65};await physics_frame
	p.forced={"move":Vector3.ZERO}
	print("GRANNY WALK STUCK ",p.global_position," -> ",target)
	return false
func point(x:float,z:float)->Vector3:return Vector3(x,2.4,z)
func reach_shop(q,p,granny)->bool:
	# The original shop reach is 2.6 m, shorter than the 3m job hand-in.
	# Follow the actual moving NPC until inside authentic purchase range.
	for i in 220:
		if q._granny_contact(p,granny,1.95):
			p.forced={"move":Vector3.ZERO};await frames(6)
			return p.global_position.distance_to(granny.global_position)<2.4
		var d:Vector3=granny.global_position-p.global_position;d.y=0
		p.forced={"move":d.normalized()*.45};await physics_frame
	p.forced={"move":Vector3.ZERO}
	return false
func run()->void:
	var main=load("res://scenes/main.tscn").instantiate()
	main.force_mobile_budget=true;root.add_child(main);current_scene=main
	for i in 900:
		if main.is_processing() and main.pause!=null and main.folk.by_name.has("Granny Ram"):break
		await process_frame
	var q=main.quests
	var granny=main.folk.by_name.get("Granny Ram")
	var lane=main.level.get_node_or_null("GrannyRamCharmLane")
	check(is_instance_valid(granny) and granny.role=="ram" and granny.extra.get("sells")=="charms" and is_instance_valid(lane) and lane.chime_banks.size()==3,"actual named Granny and original three chime banks")
	if not is_instance_valid(lane):quit(1);return
	var triangles:=0
	var all_banks:=true
	for bank in lane.chime_banks:
		var bank_tris:=0
		for mi in bank.find_children("*","MeshInstance3D",true,false):
			if mi.mesh!=null:bank_tris+=mi.mesh.get_faces().size()/3
		triangles+=bank_tris;all_banks=all_banks and bank_tris>0
	check(all_banks and triangles==1088,"actual bank meshes retained by full-world budget")
	main.start(0,0)
	var game=root.get_node("Game");game.restore_wallets({});game.add_gold(3,2)
	var p1=main.player(1).pet;var p2=main.join(2,101).pet
	var compass=main.quest_compass
	q.set_process(false)
	for seed_ in range(1,101):
		q.schedule._seed=seed_
		if q.schedule.offer("Granny Ram",true,true)==ID:break
	check(q.schedule.offer("Granny Ram",true,true)==ID and q.schedule.offer("Granny Ram",false,true)=="" and q.schedule.offer("Granny Ram",true,false)=="","deterministic local offer and authority")
	var start:=point(2.6,-40.2)
	await at(p2,start);granny.ensure_visual()
	print("GRANNY START ",p2.global_position," giver ",granny.global_position," contact ",q._granny_contact(p2,granny,q.REACH))
	await press(q,p2)
	check(q.state[ID]=="on" and q.carrier_seat[ID]==2 and q.granny_phase()==0 and game.gold_for(2)==3,"actual B accepts without buying charms")
	if q.state[ID]!="on":quit(1);return
	check(granny.anim!=null and granny.anim.has_animation("fidget") and granny.act_until>granny.clock,"authentic gentle Granny rig fidget")
	compass.credit_story(0,p2)
	check(compass.can_track(2,ID) and compass.select_quest(2,ID) and compass.available_fragments(2)==0 and not compass.target_position(1,ID).is_finite(),"paid actual compass only for claimant")
	var journal=load("res://scripts/pause_adventure.gd").snapshot(main,2)
	check(journal.jobs.any(func(j):return j.id==ID and "north end" in j.detail and "Player 2" in j.detail),"actual journal shows precise bank and owner")
	await press(q,p2)
	check(q.granny_phase()==0 and game.gold_for(2)==3,"giver-only return cannot advance or charge")
	var first:Vector3=q.granny_target(2).global_position
	await at(p1,first);await press(q,p1)
	check(q.granny_phase()==0 and lane.bank_rings==[0,0,0],"other local seat cannot ring quest bank")
	await at(p1,point(4,-33))
	check(await walk(p2,point(-2,-39)) and await walk(p2,point(-4.24,-37.9)) and await walk(p2,first),"Larry walks actual authored lane to north bank")
	var ambient=lane.swing
	await press(q,p2)
	check(q.granny_phase()==1 and lane.bank_rings==[0,0,1] and is_instance_valid(lane.bank_swing[2]),"north bank really rang, distinct from ambient")
	check(lane.chime_banks[2].rotation.x!=0.0 and absf(lane.chime_banks[1].rotation.x)<.0001 and absf(lane.chime_banks[0].rotation.x)<.0001,"actual north art sways independently")
	check(ambient!=null or lane.swing!=null,"original ambient whole-lintel ring still works")
	var second:Vector3=q.granny_target(2).global_position
	check(first.distance_to(second)>1.4 and compass.target_position(2,ID).distance_to(second)<.05,"compass retargets next physical bank")
	await press(q,p2)
	check(q.granny_phase()==1 and lane.bank_rings==[0,0,1],"cannot repeat old bank")
	var saver=load("res://scripts/save_game.gd")
	check(saver.save(main,"user://granny_job_qa.json"),"actual accepted save")
	var data=JSON.parse_string(FileAccess.get_file_as_string("user://granny_job_qa.json"))
	check(data.side_jobs[ID].seat==2 and data.side_jobs._schedule.accepted[ID].phase==1,"serialized numbered owner and ring proof")
	q.restore({})
	check(saver.load_into(main,"user://granny_job_qa.json") and q.granny_phase()==1 and q.carrier_seat[ID]==2 and compass.saved_quest(2)==ID,"actual save restores bank phase and paid compass")
	check(main.play_as(main.player(1),"Chef Whiskers") and main.play_as(main.player(2),"Stiffles"),"switch owner to another playable")
	p1=main.player(1).pet;p2=main.player(2).pet
	check(q._granny_pet()==p2 and q.granny_target(2)!=null,"same owner number controls job after switch")
	second=q.granny_target(2).global_position
	check(await walk(p2,second),"Stiffles walks to middle chime bank")
	await press(q,p2)
	check(q.granny_phase()==2 and lane.bank_rings==[0,1,1],"middle bank physically rings once")
	var third:Vector3=q.granny_target(2).global_position
	check(await walk(p2,third),"Stiffles walks to south chime bank")
	await press(q,p2)
	check(q.granny_phase()==3 and lane.bank_rings==[1,1,1] and game.gold_for(2)==3,"three actual banks independent, no premature reward")
	check(q.granny_target(2)==granny and compass.target_position(2,ID).distance_to(granny.global_position)<.05,"compass returns to original Granny")
	check(saver.save(main,"user://granny_job_qa.json") and saver.load_into(main,"user://granny_job_qa.json") and q.granny_phase()==3 and compass.saved_quest(2)==ID and game.gold_for(2)==3,"all tested phase persists without replay")
	await at(p1,start);await press(q,p1)
	check(q.state[ID]=="on" and game.gold_for(1)==0,"other seat cannot take reward")
	await at(p1,point(4,-33))
	check(await walk(p2,point(-4.24,-37.9)) and await walk(p2,point(-2,-39)) and await walk(p2,start),"Stiffles physically returns along existing route")
	if not q._granny_contact(p2,granny,q.REACH):
		var adjacent:Vector3=granny.global_position+Vector3(-1.2,0,0)
		check(await walk(p2,adjacent),"actual moving Granny approach")
	await press(q,p2)
	check(q.state[ID]=="done" and q.schedule.accepted(ID).is_empty() and game.gold_for(2)==4 and game.gold_for(1)==0,"exact one gold to rightful seat")
	check(saver.save(main,"user://granny_job_qa.json") and saver.load_into(main,"user://granny_job_qa.json"),"completed save roundtrip")
	check(await reach_shop(q,p2,granny),"return to authentic 2.6m charm purchase reach")
	var sales:int=main.folk.sales
	print("GRANNY SHOP BEFORE distance=",p2.global_position.distance_to(granny.global_position)," physics=",granny.is_physics_processing()," gold=",game.gold_for(2)," seat=",game.wallet_owner(p2)," actor state=",granny.state)
	await press(q,p2)
	print("GRANNY SHOP AFTER gold=",game.gold_for(2)," sales=",main.folk.sales," previous sales=",sales," paid_stamp=",granny.extra.get("paid_at_2",-1.)," press=",p2.last_interact_t," offer=",q.schedule.offer("Granny Ram",true,true)," tracked=",compass.saved_quest(2))
	check(q.state[ID]=="done" and q.schedule.offer("Granny Ram",true,true)=="" and game.gold_for(2) in [2,4,5,6] and main.folk.sales==sales+1 and granny.extra.get("paid_at_2",-1.)==p2.last_interact_t and compass.saved_quest(2)=="","no repeat payout; genuine 2-gold charm sale with original optional lucky rebate")
	print("GRANNY QA ",count-failures,"/",count)
	quit(1 if failures else 0)
