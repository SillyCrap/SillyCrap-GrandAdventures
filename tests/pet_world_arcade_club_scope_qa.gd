extends "res://tests/boots_pants_labyrinth_scope_qa.gd"
## Actual existing club, source mountain heightfield and native player bodies.
func run()->void:
 var w:=Node3D.new();root.add_child(w)
 var ground:=LocalMountain.new();w.add_child(ground);ground.build()
 var club=load("res://scripts/boots_pants_club.gd").install(w,ground)
 var cabinet=club.get_node_or_null("SillyPadPetWorldArcade")
 if not is_instance_valid(cabinet):quit(2);return
 for i in 3:await physics_frame
 var q=PhysicsRayQueryParameters3D.create(club.to_global(Vector3(31.,1.3,0.)),club.to_global(Vector3(31.,1.3,-2.1)),1)
 var h=root.world_3d.direct_space_state.intersect_ray(q)
 var good:bool=not h.is_empty() and h.collider==cabinet
 print("ACTUAL CABINET PHYSICAL FRONT ",good)
 var aisle=[Vector3(23.1,0,2.7),Vector3(27,0,2.7),Vector3(33.2,0,2.7),Vector3(33.2,0,6.3),Vector3(33.2,0,2.7),Vector3(31,0,2.7),Vector3(31,0,-.15)]
 for i in 2:
  var p=load("res://scripts/pet.gd").new()
  p.setup(load("res://scripts/characters.gd").of(i+1),"p%d_"%(i+1));p.controlled=true;p.forced={"move":Vector3.ZERO};w.add_child(p)
  p.global_position=club.to_global(aisle[0])+Vector3.UP*.12
  for f in 12:await physics_frame
  good=await walk(p,club,aisle,"actual arcade route hero %d"%(i+1)) and good
  print("ACTUAL CABINET REACH ",p.char_name," ",cabinet._near(p))
  good=cabinet._near(p) and good
  var reverse:Array=aisle.duplicate();reverse.reverse()
  good=await walk(p,club,reverse,"actual original aisle return hero %d"%(i+1)) and good
  p.queue_free();await process_frame
 print("ARCADE ACTUAL CLUB CLEARANCE ", "PASS" if good else "FAIL")
 w.queue_free();await process_frame;quit(int(not good))
