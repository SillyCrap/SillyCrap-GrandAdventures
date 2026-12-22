extends "res://tests/passenger_dolphin_network_qa.gd"
## First actual Main acceptance: both new terminal approaches from real
## mountain roads, boardable apron surfaces, and hidden-home screening.
func run()->void:
 plans=load("res://scripts/circuit_dock_landform.gd")
 game=load("res://scenes/main.tscn").instantiate()
 game.force_mobile_budget=true
 root.add_child(game);current_scene=game
 while game.pause==null or not game.is_processing():await process_frame
 game.start(1,0)
 await spin(10)
 var level:Node=game.level
 var network=level.get("passenger_network")
 if not check(is_instance_valid(network) and network.ports.size()==2,"assembled new two harbor approaches"):quit(1);return
 for f in network.ferries:f.set_physics_process(false)
 var pets:Array=[game.player(1).pet,game.player(2).pet]
 for which in ([1] if "--bear" in OS.get_cmdline_user_args() else [0,1]):
  var line:Array=plans.MID_TRAIL if which==0 else plans.BEAR_TRAIL
  var start:Vector3=line[0]
  var axis:=Vector3(0,0,1) if which==0 else Vector3(1,0,0)
  for j in 2:
   var at=start+axis*(.63 if j==0 else -.63)
   at.y=level.high.land_face_y(at.x,at.z)
   place(pets[j],at)
  await spin(15)
  for p:Vector3 in line:
   if not await walk_pair(pets,offsets(p,axis,.63),"existing road toward dock "+str(which)):
    quit(2);return
  var port:Node3D=network.ports[which]
  var end:Vector3=port.path_anchor()
  var sail_axis=Basis(Vector3.UP,network.yaws[1 if which==0 else 3]).x
  # Keep each player in the same walking lane through the tie-in.
  if sail_axis.dot(axis)<0.:sail_axis=-sail_axis
  if not await walk_pair(pets,offsets(end,sail_axis,.68),"mountain path to port ramp"):
   quit(2);return
  var land:Vector3=port.landing_point()
  if not await walk_pair(pets,offsets(land,sail_axis,.78),"port ramp into actual landing apron"):
   quit(2);return
  if not check(pets[0].is_on_floor() and pets[1].is_on_floor(),"both riders grounded on landing"):
   quit(2);return
  if which==1:
   var from=land+Vector3.UP*1.8
   var home=Vector3(137,178,-899)
   var q:=PhysicsRayQueryParameters3D.create(from,home,1)
   var h=level.get_world_3d().direct_space_state.intersect_ray(q)
   check(not h.is_empty() and h.position.distance_to(home)>4.0,"hidden home sightline screened from new east berth")
  if not await walk_pair(pets,offsets(end,sail_axis,.68),"landing apron back to mountain ramp"):
   quit(2);return
  var rev=line.duplicate()
  rev.reverse()
  for p:Vector3 in rev:
   if not await walk_pair(pets,offsets(p,axis,.63),"dock "+str(which)+" return to mountain road"):
    quit(2);return
 print("CIRCUIT DOCK ACCESS FINAL failures=",errors)
 game.queue_free()
 await process_frame
 quit(0 if errors==0 else 1)
