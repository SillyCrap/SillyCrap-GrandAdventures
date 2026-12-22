extends "res://tests/snow_city_main_qa.gd"
## Run the actual city traversal in one assembled Main alongside Rider–Waite,
## Pit Coliseum and the two High Lake checkpoints, without a second world load.
func compact_main_route(high:Node,city:Node,pets:Array,plan)->bool:
 var mansion=game.level.get_node_or_null("ScaryMansion")
 var pit=high.get_node_or_null("PitColiseum")
 if mansion==null or pit==null:printerr("CENTRAL missing mansion/pit");return false
 var map=game.exploration_map
 var space:=root.world_3d.direct_space_state
 for id in ["three_lantern_city","haunted_mansion","pit_coliseum"]:
  if not map._built.has(id):printerr("CENTRAL missing map ",id);return false
  var at:Vector3=map._built[id].at
  var floor_hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*.46,at-Vector3.UP*.54,1))
  if floor_hit.is_empty() or absf(floor_hit.position.y-at.y)>.24:printerr("CENTRAL ungrounded map ",id," ",floor_hit);return false
 for name_ in ["ThreeLanternCityFire","HauntedMansionFire","PitColiseumFire","GreatWallLakeshoreFire","GreatWallPlayShoreFire","CheeksChickCampFire","BootsAndPantsHallFire","BootsAndPantsSpiresFire"]:
  var fire=game.level.get_node_or_null(name_)
  if fire==null or fire.seat_pads.size()!=5:printerr("CENTRAL missing five-seat checkpoint ",name_);return false
 var eyes:=[mansion.to_global(mansion.PLAN.N_LOOK)+Vector3.UP*1.8,mansion.to_global(mansion.PLAN.S_LOOK)+Vector3.UP*1.8]
 for row:Array in [[eyes[0],Vector3(0,197,-925),"Bear"],[eyes[1],Vector3(119,79,-423),"city north"],[eyes[1],Vector3(122,75,-402),"city east"],[eyes[1],Vector3(-31,82,-363),"city pagoda"]]:
  var a:Vector3=row[0];var b:Vector3=row[1]
  var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1))
  if not hit.is_empty() and (hit.position as Vector3).distance_to(b)>12.:
   if not str(row[2]).begins_with("city") or not str(hit.collider.get_path()).contains("Three Lantern City"):
    printerr("CENTRAL blocked ",row[2]," ",hit.position," ",hit.collider.get_path());return false
  print("CENTRAL VISTA PASS ",row[2])
 print("CENTRAL PASS three map arrivals, eight 5-seat checkpoints, all 4 rooftop rays")
 return await super.compact_main_route(high,city,pets,plan)
