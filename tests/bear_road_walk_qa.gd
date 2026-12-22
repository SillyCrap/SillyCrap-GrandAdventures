extends SceneTree
## Scoped physical Bear East tie-in: exact 4m terrain HeightMap, actual Pet
## bodies and authored port/harbor geometry; no animation shortcuts or jump.
const X0:float=-24.
const Z0:float=-1000.
const W:=43
const D:=27
class Survey extends Node3D:
 var high:Node
 var heights:=PackedFloat32Array()
 func land_face_y(x:float,z:float)->float:
  var fx:=clampf((x-X0)/4.,0.,W-1.001)
  var fz:=clampf((z-Z0)/4.,0.,D-1.001)
  var i:=int(fx);var j:=int(fz)
  var u:=fx-i;var v:=fz-j;var a:=j*W+i
  if u+v<=1.:
   return heights[a]+(heights[a+1]-heights[a])*u+(heights[a+W]-heights[a])*v
  return heights[a+W+1]+(heights[a+W]-heights[a+W+1])*(1.-u)+(heights[a+1]-heights[a+W+1])*(1.-v)
func _initialize()->void:run.call_deferred()
func run()->void:
 var ROAD=load("res://scripts/circuit_dock_landform.gd")
 var PORT=load("res://scripts/circuit_passenger_port.gd")
 var HARBOR=load("res://scripts/bear_east_expedition_harbor.gd")
 var stage:=Node3D.new();root.add_child(stage)
 var survey:=Survey.new()
 survey.high=load("res://scripts/high_mountain.gd").new();stage.add_child(survey.high)
 for z in D:
  for x in W:
   survey.heights.append(survey.high.height_at(X0+x*4.,Z0+z*4.))
 stage.add_child(survey)
 var ground:=StaticBody3D.new();stage.add_child(ground)
 ground.position=Vector3(X0+(W-1)*2.,0.,Z0+(D-1)*2.)
 var hm:=HeightMapShape3D.new();hm.map_width=W;hm.map_depth=D;hm.map_data=survey.heights
 var cs:=CollisionShape3D.new();cs.shape=hm;cs.scale=Vector3(4.,1.,4.);ground.add_child(cs)
 var port:Node3D=PORT.new().build(survey,ROAD.BEAR_SADDLE,ROAD.BEAR_LAND,PI,&"bear_east")
 stage.add_child(port)
 var harbor:Node3D=HARBOR.new().build(survey,ROAD.BEAR_SADDLE,port.path_anchor())
 stage.add_child(harbor)
 var route:Array=ROAD.BEAR_TRAIL.duplicate()
 if "--junction" in OS.get_cmdline_user_args():route=route.slice(5)
 var pets:Array=[]
 for j in 2:
  var p:Node=load("res://scripts/pet.gd").new()
  p.setup("stiffles" if j==0 else "larry","p%d_"%(j+1))
  stage.add_child(p);p.controlled=true;p.forced={"move":Vector3.ZERO}
  var at:Vector3=route[0]+Vector3(.63 if j==0 else -.63,0.,0.)
  at.y=survey.land_face_y(at.x,at.z)+.15;p.global_position=at
  pets.append(p)
 for j in 10:await physics_frame
 var targets:Array=route.duplicate()
 targets.append(port.path_anchor());targets.append(port.landing_point())
 var reverse:Array=targets.duplicate();reverse.reverse();reverse.pop_front()
 targets.append_array(reverse)
 for i in targets.size():
  var mid:Vector3=targets[i]
  var done:Array=[false,false];var best:Array=[INF,INF];var last:Array=[0,0]
  for k in 900:
   await physics_frame
   for j in 2:
    if done[j]:continue
    var p:Node=pets[j]
    var at:=mid+Vector3(.63 if j==0 else -.63,0.,0.)
    var d:Vector3=(at-p.global_position).slide(Vector3.UP)
    if d.length()<.25 and p.is_on_floor():
     p.forced={"move":Vector3.ZERO};done[j]=true;continue
    p.forced={"move":d.normalized()*clampf(d.length()*.59,.19,1.)}
    if d.length()<best[j]-.02:best[j]=d.length();last[j]=k
    if k-last[j]>120:
     var n:Array=[]
     for c in p.get_slide_collision_count():
      var hit:KinematicCollision3D=p.get_slide_collision(c);var body:Node=hit.get_collider();var shape_name:Variant="?"
      if hit.get_collider_shape() is Node:shape_name=hit.get_collider_shape().name
      n.append([body.name,shape_name,hit.get_normal(),hit.get_position()])
     print("BEAR ROAD FAIL ",i," P",j+1," ",p.position," aiming ",at," velocity ",p.velocity," real ",p.get_real_velocity()," motion ",p.get_last_motion()," forced ",p.forced," floor ",p.is_on_floor()," wall ",p.is_on_wall()," collisions ",n)
     quit(1);return
   if done[0] and done[1]:break
  if not done[0] or not done[1]:print("BEAR ROAD TIMEOUT ",i);quit(2);return
  print("BEAR ROAD PASS ",i," ",mid," ",pets[0].global_position," ",pets[1].global_position)
 print("BEAR ROAD WALK PASS ",targets.size()," paired grounded waypoints.")
 stage.queue_free();await process_frame;quit()
