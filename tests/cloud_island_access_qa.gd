extends "res://tests/summit_ferry_qa.gd"
## Actual Main: each of the two real players walks from the mainland quarry
## pier to the floating island's live boarding deck and returns without jumping.
func run()->void:
 game=load("res://scenes/main.tscn").instantiate()
 game.force_mobile_budget=true
 root.add_child(game);current_scene=game
 while game.pause==null or not game.is_processing():await process_frame
 game.start(1,0)
 for i in 12:await physics_frame
 var net=game.level.passenger_network
 if not is_instance_valid(net):quit(1);return
 for boat in net.ferries:boat.set_physics_process(false)
 var h=net.island_harbor
 # Guard the old perimeter: outside the bridge corridor (and vertically
 # outside its playable envelope) the original east wall still stops travel.
 var space:PhysicsDirectSpaceState3D=game.level.get_world_3d().direct_space_state
 for v:Vector2 in [Vector2(34.,-90.),Vector2(34.,-55.),Vector2(10.,-77.),Vector2(50.,-77.)]:
  var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(154.,v.x,v.y),Vector3(171.,v.x,v.y)))
  if hit.is_empty() or not (hit.collider as Node).is_in_group("invisible_traversal_wall"):
   push_error("World guard missing outside the cloud bridge at "+str(v));quit(1);return
 print("EAST PERIMETER PASS flank, underpass and overhead bounds intact")
 var pets:Array=[game.player(1).pet,game.player(2).pet]
 var mainland:Vector3=Vector3(145.8,33.333,-72.18)
 var approach:PackedVector3Array=h.bridges[1]
 var crossing:PackedVector3Array=h.bridges[0]
 var points:=PackedVector3Array([Vector3(146.65,33.333,-72.13)])
 for i in range(0,approach.size(),2):points.append(approach[i])
 points.append(approach[-1])
 points.append(Vector3(188.,34.6,-59.6));points.append(Vector3(206.,34.6,-57.8));points.append(Vector3(223.,34.6,-55.2))
 for i in range(0,crossing.size(),2):points.append(crossing[i])
 points.append(crossing[-1]);points.append(Vector3(285.,37.3,-58.4));points.append(Vector3(296.6,37.3,-61.4))
 for z in [-63.,-68.,-74.,-80.,-87.,-93.,-99.,h.arrival().z]:points.append(Vector3(297.,37.31,z))
 for k in 2:
  var pet:CharacterBody3D=pets[k]
  place(pets[1-k],Vector3(143.5,33.39,-72.3))
  place(pet,mainland+Vector3.UP*.08)
  for i in 8:await physics_frame
  for p in points:
   if not await walk(pet,Vector2(p.x,p.z),"Floating dock outgoing P%d"%(k+1)):quit(2);return
  if not pet.is_on_floor() or absf(pet.position.y-(h.arrival().y+h.bob_offset().y))>.25:
   push_error("Player did not stand on the moving passenger floor");quit(3);return
  var rev:=points.duplicate();rev.reverse()
  for p in rev:
   if not await walk(pet,Vector2(p.x,p.z),"Floating dock return P%d"%(k+1)):quit(4);return
  if not await walk(pet,Vector2(mainland.x,mainland.z),"Mainland seam P%d"%(k+1)):quit(5);return
 print("CLOUD ISLAND ACTUAL MAIN PASS both players walked over both moving bridges and returned")
 game.queue_free();await process_frame;quit()

func walk(p:CharacterBody3D,dest:Vector2,label_:String)->bool:
 var best:=INF
 var when:=0
 for i in 1900:
  await physics_frame
  var d:=dest-Vector2(p.position.x,p.position.z)
  if d.length()<.17:
   p.set("forced",{"move":Vector3.ZERO})
   print(label_, " reached ", dest, " y=",p.position.y)
   return true
  var stride:=clampf(d.length()*.52,.22,.92)
  var aim:=d.normalized()*stride
  p.set("forced",{"move":Vector3(aim.x,0,aim.y)})
  if d.length()<best-.02:
   best=d.length()
   when=i
  if i-when>65:
   print(label_," STALL target=",dest," at=",p.position," floor=",p.is_on_floor()," v=",p.velocity," platform v=",p.get_platform_velocity())
   print("PET state frozen=",p.get("frozen")," fainted=",p.get("fainted")," controlled=",p.get("controlled")," physics=",p.is_physics_processing()," ragdoll=",p.get("rig").ragdolling," forced=",p.get("forced")," power=",p.get("power")," winding=",p.get("winding")," menu=",p.get("menu_input_blocked")," metas=",p.get_meta_list()," speed=",p.get("speed")," actual pose=",p.global_transform)
   var motion:=Vector3(aim.x,0,aim.y)*.09
   var trial:=KinematicCollision3D.new()
   if p.test_move(p.global_transform,motion,trial): print("PET test_move horizontal normal=",trial.get_normal()," depth=",trial.get_depth()," travel=",trial.get_travel()," collider=",trial.get_collider())
   var direct:=p.global_transform
   direct.origin.y+=.025
   trial=KinematicCollision3D.new()
   if p.test_move(direct,motion,trial): print("PET test_move lifted normal=",trial.get_normal()," depth=",trial.get_depth()," travel=",trial.get_travel()," collider=",trial.get_collider())
   for j in p.get_slide_collision_count():
    var col:=p.get_slide_collision(j)
    var obj:=col.get_collider() as CollisionObject3D
    if obj:
     var shape_idx:=col.get_collider_shape_index()
     var owner_id:=obj.shape_find_owner(shape_idx)
     var shape_node:=obj.shape_owner_get_owner(owner_id) as CollisionShape3D
     print("COL ",obj.name," ",shape_node.name if shape_node else "-", " normal ",col.get_normal(), " pos ",col.get_position()," shape at ",shape_node.global_position if shape_node else Vector3.ZERO, " size ",shape_node.shape.size if shape_node and shape_node.shape is BoxShape3D else "-")
   return false
 return false
