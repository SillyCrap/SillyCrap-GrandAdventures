extends SceneTree
## Actual Main, two physical players, four arrivals and two new hillside access paths.
## Use a disposable XDG_DATA_HOME. No jump input; fixture only stages players at a departure dock.
var game:Node
var plans
var errors:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,label_:String)->bool:
 print("NETWORK ", "PASS " if ok else "FAIL ",label_)
 if not ok:errors+=1
 return ok
func spin(n:int)->void:
 for i in n: await physics_frame

func place(p:CharacterBody3D,at:Vector3)->void:
 p.global_position=at+Vector3.UP*.1
 p.velocity=Vector3.ZERO
 p.set("forced",{"move":Vector3.ZERO})

func walk_pair(pets:Array,targets:Array,caption:String)->bool:
 var best=[INF,INF]
 var last=[0,0]
 var done=[false,false]
 for k in 1800:
  await physics_frame
  for j in 2:
   if done[j]:continue
   var p:CharacterBody3D=pets[j]
   for boat in game.level.passenger_network.ferries:
    if not boat.fare_offer_id(p).is_empty():boat.accept_fare(p) # explicit fixture input
   var d:Vector2=targets[j]-Vector2(p.global_position.x,p.global_position.z)
   if d.length()<.25:
    p.set("forced",{"move":Vector3.ZERO})
    done[j]=true
    continue
   var stride:=clampf(d.length()*.59,.19,1.)
   var move:=d.normalized()*stride
   p.set("forced",{"move":Vector3(move.x,0,move.y)})
   if d.length()<best[j]-.02:
    best[j]=d.length()
    last[j]=k
   if k-last[j]>90:
    var contacts:Array[String]=[]
    for x in p.get_slide_collision_count():
     var body=p.get_slide_collision(x).get_collider()
     if body is Node:contacts.append(str(body.get_path()))
    return check(false,caption+" P%d stall at %s aim %s contacts %s"%[j+1,p.position,targets[j],contacts])
  if done[0] and done[1]:return check(true,caption)
 return check(false,caption+" timed out")

func offsets(at:Vector3,axis:Vector3,span:=.78)->Array:
 return [Vector2(at.x+axis.x*span,at.z+axis.z*span),Vector2(at.x-axis.x*span,at.z-axis.z*span)]

func trace_flight(boat:Node,level:Node)->bool:
 var space=level.get_world_3d().direct_space_state
 var failures:Array=[]
 for leg in 4:
  var from:Vector3=boat.stops[leg]
  var to:Vector3=boat.stops[(leg+1)%4]
  for i in range(6,95,2):
   var t=float(i)/100.
   var p:Vector3=boat.circuit_point(leg,t)
   # Near-berth fixed docks are intentional interfaces. Inspect the
   # moving envelope once clear of departure/approach platform.
   if p.distance_to(from)<35. or p.distance_to(to)<35.:continue
   # Conservative animated flyer footprint, from sampled skinned GLB.
   for off:Vector2 in [Vector2.ZERO,Vector2(15,0),Vector2(-15,0),Vector2(0,15),Vector2(0,-15),Vector2(11,11),Vector2(-11,11),Vector2(11,-11),Vector2(-11,-11)]:
    var a=p+Vector3(off.x,4.5,off.y)
    var b=a-Vector3.UP*29.
    var q=PhysicsRayQueryParameters3D.create(a,b,1)
    var hit=space.intersect_ray(q)
    if not hit.is_empty():
     var body=hit.collider
     if body is Node and boat.is_ancestor_of(body):continue
     failures.append([leg,t,p,body.name if body is Node else str(body)])
 return check(failures.is_empty(),"flight collision-envelope rays clear ("+str(failures.slice(0,5))+")")

func run()->void:
 plans=load("res://scripts/circuit_dock_landform.gd")
 game=load("res://scenes/main.tscn").instantiate()
 game.force_mobile_budget=true
 root.add_child(game);current_scene=game
 while game.pause==null or not game.is_processing():await process_frame
 game.start(1,0)
 for slot in [1,2]:root.get_node("Game").add_gold(36,slot)
 await spin(8)
 var level:Node=game.level
 var network=level.get("passenger_network")
 if not check(is_instance_valid(network) and network.ferries.size()==2 and network.ports.size()==2,"actual Main has four-stop two-dolphin network"):quit(1);return
 var boat=network.ferries[0]
 var second=network.ferries[1]
 # The scoped controller suite checks real periodic circulation. Keep the
 # second service idle only while exercising a deterministic full loop.
 second.set_physics_process(false)
 var pets:Array=[game.player(1).pet,game.player(2).pet]
 check(not network._can_board(pets[0],1,2),"first mine discovery remains required")
 game.exploration_map.restore(["mount_gloom"])
 check(network._can_board(pets[0],1,2),"Gloom leg opens after discovery")
 check(boat.stops.size()==4 and boat.lands.size()==4,"four physical saddle and landing pairs")
 # Detailed animated-hull clearance is tested by dolphin_scene_clearance_qa.
 # Wait for departure dock if startup paused differently on device.
 for i in 12000:
  if boat.at_stop==0 and boat.flying<0:break
  await physics_frame
 if not check(boat.at_stop==0 and boat.flying<0,"ferry comes to Cloud Dock"):quit(1);return
 var origin:Vector3=boat.dock_landing(0)
 var axis:=-Basis(Vector3.UP,network.yaws[0]).x
 place(pets[0],origin+axis*.78);place(pets[1],origin-axis*.78)
 await spin(15)
 for leg in 4:
  boat.cooldown=1000.
  var saddle:Vector3=boat.dock_saddle(leg)
  axis=-Basis(Vector3.UP,network.yaws[leg]).x
  # Both independently walk onto the saddle (not teleported to ride).
  if not await walk_pair(pets,offsets(saddle,axis,.65),"walk from dock %d aboard"%leg):
   quit(2);return
  for rider in pets:
   if not boat.fare_offer_id(rider).is_empty():boat.accept_fare(rider)
  boat.cooldown=.05
  for i in 8000:
   await physics_frame
   if boat.at_stop==(leg+1)%4 and boat.flying<0 and not pets[0].has_meta("dolphin_ride") and not pets[1].has_meta("dolphin_ride"):break
  var dest:Vector3=boat.dock_landing((leg+1)%4)
  await spin(30)
  dest=boat.dock_landing((leg+1)%4)
  if not check(boat.at_stop==(leg+1)%4 and boat.flying<0 and pets[0].global_position.distance_to(dest)<3.2 and pets[1].global_position.distance_to(dest)<3.2,
    "actual ride %d→%d arrived both distinct passengers"%[leg,(leg+1)%4]):
   print("ARRIVAL DEBUG stop=",boat.at_stop," flight=",boat.flying," target=",dest," P1 ",pets[0].position," P2 ",pets[1].position,
    " ride flags=",pets.map(func(p):return p.has_meta("dolphin_ride"))," floors=",pets.map(func(p):return p.is_on_floor())," last ride count=",boat.rides)
   quit(3);return
  if not check(pets[0].is_on_floor() and pets[1].is_on_floor() and pets[0].position.distance_to(pets[1].position)>.5,"both landed grounded and separate"):
   quit(3);return
  boat.cooldown=1000.
  if (leg+1)%4 in [1,3]:
   var which:=0 if (leg+1)%4==1 else 1
   var port:Node3D=network.ports[which]
   var end:Vector3=port.path_anchor()
   axis=-Basis(Vector3.UP,network.yaws[(leg+1)%4]).x
   if not await walk_pair(pets,offsets(end,axis,.68),"walk through real new harbor ramp"):
    quit(4);return
   var line:Array=plans.MID_TRAIL if which==0 else plans.BEAR_TRAIL
   var rev=line.duplicate()
   rev.reverse()
   for p:Vector3 in rev:
    var target_axis:=Vector3(0,0,-1) if which==0 else Vector3(1,0,0)
    if not await walk_pair(pets,offsets(p,target_axis,.63),"path to original mountain road "+str(which)):
     quit(4);return
   for p:Vector3 in line:
    var target_axis:=Vector3(0,0,-1) if which==0 else Vector3(1,0,0)
    if not await walk_pair(pets,offsets(p,target_axis,.63),"return along original mountain road "+str(which)):
     quit(4);return
   if not await walk_pair(pets,offsets(end,axis,.68),"return onto new harbor ramp"):
    quit(4);return
   if not await walk_pair(pets,offsets(dest,axis,.75),"return onto passenger apron"):
    quit(4);return
 print("PASSENGER NETWORK FINAL failures=",errors)
 game.queue_free()
 await process_frame
 quit(0 if errors==0 else 1)
