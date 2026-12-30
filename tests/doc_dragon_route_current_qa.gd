extends "res://tests/doc_dragon_highlake_campaign_main_qa.gd"
## Current actual resident both-body hidden Dragon recess route and return.
## No campaign tool or artificial progress; route starts on native public
## trail then only ordinary native movement and actual B entry/exit.
func run()->void:
 var game=root.get_node("Game");game.reset()
 main=load("res://scenes/main.tscn").instantiate();main.force_mobile_budget=true;root.add_child(main);current_scene=main;await process_frame;main.start(true);await frames(25)
 p1=main.player(1).pet;p2=main.player(2).pet
 check(main.is_playing() and not main.world_stream_decision.get("stream",false),"actual current native Main and both real Pet bodies")
 var route:=native_points();var high:Node3D=main.level.high;var source:Node3D=high.get_node("HighLakeAdventure");var ground:Node3D=high.get_node("Land/Ground");var land:Node3D=high.get_node("Land");var things=land.get_node("Things");var count:int=things.list.size();var children:=source.get_child_count()
 if not check(land.get_meta("dragon_highlake_tread_exact",false),"actual authored native source exact tread contract remains"):await finish(2);return
 var manor:Node3D=main.level.get_node("ScaryMansion")
 p2.global_position=manor.to_global(Vector3(4.,0.,-8.))+Vector3.UP*.12;p2.velocity=Vector3.ZERO;await frames(20)
 var witness:=false
 for hero in [p1,p2]:
  hero.global_position=route[0]+Vector3.UP*.1;hero.velocity=Vector3.ZERO;hero.forced={"move":Vector3.ZERO};await frames(24)
  if not check(is_instance_valid(hero) and hero.is_on_floor() and hero.global_position.distance_to(route[0])<.6,"actual "+hero.char_name+" supported original public-route start"):await finish(3);return
  if not check(await wait_for(func():return is_instance_valid(main.dungeon_campaign) and main.dungeon_campaign.sites.has(ID),1600),"actual native current Dragon rooted recess gate mounts"):await finish(3);return
  var site:Dictionary=main.dungeon_campaign.sites[ID];var room:Node3D=site.room;var gate:Node3D=site.surface.get_node("Threshold");var pad:Node3D=site.surface.get_node("ReturnPad")
  check(high.get_node("HighLakeAdventure")==source and source.get_child_count()==children and high.get_node("Land/Ground")==ground and things.list.size()==count,"real original source home/shore/terrain/scatter identity retained")
  if not witness:
   var sight:=actual_road_sight(high,ground,site.surface.global_position)
   print("CURRENT DRAGON genuine road eye witnesses ",sight)
   if not check(int(sight.total)>=100 and int(sight.core)==0,"actual ordinary roads still cannot see core of rooted hidden recess"):await finish(4);return
   witness=true
  if not check(await walk(hero,route) and await approach_gate(hero,gate,pad,site.row.aperture),"actual "+hero.char_name+" follows complete original hidden route and native supported legal aperture"):await finish(5);return
  var seat:=1 if hero==p1 else 2;var cp:Vector3=game.checkpoint_for(seat);var mask:int=main.player(seat).cam.cam.cull_mask
  await tap(seat,"interact")
  if not check(main.dungeon_has_visit(seat),"real "+hero.char_name+" actual native B entry"):await finish(6);return
  if not check(await local_walk(hero,room,[Vector3(0,0,1.3)]),"actual native exit approach"):await finish(7);return
  await tap(seat,"interact")
  if not check(not main.dungeon_has_visit(seat) and hero.is_on_floor() and hero.global_position.distance_to(pad.global_position)<.6 and game.checkpoint_for(seat)==cp and main.player(seat).cam.cam.cull_mask==mask,"actual original physical return, checkpoint and camera intact"):await finish(8);return
  var reverse:=route.duplicate();reverse.reverse()
  if not check(await walk(hero,reverse),"real "+hero.char_name+" walks original reverse off-road path"):await finish(9);return
  hero.global_position=manor.to_global(Vector3(4. if hero==p2 else 0.,0.,-8.))+Vector3.UP*.12;hero.velocity=Vector3.ZERO;hero.forced={"move":Vector3.ZERO};await frames(12)
 await finish(int(failures>0))
