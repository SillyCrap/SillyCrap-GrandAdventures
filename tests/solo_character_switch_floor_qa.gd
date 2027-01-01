extends Node
## Actual Main's play_as/_drive, authentic Pet body collision, native physics.
## Fixture floors isolated above the original world; no claim of route playtest.
var game
var p1
var checks:=0
var failures:=0
func _ready()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 checks+=1;failures+=int(not ok)
 print(("PASS " if ok else "FAIL ")+label)
func frames(n:int)->void:
 for i in n:await get_tree().physics_frame
func box(at:Vector3,size:Vector3)->StaticBody3D:
 var b:=StaticBody3D.new();var c:=CollisionShape3D.new();var s:=BoxShape3D.new()
 s.size=size;c.shape=s;b.add_child(c);b.position=at;game.add_child(b);return b
func swap_to(p:Pet)->void:
 # The real Main handles Y on _process, rather than the physics signal.
 await get_tree().process_frame
 await game._drive(p)
func put(p:Pet,at:Vector3)->void:
 p.global_position=at;p.velocity=Vector3.ZERO;p.reset_physics_interpolation()
 p.forced={"move":Vector3.ZERO}
func run()->void:
 game=load("res://tests/solo_switch_floor_fixture_main.gd").new()
 get_tree().root.add_child(game);get_tree().current_scene=game
 p1=game.player(1)
 var center:=Vector3(0,250,0)
 box(center-Vector3.UP*.5,Vector3(14,1,14))
 box(center+Vector3(20,-.5,0),Vector3(.94,1,10))
 put(game.stiffles,center+Vector3.UP*.15);put(game.larry,center+Vector3(3,.15,0))
 await frames(32)
 check(game.stiffles.is_on_floor() and game.larry.is_on_floor(),"authentic starting bodies on wide native deck")
 var goal:Vector3=game.stiffles.global_position
 await swap_to(game.larry)
 var highest_platform:=0.0
 for tick in 12:
  await get_tree().physics_frame
  highest_platform=maxf(highest_platform,game.larry.get_platform_velocity().length())
 print("first swap maximum platform velocity ",highest_platform)
 check(highest_platform<.05,"no spurious moving-platform velocity at swap")
 check(p1.pet==game.larry and game.larry.is_on_floor() and game.larry.global_position.distance_to(goal)<.12,"ordinary Y entry swaps to Larry at same supported point")
 check(game.stiffles.is_on_floor() and game.stiffles.global_position.distance_to(center+Vector3(3,0,0))<.12,"former body settles at old companion's point")
 # Two rapid swaps must not leave competing collision-exception timers.
 await swap_to(game.stiffles);await frames(5)
 await swap_to(game.larry);await frames(5)
 await swap_to(game.stiffles);await frames(8)
 check(p1.pet==game.stiffles and game.stiffles.is_on_floor(),"rapid forward/back Y handoffs hold same floor")
 game.larry.forced={"move":Vector3.ZERO}
 await frames(50)
 print("lease state S ",game.stiffles.global_position," ",game.stiffles._past," exceptions ",game.stiffles.get_collision_exceptions()," L ",game.larry.global_position," ",game.larry._past," exceptions ",game.larry.get_collision_exceptions())
 check(not game.stiffles.get_collision_exceptions().has(game.larry) and not game.larry.get_collision_exceptions().has(game.stiffles),"temporary mutual collision lease restores original collision")
 put(game.stiffles,center+Vector3(20,.15,0));put(game.larry,center+Vector3(3,.15,0))
 await frames(25)
 check(game.stiffles.is_on_floor(),"goat stands on 0.94m ledge")
 var edge:Vector3=game.stiffles.global_position
 await swap_to(game.larry)
 check(p1.pet==game.stiffles and game.stiffles.global_position.distance_to(edge)<.01,"wider Larry cannot displace goat onto unsafe ledge")
 if p1.pet!=game.stiffles:
  # Recover baseline fixture without touching production save/checkpoint.
  put(game.larry,center+Vector3.UP*.2);await frames(30);game._drive(game.stiffles);await frames(20)
 put(game.stiffles,center+Vector3(0,4.,0));await frames(2)
 await swap_to(game.larry)
 check(p1.pet==game.stiffles,"airborne swap is denied instead of teleporting bodies")
 if p1.pet!=game.stiffles:put(game.larry,center+Vector3.UP*.2);await frames(30);game._drive(game.stiffles);await frames(22)
 put(game.stiffles,center+Vector3.UP*.15);put(game.larry,center+Vector3(3,.15,0));await frames(30)
 game.larry.faint()
 await swap_to(game.larry)
 await frames(25)
 check(p1.pet==game.larry and not game.larry.fainted and game.larry.is_on_floor() and game.larry.global_position.distance_to(center)<.35,"fainted companion revives at actual same supported point, not +1m away")
 if p1.pet==game.larry:game._drive(game.stiffles);await frames(25)
 # A tilted solid floor remains swappable, with a wider body's support
 # height and exact XZ preserved. Actual static native terrain proxy.
 var slope:=box(center+Vector3(40,-.5,0),Vector3(12,1,12))
 slope.rotation.z=deg_to_rad(12.)
 put(game.stiffles,center+Vector3(40,1.,0));put(game.larry,center+Vector3(43,1.6,0));await frames(42)
 var slope_origin:Vector3=game.stiffles.global_position
 check(game.stiffles.is_on_floor() and game.larry.is_on_floor(),"both stand on actual tilted floor")
 await swap_to(game.larry);await frames(26)
 check(p1.pet==game.larry and game.larry.is_on_floor() and Vector2(game.larry.global_position.x-slope_origin.x,game.larry.global_position.z-slope_origin.z).length()<.15,"sloped floor supports wider Larry at original XZ")
 if p1.pet==game.larry:await swap_to(game.stiffles);await frames(22)
 # Both original bodies fit broad floor; only wider/taller Larry fails roof.
 var roof_floor:=box(center+Vector3(60,-.5,0),Vector3(10,1,10))
 box(center+Vector3(60,1.22,0),Vector3(3,.24,3))
 put(game.stiffles,center+Vector3(60,.05,0));put(game.larry,center+Vector3(64,.15,0));await frames(30)
 check(game.stiffles.is_on_floor(),"goat grounded beneath low fixed ceiling")
 await swap_to(game.larry)
 check(p1.pet==game.stiffles,"denied Larry's insufficient overhead clearance")
 # A tiny isolated ledge fits the receiving body but has no second legal
 # companion parking place. No teleport to an arbitrary other shelf.
 box(center+Vector3(80,-.5,0),Vector3(1.3,1,1.3))
 put(game.stiffles,center+Vector3(80,.10,0));put(game.larry,center+Vector3(64,.15,0));await frames(30)
 check(game.stiffles.is_on_floor(),"goat grounded on isolated small platform")
 await swap_to(game.larry)
 check(p1.pet==game.stiffles,"no unverified companion landing on the isolated platform")
 var p2=game._make_fixture_seat(game.larry,2)
 if p2!=null:
  put(p1.pet,center+Vector3.UP*.15);put(p2.pet,center+Vector3(5,.15,0));await frames(25)
  var owned=p2.pet;var before:Vector3=owned.global_position
  game._drive(game.larry)
  check(p2.pet==owned and owned.global_position.distance_to(before)<.01,"Y cannot steal separately assigned P2")
 else:check(false,"separate seat created")
 print("SOLO CHARACTER SWITCH FLOOR ",checks-failures,"/",checks)
 get_tree().quit(int(failures>0))
