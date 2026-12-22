extends SceneTree
var faults:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label_:String)->void:
 if not ok:faults+=1;print("GLOOM EXCHANGE FAIL ",label_)
func run()->void:
 var h=load("res://scripts/high_mountain.gd").new()
 h.w=131;h.d=191;h.heights.resize(h.w*h.d)
 for j in h.d:
  for i in h.w:h.heights[j*h.w+i]=h.height_at(-260.+i*4.,-1000.+j*4.)
 var lift=load("res://scripts/gloom_passenger_lift.gd").new().build(h)
 root.add_child(lift)
 await physics_frame;await physics_frame
 var c:Vector3=lift.TERRACE_CENTER
 var rays:=0
 var min_clear:=INF
 var space=root.world_3d.direct_space_state
 for x in range(-12,13,2):
  for z in range(-9,10,2):
   var q:=c+Vector3(x,0,z)
   var ground:float=h.land_face_y(q.x,q.z)
   min_clear=minf(min_clear,q.y-ground)
   check(ground<q.y-.03,"terrain clear of terrace at "+str(q))
   var hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(q+Vector3.UP*.20,q-Vector3.UP*.30))
   if not hit.is_empty() and hit.position.y>q.y+.17:
    continue # solid decorative pedestal occupies this floor sample
   check(not hit.is_empty(),"actual terrace floor "+str(q));rays+=1
 for p in lift.terrace_foundations:
  check(p.y<h.land_face_y(p.x,p.z)-.5,"terrace foundation seated")
 # Decorative freight hull must clear actual terrain and deck/rails. Use
 # the animation envelope, not a guessed rectangular animal.
 var sea:Vector3=lift.FREIGHT_SADDLE
 var hull_points:=0
 var freight_min:=INF
 var hit_count:=0
 for line in FileAccess.get_file_as_string("res://tests/fixtures/dolphin_animated_hull.csv").split("\n",false):
  var xyz:=line.split_floats(",")
  if xyz.size()!=3:continue
  var p:Vector3=sea+Vector3(xyz[0],xyz[1],xyz[2])
  var ground:float=h.land_face_y(p.x,p.z)
  freight_min=minf(freight_min,p.y-ground)
  var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*.20,p-Vector3.UP*.20))
  if not hit.is_empty():hit_count+=1
  hull_points+=1
 check(freight_min>.25,"freight dolphin clears land, min="+str(freight_min))
 check(hit_count==0,"nonboardable freight does not intersect stonework hits="+str(hit_count))
 var party:=[]
 var roster=load("res://scripts/characters.gd")
 for i in 2:
  var p=load("res://scripts/pet.gd").new();p.setup(roster.of(i+1),"p%d_"%(i+1));p.controlled=true;p.forced={"move":Vector3.ZERO}
  root.add_child(p);p.position=Vector3(-204.+i*1.4,225.12,-889.7);party.append(p)
 for i in 12:await physics_frame
 var path:PackedVector3Array=lift.terrace_walk_points
 var legs:=0
 for i in 2:
  var p=party[i]
  party[1-i].position=Vector3(-210.,225.10,-889.)
  p.position=path[0]+Vector3.UP*.08
  var whole:PackedVector3Array=path.duplicate()
  var reverse:PackedVector3Array=path.duplicate();reverse.reverse();whole.append_array(reverse)
  for at in whole:
   var reached:=false
   for k in 900:
    await physics_frame
    var d:=Vector2(at.x-p.position.x,at.z-p.position.z)
    if d.length()<.23:
     p.forced={"move":Vector3.ZERO};reached=true;break
    var move:=d.normalized()*clampf(d.length()*.57,.21,.95)
    p.forced={"move":Vector3(move.x,0.,move.y)}
   check(reached and p.is_on_floor() and absf(p.position.y-UPPER_Y)<.24,"P"+str(i+1)+" terrace waypoint "+str(at)+" at "+str(p.position))
   if not reached:break
   legs+=1
 print("GLOOM EXCHANGE rays=",rays," terrace terrain clearance=",min_clear," freight hull points=",hull_points," freight terrain clearance=",freight_min," paired walks=",legs," faults=",faults)
 for p in party:p.queue_free()
 lift.queue_free();h.free()
 await process_frame
 quit(int(faults>0))
const UPPER_Y:=225.
