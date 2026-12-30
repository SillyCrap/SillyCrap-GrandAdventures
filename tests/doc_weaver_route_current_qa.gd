extends "res://tests/doc_weaver_summit_campaign_main_qa.gd"
## Actual current native Two Falls Camp/Summit hidden recess route.
## Both native heroes complete original road→off-road route, exact real
## standing stone support, B entry/return; no tool or new checkpoint.
func run()->void:
 var game=root.get_node("Game");game.reset()
 main=load("res://scenes/main.tscn").instantiate();main.force_mobile_budget=true;root.add_child(main);current_scene=main;await process_frame;main.start(true);await frames(25)
 p1=main.player(1).pet;p2=main.player(2).pet
 check(main.is_playing() and not main.world_stream_decision.get("stream",false),"actual current native Main and Stiffles/Larry")
 var high:Node3D=main.level.high;var source_land:Node3D=main.level.falls.get_node("FallsLand");var ground:Node3D=source_land.get_node("Ground");var things=source_land.get_node("Things");var original_rock=high.rock;var count:int=things.list.size()
 var plan:=native_points();var kept:=true
 for at:Vector3 in plan.slice(0,30):kept=kept and absf(high.land_face_y(at.x,at.z)-at.y)<.06
 if not check(kept,"current Two Falls Camp kept original source approach heights"):await finish(2);return
 var manor:Node3D=main.level.get_node("ScaryMansion");p2.global_position=manor.to_global(Vector3(4,0,-8))+Vector3.UP*.12;p2.velocity=Vector3.ZERO;await frames(15)
 for hero in [p1,p2]:
  var route:=native_points()
  hero.global_position=route[0]+Vector3.UP*.1;hero.velocity=Vector3.ZERO;hero.forced={"move":Vector3.ZERO};await frames(24)
  if not check(hero.is_on_floor() and hero.global_position.distance_to(route[0])<.6,"actual "+hero.char_name+" supported native public source start"):await finish(3);return
  if not check(await wait_for(func():return is_instance_valid(main.dungeon_campaign) and main.dungeon_campaign.sites.has(ID),1600),"current actual native Weaver rooted recess mount"):await finish(3);return
  check(high.rock==original_rock and main.level.falls.get_node("FallsLand/Ground")==ground and source_land.get_node("Things")==things and things.list.size()==count,"actual original Two Falls ground/Things/source scatter identity unchanged")
  var site:Dictionary=main.dungeon_campaign.sites[ID];var room:Node3D=site.room;var gate:Node3D=site.surface.get_node("Threshold");var pad:Node3D=site.surface.get_node("ReturnPad")
  var foot:=exact_native_gate_foot(hero,route,gate,pad)
  if not check(not foot.is_empty(),"actual gate final waypoint resolves native real standing stone support"):await finish(4);return
  if not check(await walk(hero,route) and POLICY.in_front(gate,hero,site.row.aperture) and absf(hero.global_position.y-foot.floor.y)<.08,"actual "+hero.char_name+" original full hidden off-road route and native grounded aperture"):await finish(5);return
  var seat:=1 if hero==p1 else 2;var cp:Vector3=game.checkpoint_for(seat);var mask:int=main.player(seat).cam.cam.cull_mask
  await tap(seat,"interact")
  if not check(main.dungeon_has_visit(seat),"actual "+hero.char_name+" native B entry"):await finish(6);return
  var exit_gate:Node3D=room.get_node("ExitGate");var close:=room.to_local(exit_gate.to_global(Vector3(0,0,1.3)))
  if not check(await local_walk(hero,room,[close],.13) and POLICY.in_front(exit_gate,hero,site.row.aperture),"actual native close physical exit aperture"):await finish(7);return
  await tap(seat,"interact")
  if not check(not main.dungeon_has_visit(seat) and hero.is_on_floor() and hero.global_position.distance_to(pad.global_position)<.6 and game.checkpoint_for(seat)==cp and main.player(seat).cam.cam.cull_mask==mask,"actual original physical return and ordinary checkpoint/camera retained"):await finish(8);return
  var reverse:=route.duplicate();reverse.reverse()
  if not check(await walk(hero,reverse),"real "+hero.char_name+" reverse original off-road route"):await finish(9);return
  hero.global_position=manor.to_global(Vector3(4. if hero==p2 else 0.,0.,-8.))+Vector3.UP*.12;hero.velocity=Vector3.ZERO;hero.forced={"move":Vector3.ZERO};await frames(15)
 await finish(int(failures>0))
