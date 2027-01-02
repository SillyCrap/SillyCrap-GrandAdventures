extends SceneTree
## Actual High Lake shuttles and Lantern City lift, with exact authored
## route/boarding geometry, Pet movement and Main's scoped roster entry.
var passed:=0
var failed:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
 passed+=int(ok);failed+=int(not ok);print("TRANSPORT NAV ","PASS " if ok else "FAIL ",label)
func frames(n:int):
 for i in n:await physics_frame
func pet_at(world:Node3D,where:Vector3):
 var p=load("res://scripts/pet.gd").new();p.setup("stiffles","p1_")
 p.position=where+Vector3.UP*.08;p.controlled=true;p.forced={"move":Vector3.ZERO};world.add_child(p);return p
func hop(p,where:Vector3,mounting:bool,cart:AnimatableBody3D)->bool:
 await physics_frame
 p.forced={"move":Vector3.ZERO,"jump":true,"hold":false}
 await physics_frame
 for tick in 140:
  var delta:Vector3=(where-p.global_position).slide(Vector3.UP)
  var vel:Vector3=p.velocity.slide(Vector3.UP)
  p.forced={"move":(delta*.85-vel*.075).limit_length(.82),"hold":false}
  if tick>16 and p.is_on_floor() and delta.length()<(.105 if mounting else .43) and (p.global_position.y<where.y+.87 if mounting else absf(p.global_position.y-where.y)<.42 and p.global_position.distance_to(cart.global_position)>1.72):
   p.forced={"move":Vector3.ZERO};await frames(2);return true
  await physics_frame
 p.forced={"move":Vector3.ZERO}
 return false
func arrive(cart,stop:int,trip:int)->bool:
 for i in 8000:
  await physics_frame
  if not cart.is_traveling and cart.current_stop==stop and cart.trips>=trip:return true
 return false
func cart_scope():
 var world:=Node3D.new();root.add_child(world)
 var rail=load("res://scripts/high_lake_rail_crossing.gd").new().build();world.add_child(rail)
 var cart=rail.shuttle
 var signs:=0
 for child in cart.get_children():
  if child is Label3D and child.text.contains("ORE CART") and child.text.contains("Hop in") and child.text.contains("Hop out"):signs+=1
 check(signs==2,"original both station signs explain boarding and exit")
 # An actual caller stands at the opposite platform while the empty
 # shuttle travels. Temporarily frozen callers must recover in place.
 var rider=pet_at(world,rail.boards[1])
 await frames(20)
 check(rider.is_on_floor() and cart.is_traveling and cart.queued_stops().has(1),"actual opposite station pad calls native cart")
 rider.frozen=true;await frames(10)
 check(not cart.queued_stops().has(1),"temporarily ineligible request is pruned")
 rider.frozen=false;await frames(12)
 check(cart.queued_stops().has(1),"eligible again on same sensed platform reissues pending request")
 check(await arrive(cart,1,1),"empty native cart reaches called platform")
 var board:bool=await hop(rider,cart._cart.global_position,true,cart._cart)
 check(board,"actual Pet hops aboard remote platform")
 if not board:world.queue_free();await process_frame;return
 check(await arrive(cart,0,2),"native passenger ride crosses actual High Lake rail")
 await frames(8)
 check(cart._locked_at_arrival and cart.has_rider(rider),"arriving actual rider arms unboarding latch")
 # Jump straight up inside the stopped cart, with zero horizontal intent:
 # not a dismount, and should not automatically turn around on landing.
 rider.forced={"move":Vector3.ZERO,"jump":true,"hold":false}
 await physics_frame
 rider.forced={"move":Vector3.ZERO,"hold":false}
 var airborne:=false
 var lost_lock:=false
 for i in 95:
  await physics_frame
  airborne=airborne or not rider.is_on_floor()
  lost_lock=lost_lock or not cart._locked_at_arrival
 check(airborne,"actual jump briefly leaves cart floor")
 check(not lost_lock and not cart.is_traveling and cart.current_stop==0,"jump in-place at arrival cannot auto-return until rider actually exits")
 if not cart.is_traveling and cart.current_stop==0:
  check(await hop(rider,rail.boards[0],false,cart._cart),"real rider hops out onto original platform")
  await frames(12)
  check(not cart._locked_at_arrival and not cart.has_rider(rider),"actual dismount releases arrival latch")
 world.queue_free();await process_frame
class CityTerrain extends Node:
 func land_face_y(x:float,z:float)->float:return load("res://scripts/world/city_land.gd").ground_y(x,z)
func walk(p,goal:Vector3)->bool:
 for i in 450:
  var off:Vector3=(goal-p.global_position).slide(Vector3.UP)
  if off.length()<.20 and absf(p.global_position.y-goal.y)<.42:
   p.forced={"move":Vector3.ZERO};return true
  p.forced={"move":off.limit_length(1.)};await physics_frame
 p.forced={"move":Vector3.ZERO};return false
func lift_scope():
 var game=load("res://tests/rosterall_actual_fixture_main.gd").new()
 root.add_child(game);current_scene=game
 var city:=CityTerrain.new();game.add_child(city)
 var plan=load("res://scripts/snow_city_plan.gd")
 var lift=load("res://scripts/snow_city_lift.gd").new().build(plan.LIFTS[0],plan.LIFT_EXITS[0],city)
 game.add_child(lift)
 var pl=game.player(1);var p=pl.pet
 p.global_position=Vector3(74.,49.08,-328.);p.velocity=Vector3.ZERO;p.reset_physics_interpolation()
 await frames(12)
 check(await walk(p,Vector3(69.,49.,-328.)),"real Pet walks from lower station onto actual city lift")
 await frames(8)
 check(p._on_ride_surface(p),"actual native moving platform contact identified")
 var original=p
 var menu=game.pause
 menu.by_slot=1
 menu.char_i=Characters.ALL.find(Characters.named("Carl"))
 menu._refresh_roster_status()
 check(menu.pick_button.disabled and menu.char_taken.text.contains("ride"),"actual P1 roster displays ride restriction before input")
 menu.by_slot=2;menu._refresh_roster_status()
 check(not menu.pick_button.disabled,"actual P2 roster remains available on ordinary ground")
 var result:bool=game.play_as(pl,"Carl")
 check(not result and pl.pet==original and pl.map_notice.text.contains("ride"),"actual Main rejects noncanonical roster change aboard lift with clear local reason")
 if result:
  game.queue_free();await process_frame;return
 # Current character identity remains selected; other player's real solid
 # floor does not inherit this transport lock.
 check(game.play_as(pl,"Stiffles"),"same character choice is a harmless no-op")
 var other=game.player(2);check(game.play_as(other,"Carl") and other.pet.char_name=="Carl","P2 on solid ground remains eligible while P1 rides")
 for i in 550:
  await physics_frame
  if lift.dock==1 and not lift.moving:break
 check(lift.dock==1 and absf(p.global_position.y-lift.deck.global_position.y)<.4,"native lift carries unchanged hero to upper dock")
 if lift.dock==1:
  check(await walk(p,Vector3(63.,54.,-328.)),"actual upper platform unboards hero")
  await frames(10)
  menu.by_slot=1;menu._refresh_roster_status()
  check(not menu.pick_button.disabled,"actual roster unlocks on landing")
  check(not p._on_ride_surface(p) and game.play_as(pl,"Belton") and pl.pet.char_name=="Belton","stationary landing restores roster changes")
 game.queue_free();await process_frame
func run():
 await cart_scope()
 await lift_scope()
 print("TRANSPORT NAV QA ",passed,"/",passed+failed)
 quit(int(failed>0))
