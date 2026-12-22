extends SceneTree
## Actual assembled Main, physical approach from Bear Wharf, optional watch
## terrace, and summit-road junction; both heroes walk out and back.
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
   printerr("WATCH unintended transfer ",p.char_name," ",prev," -> ",p.global_position);return false
  prev=p.global_position
  if delta.length()<best-.02:best=delta.length();last=frame
  if frame-last>120:break
 var hits:Array=[]
 for j in p.get_slide_collision_count():
  var c:=p.get_slide_collision(j)
  hits.append([c.get_collider().get_path(),c.get_normal(),c.get_position()])
 printerr("WATCH STALL ",p.char_name," index ",index," at ",p.global_position," goal ",dest," ",hits)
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
 var high=game.level.high
 var APPROACH=load("res://scripts/bear_approach.gd")
 var anchors:Array=[Vector3(-43.5,192.67,-945.8),Vector3(-36.88,192.67,-945.8),
  Vector3(-34.69,192.67,-945.8),Vector3(-29.95,192.46,-944.08),Vector3(-16.97,191.86,-943.8)]
 for i in [0,1,2]:
  var t:Vector2=APPROACH.TRAIL[i]
  anchors.append(Vector3(t.x,high.land_face_y(t.x,t.y),t.y))
 anchors.append_array(APPROACH.DECK.slice(0,9))
 var points:Array[Vector3]=[]
 for i in anchors.size()-1:
  var a:Vector3=anchors[i];var b:Vector3=anchors[i+1]
  var n:=maxi(1,ceili(Vector2(a.x,a.z).distance_to(Vector2(b.x,b.z))/1.50))
  for j in n:
   var q:=a.lerp(b,float(j)/n);var ground:=floor_at(q)
   if not ground.is_finite():printerr("WATCH missing floor ",q);quit(2);return
   points.append(ground)
 points.append(floor_at(anchors[-1]))
 var fire=game.level.get_node_or_null("WatchTerraceFire")
 if not is_instance_valid(fire) or fire.seat_pads.size()!=5:
  printerr("WATCH absent five-seat turnout");quit(2);return
 print("WATCH ",points.size()," floor samples, fire ",fire.global_position," seats ",fire.seat_pads.size())
 for k in 2:
  var p:CharacterBody3D=pets[k];var other:CharacterBody3D=pets[1-k]
  other.frozen=true;other.global_position=Vector3(0,3,0)
  p.frozen=true
  if p.rig:p.rig.stop_now()
  p.global_position=points[0]+Vector3.UP*.18;p.velocity=Vector3.ZERO;p._unassisted_drop_start=INF;p.forced={"move":Vector3.ZERO}
  p.frozen=false
  for i in 10:await physics_frame
  if p.global_position.distance_to(points[0])>1.2:
   printerr("WATCH initial stage invalid ",p.char_name);quit(3);return
  respawns[p]=0;p.respawned.connect(func():respawns[p]+=1)
  for i in points.size():
   if not await walk(p,points[i],i):quit(4);return
   if i%5==0:print("WATCH point ",p.char_name," ",i," ",p.global_position)
  for i in range(points.size()-2,-1,-1):
   if not await walk(p,points[i],i):quit(4);return
   if i%5==0:print("WATCH return ",p.char_name," ",i," ",p.global_position)
  print("WATCH PASS ",p.char_name," wharf to lookout and back")
 if not game.exploration_map.to_save().has("bear_watch_terrace"):
  printerr("WATCH actual map pin not discovered");quit(5);return
 print("WATCH map discovered")
 game.queue_free();await process_frame;quit()
