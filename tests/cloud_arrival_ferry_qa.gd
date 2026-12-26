extends "res://tests/passenger_dolphin_network_qa.gd"
## Actual Main Bear → moving Cloud arrival, with four chosen landing phases.
## Initial scene positioning only, then actual boarding, flight and dismount.
func run()->void:
 game=load("res://scenes/main.tscn").instantiate()
 game.force_mobile_budget=true
 root.add_child(game);current_scene=game
 while game.pause==null or not game.is_processing():await process_frame
 game.start(1,0);root.get_node("Game").add_gold(24,1);root.get_node("Game").add_gold(24,2);await spin(12)
 var net=game.level.passenger_network
 var boat=net.ferries[0]
 net.ferries[1].set_physics_process(false)
 var cloud=net.island_harbor
 var pets:Array=[game.player(1).pet,game.player(2).pet]
 var trials:=[0.0,.25,.5,.75] if not OS.get_cmdline_user_args().has("--one") else [0.0]
 # Determine duration from production motion without changing the actual route.
 boat.at_stop=3;boat._begin_flight()
 var duration:float=boat._ride_duration
 print("CLOUD RETURN LEG duration=",duration)
 for phase:float in trials:
  # Start near required destination bob phase, accounting for flight and
  # the short actual walk from the Bear landing onto its dolphin saddle.
  cloud._bob_clock=fposmod(phase*24.0-duration-1.5,24.)
  cloud.set_bob_phase(cloud._bob_clock/24.)
  boat.at_stop=3;boat.flying=-1.;boat.cooldown=1000.
  boat.position=boat.dock_saddle(3)
  boat.rotation=Vector3(0,net.yaws[3],0)
  var origin:Vector3=boat.dock_landing(3)
  var axis:=-Basis(Vector3.UP,net.yaws[3]).x
  for j in 2:place(pets[j],origin+axis*(.78 if j==0 else -.78))
  await spin(12)
  if not await walk_pair(pets,offsets(boat.dock_saddle(3),axis,.65),"return ferry real boarding"):quit(2);return
  for rider in pets:
   if not boat.fare_offer_id(rider).is_empty():boat.accept_fare(rider)
  boat.cooldown=.05
  for i in 30:
   await physics_frame
   if boat.flying>=0.:break
  print("CLOUD RETURN BOARD riders=",boat.riders.size()," flying=",boat.flying," pose=",boat.position," P1=",pets[0].position," P2=",pets[1].position)
  for i in 8000:
   await physics_frame
   if boat.at_stop==0 and boat.flying<0. and not pets[0].has_meta("dolphin_ride") and not pets[1].has_meta("dolphin_ride"):break
  print("CLOUD RETURN AT phase ",phase," actual=",cloud._bob_clock/24.," boat stop=",boat.at_stop," flight=",boat.flying," landing=",boat.dock_landing(0),
   " p1=",pets[0].position," p2=",pets[1].position," flags ",pets.map(func(p):return p.has_meta("dolphin_ride")))
  await spin(30)
  var target:Vector3=boat.dock_landing(0)
  print("CLOUD RETURN AFTER settle landing=",target," p1=",pets[0].position," p2=",pets[1].position," floor flags=",pets.map(func(p):return p.is_on_floor()))
  if not check(boat.at_stop==0 and boat.flying<0. and pets[0].position.distance_to(target)<3.2 and pets[1].position.distance_to(target)<3.2 and pets[0].is_on_floor() and pets[1].is_on_floor(),"actual moving Cloud arrival"):quit(3);return
 print("CLOUD RETURN ARRIVAL VERIFIED")
 game.queue_free();await process_frame;quit()
