extends SceneTree
## One real assembled Main, real Stiffles/Larry (two local seats). Start from a
## disposable save and stage only at authored route beginnings. Travel by actual
## movement input, not teleport from island/landing to saddle. Real automatic
## service, no interact button. Optional --hold-cloud changes *only* the initial
## ferry dwell for deterministic troubleshooting, not geometry/boarding input.
## Native headless checks do not constitute rendered arrest or controller proof.
var game:Node
var errs:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,what:String)->bool:
 print("LIVE ","PASS " if ok else "FAIL ",what)
 if not ok:errs+=1
 return ok
func spin(n:int)->void:
 for i in n:await physics_frame
func stage(p,at:Vector3)->void:
 p.revive(at+Vector3.UP*.08)
 p.frozen=false;p.velocity=Vector3.ZERO;p.set("forced",{"move":Vector3.ZERO})
func slide_log(p,label:String,goal:Vector2)->void:
 var contacts:Array[String]=[]
 for j in p.get_slide_collision_count():
  var col=p.get_slide_collision(j)
  var obj=col.get_collider()
  contacts.append(str(obj.get_path() if obj is Node else obj)+" n="+str(col.get_normal())+" at="+str(col.get_position()))
 print("STALL ",label," goal=",goal," at=",p.global_position," grounded=",p.is_on_floor()," velocity=",p.velocity," controlled=",p.controlled," frozen=",p.frozen," puppet=",p.puppet," metas=",p.get_meta_list()," contacts=",contacts)
func walk(p:CharacterBody3D,dest:Vector2,label:String)->bool:
 var best:=INF;var when:=0
 for i in 1900:
  await physics_frame
  var d:=dest-Vector2(p.global_position.x,p.global_position.z)
  if d.length()<.22:
   p.set("forced",{"move":Vector3.ZERO})
   print("WALK ",label," ",dest," y=",snappedf(p.global_position.y,.01))
   return true
  var aim:=d.normalized()*clampf(d.length()*.52,.22,.92)
  p.set("forced",{"move":Vector3(aim.x,0,aim.y)})
  if d.length()<best-.02:best=d.length();when=i
  if i-when>100:
   slide_log(p,label,dest);p.set("forced",{"move":Vector3.ZERO});return false
 slide_log(p,label,dest);p.set("forced",{"move":Vector3.ZERO});return false
func walk_pair(pets:Array,targets:Array,label:String)->bool:
 var best:=[INF,INF];var last:=[0,0];var done:=[false,false]
 for i in 600:
  await physics_frame
  for j in 2:
   if done[j]:continue
   var p:CharacterBody3D=pets[j]
   for boat in game.level.passenger_network.ferries:
    if not boat.fare_offer_id(p).is_empty():boat.accept_fare(p) # explicit fixture input
   var d:Vector2=targets[j]-Vector2(p.global_position.x,p.global_position.z)
   if d.length()<.22:
    p.set("forced",{"move":Vector3.ZERO});done[j]=true;continue
   if p.has_meta("dolphin_ride"):slide_log(p,label+" left during boarding",targets[j]);return false
   var aim:=d.normalized()*clampf(d.length()*.59,.19,1.)
   p.set("forced",{"move":Vector3(aim.x,0,aim.y)})
   if d.length()<best[j]-.02:best[j]=d.length();last[j]=i
   if i-last[j]>100:slide_log(p,label+" P"+str(j+1),targets[j]);return false
  if done[0] and done[1]:return true
 return false
func lane_targets(at:Vector3,axis:Vector3,spread:=.78)->Array:
 return [Vector2(at.x+axis.x*spread,at.z+axis.z*spread),Vector2(at.x-axis.x*spread,at.z-axis.z*spread)]
func cloud_signal(h)->Node:
 var target:Vector3=h.active_saddle()+h.bob_offset()
 for n in get_nodes_in_group("berth_signal"):
  if is_instance_valid(n) and h.is_ancestor_of(n):
   var at:Vector3=(n.get_parent() as Node3D).global_transform*n.saddle
   if at.distance_to(target)<.15:return n
 return null
func passenger_ready(net)->Node:
 for ferry in net.ferries:
  if ferry.at_stop==0 and ferry.flying<0. and ferry.goes_in()>4.0 and ferry.boards(ferry.dock_saddle(0)):
   return ferry
 return null
func check_real_saddle(boat,pets:Array)->bool:
 var space:PhysicsDirectSpaceState3D=boat.get_world_3d().direct_space_state
 var exclude:Array[RID]=[]
 for p in pets:exclude.append(p.get_rid())
 for p in pets:
  var at:Vector3=p.global_position
  var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*.5,at-Vector3.UP*1.3,1,exclude))
  if not check(p.is_on_floor() and absf(at.y-boat.dock_saddle(0).y)<.55 and not hit.is_empty() and hit.collider==boat.get_node("Saddle"),"P"+str(pets.find(p)+1)+" grounded on exact live passenger saddle: "+str(hit.get("collider"))):return false
 return true
func cloud_test(pets:Array)->bool:
 var net=game.level.passenger_network
 if not check(is_instance_valid(net) and net.ferries.size()==2 and net.ports.size()==2,"real four-stop two-ferry Main network"):return false
 var h=net.island_harbor
 if not check(is_instance_valid(h) and h.bridges.size()==2,"actual rebuilt moving harbor with two bridges"):return false
 var freight:=0
 for dolphin in get_nodes_in_group("dolphin"):
  if String(dolphin.name).begins_with("CargoDolphin"):
   freight+=1
   check(not net.ferries.has(dolphin) and not dolphin.is_physics_processing() and not dolphin.boards(dolphin.global_position),"cargo "+String(dolphin.name)+" deliberately nonpassenger")
 if not check(freight>=3,"mainland freight plus both island cargo actors exist"):return false
 var labels:Array=[]
 for n in get_nodes_in_group("ferry_wayfinding"):
  if is_instance_valid(n):labels.append(String(n.get_meta("heading","")))
 if not check("FREIGHT ONLY" in labels and "CARGO WHARF" in labels and "PASSENGER FERRY" in labels and "BOARD HERE" in labels,"actual cargo/passenger wayfinding registered"):return false
 var signal_post=cloud_signal(h)
 if not check(is_instance_valid(signal_post),"real green/red signal_post targets moving passenger saddle"):return false
 var space:PhysicsDirectSpaceState3D=game.level.get_world_3d().direct_space_state
 for v:Vector2 in [Vector2(34.,-90.),Vector2(34.,-55.),Vector2(10.,-77.),Vector2(50.,-77.)]:
  var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(154.,v.x,v.y),Vector3(171.,v.x,v.y)))
  if not check(not hit.is_empty() and hit.collider is Node and hit.collider.is_in_group("invisible_traversal_wall"),"east wall retained outside bridge corridor "+str(v)):return false
 var held:Node=null
 var hold_mode:bool=OS.get_cmdline_user_args().has("--hold-cloud")
 if hold_mode:
  held=passenger_ready(net)
  if is_instance_valid(held):
   held.cooldown=1000.
   print("DIAGNOSTIC MODE: holding only initial Cloud berth during long pedestrian test")
  else:
   print("No initial Cloud service ready; natural timetable remains")
 # Both heroes stage on the actual mainland; no movement along the route is
 # teleported. Source route reproduces cloud_island_access_qa authored corridors.
 var mainland:=Vector3(145.8,33.333,-72.18)
 stage(pets[0],mainland);stage(pets[1],Vector3(143.5,33.39,-72.3))
 await spin(10)
 var approach:PackedVector3Array=h.bridges[1]
 var crossing:PackedVector3Array=h.bridges[0]
 var points:=PackedVector3Array([Vector3(146.65,33.333,-72.13)])
 for i in range(0,approach.size(),2):points.append(approach[i])
 points.append(approach[-1])
 points.append_array(PackedVector3Array([Vector3(188.,34.6,-59.6),Vector3(206.,34.6,-57.8),Vector3(223.,34.6,-55.2)]))
 for i in range(0,crossing.size(),2):points.append(crossing[i])
 points.append(crossing[-1])
 points.append_array(PackedVector3Array([Vector3(285.,37.3,-58.4),Vector3(296.6,37.3,-61.4)]))
 for z in [-63.,-68.,-74.,-80.,-87.,-93.,-99.]:points.append(Vector3(297.,37.31,z))
 var axis:=-Basis(Vector3.UP,net.yaws[0]).x
 var ends:=lane_targets(h.arrival(),axis,.8)
 for j in 2:
  for p in points:
   if not await walk(pets[j],Vector2(p.x,p.z),"P%d mainland→bridge→bridge→pier"%(j+1)):return check(false,"full real pedestrian cloud route P"+str(j+1))
  if not await walk(pets[j],ends[j],"P%d passenger gangway arrival"%(j+1)):return check(false,"passenger arrival platform P"+str(j+1))
  await spin(10)
  if not check(pets[j].is_on_floor() and absf(pets[j].global_position.y-(h.arrival().y+h.bob_offset().y))<.4,"real moving landing P"+str(j+1)):return false
  # The first player remains on the moving dock while the second walks;
  # do not freeze/move their physics body or skip platform following.
 await spin(20)
 if not check(pets.all(func(p):return p.is_on_floor() and absf(p.global_position.y-(h.arrival().y+h.bob_offset().y))<.4),"both riders physically remain on moving landing"):return false
 var boat:Node=null
 for i in 12500:
  boat=passenger_ready(net)
  if is_instance_valid(boat) and signal_post.open:break
  await physics_frame
 if not check(is_instance_valid(boat) and signal_post.open and boat.at_stop==0 and boat.flying<0.,"actual automatic passenger service arrived; green signal_post "+str(signal_post.open)):return false
 if not check(boat.body!=null and boat.anim!=null and boat.anim.has_animation("fly") and boat.anim.is_playing(),"actual skinned animated dolphin model native playback"):return false
 # In held diagnostic mode restore ordinary authored dwell now. Natural mode
 # never touches the service timetable at all.
 if hold_mode and boat==held and boat.goes_in()>net.DWELL:boat.cooldown=net.DWELL
 var targets:=lane_targets(boat.dock_saddle(0),axis,.65)
 print("BOARD_READY timer=",boat.goes_in()," bob=",h.bob_offset()," landing=",boat.dock_landing(0)," saddle=",boat.dock_saddle(0))
 if not await walk_pair(pets,targets,"actual boarding, no jump/interact"):return check(false,"walking onto real moving saddle")
 if not check_real_saddle(boat,pets):return false
 if not check(not pets[0].has_meta("dolphin_ride") and not pets[1].has_meta("dolphin_ride"),"both stand on saddle before automatic service"):return false
 var rides_before:int=boat.rides
 for i in 720:
  await physics_frame
  for rider in pets:
   if not boat.fare_offer_id(rider).is_empty():boat.accept_fare(rider)
  if boat.flying>=0.:break
 if not check(boat.flying>=0. and boat.rides==rides_before+1 and boat.riders.size()==2 and pets.all(func(p):return p.has_meta("dolphin_ride") and p.frozen),"automatic departure accepted both genuine riders"):return false
 var from:Vector3=boat.global_position
 var max_step:=0.
 for i in 8200:
  await physics_frame
  max_step=maxf(max_step,from.distance_to(boat.global_position));from=boat.global_position
  if boat.at_stop==1 and boat.flying<0. and pets.all(func(p):return not p.has_meta("dolphin_ride")):break
 var landing:Vector3=boat.dock_landing(1)
 await spin(30)
 var ok:bool=boat.at_stop==1 and boat.flying<0. and pets[0].global_position.distance_to(landing)<3.2 and pets[1].global_position.distance_to(landing)<3.2 and pets.all(func(p):return p.is_on_floor() and not p.frozen and not p.has_meta("dolphin_ride")) and pets[0].global_position.distance_to(pets[1].global_position)>.5
 print("CLOUD ARRIVAL target=",landing," P1=",pets[0].position," P2=",pets[1].position," largest physics step=",max_step)
 return check(ok,"actual Cloud→West Switchback passenger trip; distinct grounded released seats")
## Geometry-only probe for a future visible arrest entry/return. No gameplay
## movement or money change. Uses actual player collider and physics mask.
## A clean collision path is NOT proof of visual non-clipping on wagon art.
func probe_arrest_arc(service,p,label:String)->void:
 var collider=p.get("col") as CollisionShape3D
 if not is_instance_valid(collider):
  print("ARREST ARC UNAVAILABLE ",label,": actual player collision shape absent")
  return
 var from:Vector3=p.global_position
 var to:Vector3=service._seat()
 var sideways:=Vector3(to.z-from.z,0.,-(to.x-from.x)).normalized()
 var space:PhysicsDirectSpaceState3D=p.get_world_3d().direct_space_state
 var candidates:=[Vector2(0.,1.2),Vector2(0.,2.0),Vector2(1.5,1.4),Vector2(-1.5,1.4),Vector2(2.6,1.7),Vector2(-2.6,1.7)]
 var safe:Array=[]
 for candidate:Vector2 in candidates:
  var control:=from.lerp(to,.5)+sideways*candidate.x+Vector3.UP*candidate.y
  var positions:=PackedVector3Array()
  for i in 25:
   var t:=float(i)/24.
   positions.append(from*(1.-t)*(1.-t)+control*2.*t*(1.-t)+to*t*t)
  var problem:=""
  for direction in 2:
   var points:=positions.duplicate()
   if direction==1:points.reverse()
   for i in points.size():
    var origin:=points[i]+Vector3.UP*.035
    var q:=PhysicsShapeQueryParameters3D.new()
    q.shape=collider.shape;q.collision_mask=p.collision_mask;q.exclude=[p.get_rid()];q.margin=.002
    q.transform=Transform3D(p.global_basis,origin)*collider.transform
    var hits:=space.intersect_shape(q,2)
    if not hits.is_empty():
     var hit=hits[0].collider
     problem="overlap "+str(hit.get_path() if hit is Node else hit)+" sample="+str(i)+" dir="+str(direction)
     break
    if i<points.size()-1:
     q.motion=points[i+1]-points[i]
     var sweep:=space.cast_motion(q)
     if sweep.size()==2 and sweep[0]<.999:
      problem="swept obstacle fraction="+str(sweep[0])+" sample="+str(i)+" dir="+str(direction)
      break
   if not problem.is_empty():break
  if problem.is_empty():safe.append(candidate)
  else:print("ARREST ARC BLOCKED ",label," offset/lift ",candidate," ",problem)
 print("ARREST ARC NATIVE ",label," control side/lift clear candidates=",safe," source=",from," actual=",to," collision-only; no visual approval")
func order(service,p,other,slot:int,label:String)->bool:
 var g=root.get_node("Game")
 var before:int=g.gold_for(slot);var others:int=g.gold_for(3-slot)
 var paid:int=service.paid_count;var released:int=service.release_count
 var origin:Vector3=p.global_position
 if OS.get_cmdline_user_args().has("--probe-custody-arc"):probe_arrest_arc(service,p,label)
 p.set("forced",{"move":Vector3.ZERO,"interact":true})
 var began:=false
 for i in 12:
  await physics_frame
  if service.paid_count>paid:began=true;break
 p.set("forced",{"move":Vector3.ZERO})
 if not check(began and p.frozen and p.has_meta(service.META) and not other.frozen and g.gold_for(slot)==before-1 and g.gold_for(3-slot)==others,label+" real input charged exact independent purse, owns custody"):return false
 var entered:=Engine.get_physics_frames()
 var sample:=[]
 var duration:float=service.HOLD if is_instance_valid(service.ridge_lane) else service.Toss.TOTAL
 var expected:=roundi(duration*Engine.physics_ticks_per_second)
 var hold:=roundi(service.HOLD*Engine.physics_ticks_per_second)
 var seated:=0
 for i in expected+12:
  await physics_frame
  if p.has_meta(service.META) and p.global_position.distance_to(service._seat())<.001:seated+=1
  if i in [0,29,59,89,118,180,204] and p.has_meta(service.META):
   sample.append([i,p.global_position,service._seat(),p.get("cur_anim"),service.dialogue.text])
  if service.release_count>released:break
 var ticks:=Engine.get_physics_frames()-entered
 var clear:bool=not p.frozen and not p.has_meta(service.META) and not other.frozen and service.release_count==released+1 and p.global_position.distance_to(origin)<.35 and absi(ticks-expected)<=2 and absi(seated-hold)<=2
 print("ARREST OBSERVED ",label," seated_frames=",seated," total_frames=",ticks," release_origin=",origin," final=",p.global_position," live pose/caption samples=",sample)
 if not check(clear,label+" 2-second real hold, returned safely, other seat unchanged"):return false
 await spin(12)
 return check(p.is_on_floor(),label+" real grounded release")
func police_test(pets:Array)->bool:
 var station=game.level.get_node_or_null("TwoSpoonsIceCream")
 var ridge=game.level.high.get_node_or_null("SnowyRidgeOutpost")
 if not check(is_instance_valid(station) and is_instance_valid(ridge),"both live police station actors exist"):return false
 var local=station.get_node_or_null("LocalHoneyCounterService")
 var lane=ridge.get_node_or_null("RidgeSnowPatrolLoop")
 var service=ridge.get_node_or_null("RidgeHoneyCounterService")
 var street=ridge.get_node_or_null("CrookedMainStreet")
 if not check(is_instance_valid(local) and is_instance_valid(lane) and is_instance_valid(service) and is_instance_valid(street),"both paid counters wired to actual stations"):return false
 var g=root.get_node("Game");g.gold=3;g.add_gold(3,2)
 var bog_route:=PackedVector3Array()
 for xz:Vector2 in [Vector2(-147.7,-35),Vector2(-152,-41.5),Vector2(-154.1,-41.85),Vector2(-156.5,-41.54),Vector2(-158.15,-41.30),Vector2(-159.03,-41.03)]:
  bog_route.append(Vector3(xz.x,station.terrain.ground_y(xz.x,xz.y),xz.y))
 for j in 2:
  var pet=pets[j];var other=pets[1-j]
  stage(other,Vector3(-138,-31,-25));stage(pet,bog_route[0]);await spin(12)
  for goal in bog_route:
   if not await walk(pet,Vector2(goal.x,goal.z),"P%d Bog path"%(j+1)):return check(false,"walk actual Bog counter")
  if not await order(local,pet,other,j+1,"Bog P%d"%(j+1)):return false
 var high=game.level.high
 var road:=Vector3(-139.94,high.land_face_y(-139.94,-528.91),-528.91)
 var route:=PackedVector3Array([road,street.road[0],street.road[1]])
 route.append_array(lane.approach)
 for j in 2:
  var pet=pets[j];var other=pets[1-j]
  stage(other,Vector3(0,.3,5));stage(pet,road+Vector3.UP*.06);await spin(10)
  for goal in route:
   if not await walk(pet,Vector2(goal.x,goal.z),"P%d Ridge patrol court"%(j+1)):return check(false,"walk actual Ridge counter")
  for i in 2400:
   if lane.active and not lane.running and lane.wait>3.:break
   await physics_frame
  if not check(lane.active and not lane.running and lane.wait>3.,"actual patrol wagon parked with safe transaction dwell"):return false
  if not await order(service,pet,other,j+1,"Ridge P%d"%(j+1)):return false
 return check(local.paid_count==2 and local.release_count==2 and service.paid_count==2 and service.release_count==2 and g.gold_for(1)==1 and g.gold_for(2)==1,"both actual stations, each seat purchased two independent orders")
func run()->void:
 var boot_start:=Time.get_ticks_msec()
 game=load("res://scenes/main.tscn").instantiate()
 game.force_mobile_budget=true
 root.add_child(game);current_scene=game
 while game.pause==null or not game.is_processing():await process_frame
 print("MAIN READY wall seconds ",(Time.get_ticks_msec()-boot_start)/1000.)
 game.start(1,0)
 for slot in [1,2]:root.get_node("Game").add_gold(36,slot)
 await spin(15)
 if not check(game.is_playing() and game.players.size()==2,"two local actual heroes playing"):quit(1);return
 var pets:Array=[game.player(1).pet,game.player(2).pet]
 var cloud_ok:=true
 if not OS.get_cmdline_user_args().has("--custody-only"):
  cloud_ok=await cloud_test(pets)
 var arrest_ok:=true
 if not OS.get_cmdline_user_args().has("--skip-custody"):
  arrest_ok=await police_test(pets)
 print("REAL MAIN FINAL cloud=",cloud_ok," custody=",arrest_ok," failures=",errs," wall_seconds=",(Time.get_ticks_msec()-boot_start)/1000.)
 game.queue_free();await process_frame
 quit(0 if cloud_ok and arrest_ok and errs==0 else 1)

