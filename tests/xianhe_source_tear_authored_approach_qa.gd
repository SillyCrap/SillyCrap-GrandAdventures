extends SceneTree
## Owner confirmed original High Lake Great Bridge. Real source tear
## approach survey only; no marker, device grant, portal, reward or Main.
const ROCK=preload("res://scripts/world/mountain_rock.gd")
const SKIN=preload("res://scripts/land/skin.gd")
const DRESS=preload("res://scripts/land/dress.gd")
const LAND=preload("res://scripts/high_lake_landform.gd")
const MARKET=preload("res://scripts/high_lake_market_plan.gd")
const REG=preload("res://scripts/world/alternate_dimension_location_registry.gd")
const SURVEY=preload("res://scripts/world/monk_capture_site_survey.gd")
const BOUNDS=Rect2(-135.,-895.,160.,155.)
const GRIDS=[Rect2(-72.,-875.,51.,37.),Rect2(-94.,-805.,50.,38.)]
const TRACE_MARGIN=Vector2(.95,.95)
var level
var high
var lake
var rail
var things
var ground:StaticBody3D
var space:PhysicsDirectSpaceState3D
var rows=[]
var labels:Array[String]=[]
var cache={}
var vex={}
var good=0
var bad=0
var respawns=0
func _initialize():create_timer(650.).timeout.connect(quit.bind(2));run.call_deferred()
func check(ok:bool,label:String):good+=int(ok);bad+=int(not ok);print("XIANHE ACTUAL SOURCE TEAR ","PASS " if ok else "FAIL ",label)
func run():
 seed(42)
 level=load("res://scripts/level.gd").new();root.add_child(level)
 high=load("res://scripts/high_mountain.gd").new();high.name="HighMountain";level.high=high;level.add_child(high)
 high.w=int((high.X1-high.X0)/high.STEP)+1;high.d=int((high.Z1-high.Z0)/high.STEP)+1
 high.rock=load(ROCK.FILE);high.rock.ours();high.fine=high.rock.h;high.fine_x=roundi((high.X0-high.rock.from.x)/high.rock.step);high.fine_z=roundi((high.Z0-high.rock.from.y)/high.rock.step)
 var land=Node3D.new();land.name="Land";high.add_child(land)
 ground=StaticBody3D.new();ground.name="Ground";land.add_child(ground);ground.add_to_group("land")
 var it=high.rock.land();var count=0
 for q in high.rock.cells:
  var a:AABB=q[0].get_aabb()
  if not Rect2(a.position.x,a.position.z,a.size.x,a.size.z).intersects(BOUNDS):continue
  SKIN.show(land,ground,q,it.skin(),SKIN.CELL*high.rock.step);count+=1
 things=DRESS.make_things(it,land)
 for k in DRESS.chosen(it):
  if k.get("near",false) or not high.rock.strewn.has(k.name):continue
  var paint=DRESS.material(it,k)
  for q in high.rock.strewn[k.name]:
   if not q[2].any(func(row):return BOUNDS.grow(12).has_point(Vector2(row[0].origin.x,row[0].origin.z))):continue
   DRESS.put_batch(it,land,things,k,q,paint)
 # Include native carved mouths, not just the visible terrain cells.
 var mouth=StaticBody3D.new();mouth.name="RockAroundMine";mouth.add_to_group("land")
 var shape=CollisionShape3D.new();var solid=ConcavePolygonShape3D.new()
 solid.set_faces(load("res://scripts/land/collision_faces.gd").extract(high.rock.notes.mouths))
 shape.shape=solid;mouth.add_child(shape);high.add_child(mouth)
 print("MOUNT ",count," cells ",things.list.size()," scatter")
 lake=load("res://scripts/high_lake_adventure.gd").new().build(high);high.add_child(lake)
 rail=load("res://scripts/high_lake_rail_crossing.gd").new().build(high);high.add_child(rail)
 for node in level.find_children("*","Node",true,false):
  node.set_process(false);node.set_physics_process(false)
 for i in 8:await physics_frame
 space=level.get_world_3d().direct_space_state
 await load("res://scripts/upper_route_checkpoints.gd").install(level,["great_wall_lakeshore"])
 var actual=REG.resolve_owner(level,"bridge")
 check(actual==lake.get_node_or_null("LakeInletBridge") and actual.get_meta("stone_span_m")==40. and actual.get_meta("open_water_arches")==3 and REG.site_for("bridge").get("return_fire")=="" and root.get_node_or_null("Main")==null,"actual owner-confirmed native High Lake bridge three-arch source, no public capture return or campaign")
 for row in things.list:_visual("original baked terrain scatter",things.global_transform*row[4],row[1].mesh)
 var kit:Array=load("res://scripts/terrain.gd").pine_kit();var chunks=load("res://scripts/pine_render_chunks.gd")
 var source_tree_rows=0
 for pair in [["market_tree_seats","SnowJungleMarketTreeCanopy"],["shore_pine_seats","BackcountrySnowPineStands"]]:
  var recorded:Array=lake.get_meta(pair[0],[]);var group=lake.get_node_or_null(pair[1])
  if kit.is_empty() or not is_instance_valid(group) or chunks.instance_count(group)!=recorded.size():check(false,"actual source pine transform metadata/count parity "+pair[0]);await finish();return
  for tf in recorded:_visual("authentic source "+pair[0],lake.global_transform*tf,kit[0]);source_tree_rows+=1
 for base in [lake,rail]:
  for n in base.find_children("*","MeshInstance3D",true,false):
   if n.mesh!=null:_visual(str(n.get_path()),n.global_transform,n.mesh)
  for n in base.find_children("*","MultiMeshInstance3D",true,false):
   if n.name=="TexturedWinterNurseryPots":
    var recorded:Variant=n.get_parent().get("_native_planters")
    if not recorded is Array or recorded.size()!=n.multimesh.instance_count:check(false,"actual source nursery pot transform metadata parity");await finish();return
    for tf in recorded:_visual("authentic source market pot",n.global_transform*tf,n.multimesh.mesh)
   # East cottage forest author source begins x>=100, outside both
   # western landing study grids. Market and shore canopy are exact above.
   # SpentRailSparks is atmospheric original source only, not a solid prop.
 check(source_tree_rows>20,"actual source market/shore pines exact metadata/count and original mesh triangle records")
 print("XIANHE ACTUAL SOURCE VISUAL RECORDS ",rows.size()," original scatter ",things.list.size())
 var nodes={};var marker_surfaces={};var native_n=0
 for grid in GRIDS:
  for z in range(int(grid.position.y*2.),int(grid.end.y*2.)+1):
   for x in range(int(grid.position.x*2.),int(grid.end.x*2.)+1):
    var p=Vector2(x,z)*.5;var f=floor_point(p)
    if f.is_empty():continue
    marker_surfaces[Vector2i(x,z)]=f.position
    if not physical_fit(f.position,.60,1.55):continue
    nodes[Vector2i(x,z)]=f.position;native_n+=1
 print("XIANHE ACTUAL SOURCE NATIVE GRAPH ",native_n," dry body-fit cells, ",marker_surfaces.size()," native marker surface cells")
 var road=[];var candidates=[];var reject={"near_road":0,"outside_deck":0,"market":0,"checkpoint":0,"marker_visual":0,"standing":0,"standing_slope":0,"standing_visual":0,"los":0}
 for k in nodes:
  var p:Vector3=nodes[k]
  if route_distance(Vector2(p.x,p.z))<1.25:road.append(k)
 var marker_options=[]
 for k in marker_surfaces:
  var p:Vector3=marker_surfaces[k];var v=Vector2(p.x,p.z);var distance=route_distance(v)
  if distance<1.65 or distance>3.6:reject.near_road+=1;continue
  if (p.z>-841.5 and p.z<-793.0) or p.y<LAND.LAKE_Y+1.2:reject.outside_deck+=1;continue
  if not original_market_clear(v):reject.market+=1;continue
  var fire=level.get_node_or_null("GreatWallLakeshoreFire")
  if is_instance_valid(fire) and v.distance_to(Vector2(fire.global_position.x,fire.global_position.z))<5.5:reject.checkpoint+=1;continue
  # Authentic non-solid tear geometry fits a .90m footprint and .90m
  # height. It is not a player pad and never blocks native movement.
  if not clear_visual(p,.45,.90):reject.marker_visual+=1;continue
  marker_options.append({"at":p,"key":k,"distance":distance})
 marker_options.sort_custom(func(a,b):return absf(a.distance-2.10)<absf(b.distance-2.10))
 print("XIANHE ACTUAL NATIVE MARKER OPTIONS ",marker_options.size()," original roads ",road.size())
 var selected={};var selected_path:Array=[]
 var valid_stance_count=0
 var stand_cache={}
 for marker in marker_options:
  var p:Vector3=marker.at
  for dz in range(-5,6):
   for dx in range(-5,6):
    var k:Vector2i=marker.key+Vector2i(dx,dz)
    if not nodes.has(k):continue
    var stand:Vector3=nodes[k]
    var gap=stand.distance_to(p)
    if gap<.65 or gap>2.30 or absf(stand.y-p.y)>1.3:continue
    # Independent actual owner return footprint, not marker footprint;
    # broad physical capsule and exact visual clearance at that stance.
    if not stand_cache.has(k):
     var ok=true;var lo=INF;var hi=-INF
     for offz in [-.55,0.,.55]:
      for offx in [-.55,0.,.55]:
       var f=floor_point(Vector2(stand.x+offx,stand.z+offz))
       if f.is_empty():ok=false;continue
       lo=minf(lo,f.position.y);hi=maxf(hi,f.position.y)
     var slope_ok=ok and hi-lo<=.34
     var vis_ok=slope_ok and clear_visual(stand,.65,1.9+hi-lo)
     if not slope_ok:reject.standing_slope+=1
     elif not vis_ok:
      reject.standing_visual+=1
      if reject.standing_visual<=10:
       var box=AABB(stand+Vector3(-.65,.10,-.65),Vector3(1.30,1.9+hi-lo,1.30))
       for q in rows.size():
        if SURVEY.visually_blocked([rows[q]],box,cache):print("XIANHE STANDING VISUAL WITNESS ",stand," ",labels[q]," relief ",hi-lo);break
     stand_cache[k]=slope_ok and vis_ok
    if not stand_cache[k]:reject.standing+=1;continue
    if not space.intersect_ray(PhysicsRayQueryParameters3D.create(stand+Vector3.UP*.85,p+Vector3.UP*.70,1|8)).is_empty():reject.los+=1;continue
    valid_stance_count+=1
    # The authored bridge-to-lakeshore connector previously passed actual
    # both-Pet uninterrupted roundtrip. Test a real approach along that
    # exact source road, not a more conservative abstract capsule graph.
    var path=authored_approach(stand)
    if path.size()<3:continue
    # Genuine distinct native approached pose; a marker can sit beside
    # public road while actor remains on its unobstructed edge.
    candidates.append({"key":k,"at":p,"stand":stand,"distance":marker.distance,"gap":gap,"path":path})
  if candidates.size()>45:break
 candidates.sort_custom(func(a,b):return a.path[0].distance_to(LAND.BRIDGE_NORTH)<b.path[0].distance_to(LAND.BRIDGE_NORTH))
 print("XIANHE ACTUAL SOURCE SEPARATE MARKER/STAND CANDIDATES ",candidates.size()," valid stand and LOS ",valid_stance_count," first ",candidates.slice(0,5)," rejected ",reject)
 if not candidates.is_empty():
  selected=candidates[0];selected_path=selected.path
 check(not selected.is_empty(),"actual native local hidden tear/return-body reserve and real connected source road found")
 if selected.is_empty():await finish();return
 var line:Array=[]
 for pt in selected_path:line.append(pt)
 print("XIANHE ACTUAL SELECTED SOURCE TEAR ",selected," native source road route ",line)
 check(line.size()>=3 and selected.stand.distance_to(selected.at)>.60,"actual separate road shoulder owner stance and hidden non-solid tear, not bridge deck or source market")
 for who in ["stiffles","larry"]:
  var p=load("res://scripts/pet.gd").new();p.setup(who,"p1_");p.controlled=true;root.add_child(p);respawns=0;p.respawned.connect(func():respawns+=1)
  p.global_position=line[0]+Vector3.UP*.12;p.velocity=Vector3.ZERO;p.forced={"move":Vector3.ZERO}
  for i in 18:await physics_frame
  check(p.is_on_floor(),who+" real original controllable body on actual public connector start")
  var forward=await walk_route(p,line);check(forward,who+" real mapped native road to secluded candidate and no teleport")
  # Personal return at exact recorded owner pose: the physical current
  # caster's nine actual rotated footprint rays, not nine separate seats.
  var fit=actual_body_fit(p,p.global_position)
  check(fit,who+" exact native arrived owner return body and nine footprint floor rays fit")
  var actual_los=space.intersect_ray(PhysicsRayQueryParameters3D.create(p.global_position+Vector3.UP*.85,selected.at+Vector3.UP*.70,1|8,[p.get_rid()]))
  check(p.global_position.distance_to(selected.at)<2.6 and actual_los.is_empty(),who+" actual native separate tear reach and unobstructed source LOS")
  print("XIANHE ACTUAL REACHED SOURCE POSE ",who," ",p.global_position," marker ",selected.at," selected stand ",selected.stand)
  if forward:
   var back=line.duplicate();back.reverse();check(await walk_route(p,back),who+" actual reverse from concealed tear candidate to original public road")
  check(respawns==0,who+" no ordinary respawn or new checkpoint")
  p.queue_free();p=null
  for i in 8:await physics_frame
 check(REG.site_for("bridge").get("return_fire")=="" and level.find_children("DevCaptureBeast_*","Node",true,false).is_empty(),"actual original public registry not yet enabled, no source changes")
 await finish()
func _visual(label:String,tf:Transform3D,mesh:Mesh):
 if is_instance_valid(mesh):SURVEY._visual_add(rows,tf,mesh);labels.append(label)
func floor_point(v:Vector2,exclude:Array[RID]=[])->Dictionary:
 var y:float=high.land_face_y(v.x,v.y)
 var q=PhysicsRayQueryParameters3D.create(Vector3(v.x,y+4.,v.y),Vector3(v.x,y-5.,v.y),1,exclude)
 var h=space.intersect_ray(q)
 return h if not h.is_empty() and h.collider==ground and h.normal.y>=.81 and h.position.y>LAND.LAKE_Y+.65 else {}
func authored_approach(stand:Vector3)->Array:
 var best=[]
 var distance=INF
 for route in [LAND.LAKE_DESCENT,LAND.NORTH_PATH,LAND.SOUTH_PATH,LAND.SOUTH_STONE_APPROACH]:
  for i in range(1,route.size()):
   var a:Vector3=route[i-1];var b:Vector3=route[i]
   var v=Vector2(stand.x,stand.z);var x=Vector2(a.x,a.z);var y=Vector2(b.x,b.z)
   var q=Geometry2D.get_closest_point_to_segment(v,x,y)
   var off=v.distance_to(q)
   if off>1.55 or off>=distance:continue
   var direction=(x-q).normalized() if q.distance_to(x)>3.1 else (y-q).normalized()
   if direction.length()<.9:continue
   var seed=q+direction*3.0
   var h=floor_point(seed);var h2=floor_point(q)
   if h.is_empty() or h2.is_empty() or not clear_visual(h.position,.60,1.75) or not clear_visual(h2.position,.60,1.75):continue
   best=[h.position,h2.position,stand];distance=off
 return best
func actual_body_fit(p,at:Vector3)->bool:
 var support=floor_point(Vector2(at.x,at.z),[p.get_rid()])
 if support.is_empty() or not p.col.shape is BoxShape3D:return false
 var half:Vector3=p.col.shape.size*.5
 var hi:float=support.position.y;var lo:float=hi
 for x in [-half.x,0.,half.x]:
  for z in [-half.z,0.,half.z]:
   var off:Vector3=p.col.global_basis*Vector3(x,0.,z)
   var f=floor_point(Vector2(at.x+off.x,at.z+off.z),[p.get_rid()])
   if f.is_empty():return false
   hi=maxf(hi,f.position.y);lo=minf(lo,f.position.y)
 if hi-lo>.34:return false
 var q=PhysicsShapeQueryParameters3D.new();q.shape=p.col.shape;q.collision_mask=1|8|(1<<22);q.exclude=[p.get_rid()]
 q.transform=p.col.global_transform;q.transform.origin+=Vector3(at.x,hi+.065,at.z)-p.global_position
 return space.intersect_shape(q,1).is_empty()
func physical_fit(p:Vector3,r:float,height:float)->bool:
 var shape=CapsuleShape3D.new();shape.radius=r;shape.height=height
 var q=PhysicsShapeQueryParameters3D.new();q.shape=shape;q.collision_mask=1|8;q.transform=Transform3D(Basis.IDENTITY,p+Vector3.UP*(height*.5+.055))
 return space.intersect_shape(q,1).is_empty()
func clear_visual(p:Vector3,r:float,height:float)->bool:
 return not SURVEY.visually_blocked(rows,AABB(p+Vector3(-r,.10,-r),Vector3(r*2.,height,r*2.)),cache)
func route_distance(p:Vector2)->float:
 var distance=INF
 for route in [LAND.NORTH_PATH,LAND.LAKE_DESCENT,LAND.SOUTH_PATH,LAND.SOUTH_STONE_APPROACH,LAND.NORTH_STONE_APPROACH,LAND.VIEW_WEST,MARKET.PASSAGE]:
  distance=minf(distance,LAND.sample(p,route).x)
 return distance
func original_market_clear(p:Vector2)->bool:
 for row in MARKET.MARKET_ROWS:
  if p.distance_to(Vector2(row[0].x,row[0].z))<4.6:return false
 return true
func path_to_road(start:Vector2i,nodes:Dictionary,road:Array)->Array:
 var queue:Array=[start];var prev={};prev[start]=null;var index=0;var end=Vector2i(99999,99999)
 while index<queue.size():
  var k:Vector2i=queue[index];index+=1
  if road.has(k):end=k;break
  for d in [Vector2i.RIGHT,Vector2i.LEFT,Vector2i.UP,Vector2i.DOWN,Vector2i(1,1),Vector2i(-1,1),Vector2i(1,-1),Vector2i(-1,-1)]:
   var n=k+d
   if not nodes.has(n) or prev.has(n) or absf(nodes[n].y-nodes[k].y)>.50:continue
   if d.x!=0 and d.y!=0 and (not nodes.has(k+Vector2i(d.x,0)) or not nodes.has(k+Vector2i(0,d.y))):continue
   if not vex.has(n):vex[n]=clear_visual(nodes[n],.62,1.85)
   if not vex[n]:continue
   var m=nodes[k].lerp(nodes[n],.5);var f=floor_point(Vector2(m.x,m.z))
   if f.is_empty() or not physical_fit(f.position,.56,1.5) or absf(f.position.y-m.y)>.30 or not clear_visual(f.position,.55,1.75):continue
   prev[n]=k;queue.append(n)
  if queue.size()>1000:break
 if end.x==99999:return []
 var path:Array=[];var cursor:Variant=end
 while cursor!=null:path.append(cursor);cursor=prev[cursor]
 return path
func walk_route(p,route:Array)->bool:
 for pt:Vector3 in route:
  var v=Vector2(pt.x,pt.z);var f=floor_point(v,[p.get_rid()])
  if f.is_empty():return false
  var target:Vector3=f.position;var reached=false
  for i in 480:
   var d=(target-p.global_position).slide(Vector3.UP)
   if respawns>0 or p.fainted or p.death_active:return false
   if d.length()<.19 and absf(target.y-p.global_position.y)<.36 and p.is_on_floor():reached=true;break
   p.forced={"move":d.normalized()*clampf(d.length()*.68,.14,.65)};await physics_frame
  if not reached:print("XIANHE ACTUAL SOURCE NATIVE WALK STALL ",p.who," ",p.global_position," -> ",target);return false
 p.forced={"move":Vector3.ZERO};return true
func finish():
 print("XIANHE ACTUAL SOURCE TEAR SUMMARY ",good,"/",good+bad)
 if is_instance_valid(level):level.queue_free()
 level=null;high=null;lake=null;rail=null;things=null;ground=null;space=null;rows.clear();cache.clear()
 _finish_exit.call_deferred(int(bad>0))
func _finish_exit(status:int):
 var fx=root.get_node_or_null("Sfx")
 if is_instance_valid(fx):
  for child in fx.get_children():
   if child is AudioStreamPlayer or child is AudioStreamPlayer3D:child.stop();child.stream=null
 for i in 20:await process_frame
 quit(status)
