extends "res://tests/doc_dungeon_lan_main_qa.gd"
## Separate real resident Main/Pet/ENet proof for Mountain of Knives.
## Native timed crossings and both arena guardians remain host-authority,
## but personal crossing credit must come from the actual guest's body.
const ID:="mountain_of_knives"
const TOOL:="knives_jade_fan"

var full_public_approach:=OS.get_environment("DUNGEON_LAN_KNIVES_FULL_APPROACH")=="1"
var peer_seen:=false
var guest_joined:=false

func wait_for(pred:Callable,seconds:=100.)->bool:
	var deadline:=Time.get_ticks_msec()+int(seconds*1000)
	while Time.get_ticks_msec()<deadline:
		if role=="host":
			if net.guests.size()>0:peer_seen=true
			if exists("guest_failed") or (peer_seen and net.guests.is_empty() and not exists("guest_expected_disconnect") and not exists("guest_done")):return false
		elif role=="guest":
			if net.is_guest():guest_joined=true
			if exists("host_failed") or (guest_joined and net.mode==0 and not exists("host_done")):return false
		if pred.call():return true
		await process_frame
	return false

func end(code:int)->void:
	if code!=0:
		mark(role+"_failed")
		if role=="guest" and is_instance_valid(net):
			mark("guest_done");net.stop()
			print("DUNGEON LAN ",role," RESULT ",pass_count,"/",pass_count+fail_count)
			quit(code);return
	await super.end(code)

func steer_road(from:Vector3,to:Vector3)->void:
	var yaw:float=main.player(1).cam.yaw
	var forward:=Vector3(-sin(yaw),0,-cos(yaw))
	var right:=Vector3(cos(yaw),0,-sin(yaw))
	var delta:= (to-from).slide(Vector3.UP)
	var move:=delta.normalized()*clampf(delta.length()*1.35,.28,1.)
	var x:=move.dot(right);var z:=move.dot(forward)
	for item:Array in [["p1_left",maxf(-x,0.)],["p1_right",maxf(x,0.)],["p1_up",maxf(z,0.)],["p1_down",maxf(-z,0.)]]:
		if float(item[1])>.01:Input.action_press(item[0],float(item[1]))
		else:Input.action_release(item[0])

## The physical native host body's latest authoritative snapshot is used
## only to choose real mapped directional controls, not to move the body.
## Continuous short waypoint following avoids repeatedly stopping a lagged
## remote avatar at every half-metre sample.
func guest_road(points:Array,tol:float,seconds:=150.)->bool:
	var i:=0;var best:=INF;var last_progress:=Time.get_ticks_msec();var limit:=last_progress+int(seconds*1000)
	while i<points.size() and Time.get_ticks_msec()<limit:
		var p=main.player(1).pet
		var observed:Vector3=p.net_pos if p.net_pos.is_finite() else p.global_position
		var goal:Vector3=points[i]
		var delta:Vector3=(goal-observed).slide(Vector3.UP)
		var reached:=delta.length()<tol
		if not reached and i+1<points.size():
			var edge:Vector3=(points[i+1]-goal).slide(Vector3.UP)
			var offset:Vector3=(observed-goal).slide(Vector3.UP)
			# Advance only along the same original surveyed segment.
			if edge.length()>.02:
				var along:=offset.dot(edge.normalized())
				var cross:=offset-edge.normalized()*along
				reached=along>0. and along<=edge.length()+.25 and cross.length()<tol
		if reached:
			i+=1;best=INF;last_progress=Time.get_ticks_msec()
			if i%15==0:print("KNIVES GUEST ROAD reached ",i,"/",points.size()," authority=",observed)
			continue
		if delta.length()<best-.025:
			best=delta.length();last_progress=Time.get_ticks_msec()
		if Time.get_ticks_msec()-last_progress>12000:
			print("KNIVES GUEST ROAD BLOCK index=",i," goal=",goal," latest_authority=",observed," rendered=",p.global_position," yaw=",main.player(1).cam.yaw," death=",p.death_active," faint=",p.fainted," blocked=",p.menu_input_blocked," cutscene=",main.in_cutscene," snapshot=",net.snapshots," meta=",p.get_meta_list())
			release_move();return false
		steer_road(observed,goal)
		await physics_frame
	release_move();await frames(9)
	if i<points.size():
		print("KNIVES GUEST ROAD TIMEOUT index=",i," of ",points.size()," latest_authority=",main.player(1).pet.net_pos)
	return i==points.size()

func local_phase(room:Node3D,name_:String,wanted:String,seconds:=25.)->bool:
	return await wait_for(func():return main.dungeon_has_visit(1) and room.call(name_)==wanted,seconds)

func local_next_safe(room:Node3D,name_:String)->bool:
	if room.call(name_)=="safe":
		if not await local_phase(room,name_,"warning"):return false
	return await local_phase(room,name_,"safe")

func guest_next_safe(room:Node3D,name_:String)->bool:
	if room.call(name_)=="safe":
		if not await wait_for(func():return room.call(name_)=="warning",25.):return false
	return await wait_for(func():return room.call(name_)=="safe",25.)

## Exact native Mountain of Knives interaction envelope (not the
## arbitrary distance to a test navigation waypoint). Actual room.interact
## subsequently rechecks this, both personal flags and native guardians.
func fan_reachable(room:Node3D,p:CharacterBody3D)->bool:
	if not is_instance_valid(p) or not p.is_on_floor():return false
	var at:Vector3=room.to_local(p.global_position)
	var fan:Vector3=room.FAN_POS
	if absf(at.y)>.7 or Vector2(at.x-fan.x,at.z-fan.z).length()>2.05:return false
	var reach:Vector3=room.to_global(fan+Vector3.UP*1.1)
	var ray:=PhysicsRayQueryParameters3D.create(p.global_position+Vector3.UP*.8,reach,1,[p.get_rid()])
	var hit:=room.get_world_3d().direct_space_state.intersect_ray(ray)
	return hit.is_empty() or hit.position.distance_to(reach)<=.65

func knife_guard(room:Node3D,p:CharacterBody3D,encounter:Node3D,index:int)->bool:
	if not await wait_for(func():return encounter.actors.has(index),30.):return false
	for f in 1800:
		if not main.dungeon_has_visit(1):return false
		if encounter.defeated.has(index):p.forced={"move":Vector3.ZERO};return true
		var target=encounter.actors.get(index)
		if not is_instance_valid(target) or target.emerge_left>0.:
			p.forced={"move":Vector3.ZERO}
		else:
			var delta:Vector3=(target.global_position-p.global_position).slide(Vector3.UP)
			var aim:=delta.normalized();var move:=aim*clampf(delta.length()*.7,.2,1.)
			var near:=delta.length()<2.45
			if target.windup_until>target.clock and delta.length()<2.0 and not p.winding and p.butt<=0.:
				var tangent:=Vector3(aim.z,0,-aim.x)
				var local:Vector3=room.to_local(p.global_position+tangent*1.2)
				var lo:=16.8 if index==0 else 38.2;var hi:=22.7 if index==0 else 44.
				move=tangent if absf(local.x)<4.1 and local.z>lo+.4 and local.z<hi-.4 else -tangent
			p.forced={"move":move,"action":f%32==0 and near,"action_held":f%32<4 and near}
		await physics_frame
		if f%120==0:print("KNIVES LAN ACTUAL GUARD ",index," ",f," ",encounter.status()," at ",room.to_local(p.global_position))
	p.forced={"move":Vector3.ZERO};return false

func gate_walk(gate:Node3D,goal:Vector3)->bool:
	var limit:=Time.get_ticks_msec()+35000
	while Time.get_ticks_msec()<limit:
		var local:Vector3=gate.to_local(main.player(1).pet.global_position)
		if absf(local.x)<=CATALOG.approved_site(ID).aperture.x*.50+.10 and local.z>=.18 and local.z<=POLICY.MAX_FRONT and absf(local.y)<=.85:
			release_move();await frames(7);return true
		steer(goal);await physics_frame
	release_move();return false

func host()->void:
	var game=root.get_node("Game")
	var p1=main.player(1).pet
	var cp1:Vector3=game.checkpoint_for(1)
	if not check(net.host(),"Knives actual same-build resident ENet host"):await end(2);return
	mark("host_ready")
	if not check(await wait_for(func():return main.player(2)!=null and net.dungeon_wire.peers.size()==1,180.),"actual authenticated remote seat"):await end(2);return
	var p2=main.player(2).pet;var cp2:Vector3=game.checkpoint_for(2)
	check(net.dungeon_lan_room_enabled("hall_of_mirrors") and net.dungeon_lan_room_enabled(ID),"Hall stays enabled alongside candidate Knives")
	check(net.dungeon_lan_room_enabled("cauldron_of_reincarnation"),"Cauldron candidate keeps prior rooms valid")
	check(net.dungeon_lan_room_enabled("dragon_kings_vault"),"Dragon candidate keeps previous native room valid")
	check(net.dungeon_lan_room_enabled("weaver_maidens_loom"),"all five candidate room scopes now valid")
	var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://docs/asset-audits/knives-site-hollow-route.json"))
	var route:Array=[]
	for strp:String in data.route:route.append(vec(strp))
	# Start at existing real public road point; every following stance uses
	# the unchanged actual native route and authentic gate-aware corner.
	p2.global_position=route[0]+Vector3.UP*.12;p2.velocity=Vector3.ZERO
	if not check(await wait_for(func():return is_instance_valid(main.dungeon_campaign) and main.dungeon_campaign.sites.has(ID),110.),"actual native Knives site still mounts on current original terrain"):await end(3);return
	var site:Dictionary=main.dungeon_campaign.sites[ID]
	var gate:Node3D=site.surface.get_node("Threshold");var pad:Node3D=site.surface.get_node("ReturnPad");var room:Node3D=site.room
	# Preserve all actual source waypoints, stopping short of portal.
	var cut:int=route.size()-data.corner.size()-5
	route=route.slice(0,-2)
	if not full_public_approach:
		# Independent current native route survey proves the full original
		# road/corner/stairs for both real bodies. This LAN challenge starts
		# only on its actual physically validated exterior pad, never inside.
		p2.global_position=pad.global_position+Vector3.UP*.12;p2.velocity=Vector3.ZERO
	mark("public_route",route.slice(0,cut) if full_public_approach else [])
	mark("corner_route",route.slice(cut) if full_public_approach else [])
	mark("gate_goal",gate.to_global(Vector3(0,0,1.3)))
	var approach_label:="actual guest walked original public-to-hidden native route and legal gate" if full_public_approach else "actual guest mapped stick walks from validated exterior native pad into legal gate; full public approach separately surveyed"
	if not check(await wait_for(func():return exists("gate_walk_done") and POLICY.in_front(gate,p2,site.row.aperture) and net.dungeon_entry_peer_ready(2,ID),260.),approach_label+" and preflight ACK"):await end(4);return
	mem("knives_preflight")
	var outside_mask:int=main.player(1).cam.cam.cull_mask
	mark("enter")
	if not check(await wait_for(func():return main.dungeon_has_visit(2) and net.dungeon_combat_peer_ready(2,p2),50.),"actual remote B commits Knives native admission and reliable bind"):await end(5);return
	check(room.to_local(p2.global_position).distance_to(Vector3(0,.065,1.6))<.5 and main.player(1).cam.cam.cull_mask==outside_mask,"authentic native guest arrival and unchanged ordinary host camera")
	var hidden:Array=[p2.char_name,p2.global_position,0.,"idle",true,"private"];hidden.resize(15)
	check(net.dungeon_wire.wire_actor(net,1,p2,hidden) and hidden[4]==false and hidden[15]==[] and hidden[1].distance_to(pad.global_position)<1.2,"actual outside seat receives hidden source return interest, not chamber pose")
	check(game.checkpoint_for(1)==cp1 and game.checkpoint_for(2)==cp2,"ordinary checkpoints unchanged on Knives entry")
	mem("knives_first_entry")
	mark("guest_blade_edge",room.to_global(Vector3(-1.0,0,7.65)))
	if not check(await wait_for(func():return exists("guest_at_blade") and (p2.global_position-room.to_global(Vector3(-1.0,0,7.65))).slide(Vector3.UP).length()<.45,65.),"actual remote movement to first native blade bridge edge"):await end(6);return
	if disconnect_only:
		# Strong independent-region parity: guest occupies Knives while
		# host physically enters original Hall, not the guest's group.
		var hall_data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://docs/asset-audits/hall-site-lantern-pass-route.json"))
		p1.global_position=vec(hall_data.route[-5])+Vector3.UP*.12;p1.velocity=Vector3.ZERO
		if not check(await wait_for(func():return main.dungeon_campaign.sites.has("hall_of_mirrors"),100.),"same protocol16 resident host mounts native Hall alongside occupied Knives"):await end(31);return
		var hall:Dictionary=main.dungeon_campaign.sites.hall_of_mirrors
		var hall_gate:Node3D=hall.surface.get_node("Threshold")
		p1.global_position=hall.surface.get_node("ReturnPad").global_position+Vector3.UP*.12;p1.velocity=Vector3.ZERO
		if not check(await local_walk(p1,[hall_gate.to_global(Vector3(0,0,1.3))],.23) and POLICY.in_front(hall_gate,p1,hall.row.aperture),"actual local host mapped native Hall gate approach"):await end(31);return
		await local_tap(p1)
		if not check(await wait_for(func():return main.dungeon_has_visit(1),30.),"actual host enters original separate Hall while guest remains Knives"):await end(31);return
		check(main.dungeon_campaign._actual_visit(p1).dungeon=="hall_of_mirrors" and main.dungeon_campaign._actual_visit(p2).dungeon==ID and main.player(1).cam.cam.cull_mask==SURFACE.ROOM_MASKS.hall_of_mirrors,"native independent room identity and actual Hall mask")
		var hidden_other:Array=[p1.char_name,p1.global_position,0.,"idle",true,"private"];hidden_other.resize(15)
		check(net.dungeon_wire.wire_actor(net,2,p1,hidden_other) and hidden_other[4]==false and hidden_other[15]==[],"actual different-room guest wire hides host Hall body and private coordinates")
		mem("knives_and_hall_independent")
		mark("host_inside")
		if not check(await wait_for(func():return exists("guest_sees_shared"),25.),"guest confirms separate private room retains only own body lease"):await end(31);return
		mark("disconnect_now")
		if not check(await wait_for(func():return net.guests.is_empty() and not main.dungeon_has_visit(2) and exists("guest_done"),70.),"actual occupied Knives peer loss clears only native remote visitor"):await end(27);return
		check(main.dungeon_has_visit(1) and main.dungeon_campaign._actual_visit(p1).dungeon=="hall_of_mirrors" and game.checkpoint_for(1)==cp1,"host retains separate Hall and original checkpoint after Knives disconnect")
		mem("knives_disconnect_cleanup")
		main.dungeon_request_all_returns();await wait_for(func():return not main.dungeon_has_visitors(),20.)
		net.stop();await frames(5);await end(0);return
	# Host starts at original legal exterior pad after the independent
	# complete two-body native route survey, and walks the real aperture.
	p1.global_position=pad.global_position+Vector3.UP*.12;p1.velocity=Vector3.ZERO
	if not check(await local_walk(p1,[gate.to_global(Vector3(0,0,1.3))],.23) and POLICY.in_front(gate,p1,site.row.aperture),"actual host walks verified native exterior pad to legal gate"):await end(7);return
	await local_tap(p1)
	if not check(await wait_for(func():return main.dungeon_has_visit(1),30.),"actual host joins native Knives visitor group"):await end(7);return
	check(main.dungeon_campaign.session.controller.shared_group_key_for(1,p1)==main.dungeon_campaign.session.controller.shared_group_key_for(2,p2),"host/guest authentic same Knives group")
	mem("knives_shared_entry")
	mark("host_inside")
	# Host crosses first; guest parked at bridge start must not inherit
	# crossing credit. Then actual guest walks through a safe phase itself.
	var encounter:Node3D=main.dungeon_campaign.session._encounters[ID]
	if not check(await local_walk(p1,room_points(room,[Vector3(1.,0,7.6),Vector3(.3,0,8.)]),.16) and await local_next_safe(room,"blade_phase") and await local_walk(p1,room_points(room,[Vector3(0,0,17.5)]),.14),"actual host timed blade crossing"):await end(8);return
	check(room._group_members[1].first_cleared and not room._group_members[2].first_cleared,"host crossing does not award personal guest crossing")
	if not check(await local_walk(p1,room_points(room,[Vector3(0,0,19.7)])) and await knife_guard(room,p1,encounter,0),"actual first refuge guardian defeated with normal native attack/footwork"):await end(9);return
	if not check(await local_walk(p1,room_points(room,[Vector3(2.7,0,20.0)]),.24),"host clears guest first refuge path"):await end(9);return
	mark("guest_cross_blade",room.to_global(Vector3(0,0,17.5)))
	if not check(await wait_for(func():return exists("guest_blade_crossed") and room._group_members[2].first_cleared,90.),"guest's own body completed native timed blade crossing and earned separate flag"):await end(10);return
	mark("guest_refuge",room.to_global(Vector3(0,0,19.7)))
	if not check(await wait_for(func():return exists("guest_at_refuge"),50.),"guest crosses into original refuge"):await end(11);return
	if not check(await local_walk(p1,room_points(room,[Vector3(2.5,0,22.4),Vector3(0,0,23.8)]),.15) and await local_next_safe(room,"wind_phase") and await local_walk(p1,room_points(room,[Vector3(0,0,36.)]),.14),"host actual timed wind crossing"):await end(12);return
	check(room._group_members[1].second_cleared and not room._group_members[2].second_cleared,"host second crossing does not credit waiting guest")
	if not check(await wait_for(func():return room._door.position.y>4.,12.),"native shared door physically opens after host crossings"):await end(13);return
	if not check(await local_walk(p1,room_points(room,[Vector3(0,0,39.4)])) and await knife_guard(room,p1,encounter,1) and encounter.complete,"actual second native shrine guardian defeated through attacks"):await end(14);return
	check(not game.jui_conversions.row(1).tools.has(TOOL) and not game.jui_conversions.row(2).tools.has(TOOL),"group completion grants neither wallet automatic Jade Fan")
	if not check(await local_walk(p1,room_points(room,[Vector3(2.7,0,42.3)]),.24),"host leaves native fan/guest route clear"):await end(14);return
	mark("guest_wind_edge",room.to_global(Vector3(0,0,23.8)))
	if not check(await wait_for(func():return exists("guest_at_wind"),50.),"guest physically approaches native wind bridge"):await end(15);return
	mark("guest_cross_wind",room.to_global(Vector3(0,0,36.)))
	if not check(await wait_for(func():return exists("guest_wind_crossed") and room._group_members[2].second_cleared,90.),"guest personally completes timed wind crossing"):await end(16);return
	mark("guest_fan",room.to_global(Vector3(0,0,39.85)))
	if not await wait_for(func():return exists("guest_at_fan"),55.):await end(17);return
	if not fan_reachable(room,p2):
		print("KNIVES FAN FIRST native local position=",room.to_local(p2.global_position)," floor=",p2.is_on_floor())
		mark("fan_retry",room.to_global(Vector3(-.45,0,40.0)))
		if not await wait_for(func():return exists("guest_fan_retried"),35.):await end(17);return
	check(fan_reachable(room,p2),"remote real player grounded in actual native Fan pickup range and LOS")
	if not fan_reachable(room,p2):print("KNIVES FAN RETRY actual=",room.to_local(p2.global_position)," floor=",p2.is_on_floor());await end(17);return
	mark("fan_ready")
	mark("take_fan")
	if not check(await wait_for(func():return exists("guest_receipt") and game.jui_conversions.row(2).tools.get(TOOL)=="carried",40.),"guest mapped B earns real Jade Fan and private receipt"):await end(18);return
	check(not game.jui_conversions.row(1).tools.has(TOOL),"other contributor host no phantom tool")
	mark("repeat_take")
	check(await wait_for(func():return exists("repeat_done"),30.) and game.jui_conversions.row(2).tools.get(TOOL)=="carried","repeat guest pickup cannot mint")
	mem("knives_fan_receipt")
	mark("return_wind_edge",room.to_global(Vector3(0,0,35.9)))
	mark("return_wind_path",room_points(room,[Vector3(0,0,23.),Vector3(0,0,19.7),Vector3(0,0,17.)]))
	mark("return_blade_path",room_points(room,[Vector3(0,0,7.),Vector3(0,0,1.3)]))
	if not check(await wait_for(func():return exists("exit_walk_done") and POLICY.in_front(room.get_node("ExitGate"),p2,site.row.aperture),160.),"remote timed reverse wind and blade bridges and actual exit aperture"):await end(19);return
	mark("exit_press")
	if not check(await wait_for(func():return not main.dungeon_has_visit(2) and exists("guest_return"),45.),"guest mapped B returns through actual native exit"):await end(20);return
	check(p2.global_position.distance_to(pad.global_position)<.6 and p2.is_on_floor() and not p2.has_meta("dungeon_visual_lease"),"actual original pad not ordinary kettle; actor lease restored")
	check(game.checkpoint_for(1)==cp1 and game.checkpoint_for(2)==cp2 and game.jui_conversions.row(2).tools.get(TOOL)=="carried","no new checkpoint; personal Jade Fan persists")
	mem("knives_remote_return")
	# Existing authentic workshop, test relocation only to native public courtyard.
	var manor:Node3D=main.level.get_node("ScaryMansion")
	p2.global_position=manor.to_global(Vector3(0,0,-6))+Vector3.UP*.12;p2.velocity=Vector3.ZERO
	mark("doc_goal",manor.to_global(Vector3(-4,0,-8)))
	if not check(await wait_for(func():return exists("doc_close") and JUI.at_doc(main,p2),65.),"actual remote native courtyard walk beside Doc"):await end(21);return
	mark("give_tool")
	if not check(await wait_for(func():return game.jui_conversions.row(2).tools.get(TOOL)=="delivered" and exists("doc_done"),45.),"actual authenticated personal Jade Fan delivery at Doc"):await end(22);return
	check(game.jui_conversions.personal_machine_access(2) and not game.jui_conversions.personal_machine_access(1),"only actual delivering guest has workshop access")
	mem("knives_doc")
	mark("host_doc_verified")
	# Keep native host group; separate actual peer-loss run avoids extra
	# full-world reconstruction pressure in this lengthy challenge.
	if not check(await wait_for(func():return exists("guest_done") and net.guests.is_empty(),60.),"guest ends real completed trial without lingering LAN seat"):await end(23);return
	check(main.dungeon_has_visit(1) and game.checkpoint_for(1)==cp1,"host retained own room and ordinary checkpoint")
	main.dungeon_request_all_returns();await wait_for(func():return not main.dungeon_has_visitors(),25.)
	net.stop();await frames(5);await end(0)

func guest()->void:
	if not check(await wait_for(func():return exists("host_ready"),180.) and net.join("127.0.0.1"),"actual native Knives guest connect"):await end(2);return
	if not check(await wait_for(func():return net.is_guest() and main.guest,120.),"authenticated actual guest Pet"):await end(3);return
	var cam:Camera3D=main.player(1).cam.cam;var original_mask:=cam.cull_mask
	var wire=net.dungeon_wire
	if not await wait_for(func():return exists("public_route") and exists("corner_route") and exists("gate_goal"),150.):await end(4);return
	if full_public_approach:
		if not check(await guest_road(read("public_route"),.32,170.),"actual guest controls walk full original native public-road source"):await end(4);return
		if not check(await guest_road(read("corner_route"),.22,75.),"actual guest controls walk native hidden corner and original stairs"):await end(4);return
	if not check(await wait_for(func():return wire.prepared and is_instance_valid(wire.room) and wire.room.scene_file_path==CATALOG.approved_site(ID).interior_scene,75.),"authentic native Knives guest preflight source"):await end(4);return
	check(is_instance_valid(wire.surface_owner) and wire.surface_owner.gates.has(ID) and wire.surface_owner.gates[ID].has_meta("dungeon_lan_surface_replica"),"original native gate rendered without gameplay authority")
	var gate:Node3D=wire.surface_owner.gates[ID].get_node("Threshold")
	if not check(await gate_walk(gate,read("gate_goal")),"actual guest controls approach rendered legal Knives aperture"):await end(4);return
	mark("gate_walk_done")
	if not await wait_for(func():return exists("enter"),55.):await end(5);return
	await tap()
	if not check(await wait_for(func():return wire.active_id==ID and wire.token>0,45.),"authentic private Knives reliable bind"):await end(5);return
	check(is_instance_valid(wire.encounter) and not wire.encounter.authority and wire.room.visible,"native guest encounter presentation only")
	check(cam.environment!=null and cam.cull_mask==SURFACE.ROOM_MASKS[ID] and main.player(1).pet.has_meta("dungeon_visual_lease"),"actual guest room camera and body lease")
	var clean:=true
	for collider:CollisionObject3D in wire.room.find_children("*","CollisionObject3D",true,false):clean=clean and collider.collision_layer==0 and collider.collision_mask==0
	check(clean,"native guest Knives geometry collision/puzzle authority disabled")
	mem("knives_first_entry")
	if not await wait_for(func():return exists("guest_blade_edge"),35.):await end(6);return
	if not check(await guest_walk(read("guest_blade_edge"),.18),"guest actual controls reach native first blade start"):await end(6);return
	mark("guest_at_blade")
	if not await wait_for(func():return exists("host_inside"),220.):await end(7);return
	if disconnect_only:
		check(wire.active_id==ID and cam.cull_mask==SURFACE.ROOM_MASKS[ID] and wire.actors.size()==1,"guest separate native Knives remains isolated while host occupies Hall")
		var host_body:Node3D
		for candidate in main.all_pets():
			if candidate.char_name=="Stiffles":host_body=candidate;break
		check(await wait_for(func():return is_instance_valid(host_body) and not host_body.visible and not host_body.has_meta("dungeon_visual_lease"),20.),"different-room host body hidden in actual guest snapshot")
		mem("knives_and_hall_independent")
		mark("guest_sees_shared")
		if not await wait_for(func():return exists("disconnect_now"),30.):await end(27);return
		mark("guest_expected_disconnect")
		finish_guest_disconnect();return
	check(await wait_for(func():return wire.actors.size()>=2,25.),"same group host actual body layer visible")
	mem("knives_shared_entry")
	if not await wait_for(func():return exists("guest_cross_blade"),170.):await end(9);return
	check(wire.room._first_cleared and wire.codec.private_crossings==[false,false],"host blade crossing appears shared but guest personally uncredited")
	var blade_before:float=wire.room._blade_carriage.position.x
	if not check(await guest_next_safe(wire.room,"blade_phase"),"actual guest sees native replicated blade warning then safe window"):await end(10);return
	check(wire.room._blade_carriage.position.x<0. or absf(wire.room._blade_carriage.position.x-blade_before)>.01,"actual native moving blade visual responds to replicated phase")
	if not check(await guest_walk(read("guest_cross_blade"),.19,12.),"real mapped guest stick crosses native blade bridge in host window"):await end(10);return
	if not check(await wait_for(func():return wire.codec.private_crossings[0] and not wire.codec.private_crossings[1],20.),"actual per-guest first crossing flag arrives without other-seat credit"):await end(10);return
	mark("guest_blade_crossed")
	if not await wait_for(func():return exists("guest_refuge"),30.):await end(11);return
	if not check(await guest_walk(read("guest_refuge"),.18),"actual native first refuge movement"):await end(11);return
	mark("guest_at_refuge")
	if not await wait_for(func():return exists("guest_wind_edge"),200.):await end(15);return
	check(wire.room._second_cleared and wire.encounter.complete and wire.codec.private_crossings==[true,false] and not wire.codec.private_receipt,"shared wind/guard completion visible, own traversal still required")
	if not check(await guest_walk(read("guest_wind_edge"),.18),"actual native wind bridge approach"):await end(15);return
	mark("guest_at_wind")
	if not await wait_for(func():return exists("guest_cross_wind"),30.):await end(16);return
	if not check(await guest_next_safe(wire.room,"wind_phase"),"guest sees real replicated wind warning and safe window"):await end(16);return
	if not check(await guest_walk(read("guest_cross_wind"),.20,15.),"guest actual controls cross native wind bridge"):await end(16);return
	if not check(await wait_for(func():return wire.codec.private_crossings==[true,true] and wire.room._door.position.y>4.,20.),"own personal second crossing and actual raised door replicated"):await end(16);return
	mark("guest_wind_crossed")
	if not await wait_for(func():return exists("guest_fan"),30.):await end(17);return
	if not check(await guest_road([read("guest_fan")],.23,30.),"actual native guest shrine/fan approach using real mapped movement"):await end(17);return
	mark("guest_at_fan")
	if not await wait_for(func():return exists("fan_ready") or exists("fan_retry"),35.):await end(17);return
	if exists("fan_retry"):
		if not check(await guest_road([read("fan_retry")],.23,30.),"actual guest adjusts to separately verified native fan reach"):await end(17);return
		mark("guest_fan_retried")
	if not await wait_for(func():return exists("take_fan"),45.):await end(18);return
	await tap()
	if not check(await wait_for(func():return wire.codec.private_receipt and not net.guest_jui.is_empty() and net.guest_jui[0].tools.get(TOOL)=="carried",35.),"guest receives authentic personal Jade Fan receipt/inventory"):await end(18);return
	mem("knives_fan_receipt");mark("guest_receipt")
	if not await wait_for(func():return exists("repeat_take"),30.):await end(18);return
	await tap();check(net.guest_jui[0].tools.get(TOOL)=="carried","repeat physical pickup cannot mint");mark("repeat_done")
	if not await wait_for(func():return exists("return_wind_edge") and exists("return_wind_path") and exists("return_blade_path"),35.):await end(19);return
	if not check(await guest_walk(read("return_wind_edge"),.20) and await guest_next_safe(wire.room,"wind_phase") and await guest_points(read("return_wind_path"),.22),"actual guest reverse wind safe crossing and refuge"):await end(19);return
	if not check(await guest_next_safe(wire.room,"blade_phase") and await guest_points(read("return_blade_path"),.20),"actual guest reverse blade safe crossing to original exit"):await end(19);return
	mark("exit_walk_done")
	if not await wait_for(func():return exists("exit_press"),30.):await end(20);return
	await tap();check(await wait_for(func():return wire.token==0 and wire.active_id=="",35.),"reliable exact guest native return clears room")
	check(cam.cull_mask==original_mask and not main.player(1).pet.has_meta("dungeon_visual_lease"),"guest camera and body lease exactly restored")
	mem("knives_remote_return");mark("guest_return")
	if not await wait_for(func():return exists("doc_goal"),35.):await end(21);return
	check(await guest_walk(read("doc_goal"),.25,50.),"actual guest movement to Doc in Mansion courtyard")
	mark("doc_close")
	if not await wait_for(func():return exists("give_tool"),30.):await end(22);return
	check(await wait_for(func():return not net.guest_jui.is_empty() and net.guest_jui[1],20.),"actual private guest projection confirms Doc reach")
	check(net.request_jui(TOOL,"deliver"),"guest sends actual personal tool deliver request")
	check(await wait_for(func():return net.guest_jui_result=="ok" and net.guest_jui[0].tools.get(TOOL)=="delivered",35.),"actual guest sees owned Jade Fan delivered")
	mem("knives_doc");mark("doc_done")
	if not check(await wait_for(func():return exists("host_doc_verified"),45.),"host observes private delivery before guest disconnect"):await end(22);return
	mark("guest_expected_disconnect")
	finish_guest_disconnect()
