extends "res://tests/niu_mirror_visit_main_qa.gd"
## Actual full Main, original physical Marty and tear, native personal
## Inventory button, actual copied room and genuine native actor. Explicit
## debug battle review and detached actual Game receipt fixture only.
## Normal live Game cannot mint from review; explicit saved fixture is
## restored after the normal actual repeat/KO sequence for replay test.
var mirror
func lane(dx:float,z:float)->Vector3:
	return mirror.room.to_global(Vector3(dx,mirror.room.ground_y(dx,z),z))
func wait_role(battle,role:String="",limit:int=260)->bool:
	for i in limit:
		if not is_instance_valid(battle):return false
		if battle.snapshot().role==role:return true
		await physics_frame
	return is_instance_valid(battle) and battle.snapshot().role==role
func wait_battle()->bool:
	for i in 240:
		if is_instance_valid(mirror.battle_actor) and mirror.battle_actor.active:return true
		await physics_frame
	return false
func physical_charge(p,battle)->bool:
	var before:int=battle.snapshot().actual_pet_contacts
	if not await walk_line(p,[lane(0.,4.2)]):return false
	await frames(12)
	var aim:Vector3=(battle.global_position-p.global_position).slide(Vector3.UP).normalized()
	p.forced={"move":aim,"action":true,"action_held":true}
	for i in 24:
		await physics_frame
		if battle.snapshot().actual_pet_contacts>before:break
	p.forced={"move":aim,"action_held":false}
	for i in 110:
		await physics_frame
		if not is_instance_valid(battle) or p.death_active:return false
		if battle.snapshot().actual_pet_contacts>before:
			p.forced={"move":Vector3.ZERO};await frames(5);return true
	p.forced={"move":Vector3.ZERO};print("MAIN REAL RAM FAILED ",p.global_position," ",p.snow_ram_kind," ",battle.snapshot());return false
func reach_battle(p)->bool:
	var graph=mirror_graph(mirror,p)
	var mpath=graph.get_point_path(graph.get_closest_point(p.global_position),graph.get_closest_point(lane(0.,3.6)))
	check(mpath.size()>2,"actual copied room physical body-volume shoulder-to-beast approach")
	return mpath.size()>2 and await walk(p,mpath)
func near_original_return(p)->bool:
	var graph=mirror_graph(mirror,p)
	var route=graph.get_point_path(graph.get_closest_point(p.global_position),graph.get_closest_point(mirror.active.mirror_origin))
	return route.size()>2 and await walk(p,route)
func run()->void:
	seed(42)
	SURVEY=load("res://scripts/world/niu_hu_site_survey.gd")
	main=load("res://scenes/main.tscn").instantiate();main.force_mobile_budget=true
	root.add_child(main);current_scene=main
	while main.pause==null or not main.is_processing():await process_frame
	main.start(1,0);await frames(30)
	g=root.get_node("Game");lv=main.level;chart=main.exploration_map;space=lv.get_world_3d().direct_space_state
	runtime=main.get_node_or_null("MartyDisturbanceRuntime");mirror=runtime.mirror
	var a=main.player(1);var b=main.player(2);var p=a.pet;var p2=b.pet
	check(is_instance_valid(mirror) and not mirror.review and not mirror.battle_review and not mirror.prepared,"actual Main installed publicly dormant")
	g.mansion_entry.restore({"version":1,"hits":3,"intro_seen":true});await frames(15)
	var mansion=lv.get_node("ScaryMansion");var spec=load("res://scripts/rider_waite_guide_plan.gd").spec_by_id(LEDGER.MARTY_ID)
	place(p2,mansion.to_global(Vector3(-5,0,-6.))+Vector3.UP*.15);place(p,mansion.to_global(Vector3(0,0,-6.))+Vector3.UP*.15)
	await frames(20)
	check(await walk_line(p,[mansion.to_global(spec.local+Vector3(-2.,0.,0.))]),"actual hero physically approaches authentic Marty")
	await tap(p,1)
	check(g.marty_disturbance.row(1).stage==1 and g.marty_disturbance.row(1).has_talisman and not g.marty_disturbance.row(2).has_talisman,"authentic physical mapped Marty acceptance grants personal device only")
	check(mirror.enable_native_battle_review(),"explicit offline local full-Main battle review enabled")
	var ret=SURVEY.inspect_return(lv,chart)
	check(ret.return_ready,"native existing ordinary Lantern kettle pad certified")
	if not ret.return_ready:await finish_main();return
	for i in 2400:
		if mirror.prepared:break
		await process_frame
	check(mirror.prepared and not mirror.room.visible and not is_instance_valid(mirror.battle_actor),"prewarm hidden, no actor before actual device entrance")
	if not mirror.prepared:await finish_main();return
	var base_economy=economy()
	var floor=SURVEY.floor_at(lv,runtime.TRACE_POINT)
	var graph=build_graph();var target=graph.get_closest_point(floor.position);var from=graph.get_closest_point(ret.pads[0]-Vector3.UP)
	var source_route=graph.get_point_path(from,target)
	check(source_route.size()>2,"real original native shoulder approach graph")
	place(p,ret.pads[0]);await frames(30)
	check(await walk(p,source_route),"real controlled hero approaches actual discovered dimensional tear")
	await frames(6)
	check(is_instance_valid(runtime._trace),"actual physical tear resident before use")
	if not is_instance_valid(runtime._trace):await finish_main();return
	var original=p.global_position;var trace_id=runtime._trace.get_instance_id()
	var p2source=p2.global_position;var p2cam=b.cam.cam.environment;var p2far=b.cam.cam.far
	await tap(p,1)
	check(not mirror.owns(p) and not is_instance_valid(mirror.battle_actor) and g.marty_disturbance.row(1).stage==2,"actual plain B records residue only, no boss")
	var saved_quest=g.marty_disturbance.row(1).duplicate(true)
	check(runtime.request_talisman_use(p,2)=="unavailable","foreign seat request denied")
	check(await use_inventory(1),"actual personal Inventory button opens private mirror")
	await frames(45)
	check(mirror.owns(p) and await wait_battle(),"actual owner device entry mounts real native authored creature after arrival")
	if not mirror.owns(p) or not is_instance_valid(mirror.battle_actor):await finish_main();return
	var actor=mirror.battle_actor
	var mask=mirror.room.review_render_mask
	check(actor.model.scene_file_path==actor.MOTION.CURRENT_SOURCE and actor.skeleton.get_bone_count()==36 and actor.active,"authentic current source model and new native actor exist in mirror")
	check(actor.find_children("*","GeometryInstance3D",true,false).all(func(n):return n.layers==mask) and (a.cam.cam.cull_mask&mask)!=0 and (b.cam.cam.cull_mask&mask)==0,"actual new actor and ring only on owner's private render lease")
	check(p2.global_position.distance_to(p2source)<1. and b.cam.cam.environment==p2cam and b.cam.cam.far==p2far,"unrelated actual local seat location and view remain")
	check(is_instance_valid(runtime._trace) and runtime._trace.get_instance_id()==trace_id,"original real trace lease stays resident")
	check(await reach_battle(p),"actual owner walks through copied Lantern scene toward real creature")
	check(runtime.request_talisman_use(p,1)!="ok","cannot stabilize still fighting source")
	# If native proximity-triggered source attack has not already hit,
	# approach the real ground wave lane and let the actual actor decide.
	if actor.snapshot().actual_beast_hits==0:check(await walk_line(p,[lane(0.,3.)]),"actual owner steps within authored physical stamp lane")
	for i in 180:
		if actor.snapshot().actual_beast_hits>=1:break
		await physics_frame
	print("ACTUAL MAIN FIRST BATTLE ",actor.snapshot()," Pet ",p.global_position)
	check(actor.snapshot().actual_beast_hits==1 and actor.snapshot().owner_hp==2 and p.get_injury_health(actor.HEALTH_SOURCE)==2,"automatic real authored physical strike injures actual owner on Main")
	if p.death_active or actor.snapshot().owner_hp!=2:await finish_main();return
	check(await physical_charge(p,actor),"actual mapped owner charge physically contacts real source body")
	check(actor.snapshot().actual_pet_contacts==1,"actual owner slide counts one authentic native recoil")
	for i in 150:
		if actor.snapshot().sequence.remaining_review_contacts==1 and actor.snapshot().role!="recoil":break
		await physics_frame
	check(await physical_charge(p,actor),"second distinct mapped owner native charge contact")
	check(actor.snapshot().actual_pet_contacts==2,"two actual player contact receipts, not direct damage grant")
	check(await wait_role(actor),"authored yielding motion completes")
	check(actor.snapshot().sequence.phase==5,"actual yielded hold awaits deliberate device")
	if actor.snapshot().sequence.phase!=5:await finish_main();return
	check(await walk_line(p,[lane(0.,3.)]),"actual owner walks within real yielded device reach")
	check(await use_inventory(1),"actual real owned Inventory button submits stabilization")
	await frames(6)
	check(actor.snapshot().role=="stabilize" and actor.snapshot().device_visible and main.menu_for(1)==null,"actual Inventory route closes upon genuine device action and plays new stabilization")
	check(actor._device.find_children("*","GeometryInstance3D",true,false).all(func(n):return n.layers==mask),"actual dynamically spawned equipped device on exact owner's private render layer")
	check(await wait_role(actor),"native stabilization authored motion reaches final marker")
	check(actor.snapshot().sequence.complete_review and not actor.snapshot().awarded and not actor.snapshot().device_visible,"actual physical Main stabilization completes review only, no persistent capture")
	var token=actor.sealed_receipt_for_disposable_fixture()
	check(is_instance_valid(token),"real full Main Inventory stabilization's final native marker issues opaque token")
	check(not g.marty_disturbance.record_verified_niu(actor,p,mirror.battle_lease,token) and not g.marty_disturbance.has_stabilized_niu(1),"actual live Game production receipt gate denies even real verified review completion")
	check(not g.marty_disturbance.record_verified_niu_disposable_fixture(g,actor,p,mirror.battle_lease,token),"actual live Game cannot masquerade as disposable receipt target")
	var detached=load("res://scripts/game.gd").new()
	detached.restore_wallets(g.wallet_save())
	check(not detached.marty_disturbance.record_verified_niu_disposable_fixture(detached,actor,p2,mirror.battle_lease,token),"actual full Main unrelated seat cannot consume marker")
	check(detached.marty_disturbance.record_verified_niu_disposable_fixture(detached,actor,p,mirror.battle_lease,token),"same exact real owner/lease/device commits verified marker into explicit detached actual Game wallet only")
	check(detached.marty_disturbance.has_stabilized_niu(1) and not detached.marty_disturbance.has_stabilized_niu(2) and detached.marty_disturbance.row(1).has_talisman,"detached actual wallet has one personal canonical receipt and keeps permanent device")
	check(not detached.marty_disturbance.record_verified_niu_disposable_fixture(detached,actor,p,mirror.battle_lease,token) and actor.sealed_receipt_for_disposable_fixture()==null,"actual marker token consumes only once")
	var receipt_wallet=JSON.parse_string(JSON.stringify(detached.wallet_save()))
	detached.free()
	check(g.marty_disturbance.row(1)==saved_quest and not g.marty_disturbance.row(2).has_talisman and economy()==base_economy,"no capture/device consumption/Tarot or money/checkpoint changes")
	var save=load("res://scripts/save_game.gd")
	check(save.save(main,"user://niu_actual_battle_review_qa.json"),"normal actual SaveGame works without invented capture in review")
	check(await near_original_return(p),"actual owner walks back through native copied scene to counterpart tear")
	await tap(p,1);await frames(45)
	check(not mirror.owns(p) and p.global_position.distance_to(original)<1.2 and not mirror.room.visible and not is_instance_valid(mirror.battle_actor),"actual deliberate B exits exact source and clears native actor/private render")
	check(p.get_injury_health(actor.HEALTH_SOURCE)==3 if is_instance_valid(actor) else p.get_injury_health(&"niu_native_battle_review")==3,"review injury cleans on native exit")
	check(await use_inventory(1),"actual repeat personal Inventory action")
	await frames(45)
	check(mirror.owns(p) and await wait_battle(),"same source reentry mounts fresh actual actor")
	if not mirror.owns(p) or not is_instance_valid(mirror.battle_actor):await finish_main();return
	actor=mirror.battle_actor
	check(actor.snapshot().owner_hp==3 and actor.snapshot().actual_pet_contacts==0 and not actor.snapshot().device_visible,"fresh actor state after native prior completion/exit")
	check(await reach_battle(p),"real owner physically walks from counterpart toward fresh actual boss")
	# Actual nearby automatic authored strikes, never direct p.die.
	var reached_ko=false
	var last=0
	for attempt in 3:
		if not is_instance_valid(actor) or p.death_active:break
		if actor.snapshot().actual_beast_hits<=attempt:
			check(await walk_line(p,[lane(0.,3.)]),"real owner returns to actual strike lane for native standing hit")
		for i in 270:
			if not is_instance_valid(actor):break
			if actor.snapshot().actual_beast_hits>attempt or p.death_active:break
			await physics_frame
		if is_instance_valid(actor):last=actor.snapshot().actual_beast_hits
		check(last>=attempt+1,"real native authored source collision accepts hit "+str(attempt+1))
		if p.death_active:reached_ko=true;break
		if is_instance_valid(actor) and not await wait_role(actor):break
	check(reached_ko and last==3 and p.death_active,"actual third authored physical Main boss strike initiates native lethal Pet death")
	for i in 480:
		if not p.death_active and not mirror.owns(p):break
		await physics_frame
	check(not mirror.owns(p) and not p.death_active and p.global_position.distance_to(g.checkpoint_spawn_for(1))<2.,"actual Main KO returns to existing personal ordinary kettle and releases review")
	check(not is_instance_valid(mirror.battle_actor) and not mirror.room.visible and a.cam.cam.far!=95. and p2.global_position.distance_to(p2source)<1. and b.cam.cam.environment==p2cam,"actual actor/owner render/private state cleanup, passive seat unchanged")
	check(economy()==base_economy and g.marty_disturbance.row(1)==saved_quest,"actual repeat/KO cannot mint capture or alter quest/device/checkpoint")
	# Explicit disposable test saved-row fixture: no native production
	# receipt written to live Game above. Restore detached exact genuine
	# marker receipt only NOW, after actual normal return/KO preserved the
	# original live progression, to simulate loading that personal save.
	g.restore_wallets(receipt_wallet)
	check(g.marty_disturbance.has_stabilized_niu(1) and not g.marty_disturbance.has_stabilized_niu(2) and g.marty_disturbance.row(1).has_talisman,"actual Game wallet loader restores detached receipt only for intended owner")
	check(LEDGER.journal_rows(g.marty_disturbance.row(1))[0].detail.contains("Four disturbances remain") and LEDGER.journal_rows(g.marty_disturbance.row(1))[0].status=="Active","actual restored journal says Niu Hu stabilized and four unresolved")
	check(save.save(main,"user://niu_actual_stabilization_receipt_fixture.json"),"actual SaveGame writes the explicit disposable saved-row fixture")
	var serialized=JSON.parse_string(FileAccess.get_file_as_string("user://niu_actual_stabilization_receipt_fixture.json"))
	check(serialized is Dictionary and serialized.wallets["1"].marty_disturbance.stabilized_ids==[LEDGER.TRACE_ID] and serialized.wallets["2"].get("marty_disturbance",{}).get("stabilized_ids",[]).is_empty(),"actual saved JSON contains one correct personal Niu Hu receipt only")
	g.restore_wallets(serialized.wallets)
	check(g.marty_disturbance.has_stabilized_niu(1) and not g.marty_disturbance.has_stabilized_niu(2),"actual Game restores the explicit persisted save wallet roundtrip")
	# Same ordinary real Lantern approach, loaded-save test placement
	# starts on certified existing pad and walks physically to source.
	place(p,ret.pads[0]);await frames(30)
	check(await walk(p,source_route),"restored owner physically walks the normal real source route again")
	await frames(12)
	check(not is_instance_valid(runtime._trace) and not mirror.owns(p),"stabilized owner no longer produces the original tear")
	check(await use_inventory(1),"actual personal Inventory device action on restored completed owner")
	await frames(12)
	var replay_menu=main.menu_for(1)
	check(is_instance_valid(replay_menu) and replay_menu._jui_local_result=="locked" and replay_menu._talisman_note.text.contains("Niu Hu stabilized"),"actual restored owner Inventory replay refuses with accurate personal device status")
	check(not mirror.owns(p) and not mirror.room.visible and not is_instance_valid(mirror.battle_actor) and g.marty_disturbance.has_stabilized_niu(1) and g.marty_disturbance.row(1).has_talisman,"actual replay cannot reopen mirror, remount actor, consume device or duplicate receipt")
	if is_instance_valid(replay_menu):replay_menu.close()
	check(not g.marty_disturbance.has_stabilized_niu(2) and economy()==base_economy,"explicit restored test fixture creates no other-seat receipt, currency, Tarot, Jui or checkpoint change")
	await finish_main()
