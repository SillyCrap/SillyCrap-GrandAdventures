extends SceneTree
## Actual Main: lower catchpool maintenance walk from the existing spur to its southern bank.
var game
var space:PhysicsDirectSpaceState3D
var pets:Array=[]
var respawns:Dictionary={}
func _initialize()->void:call_deferred("run")
func floor_at(p:Vector3)->Vector3:
 var exclude:Array[RID]=[]
 for pet in pets:exclude.append(pet.get_rid())
 for i in 12:
  var ray:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*2.6,p-Vector3.UP*8.0,1,exclude)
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
   printerr("TARN WALK unintended transfer ",p.char_name," ",prev," -> ",p.global_position);return false
  prev=p.global_position
  if delta.length()<best-.02:best=delta.length();last=frame
  if frame-last>120:break
 var hits:Array=[]
 for j in p.get_slide_collision_count():
  var c:=p.get_slide_collision(j)
  hits.append([c.get_collider().get_path(),c.get_normal(),c.get_position()])
 printerr("TARN WALK STALL ",p.char_name," index ",index," at ",p.global_position," goal ",dest," ",hits)
 return false
func run()->void:
 seed(42)
 game=load("res://scenes/main.tscn").instantiate();game.force_mobile_budget=true
 root.add_child(game);current_scene=game
 while not game.is_processing() or game.pause==null:await process_frame
 game.start(1,0)
 for i in 35:await physics_frame
 pets=[game.player(1).pet,game.player(2).pet];space=root.world_3d.direct_space_state
 var anchors:Array=[Vector3(68.8,22.75,.40),Vector3(69.2,23.17,2.0),Vector3(70.7,23.25,2.3),Vector3(72.3,22.75,3.4),Vector3(72.0,21.7,5.6),Vector3(71.8,20.8,8.1),Vector3(72.8,20.35,10.1),Vector3(73.9,20.15,11.8),Vector3(76.5,20.15,12.6),Vector3(78.0,20.25,12.8)]
 var points:Array[Vector3]=[]
 var baseline:bool="--baseline" in OS.get_cmdline_user_args()
 if not baseline:
  anchors=[Vector3(69.65,22.9,-4.55),Vector3(68.4,22.15,-3.1),Vector3(67.2,22.0,-2.1),Vector3(65.50,21.69,-1.4)]
  var line:PackedVector3Array=load("res://scripts/glacier_lower_walk.gd").centerline()
  for i in range(0,line.size(),2):anchors.append(line[i])
  anchors.append(line[-1]);anchors.append(Vector3(78.0,20.25,12.8))
 for i in anchors.size()-1:
  var a:Vector3=anchors[i];var b:Vector3=anchors[i+1]
  var n:=maxi(1,ceili(Vector2(a.x,a.z).distance_to(Vector2(b.x,b.z))/.75))
  for j in n:
   var q:=a.lerp(b,float(j)/n);var ground:=floor_at(q)
   if not ground.is_finite():printerr("TARN missing floor ",q);quit(2);return
   points.append(ground)
 points.append(floor_at(anchors[-1]))
 for i in points.size():
  if i>0:
   var dy:float=points[i].y-points[i-1].y
   print("TARN FLOOR ",i," ",points[i]," dy ",dy)
 if not baseline:
  var area=game.find_child("EastGlacierTarn",true,false)
  var walk_node=area.get_node_or_null("LowerCatchpoolWalk")
  if walk_node==null:printerr("TARN missing actual lower boardwalk");quit(2);return
  var line:PackedVector3Array=walk_node.get_meta("deck_points")
  var feet:Array=walk_node.get_meta("support_feet")
  var supports:=0;var deck_rays:=0;var min_clear:=INF;var max_grade:=0.0
  var terrain=game.level.terrain
  var verts:PackedVector3Array=terrain.visual_surface_vertices()
  for i in line.size():
   var p:=line[i]
   min_clear=minf(min_clear,p.y-.16-19.35)
   if i>0:max_grade=maxf(max_grade,absf(p.y-line[i-1].y)/maxf(.001,Vector2(p.x,p.z).distance_to(Vector2(line[i-1].x,line[i-1].z))))
   var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*.2,p-Vector3.UP*.3,1))
   if not hit.is_empty() and hit.collider==walk_node and absf(hit.position.y-p.y)<.055:deck_rays+=1
  for foot:Vector3 in feet:
   var ray:=PhysicsRayQueryParameters3D.create(Vector3(foot.x,65.,foot.z),foot-Vector3.UP*.15,1,[walk_node.get_rid()])
   var hit:=space.intersect_ray(ray)
   if not hit.is_empty() and hit.position.y>=foot.y-.05 and terrain.visual_surface_y(foot.x,foot.z,verts)>=foot.y-.05:supports+=1
  if deck_rays<line.size()-8 or supports!=feet.size() or feet.size()<8 or min_clear<.5 or max_grade>.64:
   printerr("TARN STRUCTURE FAIL deck ",deck_rays,"/",line.size()," feet ",supports,"/",feet.size()," clearance ",min_clear," grade ",max_grade);quit(2);return
  var fire=game.level.get_node_or_null("GlacierOverlookSpurFire")
  if not is_instance_valid(fire) or fire.seat_pads.size()!=5:printerr("TARN checkpoint not retained");quit(2);return
  var stock:=area.get_node_or_null("ChasmCatchpool") as MeshInstance3D
  if not stock or not area.has_node("TarnOverflow") or not area.has_node("TarnShoreLife") or not area.has_node("GlacierMeltwaterSluice"):
   printerr("TARN stock water/animal/sluice missing");quit(2);return
  print("TARN STRUCTURE ",deck_rays,"/",line.size()," deck contact, ",supports," grounded supports, minimum water clearance ",min_clear," max grade ",max_grade," existing water/animal/sluice intact")

 print("TARN ",points.size()," floor samples")
 for k in (1 if baseline else 2):
  var p:CharacterBody3D=pets[k];var other:CharacterBody3D=pets[1-k]
  other.frozen=true;other.global_position=Vector3(0,3,0)
  p.frozen=true
  if p.rig:p.rig.stop_now()
  p.global_position=points[0]+Vector3.UP*.18;p.velocity=Vector3.ZERO;p._unassisted_drop_start=INF;p.forced={"move":Vector3.ZERO};p.frozen=false
  for i in 10:await physics_frame
  if p.global_position.distance_to(points[0])>1.2:printerr("TARN initial stage invalid ",p.char_name," ",p.global_position);quit(3);return
  respawns[p]=0;p.respawned.connect(func():respawns[p]+=1)
  for i in points.size():
   if not await walk(p,points[i],i):quit(4);return
   if i%5==0:print("TARN OUT ",p.char_name," ",i," ",p.global_position)
  for i in range(points.size()-2,-1,-1):
   if not await walk(p,points[i],i):quit(4);return
   if i%5==0:print("TARN BACK ",p.char_name," ",i," ",p.global_position)
  print("TARN LOWER WALK PASS ",p.char_name)
 game.queue_free();await process_frame;quit()
