extends SceneTree
## Detached read-only original HighMountain baked source survey; no gate,
## map edits, public approval, or wallet effects. Genuine Alf Farm terrain,
## native deck/architecture, original source tree placements and genuine
## body envelopes. Contingency only after parent reviews glacier result.
const FACES:=preload("res://scripts/land/collision_faces.gd")
const POLICY:=preload("res://scripts/dungeons/dungeon_entry_policy.gd")
var HIGH
var ALF
const REGION:=Rect2(110.,-692.,132.,122.)
const CLUB_PLAN:=preload("res://scripts/boots_pants_plan.gd")
const GRID:=.55
var stage:Node3D
var high
var farm:Node3D
var club:Node3D
var source:Resource
var space:PhysicsDirectSpaceState3D
var ground_rids:Array[RID]=[]
var ignores:Array[RID]=[]
var actors:Array=[]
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
 var road:Array=[]
 for p:Vector3 in HIGH.TRAIL:road.append(Vector3(p.x,p.z,p.y))
 return [road,ALF.ROUTE,CLUB_PLAN.ROUTE,CLUB_PLAN.PUBLIC_CONNECTOR]
func road_distance(p:Vector2)->float:
 var gap:=INF
 for line:Array in lines:
  for i in range(line.size()-1):gap=minf(gap,p.distance_to(Geometry2D.get_closest_point_to_segment(p,xz(line[i]),xz(line[i+1]))))
 return gap
func ground(v:Vector2)->Dictionary:
 var y:float=high.land_face_y(v.x,v.y)
 var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(v.x,y+1.8,v.y),Vector3(v.x,y-1.2,v.y),1,ignores))
 if hit.is_empty() or hit.normal.y<.76:return {}
 if ground_rids.has(hit.rid):return hit
 if (farm.is_ancestor_of(hit.collider) or (is_instance_valid(club) and club.is_ancestor_of(hit.collider))) and road_distance(v)<1.5 and absf(hit.position.y-y)<1.3:return hit
 return {}
func fit(h:Dictionary)->bool:
 if h.is_empty():return false
 var q:=PhysicsShapeQueryParameters3D.new();q.shape=body;q.collision_mask=POLICY.BODY_MASK|16;var skip:Array[RID]=ignores.duplicate()
 skip.append_array(ground_rids);skip.append(h.rid);q.exclude=skip;q.transform=Transform3D(Basis.IDENTITY,h.position+Vector3.UP*(body.size.y*.5+.07))
 return space.intersect_shape(q,1).is_empty()
func node(k:Vector2i)->Dictionary:
 if memo.has(k):return memo[k]
 var p:=at(k);var h:Dictionary={}
 if REGION.has_point(p):
  h=ground(p)
  if h.is_empty() or h.position.y<100. or h.position.y>150. or not fit(h):h={}
 memo[k]=h;return h
func edge(a:Dictionary,b:Dictionary)->bool:
 if a.is_empty() or b.is_empty():return false
 var p:Vector3=a.position;var q:Vector3=b.position
 if absf(p.y-q.y)>tan(deg_to_rad(36.))*xz(p).distance_to(xz(q)):return false
 for t in [.25,.50,.75]:
  var v:=p.lerp(q,t);var h:=ground(xz(v))
  if h.is_empty() or absf(v.y-h.position.y)>.22 or not fit(h):return false
 return true
func mesh_ground(m:Mesh)->void:
 var s:=ConcavePolygonShape3D.new();s.set_faces(FACES.extract(m));var b:=StaticBody3D.new();b.collision_layer=1;stage.add_child(b);var c:=CollisionShape3D.new();c.shape=s;b.add_child(c);ground_rids.append(b.get_rid())
func scatter()->void:
 var dress=load("res://scripts/land/dress.gd");var land=source.land();var count:=0
 for kind:Dictionary in dress.chosen(land):
  if not source.strewn.has(kind.name) or kind.get("near",false):continue
  for batch:Array in source.strewn[kind.name]:
   var mesh:Mesh=dress.meshes(land,kind,false)[batch[0]]
   var physical_mesh:Mesh=dress.meshes(land,kind,kind.get("rock",false) and kind.has("plain"))[batch[0]]
   for item:Array in batch[2]:
    var pose:Transform3D=item[0]
    if not REGION.grow(4.).has_point(xz(pose.origin)):continue
    var b:=pose*mesh.get_aabb()
    if kind.get("trees",false) or (kind.get("rock",false) and maxf(b.size.x,b.size.z)>1.9):
     original_major.append(b)
     var visual:=StaticBody3D.new();visual.collision_layer=16;stage.add_child(visual);visual.transform=pose
     var vis_shape:=ConcavePolygonShape3D.new();vis_shape.set_faces(FACES.extract(mesh));vis_shape.backface_collision=true
     var vis_col:=CollisionShape3D.new();vis_col.shape=vis_shape;visual.add_child(vis_col)
    if not kind.has("solid"):continue
    var sh:Shape3D
    if kind.name=="stump":
     sh=ConcavePolygonShape3D.new();sh.backface_collision=true;sh.set_faces(FACES.extract(mesh))
    elif kind.solid is float:
     sh=CylinderShape3D.new();sh.radius=maxf(snappedf(float(kind.solid)*pose.basis.x.length(),.05),.05);sh.height=4.;pose=Transform3D(Basis.IDENTITY,pose.origin+Vector3.UP*1.7)
    elif kind.solid is String:sh=physical_mesh.create_trimesh_shape() if kind.name in ["crag","spire"] else physical_mesh.create_convex_shape(true,false)
    if sh==null:continue
    var solid:=StaticBody3D.new();stage.add_child(solid);solid.transform=pose;solid.collision_layer=8;var col:=CollisionShape3D.new();col.shape=sh;solid.add_child(col);count+=1
 print("ALF actual source original tree/rock bounds ",original_major.size()," physical scatter ",count)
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
 print("ALF actual public eyes ",samples.size()," native route seeds ",queue.size())
 var i:=0
 while i<queue.size():
  var k:=queue[i];i+=1;var a:=node(k)
  for off:Vector2i in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1),Vector2i(1,1),Vector2i(-1,-1),Vector2i(1,-1),Vector2i(-1,1)]:
   var n:=k+off
   if parent.has(n):continue
   var b:=node(n)
   if not edge(a,b):continue
   parent[n]=k;costs[n]=float(costs[k])+a.position.distance_to(b.position);queue.append(n)
 print("ALF original native connected graph ",parent.size()," / ",memo.size())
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
 if p.distance_to(Vector2(197,-633.5))<25.:return true
 if road_distance(p)<8.:return true
 if CLUB_PLAN.FOOTPRINT.grow(7.).has_point(p):return true
 # Existing full hall, patios, supports and lookout from exact plan.
 var venue:=Rect2(CLUB_PLAN.ANCHOR.x+CLUB_PLAN.VIS_MIN.x,CLUB_PLAN.ANCHOR.z+CLUB_PLAN.VIS_MIN.z,CLUB_PLAN.VIS_MAX.x-CLUB_PLAN.VIS_MIN.x,CLUB_PLAN.VIS_MAX.z-CLUB_PLAN.VIS_MIN.z)
 if venue.grow(7.).has_point(p):return true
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
 if hi-lo>1.15:return {}
 var pad:=ground(xz(p+face*Vector3(0,0,2.4)))
 if pad.is_empty() or not fit(pad):return {}
 return {"flat":hi-lo,"return":pad.position}
func finish(code:int)->void:
 stage.queue_free()
 for i in 8:await physics_frame
 quit(code)
func run()->void:
 HIGH=load("res://scripts/high_mountain.gd");ALF=load("res://scripts/alf_farm.gd");stage=Node3D.new();root.add_child(stage);high=HIGH.new();stage.add_child(high);source=load("res://assets/land/high_mountain.res");source.ours();high.rock=source;high.fine=source.h;high.fine_x=roundi((HIGH.X0-source.from.x)/source.step);high.fine_z=roundi((HIGH.Z0-source.from.y)/source.step);high.w=int((HIGH.X1-HIGH.X0)/HIGH.STEP)+1;high.d=int((HIGH.Z1-HIGH.Z0)/HIGH.STEP)+1
 for pair:Array in source.cells:
  var m:Mesh=pair[0];var b:=m.get_aabb()
  if REGION.grow(30).intersects(Rect2(b.position.x,b.position.z,b.size.x,b.size.z)):mesh_ground(m)
 farm=ALF.new().build(high);high.add_child(farm)
 # Original production source builds this native 3.65m real timber deck,
 # physical rails and true footings, not a guessed route collision proxy.
 club=load("res://scripts/boots_pants_club.gd").new();club.name="BootsAndPantsClubExistingSource";club.position=CLUB_PLAN.ANCHOR;club.ground=high;stage.add_child(club);club._approach();club._flush_batch(club.pieces,club)
 scatter();lines=regs()
 for name:String in ["stiffles","larry"]:
  var p=load("res://scripts/pet.gd").new();p.setup(name,"p1_" if name=="stiffles" else "p2_");p.controlled=true;stage.add_child(p);p.position=Vector3(0,180,0);p.set_physics_process(false);actors.append(p);ignores.append(p.get_rid())
 body=BoxShape3D.new();var a:Vector3=actors[0].col.shape.size;var b:Vector3=actors[1].col.shape.size;body.size=Vector3(maxf(a.x,b.x)+.14,maxf(a.y,b.y)+.14,maxf(a.z,b.z)+.14)
 for i in 6:await physics_frame
 space=stage.get_world_3d().direct_space_state
 var failed_at:=Vector3(147.45,116.97834,-608.35)
 var witness:=space.intersect_ray(PhysicsRayQueryParameters3D.create(failed_at+Vector3.UP*.35,failed_at-Vector3.UP*1.2,1))
 print("CLUB-AWARE actual original source native prior rejected site ",witness," protected ",protected(xz(failed_at)))
 if witness.is_empty() or witness.collider.name!="SpiresClubApproach" or not protected(xz(failed_at)):await finish(3);return
 public_sources();graph();var candidates:Array=[]
 for k:Vector2i in parent:
  var p:Vector3=node(k).position
  if protected(xz(p)) or not ground_rids.has(node(k).rid):continue
  for yaw:float in [0.,PI*.25,PI*.5,PI*.75,PI,PI*1.25,PI*1.5,PI*1.75]:
   var f:=footprint(p,yaw)
   if f.is_empty():continue
   var v:=sight(p)
   if int(v.total)<10:continue
   candidates.append({"p":p,"yaw":yaw,"pad":f["return"],"span":f.flat,"eyes":v,"road_gap":road_distance(xz(p)),"route":route(k)});break
 candidates.sort_custom(func(a,b):return float(a.eyes.core)/a.eyes.total<float(b.eyes.core)/b.eyes.total if a.eyes.core!=b.eyes.core else float(a.eyes.roof)/a.eyes.total<float(b.eyes.roof)/b.eyes.total)
 print("ALF original compact footprint candidates ",candidates.size()," top ",candidates.slice(0,4))
 var file:=FileAccess.open("/tmp/dragon-alf-club-aware-source-survey.json",FileAccess.WRITE);file.store_string(JSON.stringify({"candidates":candidates.slice(0,40),"native_connected":parent.size(),"native_queried":memo.size()}));file.close()
 await finish(0 if not candidates.is_empty() else 2)
