extends SceneTree
## Actual Main: starting plaza to upper terrace via all three original risers.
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
   printerr("LANTERN ASCENT unintended transfer ",p.char_name," ",prev," -> ",p.global_position);return false
  prev=p.global_position
  if delta.length()<best-.02:best=delta.length();last=frame
  if frame-last>120:break
 var hits:Array=[]
 for j in p.get_slide_collision_count():
  var c:=p.get_slide_collision(j)
  hits.append([c.get_collider().get_path(),c.get_normal(),c.get_position()])
 printerr("LANTERN ASCENT STALL ",p.char_name," index ",index," at ",p.global_position," goal ",dest," ",hits)
 return false
func run()->void:
 seed(42)
 game=load("res://scenes/main.tscn").instantiate();game.force_mobile_budget=true
 root.add_child(game);current_scene=game
 while not game.is_processing() or game.pause==null:await process_frame
 game.start(1,0)
 var original_ralph=game.folk.by_name.get("Ralph")
 if not is_instance_valid(original_ralph) or original_ralph.home.distance_to(Vector3(0,.8,-16.5))>.04:printerr("LANTERN original Ralph home changed");quit(2);return
 # Match the stock physics suite: keep original NPC nodes but step them aside.
 for n in game.folk.all:n.set_played(true)
 game.level.town_ext.sky.next_straggle=INF
 for w in game.level.town_ext.dolphins.whales:w.pass_t=INF
 for pu in game.powerups:
  pu.visible=false;pu.gone_until=INF;pu.set_deferred("monitoring",false)
 for i in 35:await physics_frame
 pets=[game.player(1).pet,game.player(2).pet];space=root.world_3d.direct_space_state
 var points:Array[Vector3]=[]
 for z in range(6,-34,-1):
  var y:=0. if z>-14 else (.8 if z>-20 else (1.6 if z>-26 else 2.4))
  var p:=floor_at(Vector3(0,y,z))
  if not p.is_finite():printerr("LANTERN missing route floor ",z);quit(2);return
  points.append(p)
 var baseline:bool="--baseline" in OS.get_cmdline_user_args()
 if "--sample" in OS.get_cmdline_user_args():
  var terrain=game.level.terrain
  var file:=FileAccess.open("/tmp/lantern-commons-native-terrain.bin",FileAccess.WRITE)
  file.store_var({"heights":terrain.heights,"w":terrain.w,"d":terrain.d,"floors":terrain.floors,"vertices":terrain.visual_surface_vertices()});file.close()
 if not baseline:
  var jar:Node3D
  for pot in get_nodes_in_group("honeypot"):
   if pot.collectible_id=="pot:0:-2200":jar=pot;break
  if not is_instance_valid(jar) or absf(jar.global_position.x-2.15)>.03 or absf(jar.global_position.y-1.6)>.05 or absf(jar.global_position.z+22)>.03:
   printerr("LANTERN original honey key or planted verge jar missing");quit(2);return
  var ascent:Node3D=game.level.get_node_or_null("LanternCommonsAscent")
  if ascent==null or ascent.get_meta("flight_count",0)!=3:printerr("LANTERN production flights missing");quit(2);return
  var samples:=0;var min_normal:=1.;var max_error:=0.
  for f in 3:
   var body=ascent.get_node("CommonsFlight%d"%(f+1))
   var toe:Vector3=body.get_meta("toe");var crest:Vector3=body.get_meta("crest")
   var width:float=body.get_meta("width")
   var end_:float=body.get_meta("landing_end")
   for i in range(1,12):
    var center:=toe.lerp(crest,float(i)/12.)
    for frac:float in [-.32,0.,.32]:
     var at:=center+Vector3.RIGHT*width*frac
     var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*.32,at-Vector3.UP*.32,1))
     if hit.is_empty() or hit.collider!=body:printerr("LANTERN missing smooth stair ",f," ",at,hit);quit(2);return
     max_error=maxf(max_error,absf(hit.position.y-at.y));min_normal=minf(min_normal,hit.normal.y);samples+=1
   for z:float in [crest.z-.10,(crest.z+end_)*.5,end_+.10]:
    var at:=Vector3(0,crest.y,z)
    var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*.20,at-Vector3.UP*.20,1))
    if hit.is_empty() or absf(hit.position.y-crest.y)>.04:printerr("LANTERN landing lip ",f," ",at,hit);quit(2);return
  if min_normal<.88 or max_error>.04:printerr("LANTERN stair profile ",min_normal," ",max_error);quit(2);return
  var snow=game.level.snow_ground
  var treads=ascent.get_node("IndividualTreadSlabs")
  var mat:ShaderMaterial=treads.material_override
  if mat.get_shader_parameter("commons_trail")!=snow.texture or mat.get_shader_parameter("commons_use_pages"):
   printerr("LANTERN headless treads not bound to actual snow atlas");quit(2);return
  var q:=Vector3(1.,.32,-12.4);var px:Vector2i=Vector2i(snow._px(q))
  var original:float=snow.image.get_pixelv(px).r
  snow.stamp(q,.26,.62);snow._upload_trail()
  if snow.image.get_pixelv(px).r<=original+.10:printerr("LANTERN tread snow did not receive real atlas stamp");quit(2);return
  print("LANTERN STRUCTURE ",samples," native ramp rays; slope normal ",min_normal," max height error ",max_error,"; 9 landing rays, shared tracked snow, original Ralph and honey key")

 var fire=game.level.campfires[0]
 if fire.seat_pads.size()!=5:printerr("LANTERN spawn checkpoint lost");quit(2);return
 print("LANTERN ",points.size()," native floor samples with original five-seat fire ",fire.global_position)
 for k in (1 if baseline else 2):
  var p:CharacterBody3D=pets[k];var other:CharacterBody3D=pets[1-k]
  other.frozen=true;other.global_position=Vector3(3,3,8)
  p.frozen=true
  if p.rig:p.rig.stop_now()
  p.global_position=points[0]+Vector3.UP*.18;p.velocity=Vector3.ZERO;p._unassisted_drop_start=INF;p.forced={"move":Vector3.ZERO};p.frozen=false
  for i in 10:await physics_frame
  if p.global_position.distance_to(points[0])>1.2:printerr("LANTERN initial stage invalid ",p.char_name," ",p.global_position);quit(3);return
  respawns[p]=0;p.respawned.connect(func():respawns[p]+=1)
  for i in points.size():
   if not await walk(p,points[i],i):quit(4);return
   if i%5==0:print("LANTERN OUT ",p.char_name," ",i," ",p.global_position)
  for i in range(points.size()-2,-1,-1):
   if not await walk(p,points[i],i):quit(4);return
   if i%5==0:print("LANTERN BACK ",p.char_name," ",i," ",p.global_position)
  print("LANTERN ASCENT PASS ",p.char_name)
 game.queue_free();await process_frame;quit()
