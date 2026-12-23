extends SceneTree
## Actual production route and courier functions in isolated native scenes;
## not a claim the current rebuilt Bog installs its old reed-bee nodes.
var failures:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,why:String)->void:
 if not ok:push_error(why);failures+=1
 else:print("PASS ",why)
func run()->void:
 var root_fixture:=Node3D.new();root.add_child(root_fixture)
 var makers=load("res://scripts/bog_reed_bees.gd")
 var heads:Array=[Transform3D(Basis.IDENTITY,Vector3(-159.5,2.,-90.5)),Transform3D(Basis.IDENTITY,Vector3(-178.,2.2,-113.))]
 makers.add_to(root_fixture,heads)
 var bog=root_fixture.get_node("BogReedBees")
 check(bog.flights.size()==2 and bog.find_children("*","CollisionObject3D",true,false).is_empty(),"actual production constructor retains two non-colliding routes")
 bog.set_process(false);bog._scan=20.
 for f in bog.flights:
  check(f.rig!=null and f.rig.legs.size()==6 and f.wing.size()==2,"real articulated route body")
  f.active=true;f.near=true;f.t=0.;f.rail.visible=true
  var before:Vector3=f.path.position
  bog._process(.35)
  check(f.path.position.distance_to(before)>.003 and not f.resting,"existing flight path advances independently")
  f.t=f.duration+.2;bog._process(.016)
  check(f.resting and f.path.global_position.distance_to(f.perch)<.005,"original genuine reed tip perch coordinate retained")
 # Bee-lantis production _process owns courier path; do not invoke its
 # world-building _ready in this lightweight fixture.
 var city=load("res://scripts/bee_latis_arrival.gd").new()
 for k in 4:
  var bee:=Node3D.new();root_fixture.add_child(bee)
  city.couriers.append(bee)
  bee.scale=Vector3.ONE*3.7
  city.wings.append(makers._bee(bee,k%2))
 city._process(.1)
 var at:Vector3=city.couriers[0].position
 var wing:float=city.wings[0][0].rotation.z
 city._process(.25)
 check(city.couriers[0].position.distance_to(at)>.1,"actual Bee-lantis courier flight path preserves motion")
 check(absf(city.wings[0][0].rotation.z-wing)>.01,"existing courier wing clock drives actual primary hinges")
 check(city.couriers.all(func(n):return n.get_child(0).automatic_flight),"courier hands/legs/antenna pose loop active independently")
 city.free();root_fixture.queue_free();await process_frame
 print("POLLINATOR PRODUCTION SCOPE ", "PASS" if failures==0 else "FAIL")
 quit(failures)
