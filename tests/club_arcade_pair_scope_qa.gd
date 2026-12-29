extends "res://tests/boots_pants_labyrinth_scope_qa.gd"
## Actual club geometry, both real original hero capsules, both cabinets.
func run()->void:
 var w:=Node3D.new();root.add_child(w)
 var ground:=LocalMountain.new();w.add_child(ground);ground.build()
 var club=load("res://scripts/boots_pants_club.gd").install(w,ground)
 var pet=club.get_node_or_null("SillyPadPetWorldArcade")
 var pin=club.get_node_or_null("StifflesLarryPinballArcade")
 var router=club.get_node_or_null("ClubArcadeCoordinator")
 if not is_instance_valid(pet) or not is_instance_valid(pin) or not is_instance_valid(router):quit(2);return
 for i in 3:await physics_frame
 var good:bool=router.cabinets.size()==2 and pet.field_script!=pin.field_script and is_instance_valid(pin.field_script)
 for cab in [pet,pin]:
  var x:float=cab.position.x
  var h=root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(club.to_global(Vector3(x,1.3,0.)),club.to_global(Vector3(x,1.3,-2.1)),1))
  var hit:bool=not h.is_empty() and h.collider==cab
  print("ACTUAL CABINET FRONT ",cab.name," ",hit);good=hit and good
 var aisle:Array=[Vector3(23.1,0,2.7),Vector3(27.,0,2.7),Vector3(33.2,0,2.7),Vector3(33.2,0,6.3),Vector3(33.2,0,2.7)]
 for i in 2:
  var p=load("res://scripts/pet.gd").new()
  p.setup(load("res://scripts/characters.gd").of(i+1),"p%d_"%(i+1));p.controlled=true;p.forced={"move":Vector3.ZERO};w.add_child(p)
  p.global_position=club.to_global(aisle[0])+Vector3.UP*.12
  for f in 12:await physics_frame
  good=await walk(p,club,aisle,"actual original public aisle hero %d"%(i+1)) and good
  for cab in [pet,pin]:
   var route:Array=[Vector3(cab.position.x,0,2.7),Vector3(cab.position.x,0,-.15)]
   good=await walk(p,club,route,"approach %s hero %d"%[cab.name,i+1]) and good
   print("ACTUAL CABINET REACH ",p.char_name," ",cab.name," ",cab._near(p));good=cab._near(p) and good
   route.reverse();good=await walk(p,club,route,"return %s hero %d"%[cab.name,i+1]) and good
  # Back to original aisle: no cabinet blocks approach or exit.
  good=await walk(p,club,[Vector3(27,0,2.7),Vector3(23.1,0,2.7)],"original aisle exit hero %d"%(i+1)) and good
  p.queue_free();await process_frame
 print("TWO ACTUAL CLUB CABINETS CLEARANCE ","PASS" if good else "FAIL")
 w.queue_free();await process_frame;quit(int(not good))
