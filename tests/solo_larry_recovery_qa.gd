extends Node3D
## Scoped physics fixture: actual Stiffles and Larry imported Pets, real static shapes,
## one local seat with the same owner contract as Main. No map or saved adventure.
class Seat:
 var pet:Pet
 var remote:=false
 var leaving:=false
var players:Array=[]
var guest:=false
var net:Node
var s:Pet
var l:Pet
var checks:=0
var failures:=0
func player(slot:int):
 return players[slot-1] if slot>0 and slot<=players.size() else null
func _ready()->void:
 run.call_deferred()
func check(ok:bool,label:String)->void:
 checks+=1
 if ok:print("LARRY FOLLOW PASS ",label)
 else:failures+=1;printerr("LARRY FOLLOW FAIL ",label)
func frames(n:int)->void:
 for i in n:await get_tree().physics_frame
func box(at:Vector3,size:Vector3)->StaticBody3D:
 var b:=StaticBody3D.new();var c:=CollisionShape3D.new();var x:=BoxShape3D.new();x.size=size;c.shape=x;b.add_child(c);b.position=at;add_child(b);return b
func spawn(label:String,at:Vector3,owned:bool)->Pet:
 var p:=Pet.new()
 p.setup(Characters.named(label),"p1_")
 p.position=at;p.controlled=owned
 if owned:p.forced={"move":Vector3.ZERO}
 add_child(p);return p
func place(p:Pet,at:Vector3)->void:
 p.global_position=at;p.velocity=Vector3.ZERO;p.reset_physics_interpolation()
func run()->void:
 box(Vector3(0,-.5,0),Vector3(80,1,80))
 s=spawn("Stiffles",Vector3(0,.15,0),true)
 l=spawn("Larry",Vector3(0,.15,4),false)
 var seat:=Seat.new();seat.pet=s;players.append(seat);l.friend=s;s.friend=l
 await frames(30)
 check(s.is_on_floor() and l.is_on_floor() and l._can_penguin_rescue(),"actual imported grounded solo pair")
 s.forced={"move":Vector3.FORWARD*.6};await frames(95);s.forced={"move":Vector3.ZERO};await frames(70)
 check(l.global_position.z<1.0 and l.catch_ups==0,"ordinary walking follows without a rescue")
 # A nearby but unreachable companion must not sit in the 5.25–8m dead band.
 var wall:=box(Vector3(0,5,0),Vector3(40,10,1.0))
 place(s,Vector3(0,.2,-4.3));place(l,Vector3(0,.2,2.3))
 l.crumbs.clear();l.stuck_t=0;l._solo_progress_at=Vector3.INF;l._solo_far_for=0
 await frames(35)
 var before:=l.catch_ups
 await frames(720)
 check(l.global_position.z<-.8 and l.catch_ups==before+1,"hard-stalled short-gap Larry safely rejoins opposite wall")
 check(s.global_position.z< -4.0,"leader stays at original side")
 wall.queue_free();await frames(5)
 # The private/dungeon/rail leader must never offer ordinary follow crumbs.
 l.set_physics_process(false);s.set_physics_process(false)
 place(s,Vector3(0,.2,-12));place(l,Vector3(0,.2,4))
 for key in ["dungeon_visual_lease","dev_encounter_practice","jade_incline_ride","jade_cart_ride","niu_mirror_review"]:
  s.set_meta(key,true);l.crumbs=[{"at":Vector3(1,0,2),"jump":false}];l.stuck_t=7;l._solo_far_for=6
  var out:=l._follow()
  check(out.move==Vector3.ZERO and l.crumbs.is_empty() and l.stuck_t==0.0 and not l._can_penguin_rescue(),"no recovery or stale crumbs during "+key)
  s.remove_meta(key)
 # Real rescue flight: a player claims Larry after Main has placed him.
 place(s,Vector3(0,.2,0));place(l,Vector3(15,.2,0))
 l.set_physics_process(true);s.set_physics_process(true)
 await frames(30)
 l.set_physics_process(false);s.set_physics_process(false)
 check(l._launch_penguins(Vector3(5,.2,0)),"three actual penguins launch with native clearance")
 if is_instance_valid(l._penguin_recovery):
  var ride=l._penguin_recovery
  for i in 110:l._ride_penguins(1.0/60.0)
  check(ride.carrying,"real rescue in airborne carry")
  # Main's character swap assigns a controlled body at the leader position.
  var claimed:=Vector3(0,.25,-1);place(l,claimed);l.controlled=true;seat.pet=l;s.controlled=false;l.friend=s
  l._ride_penguins(1.0/60.0)
  check(l.global_position.distance_to(claimed)<.001 and not is_instance_valid(l._penguin_recovery),"claim never rolls human-controlled body back to old origin")
 await frames(3)
 # Restore ordinary solo ownership and verify a completed valid landing
 # remains useful even when Stiffles has run far past the original target.
 seat.pet=s;s.controlled=true;l.controlled=false;l.friend=s
 place(s,Vector3(0,.2,0));place(l,Vector3(15,.2,0))
 l.set_physics_process(true);s.set_physics_process(true)
 await frames(25)
 l.set_physics_process(false);s.set_physics_process(false)
 check(l._launch_penguins(Vector3(5,.2,0)),"new authentic rescue after prior claim")
 if is_instance_valid(l._penguin_recovery):
  var ride=l._penguin_recovery
  place(s,Vector3(-20,.2,0))
  for i in 540:
   l._ride_penguins(1.0/60.0)
   if ride.leaving:break
  check(ride.leaving and l.global_position.distance_to(Vector3(5,.2,0))<.4,"moving leader does not roll back a valid landing")
  for i in 65:l._ride_penguins(1.0/60.0)
 await frames(3)
 check(not l._clear_recovery_spot(Vector3(100,0,100)).is_finite(),"unsupported abyss never qualifies as recovery floor")
 var second:=Seat.new();second.pet=l;players.append(second)
 check(not l._can_penguin_rescue(),"second player disables solo-only penguin rescue")
 players.pop_back();seat.remote=true
 check(not l._can_penguin_rescue(),"remote seat cannot authorize solo recovery")
 print("SOLO LARRY QA ",checks-failures,"/",checks)
 get_tree().quit(1 if failures else 0)
