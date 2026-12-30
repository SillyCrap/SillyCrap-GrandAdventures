extends "res://tests/doc_knives_lan_main_qa.gd"
## Real resident native Cauldron/Pet/ENet. Reuses mapped steering and
## synchronized test lifecycle only; native source room does all gameplay.
const CAULDRON_ID:="cauldron_of_reincarnation"
const BELL_TOOL:="cauldron_trial_bell"
const GUARD_DRIVER:=preload("res://tests/cauldron_lan_guard_driver.gd")
const RIGHT:Array[Vector3]=[Vector3(0,0,7),Vector3(2.5,0,9),Vector3(4.4,0,11),Vector3(5.2,0,13),Vector3(8.5,0,13),Vector3(9.4,0,13)]
const BACK_RIGHT:Array[Vector3]=[Vector3(9,0,13),Vector3(8.5,0,13),Vector3(5.2,0,13),Vector3(4.4,0,11),Vector3(2.5,0,9),Vector3(0,0,6)]
const LEFT:Array[Vector3]=[Vector3(0,0,7),Vector3(-2.5,0,9),Vector3(-4.4,0,11),Vector3(-5.2,0,13),Vector3(-8.5,0,13),Vector3(-9.4,0,13)]
const REAR:Array[Vector3]=[Vector3(-4.65,0,13),Vector3(-4.65,0,15.5),Vector3(-4.4,0,17),Vector3(-3,0,18.7),Vector3(-1.8,0,19.4),Vector3(0,0,21),Vector3(0,0,25.5)]
const EXIT:Array[Vector3]=[Vector3(0,0,21),Vector3(-1.8,0,19.4),Vector3(-3,0,18.7),Vector3(-4.4,0,17),Vector3(-4.65,0,15.5),Vector3(-4.65,0,13),Vector3(-4.4,0,11),Vector3(-2.5,0,9),Vector3(0,0,7),Vector3(0,0,1.25)]
func bell_reachable(room:Node3D,p:CharacterBody3D,position:Vector3,reach:float)->bool:
 if not is_instance_valid(p) or not p.is_on_floor():return false
 var at:Vector3=room.to_local(p.global_position)
 return absf(at.y)<=.75 and Vector2(at.x-position.x,at.z-position.z).length()<reach and room._visible(p,room.to_global(position))
func gate_walk(gate:Node3D,goal:Vector3)->bool:
 var limit:=Time.get_ticks_msec()+35000
 while Time.get_ticks_msec()<limit:
  var p=main.player(1).pet
  var observed:Vector3=p.net_pos if p.net_pos.is_finite() else p.global_position
  var local:Vector3=gate.to_local(observed)
  if absf(local.x)<=CATALOG.approved_site(CAULDRON_ID).aperture.x*.50+.10 and local.z>=.18 and local.z<=POLICY.MAX_FRONT and absf(local.y)<=.85:
   release_move();await frames(7);return true
  steer_road(observed,goal);await physics_frame
 release_move();return false
func host()->void:
 var game=root.get_node("Game")
 var p1=main.player(1).pet;var cp1:Vector3=game.checkpoint_for(1)
 if not check(net.host(),"Cauldron actual resident current-build ENet host"):await end(2);return
 mark("host_ready")
 if not check(await wait_for(func():return main.player(2)!=null and net.dungeon_wire.peers.size()==1,180.),"real authenticated remote seat"):await end(2);return
 var p2=main.player(2).pet;var cp2:Vector3=game.checkpoint_for(2)
 for id:String in ["hall_of_mirrors","mountain_of_knives",CAULDRON_ID]:check(net.dungeon_lan_room_enabled(id),"verified candidate resident scope "+id)
 check(net.dungeon_lan_room_enabled("dragon_kings_vault"),"Dragon candidate keeps previous native room valid")
 for id:String in ["weaver_maidens_loom"]:check(not net.dungeon_lan_room_enabled(id),"other room remains gated "+id)
 var secret:Node3D=main.level.get_node("GoldenHoneyRoute");var source:Node3D=secret.survey
 var middle:=Vector3.ZERO;var near:=INF
 for q:Vector4 in source.points:
  if absf(q.z+50.)<near:near=absf(q.z+50.);middle=source.to_global(Vector3(q.x,q.y,q.z))
 p2.global_position=middle+Vector3.UP*.1;p2.velocity=Vector3.ZERO
 if not check(await wait_for(func():return is_instance_valid(main.dungeon_campaign) and main.dungeon_campaign.sites.has(CAULDRON_ID),110.),"native original Old Survey Walk gate mounts on current source"):await end(3);return
 var site:Dictionary=main.dungeon_campaign.sites[CAULDRON_ID]
 var gate:Node3D=site.surface.get_node("Threshold");var pad:Node3D=site.surface.get_node("ReturnPad");var room:Node3D=site.room
 p2.global_position=pad.global_position+Vector3.UP*.12;p2.velocity=Vector3.ZERO
 mark("gate_goal",gate.to_global(Vector3(0,0,1.25)))
 if not check(await wait_for(func():return exists("gate_walk_done") and POLICY.in_front(gate,p2,site.row.aperture) and net.dungeon_entry_peer_ready(2,CAULDRON_ID),110.),"real mapped guest aperture approach and preflight from original validated native pad"):await end(4);return
 mark("enter")
 if not check(await wait_for(func():return main.dungeon_has_visit(2) and net.dungeon_combat_peer_ready(2,p2),50.),"real guest B native admission and binding"):await end(5);return
 check(p2.has_meta("dungeon_visual_lease") and not main.dungeon_has_visit(1) and not p1.has_meta("dungeon_visual_lease"),"outside ordinary host remains separate from native Cauldron guest")
 check(game.checkpoint_for(1)==cp1 and game.checkpoint_for(2)==cp2,"ordinary checkpoints unchanged at entry")
 mark("guest_park",room.to_global(Vector3(0,0,5.9)))
 if not check(await wait_for(func():return exists("guest_parked") and bell_reachable(room,p2,Vector3(0,1,7),2.15),75.),"actual guest mapped controls at source center bell"):await end(6);return
 if disconnect_only:
  var d:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://docs/asset-audits/hall-site-lantern-pass-route.json"))
  p1.global_position=vec(d.route[-5])+Vector3.UP*.12;p1.velocity=Vector3.ZERO
  if not check(await wait_for(func():return is_instance_valid(main.dungeon_campaign) and main.dungeon_campaign.sites.has("hall_of_mirrors"),100.),"actual independent Hall mounts"):await end(7);return
  var hall:Dictionary=main.dungeon_campaign.sites.hall_of_mirrors;var hg:Node3D=hall.surface.get_node("Threshold")
  p1.global_position=hall.surface.get_node("ReturnPad").global_position+Vector3.UP*.12;p1.velocity=Vector3.ZERO
  if not check(await local_walk(p1,[hg.to_global(Vector3(0,0,1.3))],.23) and POLICY.in_front(hg,p1,hall.row.aperture),"actual second-room native host gate approach"):await end(7);return
  await local_tap(p1)
  if not check(await wait_for(func():return main.dungeon_has_visit(1),30.),"host actually enters Hall distinct from occupied Cauldron"):await end(7);return
  check(main.dungeon_campaign._actual_visit(p1).dungeon=="hall_of_mirrors" and main.dungeon_campaign._actual_visit(p2).dungeon==CAULDRON_ID,"authentic independent group identities")
  var hidden:Array=[p1.char_name,p1.global_position,0.,"idle",true,"private"];hidden.resize(15)
  check(net.dungeon_wire.wire_actor(net,2,p1,hidden) and not hidden[4] and hidden[15]==[],"host Hall private pose/body filtered from real Cauldron peer")
  mark("host_inside")
  if not check(await wait_for(func():return exists("guest_sees_shared"),35.),"guest sees only its independent room"):await end(7);return
  mark("disconnect_now")
  if not check(await wait_for(func():return net.guests.is_empty() and not main.dungeon_has_visit(2) and exists("guest_done"),70.),"actual occupied Cauldron disconnect releases only remote visit"):await end(7);return
  check(main.dungeon_has_visit(1) and main.dungeon_campaign._actual_visit(p1).dungeon=="hall_of_mirrors" and game.checkpoint_for(1)==cp1,"host Hall and ordinary checkpoint retained")
  mem("cauldron_disconnect_cleanup");main.dungeon_request_all_returns();await wait_for(func():return not main.dungeon_has_visitors(),30.);net.stop();await frames(5);await end(0);return
 p1.global_position=pad.global_position+Vector3.UP*.12;p1.velocity=Vector3.ZERO
 if not check(await local_walk(p1,[gate.to_global(Vector3(0,0,1.25))],.14) and POLICY.in_front(gate,p1,site.row.aperture),"real host walks native exterior gate"):await end(7);return
 await local_tap(p1)
 if not check(await wait_for(func():return main.dungeon_has_visit(1),40.),"native shared host Cauldron joins"):await end(7);return
 check(main.dungeon_campaign.session.controller.shared_group_key_for(1,p1)==main.dungeon_campaign.session.controller.shared_group_key_for(2,p2),"same actual native shared group")
 mark("host_inside")
 var enc:Node3D=main.dungeon_campaign.session._encounters[CAULDRON_ID]
 # Avoid the waiting real guest at the center bell: approach the native right ring on its dry edge.
 if not check(await local_walk(p1,room_points(room,[Vector3(1.3,0,5.4),Vector3(1.5,0,7.2),Vector3(2.5,0,9),Vector3(4.4,0,11),Vector3(5.2,0,13),Vector3(8.5,0,13),Vector3(9.4,0,13)]),.17),"actual host walks dry ring and right bridge"):await end(8);return
 if not check(await GUARD_DRIVER.run(room,p1,enc,1,func():return main.dungeon_has_visit(1)),"actual right guardian defeated by normal supported movement and attacks"):await end(9);return
 if not check(await local_walk(p1,room_points(room,[Vector3(10.5,0,11.7)]),.14),"native first bell range"):await end(9);return
 await local_tap(p1)
 if not check(room._step==1,"actual mapped host right bell correct first sequence"):await end(9);return
 mark("ring_center")
 if not check(await wait_for(func():return room._step==2 and exists("guest_center_seen"),55.),"actual mapped guest B rings center bell and native replication arrives"):await end(10);return
 check(not game.jui_conversions.row(1).tools.has(BELL_TOOL) and not game.jui_conversions.row(2).tools.has(BELL_TOOL),"shared two bell puzzle gives no automatic receipt")
 mark("park_leftsafe",room.to_global(Vector3(0,0,3.4)))
 if not check(await wait_for(func():return exists("park_leftsafe_done"),45.),"guest physically clears front ring for host combat"):await end(10);return
 if not check(await local_walk(p1,room_points(room,BACK_RIGHT),.17) and await local_walk(p1,room_points(room,LEFT),.17),"actual host dry right return and left bridge"):await end(11);return
 if not check(await GUARD_DRIVER.run(room,p1,enc,0,func():return main.dungeon_has_visit(1)),"actual left guardian defeated through normal native attacks"):await end(12);return
 if not check(await local_walk(p1,room_points(room,[Vector3(-10.5,0,11.7)]),.14),"actual third bell range"):await end(12);return
 await local_tap(p1)
 if not check(await wait_for(func():return room._opened and room._gate.position.y>=4.1 and enc.complete,30.),"correct three bells and native animated gate, both real guardians"):await end(13);return
 check(not game.jui_conversions.row(1).tools.has(BELL_TOOL) and not game.jui_conversions.row(2).tools.has(BELL_TOOL),"shared challenge alone grants neither wallet an item")
 mark("guest_bell_path",room_points(room,[Vector3(0,0,7),Vector3(-2.5,0,9),Vector3(-4.4,0,11)]+REAR))
 if not check(await wait_for(func():return exists("guest_at_bell") and bell_reachable(room,p2,Vector3(0,1.4,27),1.9),120.),"actual remote guest uses native dry ring and grounded Reincarnation Bell LOS/range"):await end(14);return
 mark("claim_bell")
 if not check(await wait_for(func():return game.jui_conversions.row(2).tools.get(BELL_TOOL)=="carried" and exists("guest_receipt"),45.),"physical guest B earns real personal Reincarnation Bell private receipt"):await end(15);return
 check(not game.jui_conversions.row(1).tools.has(BELL_TOOL),"host contributor no phantom receipt")
 mark("repeat_take")
 if not check(await wait_for(func():return exists("repeat_done"),30.) and game.jui_conversions.row(2).tools.get(BELL_TOOL)=="carried","repeat B cannot mint"):await end(16);return
 mark("guest_return_path",room_points(room,EXIT))
 if not check(await wait_for(func():return exists("exit_walk_done"),110.),"guest physically follows exact dry return route"):await end(17);return
 mark("exit_press")
 if not check(await wait_for(func():return not main.dungeon_has_visit(2) and exists("guest_return"),50.),"actual mapped B returns original native surface"):await end(18);return
 check(p2.global_position.distance_to(pad.global_position)<.6 and p2.is_on_floor() and not p2.has_meta("dungeon_visual_lease"),"native original return pad and actor lease restored")
 check(game.checkpoint_for(1)==cp1 and game.checkpoint_for(2)==cp2 and game.jui_conversions.row(2).tools.get(BELL_TOOL)=="carried","no new checkpoint and personal Bell retained")
 var manor:Node3D=main.level.get_node("ScaryMansion")
 p2.global_position=manor.to_global(Vector3(0,0,-6))+Vector3.UP*.12;p2.velocity=Vector3.ZERO
 mark("doc_goal",manor.to_global(Vector3(-4,0,-8)))
 if not check(await wait_for(func():return exists("doc_close") and JUI.at_doc(main,p2),75.),"actual remote native Doc courtyard walk"):await end(19);return
 mark("give_tool")
 if not check(await wait_for(func():return game.jui_conversions.row(2).tools.get(BELL_TOOL)=="delivered" and exists("doc_done"),50.),"actual authenticated personal Bell delivery at Doc"):await end(20);return
 check(game.jui_conversions.personal_machine_access(2) and not game.jui_conversions.personal_machine_access(1),"only delivering guest gains machine access")
 mark("host_doc_verified")
 if not check(await wait_for(func():return exists("guest_done") and net.guests.is_empty(),75.),"real finished remote ENet disconnect"):await end(21);return
 check(main.dungeon_has_visit(1) and game.checkpoint_for(1)==cp1,"host own native visit/checkpoint retained")
 main.dungeon_request_all_returns();await wait_for(func():return not main.dungeon_has_visitors(),30.);net.stop();await frames(5);await end(0)
func guest()->void:
 if not check(await wait_for(func():return exists("host_ready"),180.) and net.join("127.0.0.1"),"native current-build guest join"):await end(2);return
 if not check(await wait_for(func():return net.is_guest() and main.guest,120.),"real guest Pet authenticated"):await end(3);return
 var cam:Camera3D=main.player(1).cam.cam;var original_mask:=cam.cull_mask;var wire=net.dungeon_wire
 if not await wait_for(func():return exists("gate_goal"),180.):await end(4);return
 if not check(await wait_for(func():return wire.prepared and is_instance_valid(wire.room) and wire.room.scene_file_path==CATALOG.approved_site(CAULDRON_ID).interior_scene,90.),"native Cauldron room preflight"):await end(4);return
 check(is_instance_valid(wire.surface_owner) and wire.surface_owner.gates.has(CAULDRON_ID) and wire.surface_owner.gates[CAULDRON_ID].has_meta("dungeon_lan_surface_replica"),"native gate visual-only replica")
 var gate:Node3D=wire.surface_owner.gates[CAULDRON_ID].get_node("Threshold")
 if not check(await gate_walk(gate,read("gate_goal")),"actual mapped guest approaches native aperture"):await end(4);return
 mark("gate_walk_done")
 if not await wait_for(func():return exists("enter"),45.):await end(5);return
 await tap()
 if not check(await wait_for(func():return wire.active_id==CAULDRON_ID and wire.token>0,45.),"native private Cauldron room bind"):await end(5);return
 check(is_instance_valid(wire.encounter) and not wire.encounter.authority and wire.room.visible and cam.cull_mask==SURFACE.ROOM_MASKS[CAULDRON_ID] and main.player(1).pet.has_meta("dungeon_visual_lease"),"actual native visual room/encounter and camera/body scope")
 var clean:=true
 for co:CollisionObject3D in wire.room.find_children("*","CollisionObject3D",true,false):clean=clean and co.collision_layer==0 and co.collision_mask==0
 check(clean,"all guest room collision is presentation-only")
 if not await wait_for(func():return exists("guest_park"),35.):await end(6);return
 if not check(await guest_road([read("guest_park")],.17,45.),"guest actual mapped movement to native center bell"):await end(6);return
 mark("guest_parked")
 if not await wait_for(func():return exists("host_inside"),220.):await end(7);return
 if disconnect_only:
  check(wire.active_id==CAULDRON_ID and wire.actors.size()==1 and cam.cull_mask==SURFACE.ROOM_MASKS[CAULDRON_ID],"guest own independent native Cauldron lease")
  var hb:Node3D
  for candidate in main.all_pets():
   if candidate.char_name=="Stiffles":hb=candidate;break
  check(await wait_for(func():return is_instance_valid(hb) and not hb.visible and not hb.has_meta("dungeon_visual_lease"),20.),"actual different-room host body hidden in received guest snapshot")
  mark("guest_sees_shared")
  if not await wait_for(func():return exists("disconnect_now"),35.):await end(7);return
  mark("guest_expected_disconnect");finish_guest_disconnect();return
 check(await wait_for(func():return wire.actors.size()>=2,25.),"actual same native group host body rendered")
 if not await wait_for(func():return exists("ring_center") and wire.room._step==1,210.):await end(9);return
 check(wire.room._channels[0].visible and not wire.room._channels[1].visible and not wire.codec.private_receipt,"guest actual native first bell/channel replicated without private reward")
 await tap()
 if not check(await wait_for(func():return wire.room._step==2 and wire.room._channels[1].visible,30.),"guest mapped B center bell replicated step/channel"):await end(10);return
 mark("guest_center_seen")
 if not await wait_for(func():return exists("park_leftsafe"),35.):await end(10);return
 if not check(await guest_road([read("park_leftsafe")],.17,35.),"guest clears actual front ring"):await end(10);return
 mark("park_leftsafe_done")
 if not await wait_for(func():return exists("guest_bell_path"),240.):await end(13);return
 check(wire.room._step==3 and wire.room._opened and wire.room._gate.position.y>=4.1 and wire.encounter.complete and not wire.codec.private_receipt,"actual native final channel, raised gate and both defeated guardian visuals")
 if not check(await guest_road(read("guest_bell_path"),.16,115.),"actual guest mapped dry safe ring and Bell shrine"):await end(14);return
 mark("guest_at_bell")
 if not await wait_for(func():return exists("claim_bell"),30.):await end(15);return
 await tap()
 if not check(await wait_for(func():return wire.codec.private_receipt and net.guest_jui[0].tools.get(BELL_TOOL)=="carried",35.),"authentic personal native Bell receipt and carried inventory"):await end(15);return
 mark("guest_receipt")
 if not await wait_for(func():return exists("repeat_take"),25.):await end(16);return
 await tap();check(net.guest_jui[0].tools.get(BELL_TOOL)=="carried","repeat actual B no mint");mark("repeat_done")
 if not await wait_for(func():return exists("guest_return_path"),25.):await end(17);return
 if not check(await guest_road(read("guest_return_path"),.16,105.),"guest physically traverses actual dry native exit path"):await end(17);return
 mark("exit_walk_done")
 if not await wait_for(func():return exists("exit_press"),25.):await end(18);return
 await tap()
 check(await wait_for(func():return wire.token==0 and wire.active_id=="",45.),"real native reliable guest return clears room")
 check(cam.cull_mask==original_mask and not main.player(1).pet.has_meta("dungeon_visual_lease"),"exact guest body/camera lease restoration")
 mark("guest_return")
 if not await wait_for(func():return exists("doc_goal"),35.):await end(19);return
 check(await guest_walk(read("doc_goal"),.25,60.),"actual guest walks native Doc courtyard");mark("doc_close")
 if not await wait_for(func():return exists("give_tool"),45.):await end(20);return
 check(await wait_for(func():return not net.guest_jui.is_empty() and net.guest_jui[1],20.),"actual private guest Doc range")
 check(net.request_jui(BELL_TOOL,"deliver"),"real authenticated Bell deliver request")
 check(await wait_for(func():return net.guest_jui_result=="ok" and net.guest_jui[0].tools.get(BELL_TOOL)=="delivered",45.),"private guest delivered Bell projection");mark("doc_done")
 if not check(await wait_for(func():return exists("host_doc_verified"),45.),"host observes personal delivery before disconnect"):await end(20);return
 mark("guest_expected_disconnect");finish_guest_disconnect()
