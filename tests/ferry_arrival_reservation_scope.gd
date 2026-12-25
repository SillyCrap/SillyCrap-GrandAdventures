extends SceneTree
## QA-only real circuit controller + exact provider builders. Actual
## Bear/Cloud deck destinations, no full authored route or Main.
const RES=preload("res://scripts/world/ferry_arrival_reservation.gd")
class Host extends Node3D:
 var pets:Array=[]
 var narrator=null
 func all_pets()->Array:return pets
var good:=0
var bad:=0
var world:=Host.new()
var providers:={}
var seat_map:={}
var states:={0:"full",3:"full"}
var pinned:=false
var pin_count:=0
var release_count:=0
var handoff_allowed:=false
var handoff_rows:=0
var replacements:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
 good+=int(ok);bad+=int(not ok);print("FERRY RES ","PASS " if ok else "FAIL ",label)
func spin(n:=4):
 for i in n:await physics_frame
func ready(s:String,_at:Vector3)->String:return states.get(int(s),"unknown")
func seat_for(p:Node)->int:return seat_map.get(p.get_instance_id(),0)
func pin(phase:String,_f:Node,from:int,to:int,rows:Array)->bool:
 if from!=3 or to!=0:return false
 if phase=="hold":
  if rows.size()!=4:return false
  pinned=true;pin_count+=1;return true
 if phase=="replace":
  if not pinned or rows.size()!=4:return false
  replacements+=1;return true
 if phase=="handoff":
  if not handoff_allowed:return false
  handoff_rows=rows.size();return pinned and handoff_rows==2
 if phase=="release":
  pinned=false;release_count+=1;return true
 return false
func provider(stop:int,seat:int,at:Vector3)->Dictionary:
 if not providers.has(stop):return {}
 var p:Dictionary=providers[stop]
 return {"seat":seat,"stratum":str(stop),"frame":p.frame,"bodies":[p.body],"local_root":p.frame.to_local(at),"resident":ready}
func run():
 root.add_child(world)
 var SKY=load("res://scripts/world/sky_harbour.gd")
 var PLAN=load("res://scripts/circuit_dock_landform.gd")
 var PORT=load("res://scripts/circuit_passenger_port.gd")
 var FERRY=load("res://scripts/props/dolphin_ferry.gd")
 var high=load("res://scripts/high_mountain.gd").new()
 var prep=load("res://scripts/land/high_prepared_generation.gd")
 var draft=ResourceLoader.load("user://high-prepared-audit.prepared-draft.res","",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
 check(prep.verify_draft(draft),"actual prepared high source identity")
 if bad:quit(2);return
 high.rock=draft;high.fine=draft.h;high.fine_x=roundi((high.X0-draft.from.x)/draft.step);high.fine_z=roundi((high.Z0-draft.from.y)/draft.step)
 var bear:Node3D=PORT.new().build(high,PLAN.BEAR_SADDLE,PLAN.BEAR_LAND,PLAN.BEAR_YAW,&"bear_east",high.land_face_y(65,-948.8));world.add_child(bear)
 var harbour=SKY.new().build(null,false);world.add_child(harbour);harbour.set_physics_process(false)
 providers[0]={"frame":harbour.island,"body":harbour.place.made.PassengersGangway.get_node("Body")}
 providers[3]={"frame":bear,"body":bear.get_node("WalkablePort")}
 var saddles=PackedVector3Array([harbour.active_saddle(),PLAN.MID_SADDLE,Vector3(-157,225,-911.45),PLAN.BEAR_SADDLE])
 var lands=PackedVector3Array([harbour.arrival(),PLAN.MID_LAND,Vector3(-157,225,-905.45),PLAN.BEAR_LAND])
 var boat=FERRY.new().build_circuit(world,saddles,lands,{"berth_yaws":[PI,PLAN.MID_YAW,PI,PLAN.BEAR_YAW],"berth_offset":func(i):return harbour.bob_offset() if i==0 else Vector3.ZERO,"dwell":1000.,"start_stop":3,"cruise_speed":36.,"arc_heights":[145.,200.,185.,175.],"mid_offsets":[Vector3(-70,0,0),Vector3(70,0,-35),Vector3(0,0,-70),Vector3(182,0,0)],"air_leads":[220.,215.,230.,215.],"can_board":func(_p,_a,_b):return true})
 world.add_child(boat);boat.set_physics_process(false)
 var guard:=RES.new(provider,seat_for,pin)
 check(boat.set_travel_guard(guard.handle),"explicit QA guard installed only while docked")
 for i in 2:
  var p=load("res://scripts/pet.gd").new();p.setup(load("res://scripts/characters.gd").of(i+1),"p%d_"%(i+1));p.controlled=true;p.forced={"move":Vector3.ZERO};p.position=PLAN.BEAR_SADDLE+Vector3((i*2-1)*.7,.4,0);world.add_child(p);world.pets.append(p);seat_map[p.get_instance_id()]=i+1
 await spin(30)
 check(world.pets.all(func(p):return p.is_on_floor()),"two actual Pet heroes grounded on saddle before boarding")
 states[0]="pending";boat.cooldown=0.;boat._wait_at_dock(.016)
 check(boat.flying<0. and pinned and boat.riders.is_empty() and not world.pets[0].frozen and not world.pets[1].frozen,"pending original destination defers boarding atomically while retaining lease")
 # Simulate all riders stepping off before a pending departure. Original
 # empty vessel timetable proceeds and its abandoned request is released.
 var saved:Array=world.pets.duplicate();world.pets.clear();boat._wait_at_dock(.016)
 check(not pinned and guard.leases.is_empty() and boat.flying==0.,"abandoned waiting group releases both pins; empty ferry still departs")
 world.pets=saved;boat.flying=-1.;boat.cooldown=0.
 boat._wait_at_dock(.016)
 check(pinned and pin_count==2,"new pending group has exactly one new lease")
 boat._wait_at_dock(.016)
 check(pin_count==2 and pinned,"repeated pending retry does not reacquire lease")
 var waiting_pet:Node=world.pets[1]
 seat_map[waiting_pet.get_instance_id()]=3;boat._wait_at_dock(.016)
 check(replacements==1 and pinned and boat.flying<0.,"changed waiting seat requires explicit atomic lease replacement")
 seat_map[waiting_pet.get_instance_id()]=2
 states[0]="full";boat._wait_at_dock(.016)
 print("FERRY RES reserve result ",guard.last)
 check(boat.flying==0. and pinned and boat.riders.size()==2 and world.pets.all(func(p):return p.frozen),"both actual seats board with origin and destination provider lease")
 if bad:quit(2);return
 # Drive the real arrival controller through its final physics tick. This
 # doesn't replay full flight sweep; no fabricated landing geometry.
 harbour.set_bob_phase(.25);await spin()
 var p2:Node=world.pets[1]
 seat_map[p2.get_instance_id()]=3
 boat.flying=.999;boat._physics_process(.1)
 check(boat.flying==1. and boat.at_stop==3 and pinned and boat.riders.size()==2 and world.pets.all(func(p):return p.frozen),"stale seat identity retains both valid rider ownerships")
 seat_map[p2.get_instance_id()]=2
 states[0]="pending";boat._physics_process(.016)
 check(boat.flying==1. and pinned and world.pets.all(func(p):return p.frozen),"provider pending at arrival cannot partly release")
 states[0]="full";harbour.set_bob_phase(.75);await spin()
 # Exact rider2 landing offsets from the actual ferry's own stored seats.
 var t:Dictionary=guard._targets(boat,0,boat.riders)
 var at:Vector3=t.rows[1].frame.to_global(t.rows[1].local_root)
 var obstacle:=StaticBody3D.new();var c:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(.5,.5,.5);c.shape=box;obstacle.add_child(c);world.add_child(obstacle);obstacle.position=at+Vector3.UP*.75
 await spin();boat._physics_process(.016)
 check(boat.flying==1. and pinned and boat.riders.size()==2 and world.pets.all(func(p):return p.frozen),"one obstructed landing keeps both aboard")
 obstacle.queue_free();await spin()
 boat._physics_process(.016)
 check(boat.flying==1. and pinned and world.pets.all(func(p):return p.frozen),"actual floor ready but no walking-owner handoff still holds both")
 handoff_allowed=true
 boat._physics_process(.016)
 print("FERRY RES release result ",guard.last)
 check(boat.flying<0. and boat.at_stop==0 and not pinned and boat.riders.is_empty() and world.pets.all(func(p):return not p.frozen and not p.has_meta("dolphin_ride")),"both release together only after fresh correct-bob physical revalidation")
 await spin(30)
 check(world.pets.all(func(p):return p.is_on_floor() and p.position.distance_to(boat.dock_landing(0))<2.5),"actual Stiffles and Larry remain grounded on original moving Cloud arrival")
 check(pin_count==release_count and guard.leases.is_empty() and handoff_rows==2 and replacements==2,"all explicit provider leases retired")
 print("FERRY RES scope ",good,"/",good+bad)
 boat.set_travel_guard(Callable());guard=null
 providers.clear();world.pets.clear();seat_map.clear()
 high.rock=null;draft=null;high.free()
 world.queue_free();await process_frame;await spin();quit(int(bad>0))
