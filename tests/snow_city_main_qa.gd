extends "res://tests/snow_city_guild_interiors_qa.gd"
var locals:Node
var initial:Dictionary={}
var movers:Dictionary={}
func run()->void:
 game=load("res://scenes/main.tscn").instantiate()
 game.force_mobile_budget=true;root.add_child(game);current_scene=game
 while not game.is_processing() or game.pause==null:await process_frame
 game.start(0,0)
 if game.player(2)==null:game.join(2,101)
 for i in 50:await physics_frame
 var plan=load("res://scripts/snow_city_plan.gd")
 var high:Node=game.level.high
 var city=high.get_node_or_null("Three Lantern City")
 locals=game.folk.get_node_or_null("ThreeLanternCityLocals")
 if city==null or city.houses+city.shops!=plan.lots().size() or city.lifts.size()!=2 or locals==null or locals.meditators.size()!=4 or locals.residents.size()!=city.shops+49 or locals.vendors.size()!=city.shops:
  printerr("CITY Main roster/structures missing");quit(1);return
 var pin:Dictionary=game.exploration_map._built.get("three_lantern_city",{})
 if pin.is_empty() or (pin["at"] as Vector3).distance_to(plan.ORIGIN)>.05:
  printerr("Missing physical city atlas anchor");quit(2);return
 for name_ in ["ThreeLanternCityFire","CheeksChickCampFire","BootsAndPantsHallFire"]:
  var fire=game.level.get_node_or_null(name_)
  if fire==null or fire.seat_pads.size()!=5:
   printerr("Unsafe checkpoint ",name_);quit(3);return
 if locals.awake or not locals.residents.all(func(n):return n.collision_layer==0 and not n.visible and not n.anim.active):
  printerr("City residents not dormant on start");quit(4);return
 for n in locals.residents:
  if n.find_children("*","Skeleton3D",true,false).is_empty():
   printerr("Missing rig ",n.char_name);quit(5);return
  initial[n]=n.global_position
 # The test still uses the complete actual Main and its native collision.
 # Suspend only far-away unrelated cast physics while doing this lengthy
 # city-local acceptance; the 60 actual local residents remain active.
 for n in game.folk.all:
  if not locals.residents.has(n) and n.global_position.distance_to(Vector3(45.,59.,-366.))>190.:
   n.process_mode=Node.PROCESS_MODE_DISABLED
 if "--forest-both" in OS.get_cmdline_user_args():
  var grove:=city.get_node("StifflesMonkForest") as Node3D
  var roots:Array=grove.get_meta("pine_root_records",[])
  if roots.size()<400:printerr("CITY Main forest root production records missing");quit(9);return
  for r in roots:
   for q:Vector3 in r.contacts:
    var pos:Vector3=r.root+r.basis*(q*r.scale)
    if pos.y-high.land_face_y(pos.x,pos.z)>.002:printerr("CITY Main forest floating root ",pos);quit(9);return
  print("CITY MAIN actual grounded production components ",roots.size())
 var pets:Array=[game.player(1).pet,game.player(2).pet]
 if not await compact_main_route(high,city,pets,plan):
  quit(6);return
 # The forest-only run stages on the previously verified high street and
 # deliberately bypasses the discovery radius at the lower city gate.
 # Full city mode must still discover its physical pin.
 var forest_only:bool="--forest-both" in OS.get_cmdline_user_args()
 if not locals.awake or movers.size()<37 or (not forest_only and not game.exploration_map._seen.has("three_lantern_city")):
  printerr("City residents or discovery failed ",movers.size()," ",locals.awake);quit(7);return
 print("CITY MAIN PASS " + ("forest route bypasses discovery gate, " if forest_only else "physical city pin discovered, ") + "preserved Cheeks/old turnout checkpoints, ",locals.residents.size()," real rigged residents ",locals.vendors.size()," vendor stations, ",movers.size()," walkers moved")
 for pet in pets:
  pet.frozen=true;pet.global_position=Vector3(2.,1.,3.)
 for i in 65:await process_frame
 if locals.awake or not locals.residents.all(func(n):return not n.visible and not n.anim.active):
  printerr("City far-away crowd did not unload");quit(8);return
 print("CITY MAIN PASS local activation, two real heroes, final forest both ways and east exit" if "--forest-both" in OS.get_cmdline_user_args() else "CITY MAIN PASS local activation, two real heroes, 2 lifts each both directions, all gates and high ward")
 game.queue_free();await process_frame;quit(0)
func walk_one(p:CharacterBody3D,goal:Vector2,index:int)->bool:
 var result:=await super.walk_one(p,goal,index)
 if not result:
  for j in p.get_slide_collision_count():
   var hit:=p.get_slide_collision(j)
   print("CITY ACTUAL CONTACT PATH ",hit.get_collider().get_path()," ",hit.get_normal())
 if is_instance_valid(locals):
  for n in locals.residents:
   if not locals.vendors.has(n) and not locals.meditators.has(n) and initial[n].distance_to(n.global_position)>.8:movers[n]=true
 return result

func compact_main_route(high:Node,city:Node,pets:Array,plan)->bool:
 var routes:Array=plan.routes()
 for k in 2:
  var p:CharacterBody3D=pets[k]
  var other:CharacterBody3D=pets[1-k]
  other.frozen=true;other.global_position=Vector3(95.,70.,-376.)
  p.frozen=false;p.global_position=Vector3(95.,52.24,-372.);p.velocity=Vector3.ZERO
  for i in 15:await physics_frame
  var side:=1. if k==0 else -1.
  if "--forest-both" in OS.get_cmdline_user_args() or ("--forest-recovery" in OS.get_cmdline_user_args() and k==0):
   # Prior assembled Main already verified Stiffles through the city and
   # the old fence gap; stage at that verified high street to recheck
   # the rerouted forest. In full city mode Larry starts at the original public road.
   p.global_position=Vector3(24.,high.land_face_y(24.,-400.)+.24,-400.)
   p.velocity=Vector3.ZERO
   for frame in 16:await physics_frame
  else:
   # Actual old highway gate, curving boulevard into city, populated market.
   if not await route_slice(p,routes[0],Vector2(95,-372),Vector2(76,-350),0.,-1):return false
   if not await goals(p,[Vector2(76,-342),Vector2(85,-335),Vector2(78,-328)]):return false
   # Both elevators independently ridden by each actual local hero; their
   # entire connection is a real continuous walk, not a respawn shortcut.
   if not await ride(p,city.lifts[0],0):return false
   if not await goals(p,[Vector2(54,-328),Vector2(45,-333),Vector2(35,-334),Vector2(33,-340)]):return false
   if not await ride(p,city.lifts[1],0):return false
   if not await walk_one(p,Vector2(9,-340),105):return false
   if not await ride(p,city.lifts[1],1):return false
   if not await goals(p,[Vector2(33,-340),Vector2(35,-334),Vector2(45,-333),Vector2(54,-328)]):return false
   if not await ride(p,city.lifts[0],1):return false
   if not await goals(p,[Vector2(78,-328),Vector2(85,-335),Vector2(109,-334),Vector2(116,-330)]):return false
   # Both different curb sides, all four contour streets and meaningful
   # intersections. Long relatively straight pieces use fewer checkpoints.
   if not await route_slice(p,routes[5],Vector2(116,-330),Vector2(101,-326),side,0):return false
   var block:Node3D=city.blocks[15]
   var outside:Vector3=block.to_global(block.front+Vector3(0,0,1.2))
   if not await walk_one(p,Vector2(outside.x,outside.z),114):return false
   if not await walk3(p,block.to_global(block.front),"actual main guild threshold"):return false
   if not await follow_local(p,block,block.upper_points,"actual main guild up"):return false
   if not await walk3(p,block.to_global(Vector3(0,block.LEVEL,block.d*.5+.30)),"actual main front gallery"):return false
   var reverse:PackedVector3Array=block.upper_points.duplicate();reverse.reverse()
   if not await follow_local(p,block,reverse,"actual main guild down"):return false
   if not await walk3(p,block.to_global(block.front),"actual main street threshold"):return false
   if not await walk_one(p,Vector2(outside.x,outside.z),115):return false
   if not await route_slice(p,routes[5],Vector2(101,-326),Vector2(-39,-330),side,0):return false
   if not await goals(p,[Vector2(-25,-331),Vector2(-24,-341),Vector2(-29,-350)]):return false
   if not await route_slice(p,routes[6],Vector2(-29,-350),Vector2(-14,-348),side,1):return false
   if not await route_slice(p,routes[11],Vector2(-14,-348),Vector2(-14,-372),0.,-1):return false
   if not await route_slice(p,routes[7],Vector2(-14,-372),Vector2(30,-378),side,2):return false
   # Real intersection to Cheeks' inherited road, reaching the north row.
   if not await goals(p,[Vector2(24,-386),Vector2(20,-392),Vector2(23,-398),Vector2(24,-400)]):return false
  if not await route_slice(p,routes[8],Vector2(24,-400),Vector2(-40,-400),side,3):return false
  if not await route_slice(p,routes[12],Vector2(-40,-400),Vector2(-53,-460),0.,-1):return false
  if not await walk_line(p,routes[17],false,0.):return false
  if not await walk_line(p,routes[17],true,0.):return false
  if not await route_slice(p,routes[12],Vector2(-53,-460),Vector2(-24,-430),0.,-1):return false
  if not await walk_line(p,routes[16],false,0.):return false
  if not await walk_line(p,routes[16],true,0.):return false
  if not await route_slice(p,routes[12],Vector2(-24,-430),Vector2(-13,-398),0.,-1):return false
  if not await walk_line(p,routes[12],true,0.):return false
  if not await route_slice(p,routes[8],Vector2(-40,-400),Vector2(117,-411),side,3):return false
  if not await route_slice(p,routes[10],Vector2(117,-411),Vector2(101,-326),0.,-1):return false
  if not await goals(p,[Vector2(109,-334),Vector2(121,-335),Vector2(129,-337),Vector2(138,-339),Vector2(145,-338)]):return false
  if "--forest-both" in OS.get_cmdline_user_args() or ("--forest-recovery" in OS.get_cmdline_user_args() and k==0):
   print("CITY ACTUAL FOREST RECOVERY PASS ",p.char_name," high street, rerouted forest and both spurs, east exit")
  else:
   print("CITY ACTUAL COMPACT PASS ",p.char_name," old highway/fork, both lifts both directions, all four sidewalks, alleys, park and forest, east exit")
 return true
func goals(p:CharacterBody3D,route:Array)->bool:
 for q in route:
  if not await walk_one(p,q,111):return false
 return true
func route_slice(p:CharacterBody3D,line:PackedVector3Array,begin:Vector2,end:Vector2,side:float,row:int)->bool:
 var a:=nearest_index(line,begin);var b:=nearest_index(line,end)
 var direction:=1 if b>=a else -1
 var ids:Array=range(a,b,direction*(5 if row<0 else 7))
 if ids.is_empty() or ids.back()!=b:ids.append(b)
 for i in ids:
  var offset:=0. if i==a or i==b else side
  var q:=sidewalk_point(line,i,offset,row)
  if not await walk_one(p,Vector2(q.x,q.z),i):return false
 return true
func nearest_index(line:PackedVector3Array,target:Vector2)->int:
 var result:=0;var best:=INF
 for i in line.size():
  var dist:=target.distance_squared_to(Vector2(line[i].x,line[i].z))
  if dist<best:result=i;best=dist
 return result
