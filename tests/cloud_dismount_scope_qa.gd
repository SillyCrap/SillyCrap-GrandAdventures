extends SceneTree
## Native moving Cloud dismount: actual Pets and the same production Bear-to-Cloud ferry curve.
## Recreate both riders each trial so the last grounded platform is always the Bear saddle.
class PortWorld extends Node3D:
 var pets: Array=[]
 var narrator=null
 # Explicit fare consent from the isolated test seat, not production auto-pay.
 func ferry_offer(boat,pet):return boat.accept_fare(pet)
 func ferry_close_offer(_boat,_pet):pass
 func all_pets()->Array:return pets
func _initialize()->void:run.call_deferred()
func run()->void:
 var w:=PortWorld.new();root.add_child(w)
 var h=load("res://scripts/world/sky_harbour.gd").new().build(null, false);w.add_child(h)
 var p=load("res://scripts/circuit_dock_landform.gd")
 var saddles=PackedVector3Array([h.active_saddle(),p.MID_SADDLE,Vector3(-157,225,-911.45),p.BEAR_SADDLE])
 var lands=PackedVector3Array([h.arrival(),p.MID_LAND,Vector3(-157,225,-905.45),p.BEAR_LAND])
 var yaws=PackedFloat32Array([PI,p.MID_YAW,PI,p.BEAR_YAW])
 var dock:=StaticBody3D.new();dock.position=p.BEAR_LAND-Vector3.UP*.3;w.add_child(dock)
 var s:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(9,.6,7.6);s.shape=box;dock.add_child(s)
 var f=load("res://scripts/props/dolphin_ferry.gd").new().build_circuit(w,saddles,lands,{"berth_yaws":yaws,"berth_offset":func(i):return h.bob_offset() if i==0 else Vector3.ZERO,"dwell":1000.,"start_stop":3,"cruise_speed":36.,"arc_heights":[145.,200.,185.,175.],"mid_offsets":[Vector3(-70,0,0),Vector3(70,0,-35),Vector3(0,0,-70),Vector3(182,0,0)],"air_leads":[220.,215.,230.,215.]});w.add_child(f)
 root.get_node("Game").restore_wallets({"1":{"gold":24},"2":{"gold":24}})
 var failures:=0
 for phase in [0.,.25,.5,.75]:
  var pets:Array=[]
  f.at_stop=3;f.flying=-1.;f.cooldown=1000.;f.position=f.dock_saddle(3);f.rotation=Vector3(0,yaws[3],0)
  for i in 2:
   var a=load("res://scripts/pet.gd").new()
   a.setup(load("res://scripts/characters.gd").of(i+1),"p%d_"%(i+1))
   a.controlled=true;a.forced={"move":Vector3.ZERO}
   a.position=p.BEAR_SADDLE+Vector3((i*2-1)*.7,.4,0)
   w.add_child(a);pets.append(a);w.pets.append(a)
  for i in 30:await physics_frame
  for a in pets:
   if not a.is_on_floor():failures+=1
  f._begin_flight();var duration:float=f._ride_duration;f.flying=-1.
  h._bob_clock=fposmod(phase*24.-duration,24.);h.set_bob_phase(h._bob_clock/24.)
  for actor in pets:f._offer_player(actor)
  f._take_off(pets)
  if f.riders.size()!=2:failures+=1
  for i in ceili(duration*60.)+4:
   await physics_frame
   if f.flying<0.:break
  if f.at_stop!=0 or f.flying>=0.:failures+=1
  print("ISOLATED LAND phase ",phase," floor=",pets.map(func(a):return a.is_on_floor())," actual ",pets.map(func(a):return a.position)," expected ",f.dock_landing(0))
  for a in pets:
   if a.has_meta("dolphin_ride") or a.frozen or a.position.distance_to(f.dock_landing(0))>2.5:failures+=1
  for i in 30:
   await physics_frame
   if i in [0,1,2,4,8,11,20,29]:
    print("FRAME ",i+1," delta=",pets.map(func(a):return a.position-f.dock_landing(0))," floors=",pets.map(func(a):return a.is_on_floor())," platform=",pets.map(func(a):return a.get_platform_velocity()))
  for a in pets:
   if not a.is_on_floor() or a.position.distance_to(f.dock_landing(0))>2.5:failures+=1
   w.pets.erase(a);a.queue_free()
  await process_frame
 print("CLOUD DISMOUNT SCOPE faults=",failures)
 w.queue_free();await process_frame;quit(0 if failures==0 else 1)
