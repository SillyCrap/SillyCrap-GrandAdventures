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
   printerr("WILLOW unintended transfer ",p.char_name," ",prev," -> ",p.global_position);return false
  prev=p.global_position
  if delta.length()<best-.02:best=delta.length();last=frame
  if frame-last>120:break
 var hits:Array=[]
 for j in p.get_slide_collision_count():
  var c:=p.get_slide_collision(j)
  hits.append([c.get_collider().get_path(),c.get_normal(),c.get_position()])
 printerr("WILLOW STALL ",p.char_name," index ",index," at ",p.global_position," goal ",dest," ",hits)
 return false
func link(result:Array[Vector3],a:Vector3,b:Vector3)->bool:
 var n:=maxi(1,ceili(Vector2(a.x,a.z).distance_to(Vector2(b.x,b.z))/.95))
 for i in range(1,n+1):
  var q:=a.lerp(b,float(i)/n);var at:=floor_at(q)
  if not at.is_finite():printerr("WILLOW no floor ",q);return false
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
 for i in 40:await physics_frame
 pets=[game.player(1).pet,game.player(2).pet];space=root.world_3d.direct_space_state
 var ward=game.level.valley.bog.willow_village
 if not is_instance_valid(ward) or ward.huts.size()!=6 or ward.doors.size()!=5:printerr("WILLOW hamlet missing");quit(2);return
 var crew=game.folk.get_node_or_null("WillowBankVillageLife")
 if not is_instance_valid(crew) or crew.residents.size()!=5:printerr("WILLOW locals missing");quit(2);return
 var lane:Array=ward.LANE;var y_at:=func(p:Vector2)->Vector3:return Vector3(p.x,ward.height(p),p.y)
 var points:Array[Vector3]=[floor_at(y_at.call(lane[0]))]
 var detours:Dictionary={}
 for shop in ward.huts:
  if not shop.has_meta("walk_in"):continue
  var door:Vector3=shop.get_meta("door_toe");var inside:Vector3=shop.get_meta("interior")
  var p:=Vector2(door.x,door.z);var select:=-1;var frac:=0.;var dist:=INF
  for i in lane.size()-1:
   var a:Vector2=lane[i];var b:Vector2=lane[i+1];var axis:=b-a;var v:=clampf((p-a).dot(axis)/axis.length_squared(),0.,1.)
   if p.distance_squared_to(a+axis*v)<dist:dist=p.distance_squared_to(a+axis*v);select=i;frac=v
  if not detours.has(select):detours[select]=[]
  detours[select].append([frac,door,inside,shop.name])
 for i in lane.size()-1:
  var a:Vector3=y_at.call(lane[i]);var b:Vector3=y_at.call(lane[i+1]);var prior:=a
  var entries:Array=detours.get(i,[]);entries.sort_custom(func(x,y):return x[0]<y[0])
  for row in entries:
   var where:=a.lerp(b,float(row[0]));var door:Vector3=row[1];var inside:Vector3=row[2]
   print("WILLOW DOOR ",row[3]," ",where," -> ",door," -> ",inside)
   if not link(points,prior,where) or not link(points,where,door) or not link(points,door,inside) or not link(points,inside,door) or not link(points,door,where):quit(2);return
   prior=where
  if not link(points,prior,b):quit(2);return
 # Actual native players traverse the whole lane including open interiors.
 for k in 2:
  var p=pets[k];var other=pets[1-k];other.frozen=true;other.global_position=Vector3(0,3,0)
  p.global_position=points[0]+Vector3.UP*.16;p.velocity=Vector3.ZERO;p._unassisted_drop_start=INF;p.frozen=false;p.forced={"move":Vector3.ZERO}
  for i in 12:await physics_frame
  respawns[p]=0;p.respawned.connect(func():respawns[p]+=1)
  for i in points.size():
   if not await walk(p,points[i],i):quit(4);return
   if i%25==0:print("WILLOW WALK ",p.char_name," ",i," ",p.global_position)
  print("WILLOW WALK PASS ",p.char_name," ",points.size()," floor samples")
 # Native resident movement, with real bones and vendor position.
 var p=pets[0];p.global_position=y_at.call(lane[5])+Vector3.UP*.10;p.velocity=Vector3.ZERO;p.frozen=false;p.forced={"move":Vector3.ZERO}
 for i in 35:await physics_frame
 if not crew.awake:printerr("WILLOW did not wake");quit(5);return
 var npc=crew.walkers[0];var rig:Skeleton3D=npc.find_children("*","Skeleton3D",true,false)[0];var old:Array[Quaternion]=[];var moved:=0;var bones:=0;var prior:Vector3=npc.global_position
 for i in rig.get_bone_count():old.append(rig.get_bone_pose_rotation(i))
 for j in 420:
  await physics_frame
  if j%10:continue
  if prior.distance_to(npc.global_position)>.025:moved+=1
  prior=npc.global_position
  for i in rig.get_bone_count():
   var q:=rig.get_bone_pose_rotation(i)
   if q.angle_to(old[i])>.001:bones+=1
   old[i]=q
 if moved<4 or bones<10 or not npc.is_on_floor():printerr("WILLOW motion failure ",moved," ",bones);quit(5);return
 for vendor in crew.sellers:
  if not vendor.is_on_floor() or vendor.anim==null:printerr("WILLOW vendor is not grounded ",vendor.name);quit(5);return
 print("WILLOW LIFE PASS ",moved," motion samples, ",bones," bone changes, ",crew.sellers.size()," sellers")
 print("WILLOW VILLAGE PASS")
 game.queue_free();await process_frame;quit()
