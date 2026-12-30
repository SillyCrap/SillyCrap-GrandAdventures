extends "res://tests/doc_cauldron_campaign_main_qa.gd"
## Current native resident Gloom→Old Survey Walk site route only.
## Genuine original public rail, Bear, cavern, exact gate and both body
## approaches; no chamber reward or artificial progress. Larry's current
## corridor starts at the native ledge seam already reached by Stiffles.
func run()->void:
 JUI=load("res://scripts/jui_conversion_runtime.gd")
 var game=root.get_node("Game");game.reset()
 main=load("res://scenes/main.tscn").instantiate()
 main.force_mobile_budget=true;root.add_child(main);current_scene=main;await process_frame;main.start(true);await frames(25)
 p1=main.player(1).pet;p2=main.player(2).pet
 check(main.is_playing() and not main.world_stream_decision.get("stream",false),"actual resident native Main Stiffles and Larry")
 var secret:Node3D=main.level.get_node("GoldenHoneyRoute")
 var source:Node3D=secret.survey
 var original_rails:Array=secret.secret_lines.duplicate()
 var original_cavern:Node3D=secret.cavern
 var original_wall:Node3D=source.kit.get_node("CleavedCavernSidesCollision")
 var original_floor:MeshInstance3D=source.kit.get_node("ContinuousWalkFloor")
 var original_props:Array=source.find_children("PitProps","Node3D",true,false)
 check(original_rails.size()==2 and is_instance_valid(original_cavern) and is_instance_valid(original_wall) and is_instance_valid(original_floor),"original native rails/cavern/floor/wall")
 var line=secret.secret_lines[1]
 var ok:=await public_approach(p1,secret,line,1)
 check(ok,"current original public Gloom wharf native boarding stance")
 if not ok:quit(2);return
 if not await native_secret_cart(p1,line,true,true):quit(3);return
 ok=await traverse_original_chasm(p1,secret)
 check(ok,"current original repaired deck, Golden Chasm native ledge seam")
 if not ok:quit(4);return
 var fire=golden_native_checkpoint()
 check(is_instance_valid(fire) and main.story.checkpoint_bear.receipts.has("golden_chasm") and game.checkpoint_for(1).distance_to(fire.checkpoint_position())<.05,"actual ordinary Golden Chasm Bear and existing kettle naturally earned, not dungeon checkpoint")
 var seam:Vector3=source.to_global(Vector3(3.8,12.5,-88.55))
 check(p1.is_on_floor() and p1.global_position.distance_to(seam)<.65,"current actual seam grounded")
 if not await wait(func():return is_instance_valid(main.dungeon_campaign) and main.dungeon_campaign.sites.has("cauldron_of_reincarnation"),1600):quit(5);return
 var site:Dictionary=main.dungeon_campaign.sites.cauldron_of_reincarnation
 var gate:Node3D=site.surface.get_node("Threshold");var pad:Node3D=site.surface.get_node("ReturnPad")
 check(secret.secret_lines==original_rails and secret.cavern==original_cavern and source.kit.get_node("CleavedCavernSidesCollision")==original_wall and source.kit.get_node("ContinuousWalkFloor")==original_floor and source.find_children("PitProps","Node3D",true,false)==original_props,"actual gate mounts without modifying original source identity")
 var route:Array=survey_route(source,pad,gate,true)
 for hero in [p1,p2]:
  if hero==p2:
   hero.global_position=seam+Vector3.UP*.1;hero.velocity=Vector3.ZERO;await frames(15)
   check(hero.is_on_floor(),"actual Larry native focused seam start, unchanged physical corridor")
  ok=await walk_native_source(hero,route,.17)
  check(ok and POLICY.in_front(gate,hero,site.row.aperture),"actual "+hero.char_name+" current native Old Survey Walk and supported compact aperture")
  if not ok:quit(6);return
  var before:Vector3=game.checkpoint_for(1 if hero==p1 else 2)
  var seat:=1 if hero==p1 else 2
  await tap(seat,"interact")
  check(main.dungeon_has_visit(seat),"actual "+hero.char_name+" native B admits")
  if not main.dungeon_has_visit(seat):quit(7);return
  check(await walk(hero,world_points(site.room,[Vector3(0,0,1.25)]),.14),"actual native direct exit")
  await tap(seat,"interact")
  await frames(8)
  check(not main.dungeon_has_visit(seat) and hero.is_on_floor() and hero.global_position.distance_to(pad.global_position)<.60 and game.checkpoint_for(seat)==before,"actual original support return, no new checkpoint")
  if main.dungeon_has_visit(seat):quit(8);return
  # Clear the genuine return pad physically for the next local body.
  var back:Array=route.duplicate();back.reverse()
  ok=await walk_native_source(hero,back.slice(1,mini(10,back.size())),.17)
  check(ok,"real "+hero.char_name+" clears original lateral corridor")
  if not ok:quit(9);return
 print("CAULDRON CURRENT ROUTE RESULT ",passed,"/",passed+failures)
 main.queue_free();await process_frame;quit(int(failures>0))
