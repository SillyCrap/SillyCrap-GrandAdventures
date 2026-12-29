extends "res://tests/niu_actual_main_engaging_battle_qa.gd"
## Actual native disposable local campaign candidate. No debug review entry,
## direct damage, detached wallet or inserted stabilization grant.
func run()->void:
	seed(42);SURVEY=load("res://scripts/world/niu_hu_site_survey.gd")
	main=load("res://scenes/main.tscn").instantiate();main.force_mobile_budget=true
	root.add_child(main);current_scene=main
	while main.pause==null or not main.is_processing():await process_frame
	main.start(4,0);await frames(30)
	g=root.get_node("Game");lv=main.level;chart=main.exploration_map;space=lv.get_world_3d().direct_space_state
	runtime=main.get_node_or_null("MartyDisturbanceRuntime");mirror=runtime.mirror
	check(main.players.size()==5 and mirror.campaign_available() and not mirror.review and not mirror.battle_review,"actual supported five local seat resident campaign, no debug review")
	if main.players.size()!=5 or not mirror.campaign_available():await finish_main();return
	var p=main.player(1).pet;var p5=main.player(5).pet
	check(p.who=="stiffles" and p5.who=="alf","actual current original P1 Stiffles and P5 Alf models")
	g.mansion_entry.restore({"version":1,"hits":3,"intro_seen":true});await frames(15)
	var mansion=lv.get_node("ScaryMansion");var spec=load("res://scripts/rider_waite_guide_plan.gd").spec_by_id(LEDGER.MARTY_ID)
	for slot in range(2,6):
		place(main.player(slot).pet,mansion.to_global(Vector3(-5.+float(slot-2)*3.,0,-8.))+Vector3.UP*.15)
	place(p,mansion.to_global(Vector3(0,0,-6.))+Vector3.UP*.15);await frames(35)
	check(await walk_line(p,[mansion.to_global(spec.local+Vector3(-2.,0.,0.))]),"actual P1 physically approaches authentic Marty")
	await tap(p,1)
	check(g.marty_disturbance.row(1).has_talisman and not g.marty_disturbance.row(5).has_talisman,"actual personal P1 device, no P5 possession")
	var ret=SURVEY.inspect_return(lv,chart)
	check(ret.return_ready,"actual ordinary existing five-seat native Lantern pad survey")
	if not ret.return_ready:await finish_main();return
	for i in 2400:
		if mirror.prepared:break
		await process_frame
	check(mirror.prepared and not mirror.room.visible and not is_instance_valid(mirror.battle_actor),"actual normal campaign automatically prewarms hidden source scene")
	if not mirror.prepared:await finish_main();return
	var other_positions={};var other_env={}
	for slot in range(2,6):other_positions[slot]=main.player(slot).pet.global_position;other_env[slot]=main.player(slot).cam.cam.environment
	var base_economy=economy()
	var floor=SURVEY.floor_at(lv,runtime.TRACE_POINT);var graph=build_graph();var target=graph.get_closest_point(floor.position);var from=graph.get_closest_point(ret.pads[0]-Vector3.UP)
	var route=graph.get_point_path(from,target)
	place(p,ret.pads[0]);await frames(30)
	check(await walk(p,route),"actual normal owner original shoulder physical route")
	await frames(6)
	check(is_instance_valid(runtime._trace),"actual normal discovered native tear")
	if not is_instance_valid(runtime._trace):await finish_main();return
	var original=p.global_position
	check(await use_inventory(1),"actual normal owned Inventory command enters realm without debug review")
	await frames(45)
	check(mirror.owns(p) and await wait_battle() and mirror._campaign_visit(),"actual normal campaign native actor mounted after owner arrival")
	if not mirror.owns(p) or not is_instance_valid(mirror.battle_actor):await finish_main();return
	var battle=mirror.battle_actor;var lease=mirror.battle_lease
	check(battle.campaign_authorized and battle.snapshot().sequence.remaining_review_contacts==6 and battle.phase_step!=null,"actual production actor exact campaign authority and stronger phase balance")
	check(not mirror.authorizes_campaign_actor(battle,p5,5,lease),"actual foreign P5 cannot assume P1 campaign lease")
	var owner_mask=mirror.room.review_render_mask
	check(owner_mask==(1<<10) and (main.player(1).cam.cam.cull_mask&owner_mask)!=0 and range(2,6).all(func(n):return (main.player(n).cam.cam.cull_mask&owner_mask)==0),"actual P1 visible realm private bit excluded from all four unrelated local cameras")
	check(not main.net.host() and not main.net.join("127.0.0.1") and main.net.mode==0 and main.net.status.contains("dimensional realm") and mirror.owns(p),"actual normal network host and join refuse active private realm with clear status, no stranded owner")
	var old_boss=battle.global_position
	var paths=mirror_graph(mirror,p);var path=paths.get_point_path(paths.get_closest_point(p.global_position),paths.get_closest_point(lane(-6.,0.)))
	check(path.size()>2 and await walk(p,path),"actual normal owner physically walks copied realm toward battle")
	for i in 360:
		if battle.phase_step.completed>0 or p.death_active:break
		await physics_frame
	check(battle.phase_step.completed>0 and battle.global_position.distance_to(old_boss)>1.8,"actual normal actor autonomous dimensional pressure")
	check(battle.phase_step.native_audio_events>=2,"native phase warning/arrival invoked existing original spatial whoosh source")
	if p.death_active or battle.phase_step.completed==0:await finish_main();return
	check(await native_dodge(p,battle),"actual normal authored ground attack and mapped jump dodge")
	check(battle.snapshot().native_audio_events>=1,"genuine weighted paw ground marker invoked existing original spatial impact sound")
	check(await native_six(p,battle),"actual normal six distinct mapped player contacts")
	if p.death_active or battle.snapshot().actual_pet_contacts!=6:await finish_main();return
	check(await wait_role(battle) and battle.snapshot().sequence.phase==5,"actual original source yielded state")
	var away=(p.global_position-battle.global_position).slide(Vector3.UP).normalized()
	check(await walk_line(p,[battle.global_position+away*2.2]),"actual normal owner approaches yielded source device reach")
	check(await use_inventory(1),"actual normal Inventory triggers genuine stabilization")
	await wait_role(battle)
	check(battle.snapshot().sequence.complete_review and battle.snapshot().awarded and g.marty_disturbance.has_stabilized_niu(1) and g.marty_disturbance.row(1).has_talisman,"actual production final native marker commits real live personal stabilization receipt exactly once")
	check(range(2,6).all(func(n):return not g.marty_disturbance.has_stabilized_niu(n)),"no unrelated seat credit")
	check(battle.sealed_receipt_for_disposable_fixture()==null and not g.marty_disturbance.record_verified_niu(battle,p,lease,RefCounted.new()),"actual normal actor has no debug token and rejects fabricated repeated receipt")
	check(LEDGER.journal_rows(g.marty_disturbance.row(1))[0].detail.contains("Four disturbances remain") and LEDGER.journal_rows(g.marty_disturbance.row(1))[0].status=="Active","actual personal journal Niu Hu stabilized, four unresolved")
	check(await near_original_return(p),"actual normal owner physically returns to counterpart tear")
	await tap(p,1);await frames(45)
	check(not mirror.owns(p) and p.global_position.distance_to(original)<1.2 and not is_instance_valid(mirror.battle_actor),"actual normal source exact return and actor lease cleanup")
	check(economy()==base_economy and range(2,6).all(func(n):return main.player(n).pet.global_position.distance_to(other_positions[n])<1. and main.player(n).cam.cam.environment==other_env[n]),"other local seats remain original world without camera or economy/checkpoint changes")
	var save=load("res://scripts/save_game.gd");var save_path="user://native_niu_local_campaign_disposable.json"
	check(save.save(main,save_path),"actual normal SaveGame writes genuine awarded owner ledger in disposable test only")
	var row=JSON.parse_string(FileAccess.get_file_as_string(save_path))
	check(row is Dictionary and row.wallets["1"].marty_disturbance.stabilized_ids==[LEDGER.TRACE_ID] and row.wallets["5"].get("marty_disturbance",{}).get("stabilized_ids",[]).is_empty(),"actual saved serialized canonical owner receipt, no P5 or other unearned receipt")
	g.marty_disturbance.reset()
	check(save.load_into(main,save_path) and g.marty_disturbance.has_stabilized_niu(1) and not g.marty_disturbance.has_stabilized_niu(5),"actual normal SaveGame loader restores owner receipt")
	await frames(20)
	check(not is_instance_valid(runtime._trace),"actual already stabilized owner does not respawn original tear")
	check(await use_inventory(1),"actual ordinary completed owner Inventory replay button")
	var locked=main.menu_for(1)
	check(is_instance_valid(locked) and locked._jui_local_result=="locked" and locked._talisman_note.text.contains("Niu Hu stabilized"),"actual ordinary received receipt prevents replay and UI keeps permanent device")
	if is_instance_valid(locked):locked.close()
	check(not mirror.owns(p) and not is_instance_valid(mirror.battle_actor) and g.marty_disturbance.row(1).has_talisman,"completed owner cannot remount realm or consume device")
	# The precise third witness proved the ordinary checkpoint Bear can
	# still injure/knock P1 in its real public radius while P5 visits. That
	# is intended and not Niu Hu leakage. Use a quiet native original
	# off-road flank physically outside the actual old kettle Bear range;
	# no disabling, health reset, immunity or position override.
	var public_p5=graph.get_point_path(graph.get_closest_point(ret.pads[4]-Vector3.UP),target)
	var p1_quiet=_quiet_original_path(p,graph,public_p5,ret.center)
	check(p1_quiet.size()>2 and await walk(p,p1_quiet),"actual completed owner physically walks original connected quiet flank, apart from the old kettle's ordinary live Bear and P5 route")
	if p1_quiet.size()<3:await finish_main();return
	await frames(12)
	check(p.global_position.distance_to(SURVEY.RETURN_FIRE)>28. and p.global_position.distance_to(ret.center)>28. and p.global_position.distance_to(floor.position)>8.,"actual quiet original physical seat beyond real ordinary Bear participant radius, not at trace")
	print("P1 ORIGINAL QUIET NATIVE FOOTING ",p.global_position," old kettle ",SURVEY.RETURN_FIRE," actual Bear site ",main.story.checkpoint_bear.site," anchor ",main.story.checkpoint_bear.anchor," source injury ",p._injury_sources)
	# High-index local seat exercises actual authenticated independent route
	# and private frame, deliberately exits unresolved rather than claiming
	# arbitrary helper credit. P1 remains physically in ordinary world.
	place(p5,mansion.to_global(Vector3(0,0,-6.))+Vector3.UP*.15);await frames(20)
	check(await walk_line(p5,[mansion.to_global(spec.local+Vector3(-2.,0.,0.))]),"actual P5 original Alf approaches authentic Marty independently")
	await tap(p5,5)
	check(g.marty_disturbance.row(5).has_talisman and not g.marty_disturbance.has_stabilized_niu(5),"actual P5 own receipt unearned and device independently granted")
	var p1_before_ordinary_p5_route=p.global_position
	place(p5,ret.pads[4]);await frames(30)
	var route5=public_p5
	check(route5.size()>2 and await walk(p5,route5),"actual P5 physically walks independent ordinary route with original Alf body")
	await frames(6)
	check(is_instance_valid(runtime._trace),"actual unresolved P5 causes original tear to become available")
	if not is_instance_valid(runtime._trace):await finish_main();return
	var p5source=p5.global_position
	# Sample after P5's ordinary real path across the same public approach;
	# any normal-world bump/terrain settling before activation is not a
	# private realm effect. No player position or input is changed here.
	var p1source=p.global_position;var p1_camera_before=main.player(1).cam.cam.environment
	var p1_state=_passive_state(p)
	var p1_modal_before=main.menu_for(1)!=null or main.ferry_input_blocked(1)
	print("P1 STATE BEFORE P5 INVENTORY ",p1_state," tree paused ",paused," actual P1 actor ",main.player(1).pet==p," menu ",main.menu_for(1)!=null)
	print("P1 BEFORE P5 ACTIVATION ",p1source," earlier ordinary route position ",p1_before_ordinary_p5_route," distance ",p1source.distance_to(p1_before_ordinary_p5_route)," P1 receipt ",g.marty_disturbance.row(1)," P5 ",g.marty_disturbance.row(5))
	check(g.marty_disturbance.has_stabilized_niu(1) and not g.marty_disturbance.has_stabilized_niu(5) and not p.has_meta("niu_mirror_review"),"completed P1 ordinary source and separate P5 unresolved before actual activation")
	check(p1source.distance_to(SURVEY.RETURN_FIRE)>28. and (main.story.checkpoint_bear.site.is_empty() or p1source.distance_to(main.story.checkpoint_bear.anchor)>28.),"actual P1 remains outside source real checkpoint-Bear participant radius before P5 realm")
	check(p.get_injury_health(&"niu_native_battle_review")==3,"actual passive P1 has no Niu Hu injury before P5 use")
	check(await _use_inventory_with_passive_trace(5,p),"actual P5 independently uses real Inventory button")
	await frames(45)
	check(mirror.owns(p5) and await wait_battle() and mirror._campaign_visit(),"actual P5 native campaign private realm and actor")
	if not mirror.owns(p5) or not is_instance_valid(mirror.battle_actor):await finish_main();return
	owner_mask=mirror.room.review_render_mask
	check(owner_mask==(1<<14) and (main.player(5).cam.cam.cull_mask&owner_mask)!=0 and range(1,5).all(func(n):return (main.player(n).cam.cam.cull_mask&owner_mask)==0),"actual P5 high-index view uses correct owner-only private bit, all other views exclude")
	print("P1 DURING P5 ACTIVE ",p.global_position," prior ",p1source," distance ",p.global_position.distance_to(p1source)," P1 receipt ",g.marty_disturbance.row(1)," P5 ",g.marty_disturbance.row(5)," lease ",mirror.owns(p)," meta ",p.has_meta("niu_mirror_review")," camera unchanged ",main.player(1).cam.cam.environment==p1_camera_before)
	check(p.global_position.distance_to(p1source)<1. and p.global_position.distance_to(mirror.REVIEW_ORIGIN)>100. and not mirror.owns(p) and not p.has_meta("niu_mirror_review") and main.player(1).cam.cam.environment==p1_camera_before,"actual completed P1 remains at ordinary position with same camera and no private lease during independent P5 realm")
	check(g.marty_disturbance.has_stabilized_niu(1) and not g.marty_disturbance.has_stabilized_niu(5),"actual P1 retains genuine receipt and P5 remains separately unresolved during visit")
	check(p.get_injury_health(&"niu_native_battle_review")==3 and (main.story.checkpoint_bear.site.is_empty() or p.global_position.distance_to(main.story.checkpoint_bear.anchor)>28.),"actual passive P1 remains free from Niu Hu injury and outside ordinary live Bear radius")
	var p1_after=_passive_state(p)
	print("P1 STATE DURING P5 REALM ",p1_after," before ",p1_state," actual P1 actor ",main.player(1).pet==p," P1 actual menu ",main.menu_for(1)!=null," tree paused ",paused)
	for key in p1_state:
		if key=="menu_input_blocked":continue
		check(p1_after[key]==p1_state[key],"actual completed P1 unchanged "+str(key)+" "+str(p1_state[key])+" => "+str(p1_after[key]))
	# This is derived by the existing _refresh_menu_pause implementation,
	# not an encounter-owned field. Require the actual current own-seat
	# modal result, never a stale flag or cross-seat block.
	var p1_modal_after=main.menu_for(1)!=null or main.ferry_input_blocked(1)
	check(p1_after.menu_input_blocked==p1_modal_after and not p1_modal_after,"actual completed P1 ordinary modal block correctly derived from own menu/ferry/arcade: prior actual "+str(p1_state.menu_input_blocked)+" expected "+str(p1_modal_before)+", actual "+str(p1_after.menu_input_blocked)+" expected "+str(p1_modal_after))
	check(main.player(1).pet==p and main.menu_for(1)==null and not paused,"actual same P1 ordinary actor and local split world remains running")
	await tap(p5,5);await frames(45)
	check(not mirror.owns(p5) and p5.global_position.distance_to(p5source)<1.2 and not is_instance_valid(mirror.battle_actor) and not g.marty_disturbance.has_stabilized_niu(5),"actual P5 deliberate retreat physically returns original source without helper/capture receipt")
	check(main.dungeon_prepare_network() and not mirror.prepared and not is_instance_valid(mirror.room),"actual idle hidden private realm safely disposed through existing LAN prepare path")
	# Disposable local native host instance only, no unrelated client or
	# user network. Same authenticated source host path; unsupported realm
	# stays available only on offline local and never consumes the talisman.
	var hosted=main.net.host()
	check(hosted and main.net.mode==main.net.Mode.HOST and not mirror.campaign_available(),"actual native LAN host can start after safe ordinary return, unsupported realm capability false")
	if hosted:
		await frames(15)
		check(await use_inventory(5),"actual unresolved owner Inventory command in real LAN-host profile")
		var unsupported=main.menu_for(5)
		check(is_instance_valid(unsupported) and unsupported._jui_local_result=="talisman_dormant" and unsupported._talisman_note.text.contains("offline local resident"),"real unsupported LAN profile receives clear fail-closed normal Inventory status")
		if is_instance_valid(unsupported):unsupported.close()
		check(not mirror.owns(p5) and not is_instance_valid(mirror.battle_actor) and g.marty_disturbance.row(5).has_talisman and not g.marty_disturbance.has_stabilized_niu(5),"unsupported native host use never mounts realm, consumes device or creates capture")
		main.net.stop()
	await finish_main()

func _passive_state(p)->Dictionary:
	return {"controlled":p.controlled,"fainted":p.fainted,"death_active":p.death_active,"frozen":p.frozen,"menu_input_blocked":p.menu_input_blocked,"roster_dormant":p.roster_dormant,"death_serial":p.death_serial,"injury_feedback_sources":p._injury_sources.duplicate(true)}
func _trace_passive(label:String,p)->void:
	print("P1 STATE "+label+" ",_passive_state(p)," actual seat actor ",main.player(1).pet==p," P1 own menu ",main.menu_for(1)!=null," P5 own menu ",main.menu_for(5)!=null," tree paused ",paused," pos ",p.global_position," actual ordinary modal ",main.ferry_input_blocked(1)," actual opening token ",p.has_meta("opening_cinematic_token")," current metadata ",p.get_meta_list())
func _use_inventory_with_passive_trace(slot:int,p)->bool:
	_trace_passive("IMMEDIATE BEFORE P5 OPEN",p)
	main.open_menu(slot)
	_trace_passive("AFTER P5 OPEN SYNCHRONOUS",p)
	await process_frame
	var menu=main.menu_for(slot)
	if menu==null:return false
	_trace_passive("AFTER P5 OPEN FRAME",p)
	menu._show("inventory");await process_frame;menu._jui_refresh()
	_trace_passive("AFTER P5 INVENTORY PAGE",p)
	var use=menu._talisman_button
	if not is_instance_valid(use) or not use.visible or use.disabled:return false
	use.pressed.emit()
	_trace_passive("AFTER ACTUAL P5 PRESS SYNCHRONOUS",p)
	await frames(8)
	_trace_passive("AFTER ACTUAL P5 PRESS 8 FRAMES",p)
	return true

func _quiet_original_path(p,graph:AStar3D,p5_path:PackedVector3Array,kettle:Vector3)->PackedVector3Array:
	var current=graph.get_closest_point(p.global_position)
	var candidates:Array=[]
	for id in graph.get_point_ids():
		var at=graph.get_point_position(id)
		if at.distance_to(SURVEY.RETURN_FIRE)<29. or at.distance_to(kettle)<29. or at.distance_to(Vector3(runtime.TRACE_POINT.x,at.y,runtime.TRACE_POINT.y))<9.:continue
		if not main.story.checkpoint_bear.site.is_empty() and at.distance_to(main.story.checkpoint_bear.anchor)<29.:continue
		var spacing=INF
		for point in p5_path:spacing=minf(spacing,at.distance_to(point))
		if spacing<6.:continue
		# Closest verified quiet graph candidate to current original source:
		# no guessed point, native fitted vertices from actual existing land.
		candidates.append([at.distance_to(p.global_position),id,spacing])
	candidates.sort_custom(func(a,b):return a[0]<b[0])
	for row in candidates:
		var path=graph.get_point_path(current,row[1])
		if path.size()>2:
			print("P1 NATIVE QUIET PATH ",path.size()," endpoint ",path[-1]," P5 route separation ",row[2]," old kettle distance ",path[-1].distance_to(SURVEY.RETURN_FIRE))
			return path
	return PackedVector3Array()
