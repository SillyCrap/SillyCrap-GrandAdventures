extends "res://tests/doc_dragon_lan_main_qa.gd"
## Prospective genuine fifth resident native Weaver LAN native challenge.
## All four actual strand bridges, guard attacks and personal shuttle.
const WEAVER_ID:="weaver_maidens_loom"
const SHUTTLE_TOOL:="weaver_jade_shuttle"
const BRIDGE_ROUTE:=preload("res://tests/weaver_native_bridge_route.gd")
const WEAVER_DRIVER:=preload("res://tests/weaver_lan_guard_driver.gd")
const FIRST_WORKSHOP:Array[Vector3]=[Vector3(-3.85,0,15.13),Vector3(-10.1,0,9.9),Vector3(-12.2,0,9.0)]
const SECOND_WORKSHOP:Array[Vector3]=[Vector3(-9.7,0,5.6),Vector3(-4.15,1,-2.05),Vector3(-4.25,1,1.9),Vector3(-2.6,1,1.7)]
const THIRD_WORKSHOP:Array[Vector3]=[Vector3(5.1,1,-3),Vector3(11.9,2,-3),Vector3(13.4,2,-2.)]
const SHUTTLE_PATH:Array[Vector3]=[Vector3(11.9,2,-6.4),Vector3(5.15,3,-14.6),Vector3(0,3,-15.65)]
const WEAVER_RETURN:Array[Vector3]=[Vector3(5.15,3,-14.6),Vector3(11.9,2,-6.4),Vector3(12.8,2,-5.),Vector3(11.9,2,-3),Vector3(5.1,1,-3),Vector3(3.8,1,-.2),Vector3(3.8,1,1.9),Vector3(-4.25,1,1.9),Vector3(-4.15,1,-2.05),Vector3(-9.7,0,5.6),Vector3(-11.7,0,6.2),Vector3(-10.1,0,9.9),Vector3(-3.85,0,15.13),Vector3(-2,0,16.3)]
## Actual mapped low-speed remote direction on narrow original rails.
func guest_weaver_walk(points:Array,tol:float,seconds:float)->bool:
 var total_limit:=Time.get_ticks_msec()+int(seconds*1000)
 var i:=0;var best:=INF;var progress:=Time.get_ticks_msec();var hop_sent:=false
 var xf:Transform3D=CATALOG.approved_site(WEAVER_ID).interior_world_transform;var third_lip:=xf*Vector3(11.3,2.,-3.)
 while i<points.size() and Time.get_ticks_msec()<total_limit:
  var p=main.player(1).pet
  var observed:Vector3=p.net_pos if p.net_pos.is_finite() else p.global_position
  var goal:Vector3=points[i];var delta:Vector3=(goal-observed).slide(Vector3.UP)
  if delta.length()<tol and hop_sent and absf(observed.y-goal.y)>.25:
   release_move();await physics_frame;continue
  if delta.length()<tol:
   release_move();await frames(3)
   print("WEAVER GUEST CENTER reached ",i,"/",points.size()," authority=",observed)
   i+=1;best=INF;progress=Time.get_ticks_msec();hop_sent=false;continue
  if delta.length()<best-.025:best=delta.length();progress=Time.get_ticks_msec()
  if not hop_sent and Time.get_ticks_msec()-progress>3500 and goal.distance_to(third_lip)<.03 and (xf.affine_inverse()*observed).x>11.8:
   # Actual mapped short stock jump over the raised deck's upper lip.
   Input.action_press("p1_jump");await frames(5);Input.action_release("p1_jump");hop_sent=true;progress=Time.get_ticks_msec()
   print("WEAVER GUEST mapped native jump at third lip authority=",observed)
  if Time.get_ticks_msec()-progress>15000:
   print("WEAVER GUEST CENTER BLOCK index=",i," goal=",goal," authority=",observed)
   release_move();return false
  var yaw:float=main.player(1).cam.yaw
  var f:=Vector3(-sin(yaw),0,-cos(yaw));var r:=Vector3(cos(yaw),0,-sin(yaw))
  # InputMap's genuine 0.35 radial deadzone would suppress a direct
  # small analog value; map a low requested stick speed above it while
  # native walking pace remains active (no sprint or direct actor write).
  var dz:=InputMap.action_get_deadzone("p1_left")
  var move:=delta.normalized()*(dz+(1.-dz)*clampf(delta.length()*.72,.20,.75))
  var x:=move.dot(r);var z:=move.dot(f)
  for item:Array in [["p1_left",maxf(-x,0.)],["p1_right",maxf(x,0.)],["p1_up",maxf(z,0.)],["p1_down",maxf(-z,0.)]]:
   if float(item[1])>.01:Input.action_press(item[0],float(item[1]))
   else:Input.action_release(item[0])
  await physics_frame
 release_move();await frames(9)
 return i==points.size()
func gate_walk(gate:Node3D,goal:Vector3)->bool:
 var limit:=Time.get_ticks_msec()+45000
 while Time.get_ticks_msec()<limit:
  var p=main.player(1).pet;var observed:Vector3=p.net_pos if p.net_pos.is_finite() else p.global_position
  var local:Vector3=gate.to_local(observed)
  if absf(local.x)<=CATALOG.approved_site(WEAVER_ID).aperture.x*.5+.10 and local.z>=.18 and local.z<=POLICY.MAX_FRONT and absf(local.y)<=.85:
   release_move();await frames(7);return true
  steer_road(observed,goal);await physics_frame
 release_move();return false
func lever_reachable(room:Node3D,p:CharacterBody3D,index:int)->bool:
 if not is_instance_valid(p) or not p.is_on_floor():return false
 var at:Vector3=room.to_local(p.global_position);var goal:Vector3=room.LEVER_POS[index]
 return Vector2(at.x-goal.x,at.z-goal.z).length()<=1.85 and absf(at.y-goal.y)<=.75 and room._clear_actor_to(p,room.to_global(goal+Vector3.UP*.85))
func shuttle_reachable(room:Node3D,p:CharacterBody3D)->bool:
 if not is_instance_valid(p) or not p.is_on_floor():return false
 var at:Vector3=room.to_local(p.global_position)
 return Vector2(at.x,at.z+17.1).length()<1.8 and absf(at.y-3.)<.7 and room._clear_actor_to(p,room._shuttle.global_position)
func native_weaver_gate_goal(p:CharacterBody3D,route:Array,gate:Node3D,pad:Node3D)->Vector3:
 var original:Vector3=route[-1];var floor_body:StaticBody3D=pad.get_parent().get_node_or_null("NativeWeatheredStoneReturnPad")
 if floor_body==null:return Vector3.INF
 var col:=floor_body.get_child(1) as CollisionShape3D
 if not is_instance_valid(col) or not col.shape is BoxShape3D:return Vector3.INF
 var ext:Vector3=col.shape.size*.5;var local:=pad.to_local(original)
 var contact:=pad.to_global(Vector3(clampf(local.x,-ext.x+.10,ext.x-.10),0.,clampf(local.z,-ext.z+.10,ext.z-.10)))
 var gap:float=(contact-original).slide(Vector3.UP).length();var own:Vector3=p.col.shape.size
 if gap>minf(own.x,own.z)*.5-.06:return Vector3.INF
 var h:=root.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(contact+Vector3.UP*.3,contact-Vector3.UP*.5,POLICY.FLOOR_MASK,[p.get_rid()]))
 if h.is_empty() or h.collider!=floor_body or h.normal.y<.99 or absf(h.position.y-pad.global_position.y)>.035:return Vector3.INF
 return Vector3(original.x,h.position.y,original.z)
func host()->void:
 var game=root.get_node("Game");var p1=main.player(1).pet;var cp1:Vector3=game.checkpoint_for(1)
 if not check(net.host(),"actual verified candidate resident Weaver ENet host"):await end(2);return
 mark("host_ready")
 if not check(await wait_for(func():return main.player(2)!=null and net.dungeon_wire.peers.size()==1,180.),"real authenticated remote seat"):await end(2);return
 var p2=main.player(2).pet;var cp2:Vector3=game.checkpoint_for(2)
 for id:String in CATALOG.IDS:check(net.dungeon_lan_room_enabled(id),"candidate resident room scope "+id)
 var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/doc-weaver-summit-native-route.json"));var route:Array=[]
 for v:Variant in data.route:route.append(vec(str(v)))
 p2.global_position=route[0]+Vector3.UP*.1;p2.velocity=Vector3.ZERO
 if not check(await wait_for(func():return is_instance_valid(main.dungeon_campaign) and main.dungeon_campaign.sites.has(WEAVER_ID),130.),"actual native original Two Falls hidden Weaver gate mounts"):await end(3);return
 var site:Dictionary=main.dungeon_campaign.sites[WEAVER_ID];var gate:Node3D=site.surface.get_node("Threshold");var pad:Node3D=site.surface.get_node("ReturnPad");var room:Node3D=site.room
 var goal:=native_weaver_gate_goal(p2,route,gate,pad)
 if not check(goal.is_finite(),"actual native guest stone aperture support from original source, not sill"):await end(3);return
 p2.global_position=pad.global_position+Vector3.UP*.12;p2.velocity=Vector3.ZERO
 mark("gate_goal",goal)
 if not check(await wait_for(func():return exists("gate_walk_done") and POLICY.in_front(gate,p2,site.row.aperture) and net.dungeon_entry_peer_ready(2,WEAVER_ID),120.),"actual mapped guest physical aperture and native preflight ACK"):await end(4);return
 mark("enter")
 if not check(await wait_for(func():return main.dungeon_has_visit(2) and net.dungeon_combat_peer_ready(2,p2),50.),"actual native B admission and reliable private binding"):await end(5);return
 check(not main.dungeon_has_visit(1) and p2.has_meta("dungeon_visual_lease") and not p1.has_meta("dungeon_visual_lease"),"ordinary outside host stays separate")
 check(game.checkpoint_for(1)==cp1 and game.checkpoint_for(2)==cp2,"ordinary checkpoints unchanged on entry")
 var hidden:Array=[p2.char_name,p2.global_position,0.,"idle",true,"private"];hidden.resize(15)
 check(net.dungeon_wire.wire_actor(net,1,p2,hidden) and not hidden[4] and hidden[15]==[] and hidden[1].distance_to(pad.global_position)<1.2,"real outside recipient excludes private chamber coordinates")
 mem("weaver_first_entry");mark("selector_position",room.to_global(Vector3(-2,0,16.3)))
 if not check(await wait_for(func():return exists("guest_at_selector") and lever_reachable(room,p2,0),80.),"actual remote physical first strand selector range+LOS"):await end(6);return
 if disconnect_only:
  # Current relocated Knives was separately proved by both native bodies.
  # For independent real LAN scope start on its actual surveyed approach
  # before the final native stairs (no interior/pad shortcut).
  var data_knives:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://docs/asset-audits/knives-site-hollow-route.json"))
  var kr:Array=[]
  for v:String in data_knives.route:kr.append(vec(v))
  kr=kr.slice(-8,-2)
  if not check(await wait_for(func():return not p1.death_active and not p1.fainted,35.),"native host available to approach relocated Knives"):await end(7);return
  p1.respawn();await frames(12)
  p1.global_position=kr[0]+Vector3.UP*.12;p1.velocity=Vector3.ZERO;p1.forced={"move":Vector3.ZERO};await frames(24)
  if not check(p1.is_on_floor() and p1.global_position.distance_to(kr[0])<.65,"actual host grounded on relocated Knives approach"):await end(7);return
  if not check(await wait_for(func():return is_instance_valid(main.dungeon_campaign) and main.dungeon_campaign.sites.has("mountain_of_knives"),110.),"actual independent relocated Knives mounts"):await end(7);return
  var knives:Dictionary=main.dungeon_campaign.sites.mountain_of_knives;var kg:Node3D=knives.surface.get_node("Threshold")
  kr.append(kg.to_global(Vector3(0,0,1.3)))
  if not check(await local_walk(p1,kr,.23) and POLICY.in_front(kg,p1,knives.row.aperture),"actual other-room relocated Knives native staircase and gateway approach"):await end(7);return
  await local_tap(p1)
  if not check(await wait_for(func():return main.dungeon_has_visit(1),40.),"native host enters independent relocated Knives while guest stays Weaver"):await end(7);return
  check(main.dungeon_campaign._actual_visit(p1).dungeon=="mountain_of_knives" and main.dungeon_campaign._actual_visit(p2).dungeon==WEAVER_ID,"actual distinct group identities")
  var private_row:Array=[p1.char_name,p1.global_position,0.,"idle",true,"private"];private_row.resize(15)
  check(net.dungeon_wire.wire_actor(net,2,p1,private_row) and not private_row[4] and private_row[15]==[],"actual private different-room body and pose filtered")
  mem("weaver_and_knives_independent");mark("host_inside")
  if not check(await wait_for(func():return exists("guest_sees_shared"),35.),"guest confirms independent room visual lease"):await end(7);return
  mark("disconnect_now")
  if not check(await wait_for(func():return net.guests.is_empty() and not main.dungeon_has_visit(2) and exists("guest_done"),75.),"actual occupied Weaver ENet peer loss releases only guest visit"):await end(7);return
  check(main.dungeon_has_visit(1) and main.dungeon_campaign._actual_visit(p1).dungeon=="mountain_of_knives" and game.checkpoint_for(1)==cp1,"host unrelated native relocated Knives and ordinary checkpoint retained")
  mem("weaver_disconnect_cleanup");main.dungeon_request_all_returns();await wait_for(func():return not main.dungeon_has_visitors(),30.);net.stop();await frames(5);await end(0);return
 mark("open_first_strand")
 if not check(await wait_for(func():return exists("first_strand_seen") and room._amount[0]>.99,55.),"actual guest B deploys first native golden strand and exact replica detent"):await end(8);return
 # Shared detent cannot be reversed beneath another actual player.
 mark("repeat_first_strand")
 if not check(await wait_for(func():return exists("first_strand_repeat_done"),35.) and room._deployed[0] and room._amount[0]>.99,"repeat guest B cannot retract actual group bridge"):await end(8);return
 mark("park_guest",room.entry_position())
 if not check(await wait_for(func():return exists("guest_parked"),55.),"guest physically clears selector and occupies native entry for collision test"):await end(8);return
 var host_goal:=native_weaver_gate_goal(p1,route,gate,pad)
 if not check(await wait_for(func():return not p1.death_active and not p1.fainted,35.),"native host available for actual original approach"):await end(9);return
 p1.respawn();await frames(12)
 p1.global_position=route[0]+Vector3.UP*.10;p1.velocity=Vector3.ZERO;p1.forced={"move":Vector3.ZERO};await frames(24)
 if not check(p1.is_on_floor() and p1.global_position.distance_to(route[0])<.6 and not p1.death_active,"actual host starts original supported public route"):await end(9);return
 var host_route:=route.duplicate();host_route[-1]=host_goal
 if not check(host_goal.is_finite() and await local_walk(p1,host_route,.13) and POLICY.in_front(gate,p1,site.row.aperture),"host walks actual original full supported legal gate route"):await end(9);return
 # A guest deliberately stands on the true EntryMarker first. Native
 # collision must refuse a second body, not overlap or fake arrival.
 var entry_marker:Node3D=room.get_node("EntryMarker");var exit_marker:Node3D=room.get_node("ExitGate")
 mark("confirm_entry",entry_marker.global_position)
 if not check(await wait_for(func():return exists("guest_entry_confirmed") and p2.is_on_floor() and (p2.global_position-entry_marker.global_position).slide(Vector3.UP).length()<.35,75.),"actual native guest physically occupies original EntryMarker"):await end(9);return
 var landing:=POLICY.inspect_landing(entry_marker,[p1.get_rid()])
 var clear_face:=POLICY.face_clear(exit_marker,landing,site.row.aperture,[p1.get_rid()])
 var actual_fits:bool=not landing.is_empty() and main.dungeon_campaign.session._actual_body_fits(p1,landing.floor)
 print("WEAVER actual native occupied entry diagnostic guest ",room.to_local(p2.global_position)," floor=",p2.is_on_floor()," layer=",p2.collision_layer," marker=",room.to_local(entry_marker.global_position)," inspect=",landing," face=",clear_face," body_fits=",actual_fits)
 await local_tap(p1);await frames(8)
 print("WEAVER actual first B reply ",main.player(1).map_notice.text," host visit ",main.dungeon_has_visit(1))
 if not check(not main.dungeon_has_visit(1) and main.dungeon_has_visit(2),"actual native host B denied while guest physically occupies entrance; guest visit unaffected"):await end(9);return
 mark("clear_entry",room.to_global(Vector3(-2.8,0,19.1)))
 if not check(await wait_for(func():return exists("guest_clear_entry") and p2.is_on_floor(),75.) and POLICY.in_front(gate,p1,site.row.aperture),"guest physical side stance clear of entry; host still at legal aperture"):await end(9);return
 var open_landing:=POLICY.inspect_landing(entry_marker,[p1.get_rid()])
 var open_face:=POLICY.face_clear(exit_marker,open_landing,site.row.aperture,[p1.get_rid()])
 print("WEAVER actual native cleared entry diagnostic guest ",room.to_local(p2.global_position)," marker=",room.to_local(entry_marker.global_position)," inspect=",open_landing," face=",open_face)
 if not check(not open_landing.is_empty() and open_face and main.dungeon_campaign.session._actual_body_fits(p1,open_landing.floor),"actual native original arrival body now fits after guest side move"):await end(9);return
 await local_tap(p1)
 if not check(await wait_for(func():return main.dungeon_has_visit(1),40.),"actual host B retry joins native shared Weaver group"):await end(9);return
 check(main.dungeon_campaign.session.controller.shared_group_key_for(1,p1)==main.dungeon_campaign.session.controller.shared_group_key_for(2,p2),"actual same native group identities")
 mem("weaver_shared_entry");mark("host_inside")
 var enc:Node3D=main.dungeon_campaign.session._encounters[WEAVER_ID]
 if not check(await local_walk(p1,room_points(room,[Vector3(-2,0,16.3)]+FIRST_WORKSHOP),.17),"actual host golden bridge and workshop approach"):await end(10);return
 if not check(await WEAVER_DRIVER.run(room,p1,enc,0,func():return main.dungeon_has_visit(1)),"actual first native workshop guardian defeated with physical actions"):await end(11);return
 if not check(await local_walk(p1,room_points(room,[Vector3(-11.7,0,6.2)]),.17) and lever_reachable(room,p1,1),"actual native second selector reach"):await end(12);return
 await local_tap(p1)
 if not check(await wait_for(func():return room._amount[1]>.99,25.),"actual second native strand deploys rising bridge"):await end(12);return
 if not check(await local_walk(p1,room_points(room,SECOND_WORKSHOP),.17),"actual native rising bridge and central workshop crossing"):await end(13);return
 if not check(await WEAVER_DRIVER.run(room,p1,enc,1,func():return main.dungeon_has_visit(1)),"actual second native guardian defeated through normal action"):await end(14);return
 if not check(await local_walk(p1,room_points(room,[Vector3(-4.25,1,1.9),Vector3(3.8,1,1.9),Vector3(3.8,1,-.2)]),.17) and lever_reachable(room,p1,2),"actual third physical selector"):await end(15);return
 await local_tap(p1)
 if not check(await wait_for(func():return room._amount[2]>.99,25.),"actual third native strand deploys violet bridge"):await end(15);return
 if not check(await local_walk(p1,room_points(room,THIRD_WORKSHOP),.17),"actual native violet link to gallery"):await end(16);return
 if not check(await WEAVER_DRIVER.run(room,p1,enc,2,func():return main.dungeon_has_visit(1)),"actual third native gallery guardian defeated by ordinary actions"):await end(17);return
 if not check(await local_walk(p1,room_points(room,[Vector3(12.8,2,-5.)]),.17) and lever_reachable(room,p1,3),"actual fourth gallery selector"):await end(18);return
 await local_tap(p1)
 if not check(await wait_for(func():return room._amount[3]>.99 and enc.complete,30.),"native fourth strand and all three actual guard defeats complete"):await end(18);return
 check(not game.jui_conversions.row(1).tools.has(SHUTTLE_TOOL) and not game.jui_conversions.row(2).tools.has(SHUTTLE_TOOL),"shared all strands/guards no phantom wallet reward")
 if not check(await local_walk(p1,room_points(room,[Vector3(13.4,2,-2.),Vector3(15.1,2,-1.2),Vector3(16.,2,.5)]),.17),"host physically clears fourth selector and guest bridge path to separated far side"):await end(18);return
 var guest_path:Array=BRIDGE_ROUTE.forward(room)
 mem("weaver_puzzle_complete");mark("guest_shuttle_path",room_points(room,guest_path))
 if not check(await wait_for(func():return exists("guest_at_shuttle") and shuttle_reachable(room,p2),380.),"actual guest mapped all four raised bridges to grounded physical Jade Shuttle LOS/range"):await end(19);return
 mark("claim_shuttle")
 if not check(await wait_for(func():return game.jui_conversions.row(2).tools.get(SHUTTLE_TOOL)=="carried" and exists("guest_receipt"),45.),"actual physical guest B personal Jade Shuttle private receipt"):await end(20);return
 check(not game.jui_conversions.row(1).tools.has(SHUTTLE_TOOL),"other contributor gets no phantom tool")
 mem("weaver_private_receipt");mark("repeat_take")
 if not check(await wait_for(func():return exists("repeat_done"),35.) and game.jui_conversions.row(2).tools.get(SHUTTLE_TOOL)=="carried","repeat native pickup no mint"):await end(20);return
 mem("weaver_return_start");var exit_gate:Node3D=room.get_node("ExitGate");var close:=room.to_local(exit_gate.to_global(Vector3(0,0,1.3)))
 mark("guest_return_path",room_points(room,BRIDGE_ROUTE.reverse(room)+[room.to_local(room.entry_position()),close]))
 if not check(await wait_for(func():return exists("exit_walk_done") and POLICY.in_front(exit_gate,p2,site.row.aperture),380.),"guest actually reverses all four native raised bridges to valid physical exit"):await end(21);return
 mark("exit_press")
 if not check(await wait_for(func():return not main.dungeon_has_visit(2) and exists("guest_return"),50.),"guest authentic native B return and reliable room reset"):await end(22);return
 check(p2.is_on_floor() and p2.global_position.distance_to(pad.global_position)<.6 and not p2.has_meta("dungeon_visual_lease"),"actual original supported pad and actor lease restored")
 check(game.checkpoint_for(1)==cp1 and game.checkpoint_for(2)==cp2 and game.jui_conversions.row(2).tools.get(SHUTTLE_TOOL)=="carried","no new checkpoint, personal Shuttle carried")
 mem("weaver_native_return");var manor:Node3D=main.level.get_node("ScaryMansion");p2.global_position=manor.to_global(Vector3(0,0,-6))+Vector3.UP*.12;p2.velocity=Vector3.ZERO
 mark("doc_goal",manor.to_global(Vector3(-4,0,-8)))
 if not check(await wait_for(func():return exists("doc_close") and JUI.at_doc(main,p2),75.),"actual guest native physical Doc courtyard approach"):await end(23);return
 mark("give_tool")
 if not check(await wait_for(func():return game.jui_conversions.row(2).tools.get(SHUTTLE_TOOL)=="delivered" and exists("doc_done"),50.),"actual authenticated personal Shuttle delivery to Doc"):await end(24);return
 check(game.jui_conversions.personal_machine_access(2) and not game.jui_conversions.personal_machine_access(1),"only delivering guest actually gains machine access")
 mark("host_doc_verified")
 if not check(await wait_for(func():return exists("guest_done") and net.guests.is_empty(),75.),"finished real guest ENet disconnect"):await end(25);return
 check(main.dungeon_has_visit(1) and game.checkpoint_for(1)==cp1,"host retained native own room/ordinary checkpoint")
 main.dungeon_request_all_returns();await wait_for(func():return not main.dungeon_has_visitors(),30.);net.stop();await frames(5);await end(0)
func guest()->void:
 if not check(await wait_for(func():return exists("host_ready"),180.) and net.join("127.0.0.1"),"actual same-build native Weaver guest connection"):await end(2);return
 if not check(await wait_for(func():return net.is_guest() and main.guest,120.),"actual authenticated native Pet guest"):await end(3);return
 var cam:Camera3D=main.player(1).cam.cam;var original_mask:=cam.cull_mask;var wire=net.dungeon_wire
 if not await wait_for(func():return exists("gate_goal"),180.):await end(4);return
 if not check(await wait_for(func():return wire.prepared and is_instance_valid(wire.room) and wire.room.scene_file_path==CATALOG.approved_site(WEAVER_ID).interior_scene,90.),"actual native Weaver preflight source"):await end(4);return
 check(is_instance_valid(wire.surface_owner) and wire.surface_owner.gates.has(WEAVER_ID) and wire.surface_owner.gates[WEAVER_ID].has_meta("dungeon_lan_surface_replica"),"actual native gate visual-only replica")
 var gate:Node3D=wire.surface_owner.gates[WEAVER_ID].get_node("Threshold")
 if not check(await gate_walk(gate,read("gate_goal")),"mapped guest actual native physical gate approach"):await end(4);return
 mark("gate_walk_done")
 if not await wait_for(func():return exists("enter"),45.):await end(5);return
 await tap()
 if not check(await wait_for(func():return wire.active_id==WEAVER_ID and wire.token>0,45.),"actual reliable private Weaver room binding"):await end(5);return
 check(is_instance_valid(wire.encounter) and not wire.encounter.authority and wire.room.visible and cam.cull_mask==SURFACE.ROOM_MASKS[WEAVER_ID] and main.player(1).pet.has_meta("dungeon_visual_lease"),"actual native Weaver camera/body lease and visual-only source encounter")
 mem("weaver_first_entry");var clean:=true
 for co:CollisionObject3D in wire.room.find_children("*","CollisionObject3D",true,false):clean=clean and co.collision_layer==0 and co.collision_mask==0
 check(clean,"actual guest native geometry presentation-only, no collision/gameplay authority")
 if not await wait_for(func():return exists("selector_position"),35.):await end(6);return
 if not check(await guest_road([read("selector_position")],.17,60.),"guest physically walks native first selector"):await end(6);return
 mark("guest_at_selector")
 if disconnect_only:
  if not await wait_for(func():return exists("host_inside"),220.):await end(7);return
  check(wire.active_id==WEAVER_ID and wire.actors.size()==1 and cam.cull_mask==SURFACE.ROOM_MASKS[WEAVER_ID],"guest independent native Weaver own actor lease")
  var hb:Node3D
  for candidate in main.all_pets():
   if candidate.char_name=="Stiffles":hb=candidate;break
  check(await wait_for(func():return is_instance_valid(hb) and not hb.visible and not hb.has_meta("dungeon_visual_lease"),20.),"actual received snapshot hides different-room relocated Knives body")
  mark("guest_sees_shared")
  if not await wait_for(func():return exists("disconnect_now"),35.):await end(7);return
  mark("guest_expected_disconnect");finish_guest_disconnect();return
 if not await wait_for(func():return exists("open_first_strand"),35.):await end(8);return
 await tap()
 if not check(await wait_for(func():return wire.room._deployed[0] and wire.room._amount[0]>.99,45.),"actual guest B first native strand and original bridge detent replica"):await end(8);return
 mark("first_strand_seen")
 if not await wait_for(func():return exists("repeat_first_strand"),35.):await end(8);return
 await tap();check(wire.room._deployed[0] and wire.room._amount[0]>.99,"actual repeated guest B cannot retract shared bridge");mark("first_strand_repeat_done")
 if not await wait_for(func():return exists("park_guest"),35.):await end(8);return
 if not check(await guest_road([read("park_guest")],.17,45.),"guest physical mapped move clears gold selector onto occupied native EntryMarker"):await end(8);return
 mark("guest_parked")
 if not await wait_for(func():return exists("confirm_entry"),220.):await end(9);return
 if not check(await guest_road([read("confirm_entry")],.08,55.),"actual guest exact physical EntryMarker re-confirmation"):await end(9);return
 mark("guest_entry_confirmed")
 if not await wait_for(func():return exists("clear_entry"),75.):await end(9);return
 if not check(await guest_road([read("clear_entry")],.17,55.),"actual guest mapped side movement clears occupied native EntryMarker"):await end(9);return
 mark("guest_clear_entry")
 if not await wait_for(func():return exists("host_inside"),75.):await end(9);return
 check(await wait_for(func():return wire.actors.size()>=2,25.),"actual same-group host native body visible");mem("weaver_shared_entry")
 if not await wait_for(func():return exists("guest_shuttle_path"),360.):await end(18);return
 var actual_projection:=func():
  if not is_instance_valid(wire.room) or not wire.encounter.complete or wire.codec.private_receipt:return false
  for i:int in 4:
   if not wire.room._deployed[i] or wire.room._amount[i]<=.99:return false
  return true
 if not check(await wait_for(actual_projection,40.),"actual all four native bridge detents and shared combat authenticated projection; no private receipt yet"):await end(18);return
 if not check(await guest_weaver_walk(read("guest_shuttle_path"),.13,360.),"actual mapped guest physically traverses all four native bridges to Shuttle altar"):await end(19);return
 mark("guest_at_shuttle")
 if not await wait_for(func():return exists("claim_shuttle"),35.):await end(20);return
 await tap()
 if not check(await wait_for(func():return wire.codec.private_receipt and net.guest_jui[0].tools.get(SHUTTLE_TOOL)=="carried",35.),"actual personal guarded Shuttle receipt carried private inventory"):await end(20);return
 mem("weaver_private_receipt");mark("guest_receipt")
 if not await wait_for(func():return exists("repeat_take"),35.):await end(20);return
 await tap();check(net.guest_jui[0].tools.get(SHUTTLE_TOOL)=="carried","repeat physical pickup no mint");mark("repeat_done")
 if not await wait_for(func():return exists("guest_return_path"),35.):await end(21);return
 if not check(await guest_weaver_walk(read("guest_return_path"),.13,360.),"actual guest reverse route across all four native bridges"):await end(21);return
 mem("weaver_return_threshold");mark("exit_walk_done")
 if not await wait_for(func():return exists("exit_press"),35.):await end(22);return
 await tap();check(await wait_for(func():return wire.token==0 and wire.active_id=="",45.),"actual reliable exit clears native private guest room")
 check(cam.cull_mask==original_mask and not main.player(1).pet.has_meta("dungeon_visual_lease"),"actual original camera/body lease restored")
 mem("weaver_native_return");mark("guest_return")
 if not await wait_for(func():return exists("doc_goal"),35.):await end(23);return
 check(await guest_doc_walk(read("doc_goal"),75.),"actual mapped guest Mansion courtyard reaches authoritative Doc range");mark("doc_close")
 if not await wait_for(func():return exists("give_tool"),45.):await end(24);return
 check(await wait_for(func():return not net.guest_jui.is_empty() and net.guest_jui[1],20.),"actual authenticated private guest Doc range")
 check(net.request_jui(SHUTTLE_TOOL,"deliver"),"actual private Shuttle deliver RPC")
 check(await wait_for(func():return net.guest_jui_result=="ok" and net.guest_jui[0].tools.get(SHUTTLE_TOOL)=="delivered",45.),"actual private delivered Shuttle projection");mark("doc_done")
 if not check(await wait_for(func():return exists("host_doc_verified"),45.),"host confirms actual personal delivery before disconnect"):await end(24);return
 mark("guest_expected_disconnect");finish_guest_disconnect()
