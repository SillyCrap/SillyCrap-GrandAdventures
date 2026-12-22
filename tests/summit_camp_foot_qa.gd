extends SceneTree
## Actual assembled Main, pedestrian route from old Summit Camp landing
## through the camp and seam into the first high-mountain switchback.
var game
var space:PhysicsDirectSpaceState3D
var pets:Array=[]
var respawns:Dictionary={}
func _initialize()->void:call_deferred("run")
func floor_at(p:Vector3)->Vector3:
 var exclude:Array[RID]=[]
 for pet in pets:exclude.append(pet.get_rid())
 for i in 12:
  var ray:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*2.6,p-Vector3.UP*3.0,1,exclude)
  var h:=space.intersect_ray(ray)
  if h.is_empty():return Vector3.INF
  if h.collider is StaticBody3D:return h.position
  exclude.append(h.collider.get_rid())
 return Vector3.INF
func walk(p:CharacterBody3D,dest:Vector3,index:int)->bool:
 var last:=0;var best:=INF;var prev:=p.global_position
 for frame in 400:
  var delta:Vector3=(dest-p.global_position).slide(Vector3.UP)
  if delta.length()<.30 and absf(p.global_position.y-dest.y)<.65:
   p.forced={"move":Vector3.ZERO};return true
  p.forced={"move":delta.normalized()*clampf(delta.length()*.9,.25,1.)}
  await physics_frame
  if p.global_position.distance_to(prev)>2.1 or respawns[p]!=0 or p.has_meta("passing"):
   printerr("SUMMIT FOOT unintended transfer ",p.char_name," ",prev," -> ",p.global_position);return false
  prev=p.global_position
  if delta.length()<best-.02:best=delta.length();last=frame
  if frame-last>120:break
 var hits:Array=[]
 for j in p.get_slide_collision_count():
  var c:=p.get_slide_collision(j)
  hits.append([c.get_collider().get_path(),c.get_normal(),c.get_position()])
 printerr("SUMMIT FOOT STALL ",p.char_name," index ",index," at ",p.global_position," goal ",dest," ",hits)
 return false
func run()->void:
 seed(42)
 game=load("res://scenes/main.tscn").instantiate();game.force_mobile_budget=true
 root.add_child(game);current_scene=game
 while not game.is_processing() or game.pause==null:await process_frame
 game.start(1,0)
 for i in 35:await physics_frame
 pets=[game.player(1).pet,game.player(2).pet]
 space=root.world_3d.direct_space_state
 if "--sample" in OS.get_cmdline_user_args():
  var terrain=game.level.terrain
  var file:=FileAccess.open("/tmp/summit-camp-native-terrain.bin",FileAccess.WRITE)
  file.store_var({"heights":terrain.heights,"w":terrain.w,"d":terrain.d,"floors":terrain.floors,"vertices":terrain.visual_surface_vertices()})
  file.close()
 if "--waystation" in OS.get_cmdline_user_args():
  var station=game.level.get_node_or_null("SummitTrailWaystation")
  if not is_instance_valid(station):printerr("SUMMIT no production waystation");quit(2);return
  var feet:=0
  for x:float in [-1.07,1.07]:
   for z:float in [-.52,.52]:
    var at:Vector3=station.to_global(Vector3(x,0,z))
    var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*.035,at-Vector3.UP*.55,1))
    if not hit.is_empty() and absf(hit.position.y-at.y)<.015:feet+=1
  if feet!=4:printerr("SUMMIT waystation foot support ",feet);quit(2);return
  var sign_node:Label3D
  for label:Label3D in station.find_children("*","Label3D",true,false):
   if label.text.contains("NO FERRY"):sign_node=label
  if not is_instance_valid(sign_node):printerr("SUMMIT retired ferry sign absent");quit(2);return
  print("SUMMIT WAYSTATION PASS ",feet," planted foot rays, no old-ferry claim")

 if "--cliff" in OS.get_cmdline_user_args():
  var cliff=game.level.get_node_or_null("SummitEastCliffRelief")
  if not is_instance_valid(cliff) or cliff.get_meta("vertices",PackedVector3Array()).size()<3000 or not cliff.find_children("*","StaticBody3D",true,false).is_empty():
   printerr("SUMMIT CLIFF actual integrated relief missing or colliding");quit(2);return
  print("SUMMIT CLIFF actual production beds ",cliff.get_meta("vertices",PackedVector3Array()).size()," connected visual samples, no new colliders")
 if "--spruce" in OS.get_cmdline_user_args():
  var count:=0;var triangles:=0;var cards:=0;var roots:=0
  var variants:Dictionary={}
  var sample
  for tree in game.level.get_children():
   if not tree.has_meta("summit_conifer"):continue
   count+=1;sample=tree
   variants[tree.get_meta("summit_conifer")]=true
   triangles+=int(tree.get_meta("base_triangles"));cards+=int(tree.get_meta("needle_cards"))
   var body:StaticBody3D=tree
   var hits:=space.intersect_ray(PhysicsRayQueryParameters3D.create(body.global_position+Vector3.UP*.14,body.global_position-Vector3.UP*.5,1,[body.get_rid()]))
   var mesh=tree.top.get_child(0)
   if hits.is_empty() or absf(hits.position.y-body.global_position.y)>.015 or mesh.mesh.get_aabb().position.y*tree.h>-.02:
    printerr("SUMMIT SPRUCE suspect root ",body.global_position," ",hits);quit(2);return
   roots+=1
   var shape:CylinderShape3D
   for child in tree.get_children():
    if child is CollisionShape3D:shape=child.shape
   if shape==null or absf(shape.radius-tree.h*.12)>.001 or absf(shape.height-tree.h*.6)>.001 or mesh.mesh.get_surface_count()<2:
    printerr("SUMMIT SPRUCE changed collision or missing foliage ",body.position);quit(2);return
  if count<4 or variants.size()<2 or roots!=count or triangles>62000 or cards<1000:
   printerr("SUMMIT SPRUCE unexpected count ",count," variants ",variants.size()," cards ",cards," tris ",triangles);quit(2);return
  var prior:Vector2=sample.lean_v
  sample.shake()
  if sample.lean_v.distance_to(prior)<.1:
   printerr("SUMMIT SPRUCE lost original tree bump spring");quit(2);return
  print("SUMMIT SPRUCE ",count," planted individual trees ",variants.size()," variants ",cards," textured bough cards ",triangles," triangles; existing trunk collisions and shake intact")
 var anchors:Array=[Vector3(4,13,-171),Vector3(1,13,-178),Vector3(.85,13,-184),Vector3(.14,13,-190.4),Vector3(1.7,13.6,-196),Vector3(4.8,14.7,-205),Vector3(10.2,16.7,-221),Vector3(14,18,-232)]
 var points:Array[Vector3]=[]
 for i in anchors.size()-1:
  var a:Vector3=anchors[i];var b:Vector3=anchors[i+1]
  var n:=maxi(1,ceili(Vector2(a.x,a.z).distance_to(Vector2(b.x,b.z))/1.50))
  for j in n:
   var q:=a.lerp(b,float(j)/n);var ground:=floor_at(q)
   if not ground.is_finite():printerr("SUMMIT FOOT missing floor ",q);quit(2);return
   points.append(ground)
 points.append(floor_at(anchors[-1]))
 var fire=game.level.get_node_or_null("SummitCampFire")
 if not is_instance_valid(fire) or fire.seat_pads.size()!=5:
  printerr("SUMMIT FOOT absent five-seat turnout");quit(2);return
 print("SUMMIT FOOT ",points.size()," floor samples, fire ",fire.global_position," seats ",fire.seat_pads.size())
 for k in 2:
  var p:CharacterBody3D=pets[k];var other:CharacterBody3D=pets[1-k]
  other.frozen=true;other.global_position=Vector3(0,3,0)
  p.frozen=true
  if p.rig:p.rig.stop_now()
  p.global_position=points[0]+Vector3.UP*.18;p.velocity=Vector3.ZERO;p._unassisted_drop_start=INF;p.forced={"move":Vector3.ZERO}
  p.frozen=false
  for i in 10:await physics_frame
  if p.global_position.distance_to(points[0])>1.2:
   printerr("SUMMIT FOOT initial stage invalid ",p.char_name);quit(3);return
  respawns[p]=0;p.respawned.connect(func():respawns[p]+=1)
  for i in points.size():
   if not await walk(p,points[i],i):quit(4);return
   if i%5==0:print("SUMMIT FOOT point ",p.char_name," ",i," ",p.global_position)
  for i in range(points.size()-2,-1,-1):
   if not await walk(p,points[i],i):quit(4);return
   if i%5==0:print("SUMMIT FOOT return ",p.char_name," ",i," ",p.global_position)
  print("SUMMIT FOOT PASS ",p.char_name," old landing to first switchback and back")
 if not game.exploration_map.to_save().has("summit_camp"):
  printerr("SUMMIT FOOT actual map pin not discovered");quit(5);return
 print("SUMMIT FOOT map discovered")
 game.queue_free();await process_frame;quit()
