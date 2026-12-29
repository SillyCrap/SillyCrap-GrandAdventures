extends "res://tests/niu_actual_main_battle_review_qa.gd"
## Actual full Main with normal player controls, automatic AI pressure,
## stronger six-hit original source fight. No scripted damage, no mint.
func native_dodge(p,battle)->bool:
	var jumped=false;var observed=false;var threatened=false;var airborne_in_window=false;var baseline:int=battle.snapshot().actual_beast_hits
	for i in 800:
		if not is_instance_valid(battle) or p.death_active:return false
		var delta:Vector3=(battle.global_position-p.global_position).slide(Vector3.UP)
		var distance:float=delta.length();var aim:Vector3=delta.normalized()
		var move:Vector3=Vector3.ZERO;var jump=false
		if battle.motion=="attack":
			observed=true
			if battle.age<.75 and not jumped and distance>1.95:move=aim*.65
			if battle.age>=.75 and battle.age<.90 and p.is_on_floor() and not jumped:
				var paw:Dictionary=battle._weighted_paw()
				threatened=(p.global_position-paw.center).slide(Vector3.UP).length()<2.35
				jump=true;jumped=true
				print("MAIN ENGAGING DODGE TAKEOFF ",battle.age," threat ",threatened," owner ",p.global_position," paw ",paw.center)
			if jumped and battle.age>=.93 and battle.age<=1.10 and p.global_position.y-battle.global_position.y>.5:
				if not airborne_in_window:print("MAIN ENGAGING DODGE AIRBORNE ",battle.age," owner y gap ",p.global_position.y-battle.global_position.y)
				airborne_in_window=true
		elif observed and jumped:
			p.forced={"move":Vector3.ZERO};return threatened and airborne_in_window and battle.snapshot().actual_beast_hits==baseline
		elif not battle.phase_step.busy():
			if distance>2.05:move=aim*.55
			elif distance<1.75:move=-aim*.4
		p.forced={"move":move,"jump":jump,"hold":jump or (jumped and battle.motion=="attack" and battle.age<1.15)}
		await physics_frame
		if i%150==0:print("MAIN ENGAGING DODGE ",i," gap ",distance," age ",battle.age," role ",battle.motion," phase ",battle.phase_step.state()," hp ",battle.snapshot().owner_hp)
	p.forced={"move":Vector3.ZERO};return false
func native_six(p,battle)->bool:
	var previous:int=battle.snapshot().actual_pet_contacts
	var observed:Array=[]
	for i in 4200:
		if not is_instance_valid(battle) or p.death_active:return false
		var hit:int=battle.snapshot().actual_pet_contacts
		if hit>previous:
			observed.append(p.snow_ram_epoch)
			check(hit==previous+1,"automatic actual stronger mapped contact "+str(hit))
			previous=hit
		if hit==6:
			p.forced={"move":Vector3.ZERO}
			var distinct:Dictionary={}
			for e in observed:distinct[e]=true
			return observed.size()==6 and distinct.size()==6
		var delta:Vector3=(battle.global_position-p.global_position).slide(Vector3.UP)
		var distance:float=delta.length();var aim:Vector3=delta.normalized()
		var move:Vector3=Vector3.ZERO;var press=false;var held=false;var jump=false
		if battle.phase_step.busy():
			if p.winding:held=false
		elif p.winding:
			move=aim;held=p.wind_t<.35
		elif p.charging>0. or p.butt>0.:
			move=aim
		elif battle.motion=="recoil" or battle.motion=="yield":
			if distance<2.7:move=-aim*.6
			elif distance>3.1:move=aim*.5
		elif battle.motion=="attack" and battle.age>=.62 and battle.age<1.1:
			if p.is_on_floor():jump=true
			move=-aim*.3
		elif not p.is_on_floor():move=aim*.25
		elif distance>2.85:move=aim*.65
		elif distance<2.2:move=-aim*.65
		elif p.facing.dot(aim)<.6:move=aim*.35
		else:
			move=aim;press=true;held=true
		p.forced={"move":move,"action":press,"action_held":held,"jump":jump,"hold":jump,"sprint":false}
		await physics_frame
		if i%180==0:print("MAIN ENGAGING COMBAT ",i," gap ",distance," attack age ",battle.age," role ",battle.motion," phase ",battle.phase_step.state()," hp ",battle.snapshot().owner_hp," contacts ",hit)
	p.forced={"move":Vector3.ZERO};return false
func run()->void:
	seed(42);SURVEY=load("res://scripts/world/niu_hu_site_survey.gd")
	main=load("res://scenes/main.tscn").instantiate();main.force_mobile_budget=true
	root.add_child(main);current_scene=main
	while main.pause==null or not main.is_processing():await process_frame
	main.start(1,0);await frames(30)
	g=root.get_node("Game");lv=main.level;chart=main.exploration_map;space=lv.get_world_3d().direct_space_state
	runtime=main.get_node_or_null("MartyDisturbanceRuntime");mirror=runtime.mirror
	var a=main.player(1);var b=main.player(2);var p=a.pet;var passive=b.pet
	check(is_instance_valid(mirror) and not mirror.review and not mirror.battle_review and not mirror.prepared and not mirror.engaging_review,"actual Main publicly dormant before explicit engaging review")
	g.mansion_entry.restore({"version":1,"hits":3,"intro_seen":true});await frames(15)
	var mansion=lv.get_node("ScaryMansion");var spec=load("res://scripts/rider_waite_guide_plan.gd").spec_by_id(LEDGER.MARTY_ID)
	place(passive,mansion.to_global(Vector3(-5,0,-6.))+Vector3.UP*.15);place(p,mansion.to_global(Vector3(0,0,-6.))+Vector3.UP*.15)
	await frames(20)
	check(await walk_line(p,[mansion.to_global(spec.local+Vector3(-2.,0.,0.))]),"actual hero physically approaches authentic Marty")
	await tap(p,1)
	check(g.marty_disturbance.row(1).has_talisman and not g.marty_disturbance.row(2).has_talisman,"actual authentic personal device from Marty")
	check(mirror.enable_engaging_battle_review(),"explicit local native engaging review only")
	var ret=SURVEY.inspect_return(lv,chart)
	check(ret.return_ready,"existing actual ordinary Lantern pads")
	if not ret.return_ready:await finish_main();return
	for i in 2400:
		if mirror.prepared:break
		await process_frame
	check(mirror.prepared and not mirror.room.visible and not is_instance_valid(mirror.battle_actor),"actual copied region prewarmed hidden")
	if not mirror.prepared:await finish_main();return
	var base_economy=economy();var passive_position=passive.global_position;var passive_env=b.cam.cam.environment
	var floor=SURVEY.floor_at(lv,runtime.TRACE_POINT);var graph=build_graph();var target=graph.get_closest_point(floor.position);var from=graph.get_closest_point(ret.pads[0]-Vector3.UP)
	var route=graph.get_point_path(from,target)
	place(p,ret.pads[0]);await frames(30)
	check(await walk(p,route),"ordinary actual source shoulder physical route")
	await frames(6)
	check(is_instance_valid(runtime._trace),"actual discovered native tear")
	if not is_instance_valid(runtime._trace):await finish_main();return
	var original=p.global_position
	check(await use_inventory(1),"actual owned Inventory opens private realm")
	await frames(45)
	check(mirror.owns(p) and await wait_battle(),"genuine native engaging actor mounted after actual owner arrival")
	if not mirror.owns(p) or not is_instance_valid(mirror.battle_actor):await finish_main();return
	var battle=mirror.battle_actor
	check(battle.snapshot().sequence.remaining_review_contacts==6 and battle.phase_step!=null,"actual engaging boss uses six-contact balance and phase controller")
	var original_boss=battle.global_position
	var paths=mirror_graph(mirror,p);var path=paths.get_point_path(paths.get_closest_point(p.global_position),paths.get_closest_point(lane(-6.,0.)))
	check(path.size()>2 and await walk(p,path),"actual owner walks original copied path to engaging arena edge")
	# Autonomous phase initiation, not begin_phase_step called by harness.
	for i in 360:
		if battle.phase_step.completed>0:break
		if p.death_active:break
		await physics_frame
	check(battle.phase_step.completed>0 and battle.global_position.distance_to(original_boss)>1.8,"actual runtime automatically telegraphs/rebases native creature toward approaching owner")
	if p.death_active or battle.phase_step.completed==0:await finish_main();return
	check(await native_dodge(p,battle),"actual runtime authored attack can be evaded with normal mapped jump")
	check(await native_six(p,battle),"actual automatic six distinct physical owner attack epochs")
	if p.death_active or battle.snapshot().actual_pet_contacts!=6:await finish_main();return
	check(await wait_role(battle) and battle.snapshot().sequence.phase==5,"actual stronger battle reaches genuine yielded state")
	var away:Vector3=(p.global_position-battle.global_position).slide(Vector3.UP).normalized()
	var near=battle.global_position+away*2.2
	check(await walk_line(p,[near]),"actual owner walks into native device reach")
	check(await use_inventory(1),"actual personal Inventory submits stabilization against yielded engaging actor")
	check(await wait_role(battle) and battle.snapshot().sequence.complete_review and not g.marty_disturbance.has_stabilized_niu(1),"actual native final stabilization marker, still no normal receipt")
	check(await near_original_return(p),"actual copied path from dynamic destination to counterpart tear")
	await tap(p,1);await frames(45)
	check(not mirror.owns(p) and p.global_position.distance_to(original)<1.2 and not is_instance_valid(mirror.battle_actor) and not mirror.room.visible,"actual ordinary source return and engaging actor cleanup")
	check(passive.global_position.distance_to(passive_position)<1. and b.cam.cam.environment==passive_env and not g.marty_disturbance.has_stabilized_niu(2) and economy()==base_economy,"actual passive seat and all other quest/checkpoint/economy state unchanged")
	check(await use_inventory(1),"actual repeat review Inventory after normal return")
	await frames(45)
	check(mirror.owns(p) and await wait_battle(),"actual fresh engaging actor on repeat")
	if not mirror.owns(p) or not is_instance_valid(mirror.battle_actor):await finish_main();return
	battle=mirror.battle_actor
	check(battle.snapshot().owner_hp==3 and battle.snapshot().sequence.remaining_review_contacts==6 and battle.phase_step.completed==0,"actual fresh encounter, no previous pressure/hit state survives")
	paths=mirror_graph(mirror,p);path=paths.get_point_path(paths.get_closest_point(p.global_position),paths.get_closest_point(lane(-6.,0.)))
	check(path.size()>2 and await walk(p,path),"actual repeated original copied physical approach")
	var hit_count=0;var ko=false
	for i in 2200:
		if not is_instance_valid(battle):break
		hit_count=maxi(hit_count,int(battle.snapshot().actual_beast_hits))
		if p.death_active:ko=true;break
		var delta:Vector3=(battle.global_position-p.global_position).slide(Vector3.UP)
		var move:=Vector3.ZERO
		if not battle.phase_step.busy() and delta.length()>2.0:move=delta.normalized()*.55
		p.forced={"move":move}
		await physics_frame
		if i%180==0:print("MAIN ENGAGING KO ",i," actual hits ",hit_count," native owner hp ",battle.snapshot().owner_hp)
	p.forced={"move":Vector3.ZERO}
	check(ko and hit_count==3,"actual automatic stronger native authored attack three times causes native Pet KO")
	for i in 480:
		if not p.death_active and not mirror.owns(p):break
		await physics_frame
	check(not mirror.owns(p) and not p.death_active and p.global_position.distance_to(g.checkpoint_spawn_for(1))<2.,"actual automatic KO returns existing ordinary personal kettle")
	check(not is_instance_valid(mirror.battle_actor) and not mirror.room.visible and a.cam.cam.far!=95. and passive.global_position.distance_to(passive_position)<1. and b.cam.cam.environment==passive_env and economy()==base_economy and not g.marty_disturbance.has_stabilized_niu(1),"actual repeat KO clears dynamic actor/phase/private view and all progression remains no grant")
	await finish_main()
