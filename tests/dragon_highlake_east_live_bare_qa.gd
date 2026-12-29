extends SceneTree
## Actual complete resident Main, read-only remote HighLake east shoulder.
## No gate placement, no quest or terrain edit, only disposable native heroes.
const POLICY:=preload("res://scripts/dungeons/dungeon_entry_policy.gd")
const REGION:=Rect2(100.,-876.,30.,30.)
var CENTER:=Vector3(110.25,167.9341,-858.5)
var PAD:=Vector3(110.25,167.9054,-860.9)
var main
var high
var source
var space:PhysicsDirectSpaceState3D
var floor_body:StaticBody3D
var ignore:Array[RID]=[]
var visual:Array[Dictionary]=[]
var body:BoxShape3D
var passed:=0
var failed:=0
var memo:Dictionary={}
const STEP:=.325
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->bool:
 passed+=int(ok);failed+=int(not ok);print("DRAGON HIGHLAKE LIVE ","PASS " if ok else "FAIL ",label);return ok
func xz(v:Vector3)->Vector2:return Vector2(v.x,v.z)
func vec(s:String)->Vector3:
 var q:=s.trim_prefix("(").trim_suffix(")").split(",");return Vector3(float(q[0]),float(q[1]),float(q[2]))
func raw_floor(at:Vector2,n:=.76)->Dictionary:
 var y:float=high.land_face_y(at.x,at.y)
 var h:=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x,y+1.8,at.y),Vector3(at.x,y-1.2,at.y),1,ignore))
 if h.is_empty() or h.collider!=floor_body or h.normal.y<n:return {}
 return h
func fit(h:Dictionary)->bool:
 if h.is_empty():return false
 var q:=PhysicsShapeQueryParameters3D.new();q.shape=body;q.collision_mask=POLICY.BODY_MASK;var skip:Array[RID]=ignore.duplicate();skip.append(floor_body.get_rid());q.exclude=skip;q.transform=Transform3D(Basis.IDENTITY,h.position+Vector3.UP*(body.size.y*.5+.07))
 return space.intersect_shape(q,1).is_empty()
func add_visual(mesh:Mesh,pose:Transform3D,label:String)->void:
 if mesh==null:return
 var b:=pose*mesh.get_aabb()
 if not REGION.grow(7.).intersects(Rect2(b.position.x,b.position.z,b.size.x,b.size.z)):return
 if b.size.x>55. or b.size.z>55. or b.size.y<.12:return
 visual.append({"mesh":mesh,"pose":pose,"bounds":b,"label":label})
func source_visual()->void:
 var dress=load("res://scripts/land/dress.gd");var land=source.land()
 for kind:Dictionary in dress.chosen(land):
  if not source.strewn.has(kind.name) or kind.get("near",false) or kind.name in ["grass","winter grass","flowers","plumes","fern","reeds","stones","pebbles","cobbles","litter"]:continue
  for batch:Array in source.strewn[kind.name]:
   var mesh:Mesh=dress.meshes(land,kind,false)[batch[0]]
   for item:Array in batch[2]:add_visual(mesh,item[0],kind.name)
 var land_node:Node3D=high.get_node("Land")
 for g:MeshInstance3D in main.level.find_children("*","MeshInstance3D",true,false):
  if not land_node.is_ancestor_of(g):add_visual(g.mesh,g.global_transform,str(g.get_path()))
 # HighLake has additional source-specific procedural forest, independent
 # of the original HighMountain baked scatter. Preserve every actual
 # local original MultiMesh transform, even if distance culling hides it.
 for g:MultiMeshInstance3D in main.level.find_children("*","MultiMeshInstance3D",true,false):
  if land_node.is_ancestor_of(g) or g.multimesh==null or g.multimesh.mesh==null:continue
  var gbox:=g.global_transform*g.get_aabb()
  if not REGION.grow(8.).intersects(Rect2(gbox.position.x,gbox.position.z,gbox.size.x,gbox.size.z)):continue
  for i in g.multimesh.instance_count:
   add_visual(g.multimesh.mesh,g.global_transform*g.multimesh.get_instance_transform(i),str(g.get_path())+" original instance "+str(i))
 print("DRAGON HIGHLAKE LIVE exact source visual triangle records ",visual.size())
func clip_poly(poly:PackedVector3Array,axis:int,plane:float,sign_:float)->PackedVector3Array:
 var out=PackedVector3Array()
 if poly.is_empty():return out
 var prev=poly[-1];var pv:float=(prev[axis]-plane)*sign_
 for pt in poly:
  var d:float=(pt[axis]-plane)*sign_
  if (pv>=0.)!=(d>=0.):out.append(prev.lerp(pt,pv/(pv-d)))
  if d>=0.:out.append(pt)
  prev=pt;pv=d
 return out
func triangles_hit(m:Mesh,tf:Transform3D,box:AABB)->bool:
 for surface in m.get_surface_count():
  var arrays=m.surface_get_arrays(surface);var vs:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
  var index=arrays[Mesh.ARRAY_INDEX];var count=vs.size() if index==null or index.is_empty() else index.size()
  for k in range(0,count-2,3):
   var a:Vector3=tf*vs[k if index==null or index.is_empty() else index[k]]
   var b:Vector3=tf*vs[k+1 if index==null or index.is_empty() else index[k+1]]
   var c:Vector3=tf*vs[k+2 if index==null or index.is_empty() else index[k+2]]
   var bounds=AABB(a,Vector3.ZERO).expand(b).expand(c)
   if not bounds.grow(.0001).intersects(box):continue
   var poly=PackedVector3Array([a,b,c])
   for axis in 3:
    poly=clip_poly(poly,axis,box.position[axis],1.)
    if poly.is_empty():break
    poly=clip_poly(poly,axis,box.end[axis],-1.)
    if poly.is_empty():break
   if not poly.is_empty():return true
 return false
func hit_visual(box:AABB)->Array:
 var hits:Array=[]
 for v:Dictionary in visual:
  if v.bounds.intersects(box) and triangles_hit(v.mesh,v.pose,box):hits.append({"label":v.label,"origin":str(v.pose.origin)})
 return hits
func body_visual(at:Vector3)->bool:
 return hit_visual(AABB(at+Vector3(-body.size.x*.5,.035,-body.size.z*.5),Vector3(body.size.x,body.size.y-.04,body.size.z))).is_empty()
func key(v:Vector2)->Vector2i:return Vector2i(((v-REGION.position)/STEP).round())
func pos(k:Vector2i)->Vector2:return REGION.position+Vector2(k)*STEP
func native_node(k:Vector2i)->Dictionary:
 if memo.has(k):return memo[k]
 var h:Dictionary={}
 if REGION.has_point(pos(k)):
  h=raw_floor(pos(k));if h.is_empty() or not fit(h) or not body_visual(h.position):h={}
 memo[k]=h;return h
func native_edge(a:Dictionary,b:Dictionary)->bool:
 if a.is_empty() or b.is_empty():return false
 var p:Vector3=a.position;var q:Vector3=b.position
 if absf(p.y-q.y)>tan(deg_to_rad(36.))*xz(p).distance_to(xz(q)):return false
 for t:float in [.25,.5,.75]:
  var h:=raw_floor(xz(p.lerp(q,t)))
  if h.is_empty() or not fit(h) or not body_visual(h.position):return false
 return true
func walk_path(start:Vector3,target:Vector3)->Array:
 var a:=key(xz(start));var b:=key(xz(target))
 if native_node(a).is_empty() or native_node(b).is_empty():return []
 var parent:Dictionary={a:a};var todo:Array[Vector2i]=[a]
 while not todo.is_empty():
  todo.sort_custom(func(x,y):return Vector2(x).distance_squared_to(Vector2(b))<Vector2(y).distance_squared_to(Vector2(b)))
  var k:Vector2i=todo.pop_front()
  if k==b:
   var route:Array=[]
   while true:
    route.push_front(native_node(k).position)
    if parent[k]==k:break
    k=parent[k]
   if native_edge(native_node(b),raw_floor(xz(target))):route.append(raw_floor(xz(target)).position)
   return route
  for off:Vector2i in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1),Vector2i(1,1),Vector2i(-1,-1),Vector2i(1,-1),Vector2i(-1,1)]:
   var n:=k+off
   if parent.has(n) or not native_edge(native_node(k),native_node(n)):continue
   parent[n]=k;todo.append(n)
 return []
func road_sight()->Dictionary:
 var HIGH=load("res://scripts/high_mountain.gd");var LAKE=load("res://scripts/high_lake_landform.gd");var trail:Array=[]
 for v:Vector3 in HIGH.TRAIL:trail.append(Vector3(v.x,v.z,v.y))
 var eyes:Array=[]
 for line:Array in [trail,LAKE.PATH,LAKE.SHORE,LAKE.VISTA_SPUR,LAKE.SOUTH_PATH,LAKE.NORTH_PATH,LAKE.LAKE_DESCENT,LAKE.WATERFALL_VIEW_CORRIDOR,LAKE.VIEW_WEST]:
  for i in line.size()-1:
   var a:Vector3=line[i];var b:Vector3=line[i+1]
   for t in range(maxi(1,ceili(a.distance_to(b)/1.4))+1):
    var p:=a.lerp(b,float(t)/maxi(1,ceili(a.distance_to(b)/1.4)))
    if p.distance_to(CENTER)>65.:continue
    var h:=raw_floor(xz(p));if h.is_empty() or absf(h.position.y-p.y)>1.:continue
    eyes.append(h.position)
 var core:=0;var roof:=0;var clear_core:Array=[];var clear_roof:Array=[]
 for p:Vector3 in eyes:
  for h:float in [1.45,2.30]:
   var eye:=p+Vector3.UP*h
   if space.intersect_ray(PhysicsRayQueryParameters3D.create(eye,CENTER+Vector3.UP*1.65,POLICY.BODY_MASK,ignore)).is_empty():core+=1;clear_core.append(eye)
   if space.intersect_ray(PhysicsRayQueryParameters3D.create(eye,CENTER+Vector3.UP*3.95,POLICY.BODY_MASK,ignore)).is_empty():roof+=1;clear_roof.append(eye)
 return {"total":eyes.size()*2,"core":core,"roof":roof,"clear_core":clear_core,"clear_roof":clear_roof}
func frames(n:int)->void:
 for i in n:await physics_frame
func walk(p,points:Array,tol:=.13)->bool:
 for target:Vector3 in points:
  var reached:=false
  for f in 500:
   await physics_frame
   var d:Vector3=(target-p.global_position).slide(Vector3.UP)
   if d.length()<tol and p.is_on_floor() and absf(p.global_position.y-target.y)<.48:reached=true;break
   p.forced={"move":d.normalized()*clampf(d.length()*.63,.20,.60)}
   if p.death_active or p.fainted:break
  if not reached:
   print("DRAGON HIGHLAKE LIVE native walking failed ",p.char_name," actual ",p.global_position," target ",target," dead ",p.death_active);p.forced={"move":Vector3.ZERO};return false
 p.forced={"move":Vector3.ZERO};await frames(4);return true
func finish(code:int)->void:
 print("DRAGON HIGHLAKE LIVE SUMMARY ",passed,"/",passed+failed);main.queue_free();await process_frame;quit(code)
func site_preflight()->Dictionary:
 var vision:=road_sight()
 if int(vision.total)<40:return {"bad":"insufficient native eye witnesses","sight":vision}
 var span:=Vector2(INF,-INF);var n:=0
 for x:float in [-2.25,-1.125,0.,1.125,2.25]:
  for z:float in [-1.28,-.64,0.,.64,1.28]:
   var h:=raw_floor(xz(CENTER+Vector3(x,0,z)),.55)
   if h.is_empty() or not fit(h):continue
   n+=1;span.x=minf(span.x,h.position.y);span.y=maxf(span.y,h.position.y)
 if n!=25 or span.y-span.x>=1.9:return {"bad":"actual native structural contact","span":span,"count":n}
 var plan=load("res://scripts/high_lake_landform.gd")
 if not (plan.lake_r(xz(CENTER))>=1.25 and xz(CENTER).distance_to(xz(plan.HOME))>=35.):return {"bad":"protected lake/snow home"}
 var architecture:Array=[]
 for v:Dictionary in visual:
  var label:=str(v.label).to_lower()
  if not (label.contains("shop") or label.contains("market") or label.contains("resident") or label.contains("home") or label.contains("house") or label.contains("bridge") or label.contains("lift") or label.contains("shelter") or label.contains("kettle")):continue
  var b:AABB=v.bounds;var d:=xz(CENTER).distance_to(xz(CENTER).clamp(Vector2(b.position.x,b.position.z),Vector2(b.end.x,b.end.z)))
  if d<10.:architecture.append({"label":v.label,"gap":d})
 if not architecture.is_empty():return {"bad":"actual occupied authored venue too close","architecture":architecture}
 var geometry:=hit_visual(AABB(CENTER+Vector3(-2.25,.05,-1.28),Vector3(4.5,4.1,2.56)))
 if not geometry.is_empty():return {"bad":"existing native visual geometry","hits":geometry}
 var target:=raw_floor(xz(PAD))
 if not fit(target) or not body_visual(target.position):return {"bad":"actual native landing"}
 return {"result":true,"span":span,"sight":vision,"target":target}
func run()->void:
 main=load("res://scenes/main.tscn").instantiate();main.force_mobile_budget=true;root.add_child(main);current_scene=main;await process_frame;main.start(true);await frames(25)
 high=main.level.high;source=high.rock;floor_body=high.get_node("Land/Ground");space=root.get_world_3d().direct_space_state
 var p1=main.player(1).pet;var p2=main.player(2).pet;ignore.append(p1.get_rid());ignore.append(p2.get_rid());body=BoxShape3D.new();var a:Vector3=p1.col.shape.size;var b:Vector3=p2.col.shape.size;body.size=Vector3(maxf(a.x,b.x)+.10,maxf(a.y,b.y)+.10,maxf(a.z,b.z)+.10)
 check(source.resource_path=="res://assets/land/high_mountain.res","authentic original native ground and source loaded")
 source_visual()
 var candidates=JSON.parse_string(FileAccess.get_file_as_string("res://tests/dragon-highlake-east-native-candidates.json"));candidates.candidates.sort_custom(func(a,b):return float(a.span)<float(b.span))
 var selected:Dictionary={};var selected_row:Dictionary={}
 for row:Dictionary in candidates.candidates:
  # Exact unrotated candidates only: whole source reserve query remains
  # an authentic measured world-aligned gate volume, not a loose AABB
  # for some different authored orientation.
  if absf(float(row.yaw)-PI)>.01:continue
  CENTER=vec(row.p);PAD=vec(row.pad)
  var f:=site_preflight()
  print("DRAGON HIGHLAKE LIVE exact full original candidate ",CENTER," returning ",PAD," evidence ",f)
  if f.has("result"):selected=f;selected_row=row;break
 if not check(not selected.is_empty(),"one exact detached candidate passes full actual bare Main native structural support, gate reserve and landing; visibility remains a review"):await finish(2);return
 var span:Vector2=selected.span;var vision:Dictionary=selected.sight;var target:Dictionary=selected.target
 check(vision.total>=40,"actual full Main ordinary road native eye witness sample recorded; this is not a concealment pass")
 check(span.y-span.x<1.9,"all 25 actual native stone footing points retain source support")
 check(hit_visual(AABB(CENTER+Vector3(-2.25,.05,-1.28),Vector3(4.5,4.1,2.56))).is_empty(),"actual entire scene gate reserve no original visual triangle contact")
 check(fit(target) and body_visual(target.position),"actual original native return and landing fit")
 var witness:=FileAccess.open("/tmp/dragon-highlake-live-bare-sight.json",FileAccess.WRITE);witness.store_string(JSON.stringify({"center":CENTER,"pad":PAD,"sight":vision,"source":selected_row}));witness.close()
 var start:=vec(str(selected_row.route[0]))
 var route:=walk_path(start,PAD);print("DRAGON HIGHLAKE LIVE native visual-clear route count ",route.size())
 if not check(route.size()>2,"public original native road reaches portal return through continuous actual source without visual contact"):await finish(2);return
 var file:=FileAccess.open("/tmp/dragon-highlake-live-native-route.json",FileAccess.WRITE);file.store_string(JSON.stringify({"route":route,"center":CENTER,"pad":target.position,"foundation":span,"road_sight":vision}));file.close()
 # Disposable QA only starts both actual original bodies on authored public source, never relocates during actual traversal.
 p1.global_position=route[0]+Vector3.UP*.10;p1.velocity=Vector3.ZERO;p1.forced={"move":Vector3.ZERO};await frames(20)
 if not check(await walk(p1,route),"real original Stiffles physical complete public-to-hidden shoulder"):await finish(3);return
 var back:=route.duplicate();back.reverse();if not check(await walk(p1,back),"real original Stiffles physical reverse to public road"):await finish(3);return
 p1.global_position=Vector3(0,20.,0.);p1.velocity=Vector3.ZERO
 p2.global_position=route[0]+Vector3.UP*.10;p2.velocity=Vector3.ZERO;p2.forced={"move":Vector3.ZERO};await frames(20)
 if not check(await walk(p2,route),"real original Larry physical complete public-to-hidden shoulder"):await finish(3);return
 check(await walk(p2,back),"real original Larry physical reverse to public road")
 await finish(int(failed>0))
