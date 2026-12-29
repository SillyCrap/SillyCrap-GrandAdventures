extends SceneTree
## Rigorously read-only live Main source survey. All real architectural
## and terrain colliders are present; no detached incomplete reconstruction
## or new portal, checkpoint, quest, terrain or gameplay edits. Exact base
## contains four independently verified local dungeon source candidates.
const FACES:=preload("res://scripts/land/collision_faces.gd")
const POLICY:=preload("res://scripts/dungeons/dungeon_entry_policy.gd")
var HIGH
var ALF
var LAKE
var FROST
var CLUB
const REGION:=Rect2(38.,-755.,115.,80.)
const GRID:=.65
var main
var high
var source:Resource
var space:PhysicsDirectSpaceState3D
var ground_rids:Array[RID]=[]
var ignores:Array[RID]=[]
var body:BoxShape3D
var original_major:Array[AABB]=[]
var samples:Array[Vector3]=[]
var lines:Array=[]
var memo:Dictionary={}
var parent:Dictionary={}
var costs:Dictionary={}
func _initialize()->void:run.call_deferred()
func xz(v:Vector3)->Vector2:return Vector2(v.x,v.z)
func at(k:Vector2i)->Vector2:return REGION.position+Vector2(k)*GRID
func key(p:Vector2)->Vector2i:return Vector2i(((p-REGION.position)/GRID).round())
func regs()->Array:
 var road:Array=[];var mine:Array=[]
 for p:Vector3 in HIGH.TRAIL:road.append(Vector3(p.x,p.z,p.y))
 for p:Vector3 in HIGH.MINE_SPUR:mine.append(Vector3(p.x,p.z,p.y))
 return [road,mine,ALF.ROUTE,CLUB.ROUTE,CLUB.PUBLIC_CONNECTOR,LAKE.PATH,LAKE.SHORE,LAKE.VISTA_SPUR,LAKE.SOUTH_PATH,LAKE.NORTH_PATH,LAKE.LAKE_DESCENT,FROST.ROAD]
func road_distance(p:Vector2)->float:
 var gap:=INF
 for line:Array in lines:
  for i in range(line.size()-1):gap=minf(gap,p.distance_to(Geometry2D.get_closest_point_to_segment(p,xz(line[i]),xz(line[i+1]))))
 return gap
func ground(v:Vector2)->Dictionary:
 var y:float=high.land_face_y(v.x,v.y)
 var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(v.x,y+1.8,v.y),Vector3(v.x,y-1.2,v.y),1,ignores))
 if hit.is_empty() or hit.normal.y<.76:return {}
 # Entire selected survey stays on real original HighMountain floor;
 # exact existing non-terrain structures remain native obstacles.
 if ground_rids.has(hit.rid):return hit
 return {}
func fit(h:Dictionary)->bool:
 if h.is_empty():return false
 var q:=PhysicsShapeQueryParameters3D.new();q.shape=body;q.collision_mask=POLICY.BODY_MASK|16;var skip:Array[RID]=ignores.duplicate()
 skip.append_array(ground_rids);q.exclude=skip;q.transform=Transform3D(Basis.IDENTITY,h.position+Vector3.UP*(body.size.y*.5+.07))
 return space.intersect_shape(q,1).is_empty()
func node(k:Vector2i)->Dictionary:
 if memo.has(k):return memo[k]
 var p:=at(k);var h:Dictionary={}
 if REGION.has_point(p):
  h=ground(p)
  if h.is_empty() or h.position.y<105. or h.position.y>156. or not fit(h):h={}
 memo[k]=h;return h
func edge(a:Dictionary,b:Dictionary)->bool:
 if a.is_empty() or b.is_empty():return false
 var p:Vector3=a.position;var q:Vector3=b.position
 if absf(p.y-q.y)>tan(deg_to_rad(36.))*xz(p).distance_to(xz(q)):return false
 for t in [.25,.50,.75]:
  var v:=p.lerp(q,t);var h:=ground(xz(v))
  if h.is_empty() or absf(v.y-h.position.y)>.22 or not fit(h):return false
 return true
func actual_source_visual_reserve()->void:
 var dress=load("res://scripts/land/dress.gd");var land=source.land()
 for k:Dictionary in dress.chosen(land):
  if not source.strewn.has(k.name) or k.get("near",false):continue
  for batch:Array in source.strewn[k.name]:
   var mesh:Mesh=dress.meshes(land,k,false)[batch[0]]
   for item:Array in batch[2]:
    var pose:Transform3D=item[0];var b:=pose*mesh.get_aabb()
    if not REGION.grow(10.).has_point(xz(pose.origin)):continue
    if k.get("trees",false) or (k.get("rock",false) and maxf(b.size.x,b.size.z)>1.9):original_major.append(b)
 # Native all other actual authored architecture stays untouched. Include
 # small/medium actual rendered nonterrain geometry bounds in addition
 # to actual collision, but do not mistake world-sized terrain/tints for
 # a local prop. Actual broader venue/floor plans also remain protected.
 var terrain_node:Node3D=high.get_node("Land")
 for g:MeshInstance3D in main.level.find_children("*","MeshInstance3D",true,false):
  if terrain_node.is_ancestor_of(g) or g.mesh==null:continue
  var b:=g.global_transform*g.mesh.get_aabb()
  if not REGION.grow(12.).intersects(Rect2(b.position.x,b.position.z,b.size.x,b.size.z)):continue
  if b.size.y>.45 and b.size.x<55. and b.size.z<55.:original_major.append(b)
 print("LIVE late source exact visual native reserve bounds ",original_major.size())
func public_sources()->void:
 for line:Array in lines:
  for i in range(line.size()-1):
   var a:Vector3=line[i];var z:Vector3=line[i+1];var n:=maxi(1,ceili(a.distance_to(z)/1.4))
   for k in range(n+1):
    var p:=a.lerp(z,float(k)/n)
    if not REGION.grow(15.).has_point(xz(p)):continue
    var hit:=ground(xz(p))
    if not hit.is_empty() and absf(hit.position.y-p.y)<1.:samples.append(hit.position)
func graph()->void:
 var queue:Array[Vector2i]=[]
 for p:Vector3 in samples:
  var k:=key(xz(p))
  if parent.has(k):continue
  var a:=node(k)
  if not a.is_empty():parent[k]=k;costs[k]=0.;queue.append(k)
 print("DRAGON actual public eyes ",samples.size()," native route seeds ",queue.size())
 var i:=0
 while i<queue.size():
  var k:=queue[i];i+=1;var a:=node(k)
  for off:Vector2i in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1),Vector2i(1,1),Vector2i(-1,-1),Vector2i(1,-1),Vector2i(-1,1)]:
   var n:=k+off
   if parent.has(n):continue
   var b:=node(n)
   if not edge(a,b):continue
   parent[n]=k;costs[n]=float(costs[k])+a.position.distance_to(b.position);queue.append(n)
 print("DRAGON original native connected graph ",parent.size()," / ",memo.size())
func route(k:Vector2i)->Array:
 var out:Array=[]
 while parent.has(k):
  out.push_front(node(k).position)
  if parent[k]==k:break
  k=parent[k]
 return out
func sight(p:Vector3)->Dictionary:
 var total:=0;var core:=0;var roof:=0
 for eye:Vector3 in samples:
  if eye.distance_to(p)>45.:continue
  for h:float in [1.45,2.30]:
   var from:=eye+Vector3.UP*h;total+=1
   core+=int(space.intersect_ray(PhysicsRayQueryParameters3D.create(from,p+Vector3.UP*1.65,POLICY.BODY_MASK,ignores)).is_empty())
   roof+=int(space.intersect_ray(PhysicsRayQueryParameters3D.create(from,p+Vector3.UP*3.95,POLICY.BODY_MASK,ignores)).is_empty())
 return {"total":total,"core":core,"roof":roof}
func protected(p:Vector2)->bool:
 # Existing farm/yard and every authored crop field, route, gate, kettle
 # and farm-facing plateau are protected, including the raid/market area.
 if ALF.FIELD.grow(12.).has_point(p) or p.distance_to(ALF.CENTRE)<23.:return true
 if road_distance(p)<8.:return true
 if FROST.CAMPUS.grow(10.).has_point(p):return true
 if ((p-LAKE.CENTER)/(LAKE.RADII+Vector2(10.,10.))).length()<1.:return true
 if p.distance_to(Vector2(LAKE.HOME.x,LAKE.HOME.z))<25.:return true
 for label:String in HIGH.PADS:
  var pad:Array=HIGH.PADS[label]
  if p.distance_to(Vector2(pad[0],pad[1]))<float(pad[3])+8.:return true
 return false
func footprint(p:Vector3,yaw:float)->Dictionary:
 var face:=Basis(Vector3.UP,yaw);var lo:=INF;var hi:=-INF;var bound:=AABB(p,Vector3.ZERO)
 for x:float in [-2.8,-1.4,0.,1.4,2.8]:
  for z:float in [-1.7,-.85,0.,.85,1.7,2.55,3.40]:
   var pt:=xz(p+face*Vector3(x,0,z))
   if protected(pt):return {}
   var h:=ground(pt)
   if h.is_empty() or not ground_rids.has(h.rid) or not fit(h):return {}
   lo=minf(lo,h.position.y);hi=maxf(hi,h.position.y);bound=bound.expand(Vector3(pt.x,p.y-.8,pt.y)).expand(Vector3(pt.x,p.y+4.5,pt.y))
 for b:AABB in original_major:
  if bound.intersects(b):return {}
 
 # A wider slope is only a candidate for genuinely visible authored
 # stone plinth/step design, not permission to admit an entrance.
 if hi-lo>1.90:return {}
 var pad:=ground(xz(p+face*Vector3(0,0,2.4)))
 if pad.is_empty() or not fit(pad):return {}
 return {"flat":hi-lo,"return":pad.position}
func finish(code:int)->void:
 main.queue_free();await process_frame;quit(code)
func run()->void:
 HIGH=load("res://scripts/high_mountain.gd");ALF=load("res://scripts/alf_farm.gd");LAKE=load("res://scripts/high_lake_landform.gd");FROST=load("res://scripts/frostbite_monastery_plan.gd");CLUB=load("res://scripts/boots_pants_plan.gd")
 main=load("res://scenes/main.tscn").instantiate();main.force_mobile_budget=true;root.add_child(main);current_scene=main;await process_frame;main.start(true)
 for i in 25:await physics_frame
 high=main.level.high;source=high.rock;var ground_body:StaticBody3D=high.get_node("Land/Ground")
 ground_rids.append(ground_body.get_rid());var p1=main.player(1).pet;var p2=main.player(2).pet;ignores.append(p1.get_rid());ignores.append(p2.get_rid());body=BoxShape3D.new()
 var a:Vector3=p1.col.shape.size;var b:Vector3=p2.col.shape.size;body.size=Vector3(maxf(a.x,b.x)+.14,maxf(a.y,b.y)+.14,maxf(a.z,b.z)+.14)
 space=root.get_world_3d().direct_space_state;lines=regs();actual_source_visual_reserve();public_sources();graph();var candidates:Array=[]
 for k:Vector2i in parent:
  var p:Vector3=node(k).position
  if protected(xz(p)) or not ground_rids.has(node(k).rid):continue
  for yaw:float in [0.,PI*.25,PI*.5,PI*.75,PI,PI*1.25,PI*1.5,PI*1.75]:
   var f:=footprint(p,yaw)
   if f.is_empty():continue
   var v:=sight(p)
   if int(v.total)<10:continue
   candidates.append({"p":p,"yaw":yaw,"pad":f["return"],"span":f.flat,"needs_authored_stone_grade":f.flat>1.15,"eyes":v,"road_gap":road_distance(xz(p)),"route":route(k)});break
 candidates.sort_custom(func(a,b):return float(a.eyes.core)/a.eyes.total<float(b.eyes.core)/b.eyes.total if a.eyes.core!=b.eyes.core else float(a.eyes.roof)/a.eyes.total<float(b.eyes.roof)/b.eyes.total)
 print("LIVE original late climb candidates ",candidates.size()," top ",candidates.slice(0,4))
 var f:=FileAccess.open("/tmp/dragon-late-climb-live-source-survey.json",FileAccess.WRITE);f.store_string(JSON.stringify({"candidates":candidates.slice(0,40),"native_connected":parent.size(),"native_queried":memo.size(),"native_source":str(ground_body.get_path())}));f.close()
 await finish(0 if not candidates.is_empty() else 2)
