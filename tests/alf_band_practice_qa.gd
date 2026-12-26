extends SceneTree
## Actual full Main, original Alf busking rig and authored street, three real
## existing Tune.cue beats, fresh Pet input, paid compass, save and switching.
const ID:="alf_band_practice"
var count:=0
var failures:=0
func _initialize():
	create_timer(420.).timeout.connect(quit.bind(2))
	run.call_deferred()
func check(ok:bool,label:String)->void:
	count+=1
	if not ok:failures+=1
	print("ALF BAND ","PASS " if ok else "FAIL ",label)
func frames(n:int)->void:
	for i in n:await physics_frame
func at(p,spot:Vector3)->void:
	p.global_position=spot+Vector3.UP*.12;p.velocity=Vector3.ZERO
	p.forced={"move":Vector3.ZERO};await frames(8)
func press(q,p)->void:
	p.forced={"move":Vector3.ZERO,"interact":true}
	await frames(3);q._process(.05);await frames(3)
func walk(p,target:Vector3)->bool:
	for i in 240:
		var d:Vector3=target-p.global_position;d.y=0.
		if d.length()<.28:
			p.forced={"move":Vector3.ZERO};await frames(4)
			return absf(target.y-p.global_position.y)<.55
		p.forced={"move":d.normalized()*.62};await physics_frame
	p.forced={"move":Vector3.ZERO}
	return false
func wait_cue(q,alf)->bool:
	for i in 240:
		if q._alf_cue_actor==alf and alf.clock<q._alf_cue_until-.22:return true
		await physics_frame
	return false
func floor_at(main,xy:Vector2)->Vector3:
	var space:PhysicsDirectSpaceState3D=main.get_world_3d().direct_space_state
	var ignore:Array[RID]=[]
	for p in main.all_pets():ignore.append(p.get_rid())
	for n in main.folk.all:
		if n is CollisionObject3D:ignore.append(n.get_rid())
	var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(xy.x,30,xy.y),Vector3(xy.x,-10,xy.y),1,ignore))
	return hit.position if not hit.is_empty() and hit.normal.y>.68 else Vector3.INF
func run()->void:
	var main=load("res://scenes/main.tscn").instantiate()
	main.force_mobile_budget=true;root.add_child(main);current_scene=main
	while main.pause==null or not main.is_processing():await process_frame
	main.start(0,0)
	var q=main.quests
	var game=root.get_node("Game");game.restore_wallets({});game.add_gold(3,2)
	var p1=main.player(1).pet;var p2=main.join(2,101).pet
	var alf=main.folk.by_name.get("Alf")
	check(is_instance_valid(alf) and alf.role=="alf" and alf.routine.size()>=3 and alf!=main.folk.farm_alf,"original ordinary Alf and distinct farm actor")
	q.set_process(false)
	for seed_ in range(1,101):
		q.schedule._seed=seed_
		if q.schedule.offer("Alf",true,true)==ID:break
	check(q.schedule.offer("Alf",true,true)==ID and q.schedule.offer("Alf",false,true)=="" and q.schedule.offer("Alf",true,false)=="","five-minute deterministic offer and eligibility")
	# Direct initial positioning for QA only; real route walk from street
	# approach to the original first busking site. No added quest geometry.
	var stop:Vector3=alf.routine[1][0]
	var actor_at:=floor_at(main,Vector2(stop.x,stop.z))
	var start:=floor_at(main,Vector2(stop.x-4.0,stop.z))
	var close:=floor_at(main,Vector2(stop.x-1.7,stop.z))
	print("ALF STREET ",stop," actual ground ",actor_at," approach ",start," listening ",close)
	check(actor_at.is_finite() and start.is_finite() and close.is_finite(),"physical terrain exists at actual authored busk and street approach")
	if not actor_at.is_finite() or not close.is_finite() or not start.is_finite():quit(1);return
	await at(p2,start)
	await at(p1,floor_at(main,Vector2(stop.x,stop.z+8.0)))
	alf.routine_i=1;alf.extra.erase("at_stop");alf.global_position=actor_at+Vector3.UP*.10;alf.velocity=Vector3.ZERO;alf.ensure_visual()
	await frames(24)
	check(q._alf_busk_ready(alf) and is_instance_valid(alf.guitar_visual) and is_instance_valid(alf.guitar_visual.prop) and alf.guitar_visual.play_weight>.15,"actual scheduled inverted guitar original rig animating")
	check(await walk(p2,close),"Larry physically walks from nearby street to busking reach")
	check(q._alf_contact(p2,alf),"Larry has clear physical interaction line")
	await press(q,p2)
	check(q.state[ID]=="on" and q.carrier_seat[ID]==2 and q.alf_phase()==0 and game.gold_for(2)==3,"fresh B accepts without paid-song purchase")
	if q.state[ID]!="on":quit(1);return
	var compass=main.quest_compass
	compass.credit_story(0,p2)
	check(compass.can_track(2,ID) and compass.select_quest(2,ID) and not compass.can_track(1,ID) and compass.target_position(2,ID).distance_to(alf.global_position)<.1,"owner physical map compass points at authentic Alf")
	var journal=load("res://scripts/pause_adventure.gd").snapshot(main,2)
	check(journal.jobs.any(func(j):return j.id==ID and j.detail.contains("0/3")),"actual journal includes response objective")
	# Early pressing does not mint progress. No cue fields may be hand-set
	# to simulate a hit: wait for the actual guitar callback.
	if q._alf_cue_actor==null:
		await press(q,p2)
		check(q.alf_phase()==0,"early fresh press does not earn a beat")
	check(await wait_cue(q,alf) and alf.guitar_visual.fret_step>=0,"first actual guitar cue")
	await press(q,p2)
	check(q.alf_phase()==1 and game.gold_for(2)==3,"first actual timed response advances once without payout")
	await press(q,p2)
	check(q.alf_phase()==1,"spent cue cannot be repeated")
	var saver=load("res://scripts/save_game.gd")
	check(saver.save(main,"user://alf_band_qa.json"),"save accepted actual response")
	var data=JSON.parse_string(FileAccess.get_file_as_string("user://alf_band_qa.json"))
	check(data.side_jobs[ID].seat==2 and data.side_jobs._schedule.accepted[ID].phase==1,"durable original owner and actual phase")
	q.restore({})
	check(saver.load_into(main,"user://alf_band_qa.json") and q.alf_phase()==1 and q.carrier_seat[ID]==2 and compass.saved_quest(2)==ID and q._alf_cue_actor==null,"real reload resumes phase, no stale beat and preserved map guide")
	check(main.play_as(main.player(1),"Chef Whiskers") and main.play_as(main.player(2),"Stiffles"),"switch owner to another playable")
	p1=main.player(1).pet;p2=main.player(2).pet
	check(q._alf_pet()==p2 and q.alf_target(2)==alf,"same numbered owner with new character")
	await at(p2,close)
	# Resume at genuine public busk (test setup only, no direct phase changes).
	alf.routine_i=1;alf.extra.erase("at_stop");alf.global_position=actor_at+Vector3.UP*.1;alf.velocity=Vector3.ZERO
	await frames(24)
	check(await wait_cue(q,alf),"resumed real note cue after reload and switch")
	await press(q,p2)
	check(q.alf_phase()==2,"Stiffles completes second actual response")
	await at(p1,close+Vector3(0,0,.65))
	check(await wait_cue(q,alf),"third actual cue")
	await press(q,p1)
	check(q.alf_phase()==2 and game.gold_for(1)==0,"non-owner cannot take same cue")
	await at(p1,close+Vector3(0,0,5))
	check(await wait_cue(q,alf),"retry after missed cue uses new real note")
	await press(q,p2)
	check(q.alf_phase()==3 and game.gold_for(2)==3,"third distinct cue completes requirement before payout")
	await press(q,p2)
	check(q.state[ID]=="done" and q.schedule.accepted(ID).is_empty() and game.gold_for(2)==5 and game.gold_for(1)==0,"actual fresh B pays exactly two gold to original seat")
	check(saver.save(main,"user://alf_band_qa.json") and saver.load_into(main,"user://alf_band_qa.json") and q.state[ID]=="done","completed save roundtrip")
	await press(q,p2)
	check(q.state[ID]=="done" and game.gold_for(2)==5 and q.schedule.offer("Alf",true,true)=="" and compass.saved_quest(2)=="","done never pays again and compass clears")
	# Existing paid-song stall still works; no free rehearsal claim while selling.
	# Capture before fixture relocation: moving the actor/customer during
	# a prior real fresh B window can already serve the original song.
	var before:int=game.gold_for(2)
	var sales:int=main.folk.sales
	var stall:Vector3=alf.routine[0][0]
	var stall_ground:=floor_at(main,Vector2(stall.x,stall.z))
	alf.routine_i=0;alf.extra.erase("at_stop");alf.global_position=stall_ground+Vector3.UP*.10;alf.velocity=Vector3.ZERO
	var buy_spot:=floor_at(main,Vector2(stall.x-1.4,stall.z))
	await at(p2,buy_spot)
	await frames(16)
	print("ALF MERCHANT BEFORE ",alf.global_position," / ",p2.global_position," routine=",alf.routine_i," state=",alf.state," paid_at=",alf.extra.get("paid_at_2",-1.)," press=",p2.last_interact_t," nearest=",alf._nearest_pet(3.4))
	if main.folk.sales==sales:await press(q,p2)
	print("ALF MERCHANT AFTER gold=",game.gold_for(2)," sales=",main.folk.sales," old_sales=",sales," override=",alf.extra.get("guitar_override")," paid_at=",alf.extra.get("paid_at_2",-1.)," press=",p2.last_interact_t)
	check(main.folk.sales==sales+1 and game.gold_for(2)==before-1 and alf.extra.get("guitar_override",false),"original paid-song merchant remains intact")
	print("ALF BAND QA ",count-failures,"/",count)
	quit(1 if failures else 0)
