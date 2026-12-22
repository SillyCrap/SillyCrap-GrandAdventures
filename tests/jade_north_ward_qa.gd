extends SceneTree
## Actual Main: north gate, all four walk-in halls, inn alley and forest return.
var game
var space:PhysicsDirectSpaceState3D
var pets:Array=[]
var respawns:Dictionary={}
func _initialize()->void:call_deferred("run")
func floor_at(p:Vector3)->Vector3:
 var exclude:Array[RID]=[]
 for pet in pets:exclude.append(pet.get_rid())
 for i in 12:
  var ray:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*1.25,p-Vector3.UP*3.0,1,exclude)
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
   printerr("JADE NORTH unintended transfer ",p.char_name," ",prev," -> ",p.global_position);return false
  prev=p.global_position
  if delta.length()<best-.02:best=delta.length();last=frame
  if frame-last>120:break
 var hits:Array=[]
 for j in p.get_slide_collision_count():
  var c:=p.get_slide_collision(j)
  hits.append([c.get_collider().get_path(),c.get_normal(),c.get_position()])
 printerr("JADE NORTH STALL ",p.char_name," index ",index," at ",p.global_position," goal ",dest," ",hits)
 return false
func link(result:Array[Vector3],a:Vector3,b:Vector3)->bool:
 var n:=maxi(1,ceili(Vector2(a.x,a.z).distance_to(Vector2(b.x,b.z))/.95))
 for i in range(1,n+1):
  var q:=a.lerp(b,float(i)/n);var at:=floor_at(q)
  if not at.is_finite():printerr("JADE NORTH no floor ",q);return false
  result.append(at)
 return true

func run()->void:
 seed(42)
 game=load("res://scenes/main.tscn").instantiate();game.force_mobile_budget=true
 root.add_child(game);current_scene=game
 while not game.is_processing() or game.pause==null:await process_frame
 game.start(1,0)
 for n in game.folk.all:n.set_played(true)
 game.level.town_ext.sky.next_straggle=INF
 for pu in game.powerups:pu.visible=false;pu.gone_until=INF;pu.set_deferred("monitoring",false)
 for i in 35:await physics_frame
 pets=[game.player(1).pet,game.player(2).pet];space=root.world_3d.direct_space_state
 var ward=game.level.valley.get_node_or_null("JadeNorthWard")
 if not is_instance_valid(ward) or ward.shops.size()!=6 or ward.vendors.size()!=3:printerr("NORTH WARD missing district or shops");quit(2);return
 var crew=game.folk.get_node_or_null("JadeNorthWardLocals")
 if not is_instance_valid(crew) or crew.residents.size()!=6 or crew.sellers.size()!=3 or crew.walkers.size()!=2 or crew.awake:
  printerr("NORTH WARD wrong local crew/distance sleep");quit(2);return
 for npc in crew.residents:
  if npc.anim==null or game.folk.by_name.values().has(npc) or npc.collision_layer!=0:
   printerr("NORTH WARD resident rig/roster collision issue ",npc);quit(2);return
 var y_at:=func(p:Vector2)->Vector3:return Vector3(p.x,ward._physical(p.x,p.y),p.y)
 var start:=Vector3(-119.,-32.,-88.5)
 var points:Array[Vector3]=[floor_at(start)]
 var route:Array=ward.LOOP
 if not link(points,start,y_at.call(route[0])):quit(2);return
 var detours:Dictionary={}
 for shop in ward.shops:
  if not shop.has_meta("walk_in"):continue
  var door:Vector3=shop.get_meta("door_toe");var inside:Vector3=shop.get_meta("interior")
  var p:=Vector2(door.x,door.z)
  var selected:=-1;var frac:=0.;var dist:=INF
  for i in route.size()-1:
   var a:Vector2=route[i];var b:Vector2=route[i+1];var axis:=b-a
   var v:=clampf((p-a).dot(axis)/axis.length_squared(),0.,1.)
   if p.distance_squared_to(a+axis*v)<dist:dist=p.distance_squared_to(a+axis*v);selected=i;frac=v
  if not detours.has(selected):detours[selected]=[]
  detours[selected].append([frac,door,inside,shop.name])
 for i in route.size()-1:
  var a:Vector3=y_at.call(route[i]);var b:Vector3=y_at.call(route[i+1])
  var prior:=a
  var entries:Array=detours.get(i,[]);entries.sort_custom(func(x,y):return x[0]<y[0])
  for row in entries:
   var where:=a.lerp(b,float(row[0]));var door:Vector3=row[1];var inside:Vector3=row[2]
   print("NORTH DOOR ROUTE ",row[3]," ",where," -> ",door," -> ",inside)
   if not link(points,prior,where) or not link(points,where,door) or not link(points,door,inside) or not link(points,inside,door) or not link(points,door,where):quit(2);return
   prior=where
  if not link(points,prior,b):quit(2);return
  if i==5:
   var spur:Array=ward.SPUR
   for j in spur.size()-1:
    if not link(points,y_at.call(spur[j]),y_at.call(spur[j+1])):quit(2);return
   for j in range(spur.size()-1,0,-1):
    if not link(points,y_at.call(spur[j]),y_at.call(spur[j-1])):quit(2);return
 # Actual original through route to the cave stays clear, and joins the
 # ward loop. Return to the same gate from the opposite direction.
 if not link(points,y_at.call(route[-1]),Vector3(-119,-32,-120.)) or not link(points,Vector3(-119,-32,-120.),start):quit(2);return
 var excluded:Array[RID]=[]
 for body:StaticBody3D in ward.find_children("*","StaticBody3D",true,false):excluded.append(body.get_rid())
 var support:=0
 for foot:Vector3 in ward.grounded:
  var h:=space.intersect_ray(PhysicsRayQueryParameters3D.create(foot+Vector3.UP*5.,foot-Vector3.UP*.25,1,excluded))
  if not h.is_empty() and h.position.y>=foot.y-.05:support+=1
 if support!=ward.grounded.size():printerr("NORTH WARD unseated footing ",support,"/",ward.grounded.size());quit(2);return
 var trees:=0
 for node in ward.get_children():
  if not node.has_meta("summit_conifer"):continue
  var at:Vector3=node.global_position
  var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*.13,at-Vector3.UP*.40,1,excluded))
  if hit.is_empty() or absf(hit.position.y-at.y)>.035:printerr("NORTH WARD tree root floating ",at,hit);quit(2);return
  trees+=1
 if trees!=4:printerr("NORTH WARD missing rooted spruce ",trees);quit(2);return
 print("NORTH WARD ",points.size()," floor samples for loop, four walk-ins, alley and forest; ",support," native terrain-only foundation contacts, ",trees," planted spruce")
 var p:CharacterBody3D=pets[0]
 var other:CharacterBody3D=pets[1]
 other.frozen=true;other.global_position=Vector3(0,3,0)
 p.frozen=true;p.global_position=Vector3(-104.7,-31.25,-103.);p.velocity=Vector3.ZERO
 for i in 35:await physics_frame
 if not crew.awake:printerr("NORTH WARD no activation in district");quit(2);return
 var npc=crew.walkers[0]
 var skeleton:Skeleton3D=npc.find_children("*","Skeleton3D",true,false)[0]
 var prior_pose:Array[Quaternion]=[];var translated:=0;var pose_changes:=0;var prior:Vector3=npc.global_position
 for j in skeleton.get_bone_count():prior_pose.append(skeleton.get_bone_pose_rotation(j))
 for j in 420:
  await physics_frame
  if j%10==0:
   for k in skeleton.get_bone_count():
    var r:=skeleton.get_bone_pose_rotation(k)
    if r.angle_to(prior_pose[k])>.001:pose_changes+=1
    prior_pose[k]=r
   if prior.distance_to(npc.global_position)>.025:translated+=1
   prior=npc.global_position
 if pose_changes<10 or translated<4 or not npc.is_on_floor():printerr("NORTH WARD walker animation failure ",pose_changes," ",translated," ",npc.global_position);quit(2);return
 var seller_count:=0
 for n in crew.sellers:
  if n.is_on_floor() and n.anim!=null and n.visible:seller_count+=1
 if seller_count!=3:printerr("NORTH WARD sellers not grounded ",seller_count);quit(2);return
 print("NORTH WARD LIFE ",pose_changes," moving bone samples, ",translated," translated samples, ",seller_count," grounded sellers")
 # A real local button press at the first vendor uses the existing game's
 # gold/reward backend, not a direct call or a decorative mannequin.
 var bakery:Node3D=ward.shops[0];var interior:Vector3=bakery.get_meta("interior")
 p.global_position=interior+Vector3.UP*.12;p.velocity=Vector3.ZERO;p.frozen=false;p.forced={"move":Vector3.ZERO}
 for i in 150:await physics_frame
 var economy=root.get_node("/root/Game");economy.add_gold(5)
 var balance:int=economy.gold;var sales:int=game.folk.sales
 p.forced={"move":Vector3.ZERO,"interact":true}
 for i in 2:await physics_frame
 p.forced={"move":Vector3.ZERO}
 for i in 40:await physics_frame
 if game.folk.sales!=sales+1 or economy.gold!=balance-2:
  printerr("NORTH WARD vendor interaction failure ",game.folk.sales-sales," gold ",economy.gold,"/",balance);quit(2);return
 print("NORTH WARD SALE PASS real bakery interaction, 2 gold")
 if "--life" in OS.get_cmdline_user_args():
  p.global_position=Vector3(0,3,0)
  for i in 60:await physics_frame
  if crew.awake:printerr("NORTH WARD distant sleep fail");quit(2);return
  print("NORTH WARD LIFE PASS")
  game.queue_free();await process_frame;quit();return
 for k in 2:
  p=pets[k];other=pets[1-k];other.frozen=true;other.global_position=Vector3(0,3,0)
  p.frozen=true
  if p.rig:p.rig.stop_now()
  p.global_position=points[0]+Vector3.UP*.18;p.velocity=Vector3.ZERO;p._unassisted_drop_start=INF;p.forced={"move":Vector3.ZERO};p.frozen=false
  for i in 10:await physics_frame
  respawns[p]=0;p.respawned.connect(func():respawns[p]+=1)
  for i in points.size():
   if not await walk(p,points[i],i):quit(4);return
   if i%15==0:print("NORTH WALK ",p.char_name," ",i," ",p.global_position)
  print("NORTH WARD FULL WALK PASS ",p.char_name)
 for pet in pets:pet.frozen=true;pet.global_position=Vector3(0,3,0)
 for i in 70:await physics_frame
 if crew.awake:printerr("NORTH WARD distant sleep fail");quit(2);return
 print("NORTH WARD PASS both heroes and distant sleep")
 game.queue_free();await process_frame;quit()
