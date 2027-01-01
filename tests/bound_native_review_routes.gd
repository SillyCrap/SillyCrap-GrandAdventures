extends RefCounted
## Actual native route observations for a real source review Main. All
## movement/custody below uses original actors, physical owner requests,
## native collision and original transport. No compiled authority.
var main:Node3D
var host:Node
var tree:SceneTree
func run(world:Node3D)->Dictionary:
 if OS.has_feature("template") or not is_instance_valid(world):return {}
 main=world;host=main.world_stream_host;tree=main.get_tree()
 if not is_instance_valid(host) or host.verified_package!=null or not host.admitted or host.review_context==null or not host.review_context.review_allowed() or main.players.is_empty():return {}
 var labels:Array[String]=[]
 if not await _portals():return {"ok":false,"blocker":"three native building portals","routes":labels}
 labels.append("actual_lantern_jade_bog_named_portals_native")
 if not await _cave():return {"ok":false,"blocker":"actual original cave corridor","routes":labels}
 labels.append("actual_queen_cave_mouth_to_deep_corridor")
 if not await _west():return {"ok":false,"blocker":"actual original West Pass physical walk","routes":labels}
 labels.append("actual_west_native_out_and_back")
 if not await _cart():return {"ok":false,"blocker":"actual original Mine Line1 native ride","routes":labels}
 labels.append("actual_mine_line1_native_ride")
 if main.players.size()>=2:
  if not await _ferry():return {"ok":false,"blocker":"actual two-rider native ferry","routes":labels}
  labels.append("actual_bear_cloud_two_rider_departure_staged")
 return {"ok":true,"routes":labels}

func _wait(probe:Callable,frames:int)->bool:
 for i in frames:
  if probe.call():return true
  await tree.physics_frame
 return probe.call()

func _respawn(fire:Node3D,slot:int)->bool:
 if not is_instance_valid(fire) or fire.seat_pads.size()!=5:return false
 var g=tree.root.get_node("Game");var pet:CharacterBody3D=main.player(slot).pet
 g.set_checkpoint(fire.checkpoint_position(),slot);var at:Vector3=g.checkpoint_spawn_for(slot)
 pet.forced={"move":Vector3.ZERO};pet.respawn()
 return await _wait(func():return pet.is_on_floor() and pet.global_position.distance_to(at)<2.,600)

func _walk(p:CharacterBody3D,dest:Vector3,accept_fares:=false)->bool:
 var best:=INF;var stalled:=0;var around:=0;var prior:Vector3=p.global_position
 for frame in 500:
  if accept_fares:
   # Genuine UI fare offer can block reaching the saddle. Preserve the
   # earlier native transport fixture's explicit fare input on approach.
   for boat in main.level.passenger_network.ferries:
    if not boat.fare_offer_id(p).is_empty():boat.accept_fare(p)
  var delta:Vector3=(dest-p.global_position).slide(Vector3.UP)
  if delta.length()<.50 and absf(p.global_position.y-dest.y)<1.15:p.forced={"move":Vector3.ZERO};return true
  for j in p.get_slide_collision_count():
   var body=p.get_slide_collision(j).get_collider()
   if is_instance_valid(body) and body.is_in_group("folk"):around=35;break
  around-=1
  p.forced={"move":delta.normalized().rotated(Vector3.UP,1.15 if around>0 else 0.)}
  await tree.physics_frame
  if p.fainted or p.death_active or p.has_meta("passing") or p.global_position.distance_to(prior)>2.2:p.forced={"move":Vector3.ZERO};return false
  prior=p.global_position
  if delta.length()<best-.025:best=delta.length();stalled=0
  else:stalled+=1
  if stalled>175:break
 p.forced={"move":Vector3.ZERO};return false

func _portals()->bool:
 var pet:CharacterBody3D=main.player(1).pet;var regions:Dictionary={}
 for owner in host.building_owners:
  var region:=String(owner.get_parent().name)
  if regions.has(region):continue
  var sockets:Dictionary=owner.get_meta("sockets",{})
  if not sockets.get("door") is Vector3 or not sockets.get("inside") is Vector3:continue
  if not host.request_actual_portal(pet,owner,"door",owner.to_global(sockets.door)):
   if not await _wait(func():return owner.resident(),180):return false
  if not owner.resident() or owner.fallback_used() or owner.admissions()!=1:return false
  var body:StaticBody3D=owner.body()
  if not is_instance_valid(body) or PhysicsServer3D.body_get_space(body.get_rid())!=owner.get_world_3d().space or PhysicsServer3D.body_get_shape_count(body.get_rid())!=owner._expected_shapes:return false
  var at:Vector3=owner.to_global(sockets.inside)
  var hit:Dictionary=owner.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP,at-Vector3.UP,1))
  if hit.get("collider")!=body:return false
  regions[region]=true
 return regions.size()==3

func _cave()->bool:
 if host.cave_owners.size()!=1:return false
 var cave:Node3D=host.cave_owners[0]
 var fire:Node3D=main.level.find_child("BeeCaveMouthFire",true,false)
 var deep:Node3D=main.level.find_child("BeeCaveDryFloorFire",true,false)
 if not is_instance_valid(deep) or not await _respawn(fire,1):return false
 var original:=deep.get_instance_id();var pet:CharacterBody3D=main.player(1).pet
 var route:Array=load("res://scripts/bee_cave_passage.gd").ROUTE
 var near:=0;var best:=INF
 for i in route.size():
  var d:float=route[i].distance_to(pet.global_position)
  if d<best:best=d;near=i
 for i in range(near,route.size()):
  if not await _walk(pet,route[i]):return false
 if not await _wait(func():return cave.state==cave.State.READY,180):return false
 return cave._near_loads==(0 if host.build_profile.lite else 1) and deep.get_instance_id()==original and deep.seat_pads.size()==5

func _west()->bool:
 var fire:Node3D=main.level.find_child("WestPassTurnoutFire",true,false)
 if not await _respawn(fire,1):return false
 var pet:CharacterBody3D=main.player(1).pet;var points:Array[Vector3]=[]
 var trail:Array=main.level.valley.public_trail()
 for i in range(trail.size()-1):
  var a:Vector3=trail[i];var b:Vector3=trail[i+1]
  var n:=ceili(Vector2(a.x,a.y).distance_to(Vector2(b.x,b.y))/2.)
  for j in n:
   var q:=a.lerp(b,float(j)/n);points.append(Vector3(q.x,q.z,q.y))
 var last:Vector3=trail[-1];points.append(Vector3(last.x,last.z,last.y))
 var start:=0;var best:=INF
 for i in points.size():
  var d:float=pet.global_position.distance_to(points[i])
  if d<best:best=d;start=i
 for i in range(start,points.size()):
  if not await _walk_supported(pet,points[i]):return false
 for i in range(points.size()-2,-1,-1):
  if not await _walk_supported(pet,points[i]):return false
 return main.exploration_map.to_save().has("west_pass")

func _walk_supported(pet:CharacterBody3D,at:Vector3)->bool:
 if not await _wait(func():return host.sweep(at+Vector3.UP*.12,at+Vector3.UP*.12,.55,1.7,pet),240):return false
 var space=main.level.get_world_3d().direct_space_state
 var exclude:Array[RID]=[]
 for pl in main.players:exclude.append(pl.pet.get_rid())
 for i in 12:
  var hit:Dictionary=space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*3.,at-Vector3.UP*4.,1,exclude))
  if hit.is_empty():return false
  if hit.collider is StaticBody3D:return await _walk(pet,hit.position)
  exclude.append(hit.collider.get_rid())
 return false

func _cart()->bool:
 var mine:Node3D=main.level.mine
 if not is_instance_valid(mine) or mine.line_hub.shuttles.size()!=9:return false
 var cart=mine.line_hub.shuttles[0]
 if not await _wait(func():return not cart.is_traveling and cart.current_stop==0,1200):return false
 var pet:CharacterBody3D=main.player(1).pet;var destination:Vector3=cart._cart.global_position+Vector3.UP*.81
 if not await _wait(func():return host.sweep(destination,destination,.55,1.7,pet),240):return false
 var cheats=load("res://scripts/dev_cheats.gd").new();cheats.main=main;main.add_child(cheats)
 cheats._move(main.player(1),destination,Vector3.FORWARD);pet.forced={"move":Vector3.ZERO}
 var start_trips:int=cart.trips;var carried:=false
 for frame in 3000:
  await tree.physics_frame
  if pet.fainted or pet.death_active:break
  if cart.has_rider(pet):carried=true
  if carried and cart.trips>start_trips and not cart.is_traveling:break
 var ok:bool=carried and cart.trips>start_trips and cart.current_stop==1 and pet.is_on_floor() and pet.global_position.distance_to(cart._cart.global_position)<2.1
 cheats.queue_free()
 return ok

func run_transport(world:Node3D)->Dictionary:
 if OS.has_feature("template") or not is_instance_valid(world):return {}
 main=world;host=main.world_stream_host;tree=main.get_tree()
 if not is_instance_valid(host) or host.verified_package!=null or not host.admitted or host.review_context==null or not host.review_context.review_allowed() or main.players.size()<2:return {}
 var ok:=await _ferry()
 return {"ok":ok,"routes":["actual_bear_cloud_two_rider_departure_staged"] if ok else []}
func _ferry()->bool:
 var g=tree.root.get_node("Game");var network=main.level.passenger_network
 if not is_instance_valid(network) or network.ferries.size()<2:print("NATIVE FERRY no actual network");return false
 var boat=network.ferries[0];network.ferries[1].set_physics_process(false)
 boat.set_physics_process(false);boat.at_stop=3;boat.flying=-1.;boat.cooldown=1000.;boat.position=boat.dock_saddle(3);boat.rotation=Vector3(0,network.yaws[3],0)
 var axis:Vector3=-Basis(Vector3.UP,network.yaws[3]).x;var rows:Array=[];var pets:Array=[]
 for i in 2:
  g.add_gold(6,i+1);pets.append(main.player(i+1).pet)
  rows.append(network._stream_destination(3,i+1,boat.dock_landing(3)+axis*(.78 if i==0 else -.78)+Vector3.UP*.6))
 var destination=load("res://scripts/world/physical_destination_scope.gd")
 var space=main.level.get_world_3d().direct_space_state
 if not await _wait(func():return destination.check_all(rows,space).allowed,180):print("NATIVE FERRY genuine departure pad refused ",destination.check_all(rows,space));return false
 print("NATIVE FERRY actual original native departure pads ready")
 # Explicit verified departure staging for this transport fixture only.
 # Original actors physically board and the genuine ferry carries both.
 for i in 2:
  pets[i].global_position=rows[i].frame.to_global(rows[i].local_root);pets[i].velocity=Vector3.ZERO;pets[i].forced={"move":Vector3.ZERO}
 boat.set_physics_process(true)
 for i in 30:await tree.physics_frame
 for i in 2:
  if not await _walk(pets[i],boat.dock_saddle(3)+axis*(.65 if i==0 else -.65),true):print("NATIVE FERRY actual board approach blocked seat ",i+1," at ",pets[i].global_position," target ",boat.dock_saddle(3)," offer ",boat.fare_offer_id(pets[i])," guard ",network._stream_guard.last);return false
  print("NATIVE FERRY actual rider approach complete seat ",i+1)
 for rider in pets:
  if not boat.fare_offer_id(rider).is_empty():boat.accept_fare(rider)
 boat.cooldown=.05
 if not await _wait(func():return boat.flying>=0.,240):print("NATIVE FERRY departure refused riders ",boat.riders.size()," guard ",network._stream_guard.last);return false
 if boat.riders.size()!=2 or not pets.all(func(p):return p.frozen) or network._stream_guard.leases.is_empty():print("NATIVE FERRY boarding custody refused riders ",boat.riders.size()," frozen ",pets.map(func(p):return p.frozen)," guard ",network._stream_guard.last);return false
 print("NATIVE FERRY actual two-rider custody and native destination lease")
 if not await _wait(func():return boat.at_stop==0 and boat.flying<0. and not pets[0].has_meta("dolphin_ride") and not pets[1].has_meta("dolphin_ride"),8000):print("NATIVE FERRY original arrival refused stop ",boat.at_stop," flying ",boat.flying," guard ",network._stream_guard.last);return false
 for i in 30:await tree.physics_frame
 network.ferries[1].set_physics_process(true)
 var target:Vector3=boat.dock_landing(0)
 var ok:bool=network._stream_guard.leases.is_empty() and pets.all(func(p):return p.is_on_floor() and p.global_position.distance_to(target)<3.2) and pets[0].global_position.distance_to(pets[1].global_position)>.5
 print("NATIVE FERRY actual final arrival ",ok," target ",target," actual actors ",pets.map(func(p):return p.global_position)," guard ",network._stream_guard.last)
 return ok
