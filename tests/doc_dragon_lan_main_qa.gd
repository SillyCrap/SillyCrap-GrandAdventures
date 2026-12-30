extends "res://tests/doc_cauldron_lan_main_qa.gd"
## Actual resident native Dragon Vault two-world ENet challenge. Native
## hydraulic intake, float deck, spillway, two guards, physical Pearl and
## private Doc access, with distinct-room native disconnect in second run.
const DRAGON_ID:="dragon_kings_vault"
const PEARL_TOOL:="dragon_vault_pearl"
const DRAGON_DRIVER:=preload("res://tests/dragon_lan_guard_driver.gd")
const RAFT:Array[Vector3]=[Vector3(0,0,4.8),Vector3(0,0,10.4),Vector3(0,0,15.1)]
const PEARL_PATH:Array[Vector3]=[Vector3(0,0,17.5),Vector3(0,0,22.16),Vector3(0,0,31.8),Vector3(0,0,32.9)]
const DRAGON_RETURN:Array[Vector3]=[Vector3(0,0,31.8),Vector3(0,0,22.16),Vector3(0,0,17.5),Vector3(0,0,15.1),Vector3(0,0,10.4),Vector3(0,0,4.8),Vector3(0,0,1.3)]
func gate_walk(gate:Node3D,goal:Vector3)->bool:
 var limit:=Time.get_ticks_msec()+45000
 while Time.get_ticks_msec()<limit:
  var p=main.player(1).pet;var observed:Vector3=p.net_pos if p.net_pos.is_finite() else p.global_position
  var local:Vector3=gate.to_local(observed)
  if absf(local.x)<=CATALOG.approved_site(DRAGON_ID).aperture.x*.5+.10 and local.z>=.18 and local.z<=POLICY.MAX_FRONT and absf(local.y)<=.85:
   release_move();await frames(7);return true
  steer_road(observed,goal);await physics_frame
 release_move();return false
func reachable(room:Node3D,p:CharacterBody3D,pos:Vector3,reach:float)->bool:
 if not is_instance_valid(p) or not p.is_on_floor():return false
 var at:Vector3=room.to_local(p.global_position)
 return absf(at.y)<=.36 and at.distance_to(pos)<reach and room._sight(p,pos)
func local_dragon_gate(p:CharacterBody3D,gate:Node3D,pad:Node3D,aperture:Vector2)->bool:
 var at:=gate.to_global(Vector3(0,0,1.78))
 var h:=root.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*.75,at-Vector3.UP*.75,POLICY.FLOOR_MASK,[p.get_rid()]))
 var slab:=pad.get_parent().get_node_or_null("NativeWeatheredStoneReturnPad")
 if h.is_empty() or h.collider!=slab or h.normal.y<.99:return false
 return await local_walk(p,[h.position],.075) and POLICY.in_front(gate,p,aperture)
## Actual authoritative Doc reach (after real mapped physical movement),
## not an arbitrary exact rendered interpolation waypoint. Host test
## independently rechecks native JUI.at_doc range, LOS and real body.
func guest_doc_walk(goal:Vector3,seconds:=65.)->bool:
 var limit:=Time.get_ticks_msec()+int(seconds*1000)
 while Time.get_ticks_msec()<limit:
  if not net.guest_jui.is_empty() and net.guest_jui[1]:
   release_move();await frames(7);return true
  var p=main.player(1).pet;var observed:Vector3=p.net_pos if p.net_pos.is_finite() else p.global_position
  steer_road(observed,goal);await physics_frame
 release_move();return false
func host()->void:
 var game=root.get_node("Game");var p1=main.player(1).pet;var cp1:Vector3=game.checkpoint_for(1)
 if not check(net.host(),"actual resident same-build candidate Dragon ENet host"):await end(2);return
 mark("host_ready")
 if not check(await wait_for(func():return main.player(2)!=null and net.dungeon_wire.peers.size()==1,180.),"real authenticated remote seat"):await end(2);return
 var p2=main.player(2).pet;var cp2:Vector3=game.checkpoint_for(2)
 for id:String in ["hall_of_mirrors","mountain_of_knives",CAULDRON_ID,DRAGON_ID]:check(net.dungeon_lan_room_enabled(id),"candidate resident room scope "+id)
 check(net.dungeon_lan_room_enabled("weaver_maidens_loom"),"all five candidate room scopes now valid")
 var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/doc-dragon-highlake-native-route.json"));var route:Array=[]
 for v:Variant in data.route:route.append(vec(str(v)))
 p2.global_position=route[0]+Vector3.UP*.1;p2.velocity=Vector3.ZERO
 if not check(await wait_for(func():return is_instance_valid(main.dungeon_campaign) and main.dungeon_campaign.sites.has(DRAGON_ID),130.),"actual original native rooted hidden Dragon gate mounts"):await end(3);return
 var site:Dictionary=main.dungeon_campaign.sites[DRAGON_ID];var gate:Node3D=site.surface.get_node("Threshold");var pad:Node3D=site.surface.get_node("ReturnPad");var room:Node3D=site.room
 p2.global_position=pad.global_position+Vector3.UP*.12;p2.velocity=Vector3.ZERO
 mark("gate_goal",gate.to_global(Vector3(0,0,1.78)))
 if not check(await wait_for(func():return exists("gate_walk_done") and POLICY.in_front(gate,p2,site.row.aperture) and net.dungeon_entry_peer_ready(2,DRAGON_ID),110.),"actual remote mapped stick walks from validated native exterior pad and preflight ACK"):await end(4);return
 mem("dragon_preflight")
 mark("enter")
 if not check(await wait_for(func():return main.dungeon_has_visit(2) and net.dungeon_combat_peer_ready(2,p2),50.),"guest actual native B admission and reliable chamber bind"):await end(5);return
 check(not main.dungeon_has_visit(1) and p2.has_meta("dungeon_visual_lease") and not p1.has_meta("dungeon_visual_lease"),"ordinary outside host remains separate")
 check(game.checkpoint_for(1)==cp1 and game.checkpoint_for(2)==cp2,"ordinary checkpoints unchanged at Dragon entry")
 var hidden:Array=[p2.char_name,p2.global_position,0.,"idle",true,"private"];hidden.resize(15)
 check(net.dungeon_wire.wire_actor(net,1,p2,hidden) and not hidden[4] and hidden[15]==[] and hidden[1].distance_to(pad.global_position)<1.2,"outside recipient strips private Dragon coordinates and body")
 mem("dragon_first_entry")
 mark("intake_position",room.to_global(Vector3(4.2,0,3.4)))
 if not check(await wait_for(func():return exists("guest_at_intake") and reachable(room,p2,room.A,1.85),65.),"actual remote physical intake LOS and range"):await end(6);return
 if disconnect_only:
  var hall_data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://docs/asset-audits/hall-site-lantern-pass-route.json"))
  var hall_route:Array=[]
  for v:String in hall_data.route:hall_route.append(vec(v))
  if not check(await wait_for(func():return not p1.death_active and not p1.fainted,35.),"native host available for actual independent Hall route"):await end(7);return
  p1.respawn();await frames(12)
  p1.global_position=hall_route[0]+Vector3.UP*.12;p1.velocity=Vector3.ZERO;p1.forced={"move":Vector3.ZERO};await frames(24)
  if not check(p1.is_on_floor() and p1.global_position.distance_to(hall_route[0])<.65,"actual host grounded on rebuilt Hall public approach"):await end(7);return
  if not check(await wait_for(func():return is_instance_valid(main.dungeon_campaign) and main.dungeon_campaign.sites.has("hall_of_mirrors"),110.),"actual independent Hall mounts"):await end(7);return
  var hall:Dictionary=main.dungeon_campaign.sites.hall_of_mirrors;var hg:Node3D=hall.surface.get_node("Threshold")
  hall_route=hall_route.slice(0,-2);hall_route.append(hg.to_global(Vector3(0,0,1.3)))
  if not check(await local_walk(p1,hall_route,.23) and POLICY.in_front(hg,p1,hall.row.aperture),"real independent host rebuilt Hall physical route and gate approach"):await end(7);return
  await local_tap(p1)
  if not check(await wait_for(func():return main.dungeon_has_visit(1),40.),"actual host enters Hall while guest stays Dragon"):await end(7);return
  check(main.dungeon_campaign._actual_visit(p1).dungeon=="hall_of_mirrors" and main.dungeon_campaign._actual_visit(p2).dungeon==DRAGON_ID,"native distinct independent room identities")
  var private_row:Array=[p1.char_name,p1.global_position,0.,"idle",true,"private"];private_row.resize(15)
  check(net.dungeon_wire.wire_actor(net,2,p1,private_row) and not private_row[4] and private_row[15]==[],"real recipient hides different-room private Hall body/coordinates")
  mem("dragon_and_hall_independent");mark("host_inside")
  if not check(await wait_for(func():return exists("guest_sees_shared"),35.),"guest confirms independent body layer only"):await end(7);return
  mark("disconnect_now")
  if not check(await wait_for(func():return net.guests.is_empty() and not main.dungeon_has_visit(2) and exists("guest_done"),75.),"actual occupied native Dragon remote disconnect cleans only guest visit"):await end(7);return
  check(main.dungeon_has_visit(1) and main.dungeon_campaign._actual_visit(p1).dungeon=="hall_of_mirrors" and game.checkpoint_for(1)==cp1,"host retains unrelated Hall and ordinary checkpoint")
  mem("dragon_disconnect_cleanup");main.dungeon_request_all_returns();await wait_for(func():return not main.dungeon_has_visitors(),30.);net.stop();await frames(5);await end(0);return
 mark("open_intake")
 if not check(await wait_for(func():return room.intake and exists("intake_seen") and absf(room.float_deck.position.y)<.025,55.),"actual guest B opens original native hydraulic intake and replica raft physically aligns"):await end(8);return
 check(not game.jui_conversions.row(1).tools.has(PEARL_TOOL) and not game.jui_conversions.row(2).tools.has(PEARL_TOOL),"one shared intake interaction grants no tool")
 # Begin the local host test at the proved exterior public route, not a
 # direct pad setup in the newly sculpted outcrop. The native guest has
 # already taken the legal physical aperture; host now traverses the
 # same complete independently verified actual approach.
 if not check(await wait_for(func():return not p1.death_active and not p1.fainted,35.),"native host available for actual exterior approach"):await end(9);return
 p1.respawn();await frames(12)
 p1.global_position=route[0]+Vector3.UP*.10;p1.velocity=Vector3.ZERO;p1.forced={"move":Vector3.ZERO};await frames(24)
 print("DRAGON CURRENT HOST EXTERIOR ",p1.global_position," target ",route[0]," grounded ",p1.is_on_floor()," death ",p1.death_active)
 if not check(p1.is_on_floor() and p1.global_position.distance_to(route[0])<.6 and not p1.death_active,"actual host starts on original supported public route"):await end(9);return
 if not check(await local_walk(p1,route,.15) and await local_dragon_gate(p1,gate,pad,site.row.aperture),"host walks full real approach and native supported compact gate tread"):await end(9);return
 await local_tap(p1)
 if not check(await wait_for(func():return main.dungeon_has_visit(1),40.),"host genuine B joins native Dragon group"):await end(9);return
 check(main.dungeon_campaign.session.controller.shared_group_key_for(1,p1)==main.dungeon_campaign.session.controller.shared_group_key_for(2,p2),"actual host and guest same native group")
 mem("dragon_shared_entry")
 mark("host_inside")
 if not check(await local_walk(p1,room_points(room,RAFT+[Vector3(2.5,0,16.3)]),.17),"host actual native aligned bamboo raft crossing to guarded island"):await end(10);return
 var enc:Node3D=main.dungeon_campaign.session._encounters[DRAGON_ID]
 for index in [0,1]:
  if not check(await DRAGON_DRIVER.run(room,p1,enc,index,func():return main.dungeon_has_visit(1)),"actual supported native guardian defeated by ordinary input "+str(index)):await end(11);return
 if not check(await local_walk(p1,room_points(room,[Vector3(0,0,15.1),Vector3(-3.65,0,15.2)]),.15) and reachable(room,p1,room.B,1.85),"host reaches actual physical native spillway"):await end(12);return
 await local_tap(p1)
 if not check(await wait_for(func():return room.spillway and absf(room.bridge.position.y)<.025 and enc.complete,35.),"correct actual spillway B releases original physical bridge and both native guardians defeated"):await end(12);return
 check(not game.jui_conversions.row(1).tools.has(PEARL_TOOL) and not game.jui_conversions.row(2).tools.has(PEARL_TOOL),"shared full bridge/guard challenge grants neither wallet automatically")
 # Host remains on the side selector, away from guest's central path.
 mem("dragon_puzzle_complete")
 mark("guest_pearl_path",room_points(room,[Vector3(0,0,4.8)]+RAFT.slice(1)+PEARL_PATH))
 if not check(await wait_for(func():return exists("guest_at_pearl") and reachable(room,p2,room.PEARL,1.65),135.),"actual guest native raft, lowered bridge, physical Pearl range and LOS"):await end(13);return
 mark("claim_pearl")
 if not check(await wait_for(func():return game.jui_conversions.row(2).tools.get(PEARL_TOOL)=="carried" and exists("guest_receipt"),45.),"physical guest B earns actual personal Pearl and private inventory receipt"):await end(14);return
 check(not game.jui_conversions.row(1).tools.has(PEARL_TOOL),"host contributor gets no phantom Pearl")
 mem("dragon_private_receipt")
 mark("repeat_take")
 if not check(await wait_for(func():return exists("repeat_done"),35.) and game.jui_conversions.row(2).tools.get(PEARL_TOOL)=="carried","repeat actual B cannot mint"):await end(14);return
 mem("dragon_return_start")
 mark("guest_return_path",room_points(room,DRAGON_RETURN))
 if not check(await wait_for(func():return exists("exit_walk_done"),125.),"actual guest physically returns across original lowered bridge and aligned raft"):await end(15);return
 mark("exit_press")
 if not check(await wait_for(func():return not main.dungeon_has_visit(2) and exists("guest_return"),50.),"guest authentic B native exit and reliable return"):await end(16);return
 check(p2.is_on_floor() and p2.global_position.distance_to(pad.global_position)<.6 and not p2.has_meta("dungeon_visual_lease"),"actual private surface pad restored and actor visual lease cleared")
 check(game.checkpoint_for(1)==cp1 and game.checkpoint_for(2)==cp2 and game.jui_conversions.row(2).tools.get(PEARL_TOOL)=="carried","no new checkpoint, personal Pearl retained")
 mem("dragon_native_return")
 var manor:Node3D=main.level.get_node("ScaryMansion")
 p2.global_position=manor.to_global(Vector3(0,0,-6))+Vector3.UP*.12;p2.velocity=Vector3.ZERO
 mark("doc_goal",manor.to_global(Vector3(-4,0,-8)))
 if not check(await wait_for(func():return exists("doc_close") and JUI.at_doc(main,p2),75.),"actual physical Mansion courtyard Doc approach"):await end(17);return
 mark("give_tool")
 if not check(await wait_for(func():return game.jui_conversions.row(2).tools.get(PEARL_TOOL)=="delivered" and exists("doc_done"),50.),"actual authenticated personal Pearl delivery to Doc"):await end(18);return
 check(game.jui_conversions.personal_machine_access(2) and not game.jui_conversions.personal_machine_access(1),"only actually delivering guest gains machine access")
 mem("dragon_doc")
 mark("host_doc_verified")
 if not check(await wait_for(func():return exists("guest_done") and net.guests.is_empty(),75.),"finished actual guest ENet disconnect"):await end(19);return
 check(main.dungeon_has_visit(1) and game.checkpoint_for(1)==cp1,"host own visit and ordinary checkpoint retained")
 main.dungeon_request_all_returns();await wait_for(func():return not main.dungeon_has_visitors(),30.);net.stop();await frames(5);await end(0)
func guest()->void:
 if not check(await wait_for(func():return exists("host_ready"),180.) and net.join("127.0.0.1"),"actual same-build native Dragon guest join"):await end(2);return
 if not check(await wait_for(func():return net.is_guest() and main.guest,120.),"actual authenticated guest Pet"):await end(3);return
 var cam:Camera3D=main.player(1).cam.cam;var original_mask:=cam.cull_mask;var wire=net.dungeon_wire
 if not await wait_for(func():return exists("gate_goal"),180.):await end(4);return
 if not check(await wait_for(func():return wire.prepared and is_instance_valid(wire.room) and wire.room.scene_file_path==CATALOG.approved_site(DRAGON_ID).interior_scene,90.),"actual native Dragon preflight source"):await end(4);return
 check(is_instance_valid(wire.surface_owner) and wire.surface_owner.gates.has(DRAGON_ID) and wire.surface_owner.gates[DRAGON_ID].has_meta("dungeon_lan_surface_replica"),"authentic native gate visual-only replica")
 var gate:Node3D=wire.surface_owner.gates[DRAGON_ID].get_node("Threshold")
 if not check(await gate_walk(gate,read("gate_goal")),"actual guest mapped legal native gate approach"):await end(4);return
 mark("gate_walk_done")
 if not await wait_for(func():return exists("enter"),45.):await end(5);return
 await tap()
 if not check(await wait_for(func():return wire.active_id==DRAGON_ID and wire.token>0,45.),"actual private native Dragon room binding"):await end(5);return
 check(is_instance_valid(wire.encounter) and not wire.encounter.authority and wire.room.visible and cam.cull_mask==SURFACE.ROOM_MASKS[DRAGON_ID] and main.player(1).pet.has_meta("dungeon_visual_lease"),"actual native Dragon room camera/body lease and visual-only encounter")
 var clean:=true
 for co:CollisionObject3D in wire.room.find_children("*","CollisionObject3D",true,false):clean=clean and co.collision_layer==0 and co.collision_mask==0
 check(clean,"all native guest collision presentation-only")
 mem("dragon_first_entry")
 if not await wait_for(func():return exists("intake_position"),35.):await end(6);return
 if not check(await guest_road([read("intake_position")],.18,45.),"actual remote guest physically moves to native intake"):await end(6);return
 mark("guest_at_intake")
 if disconnect_only:
  if not await wait_for(func():return exists("host_inside"),220.):await end(7);return
  check(wire.active_id==DRAGON_ID and wire.actors.size()==1 and cam.cull_mask==SURFACE.ROOM_MASKS[DRAGON_ID],"independent Dragon guest own actor lease")
  var hb:Node3D
  for candidate in main.all_pets():
   if candidate.char_name=="Stiffles":hb=candidate;break
  check(await wait_for(func():return is_instance_valid(hb) and not hb.visible and not hb.has_meta("dungeon_visual_lease"),20.),"different-room Hall host hidden in actual received snapshot")
  mark("guest_sees_shared")
  if not await wait_for(func():return exists("disconnect_now"),35.):await end(7);return
  mark("guest_expected_disconnect");finish_guest_disconnect();return
 if not await wait_for(func():return exists("open_intake"),30.):await end(8);return
 await tap()
 if not check(await wait_for(func():return wire.room.intake and absf(wire.room.float_deck.position.y)<.025,45.),"actual remote B opens native intake and replicated original raft alignment"):await end(8);return
 mark("intake_seen")
 if not await wait_for(func():return exists("host_inside"),180.):await end(9);return
 check(await wait_for(func():return wire.actors.size()>=2,25.),"actual same-group host native body visible")
 mem("dragon_shared_entry")
 if not await wait_for(func():return exists("guest_pearl_path"),240.):await end(12);return
 # Filesystem synchronization is not a network snapshot barrier:
 # wait for the actual authenticated replica state before asserting it.
 if not check(await wait_for(func():return wire.room.spillway and absf(wire.room.bridge.position.y)<.025 and wire.encounter.complete and not wire.codec.private_receipt,30.),"actual native shared hydraulic bridge, guards and private receipt not yet granted"):await end(12);return
 if not check(await guest_road(read("guest_pearl_path"),.17,125.),"actual guest crosses native aligned raft, lowered bridge and approaches real Pearl"):await end(13);return
 mark("guest_at_pearl")
 if not await wait_for(func():return exists("claim_pearl"),35.):await end(14);return
 await tap()
 if not check(await wait_for(func():return wire.codec.private_receipt and net.guest_jui[0].tools.get(PEARL_TOOL)=="carried",35.),"actual private personal Pearl and carried inventory arrived"):await end(14);return
 mem("dragon_private_receipt")
 mark("guest_receipt")
 if not await wait_for(func():return exists("repeat_take"),35.):await end(14);return
 await tap();check(net.guest_jui[0].tools.get(PEARL_TOOL)=="carried","repeat physical B no mint");mark("repeat_done")
 if not await wait_for(func():return exists("guest_return_path"),35.):await end(15);return
 if not check(await guest_road(read("guest_return_path"),.17,120.),"actual native remote return across bridge/raft"):await end(15);return
 mem("dragon_return_threshold")
 mark("exit_walk_done")
 if not await wait_for(func():return exists("exit_press"),35.):await end(16);return
 await tap();check(await wait_for(func():return wire.token==0 and wire.active_id=="",45.),"actual native return clears reliable guest room")
 check(cam.cull_mask==original_mask and not main.player(1).pet.has_meta("dungeon_visual_lease"),"exact original guest camera/body lease restored")
 mem("dragon_native_return")
 mark("guest_return")
 if not await wait_for(func():return exists("doc_goal"),35.):await end(17);return
 check(await guest_doc_walk(read("doc_goal")),"actual mapped guest Mansion courtyard reaches authoritative Doc range");mark("doc_close")
 if not await wait_for(func():return exists("give_tool"),45.):await end(18);return
 check(await wait_for(func():return not net.guest_jui.is_empty() and net.guest_jui[1],20.),"actual private guest Doc reach")
 check(net.request_jui(PEARL_TOOL,"deliver"),"real authenticated personal Pearl deliver RPC")
 check(await wait_for(func():return net.guest_jui_result=="ok" and net.guest_jui[0].tools.get(PEARL_TOOL)=="delivered",45.),"guest sees actual delivered Pearl private projection");mark("doc_done")
 if not check(await wait_for(func():return exists("host_doc_verified"),45.),"host confirms personal delivery before deliberate disconnect"):await end(18);return
 mark("guest_expected_disconnect");finish_guest_disconnect()
