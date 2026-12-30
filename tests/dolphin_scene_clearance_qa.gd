extends SceneTree
## Check production world shape against sampled animated dolphin outline.
## The earlier wide bounding-box trace is a warning, not proof of mesh impact.
func _initialize()->void:run.call_deferred()
func run()->void:
 var game=load("res://scenes/main.tscn").instantiate()
 game.force_mobile_budget=true
 root.add_child(game);current_scene=game
 while game.pause==null or not game.is_processing():await process_frame
 game.start(1,0)
 for i in 8:await physics_frame
 var level:Node=game.level
 var network=level.passenger_network
 if not is_instance_valid(network) or network.ferries.size()!=2:
  push_error("The passenger network failed to build");quit(2);return
 network.island_harbor.set_physics_process(false)
 network.island_harbor.set_bob_phase(0.)
 var boat=network.ferries[0]
 var excludes:Array[RID]=[]
 for b in network.ferries:
  b.set_physics_process(false)
  for child in b.get_children():
   if child is CollisionObject3D:excludes.append(child.get_rid())
 for pl in game.players:
  if is_instance_valid(pl.pet):excludes.append(pl.pet.get_rid())
 var hull:=PackedVector3Array()
 for line in FileAccess.get_file_as_string("res://tests/fixtures/dolphin_animated_hull.csv").split("\n",false):
  var xyz:=line.split_floats(",")
  if xyz.size()==3:hull.append(Vector3(xyz[0],xyz[1],xyz[2]))
 var space=level.get_world_3d().direct_space_state
 var hits:=[]
 var groups:Dictionary={}
 var total:=0
 var min_ground:=INF
 var minima:Array=[]
 for phase in [0.0,.25,.75]:
  network.island_harbor.set_bob_phase(phase)
  await physics_frame
  await physics_frame
  for leg in ([0,1,2,3] if phase==0.0 else [0,3]):
   for i in range(2,399):
    var pose:Transform3D=boat.circuit_hull_pose(leg,float(i)/400.)
    # Test the actual silhouette, not an unrealistically full rectangle.
    for q in hull:
     var p:Vector3=pose*q
     # Heightfield clearance catches an entire hull point that is buried,
     # which a short surface collision ray alone can miss.
     var floor_y:float=-INF
     if p.z<-240. and p.z>=-1000. and p.x>=-260. and p.x<=260.:
      floor_y=level.high.land_face_y(p.x,p.z)
     elif p.z>=-240. and p.z<=110. and p.x>=-220. and p.x<=160.:
      floor_y=level.terrain.ground_y(p.x,p.z)
     if is_finite(floor_y) and p.y-floor_y<min_ground:
      min_ground=p.y-floor_y;minima=[phase,leg,float(i)/400.,p,floor_y]
     var ray:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*.25,p+Vector3.DOWN*.25,1,excludes)
     var hit=space.intersect_ray(ray)
     total+=1
     if not hit.is_empty():
      var key: String=str(phase)+" "+str(leg)+" "+str(hit.collider.get_path())
      if not groups.has(key):groups[key]=[0,float(i)/400.,float(i)/400.]
      groups[key][0]+=1
      groups[key][2]=float(i)/400.
      if hits.size()<10:hits.append([leg,float(i)/400.,p,hit.position,key])
   print("CLEARANCE phase ",phase," leg ",leg," hits so far ",hits.size())
 print("CLEARANCE actual animated hull samples ",total," ground clearance ",min_ground," location ",minima," groups ",groups," sample hits ",hits)
 game.queue_free();await process_frame
 quit(int(not hits.is_empty() or min_ground<1.0))
