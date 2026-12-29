extends "res://tests/niu_actual_main_battle_review_qa.gd"
## Genuine actual solo Main Inventory/companion path; no campaign grant.
func run()->void:
	seed(42)
	SURVEY=load("res://scripts/world/niu_hu_site_survey.gd")
	main=load("res://scenes/main.tscn").instantiate();main.force_mobile_budget=true
	root.add_child(main);current_scene=main
	while main.pause==null or not main.is_processing():await process_frame
	main.start(0,0);await frames(30)
	g=root.get_node("Game");lv=main.level;chart=main.exploration_map;space=lv.get_world_3d().direct_space_state
	runtime=main.get_node_or_null("MartyDisturbanceRuntime");mirror=runtime.mirror
	var a=main.player(1);var p=a.pet;var companion=main.larry if p==main.stiffles else main.stiffles
	check(main.players.size()==1 and not companion.controlled and companion.friend==p and not companion.roster_dormant,"actual native solo with ordinary unseated companion")
	check(is_instance_valid(mirror) and not mirror.review and not mirror.battle_review and not mirror.prepared,"actual public mirror remains dormant")
	g.mansion_entry.restore({"version":1,"hits":3,"intro_seen":true});await frames(15)
	var mansion=lv.get_node("ScaryMansion");var spec=load("res://scripts/rider_waite_guide_plan.gd").spec_by_id(LEDGER.MARTY_ID)
	place(p,mansion.to_global(Vector3(0,0,-6.))+Vector3.UP*.15);place(companion,mansion.to_global(Vector3(-5,0,-6.))+Vector3.UP*.15);companion.forced.clear()
	await frames(20)
	check(await walk_line(p,[mansion.to_global(spec.local+Vector3(-2.,0.,0.))]),"actual solo physically approaches authentic Marty")
	await tap(p,1)
	check(g.marty_disturbance.row(1).has_talisman,"actual solo owned device granted by Marty")
	check(mirror.enable_native_battle_review(),"explicit offline solo native review permitted, no public gate")
	var ret=SURVEY.inspect_return(lv,chart)
	check(ret.return_ready,"native existing ordinary Lantern pad certified")
	if not ret.return_ready:await finish_main();return
	for i in 2400:
		if mirror.prepared:break
		await process_frame
	check(mirror.prepared and not mirror.room.visible,"actual solo prewarm hidden")
	if not mirror.prepared:await finish_main();return
	var base_economy=economy()
	var floor=SURVEY.floor_at(lv,runtime.TRACE_POINT)
	var graph=build_graph();var target=graph.get_closest_point(floor.position);var from=graph.get_closest_point(ret.pads[0]-Vector3.UP)
	var route=graph.get_point_path(from,target)
	place(p,ret.pads[0]);place(companion,ret.pads[4]);companion.forced.clear();await frames(30)
	check(await walk(p,route),"actual native solo original shoulder approach")
	await frames(6)
	check(is_instance_valid(runtime._trace),"actual native physical tear resident")
	if not is_instance_valid(runtime._trace):await finish_main();return
	var original=p.global_position;var buddy_source=companion.global_position
	check(await use_inventory(1),"actual solo Inventory opens and closes to enter realm")
	await frames(45)
	check(mirror.owns(p) and await wait_battle() and main.menu_for(1)==null and not paused,"actual solo private realm and real actor after native pause closes")
	if not mirror.owns(p) or not is_instance_valid(mirror.battle_actor):await finish_main();return
	var actor=mirror.battle_actor
	check(not companion.has_meta("niu_mirror_review") and companion.global_position.distance_to(mirror.REVIEW_ORIGIN)>100. and companion.friend==p,"actual ordinary sidekick does not acquire private realm lease")
	check(await reach_battle(p),"actual solo native copied path")
	check(await physical_charge(p,actor),"actual solo native first mapped hit")
	await wait_role(actor)
	check(await physical_charge(p,actor),"actual solo native distinct second mapped hit")
	await wait_role(actor)
	check(actor.snapshot().sequence.phase==5,"actual solo yielded state")
	if actor.snapshot().sequence.phase!=5:await finish_main();return
	check(await walk_line(p,[lane(0.,3.)]),"actual solo native device reach")
	check(await use_inventory(1),"actual solo Inventory stabilization closes pause")
	await wait_role(actor)
	check(actor.snapshot().sequence.complete_review and not g.marty_disturbance.has_stabilized_niu(1),"actual solo final marker, no public receipt")
	check(companion.global_position.distance_to(mirror.REVIEW_ORIGIN)>100. and companion.global_position.distance_to(buddy_source)<6.0 and not companion.controlled,"actual buddy remains in ordinary world throughout combat, no catch-up teleport")
	check(await near_original_return(p),"actual solo native copied route back")
	await tap(p,1);await frames(45)
	check(not mirror.owns(p) and p.global_position.distance_to(original)<1.2 and not companion.has_meta("niu_mirror_review"),"actual solo exact ordinary shoulder return, no lease")
	check(not is_instance_valid(mirror.battle_actor) and not p.has_meta("niu_mirror_review") and companion.friend==p and not companion.roster_dormant,"actual solo actor cleanup, ordinary companion following restored")
	check(base_economy==economy() and not g.marty_disturbance.has_stabilized_niu(1),"actual solo no capture grant")
	await finish_main()
