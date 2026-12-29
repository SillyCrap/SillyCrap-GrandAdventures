extends SceneTree
## Exact native baked Wind-Bell original west shoulder source and original
## Stone cave/gate meshes and actual Pet movement. Scope only; no Main
## admission, wallet, checkpoint or quest. Full source review required.
const FACES:=preload("res://scripts/land/collision_faces.gd")
const POLICY:=preload("res://scripts/dungeons/dungeon_entry_policy.gd")
const SHELL:=preload("res://scripts/dungeons/weaver_summit_recess.gd")
const REGION:=Rect2(13.,-265.,27.,25.)
var site:=Vector2(25.4875,-252.475)
const ORIGIN:=Vector3(25.4875,20.82716,-252.475)
const YAW:=PI
const SOURCE_RETURN:=Vector3(25.,21.36499,-254.5)
var tree_overlap:=0
var original_visual:Array[Dictionary]=[]
var tread_matches:Dictionary={}
const TREADS:Dictionary={
 321:"[X: (-0.824441, -0.113329, -0.279228), Y: (-0.13098, 0.867267, 0.034735), Z: (0.271396, 0.074289, -0.831469), O: (28.56209, 20.68841, -247.1274)]",
 325:"[X: (0.131191, -0.047671, 0.674028), Y: (-0.099519, 0.677763, 0.067305), Z: (-0.668343, -0.110279, 0.122285), O: (28.20936, 20.85222, -249.9997)]",
 431:"[X: (1.656934, -0.268532, -0.666873), Y: (0.465801, 1.677195, 0.481983), Z: (0.547593, -0.614141, 1.607866), O: (22.30307, 21.71086, -254.3897)]"
}
const GRID:=.25
const SOURCE_ROAD:=[Vector2(-90,-418),Vector2(-140,-452),Vector2(-158,-508)]
const FORTRESS_ROAD:=[Vector2(-108,-430.24),Vector2(-109.8,-435.4),Vector2(-111,-441.8),Vector2(-108,-446.8),Vector2(-102,-447.9),Vector2(-93,-449),Vector2(-85,-461),Vector2(-76,-470),Vector2(-72,-476)]
var source:Resource
var stage:Node3D
var cave:Node3D
var space:PhysicsDirectSpaceState3D
var ground_rids:Array[RID]=[]
var cave_rids:Array[RID]=[]
var actors:Array=[]
var ignores:Array[RID]=[]
var heights:Dictionary={}
var memo:Dictionary={}
var parents:Dictionary={}
var shape:BoxShape3D
var checks:=0
var failures:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->bool:
 checks+=1;failures+=int(not ok);print("WEAVER SUMMIT ","PASS " if ok else "FAIL ",label);return ok
func frames(n:int)->void:
 for i in n:await physics_frame
func xz(p:Vector3)->Vector2:return Vector2(p.x,p.z)
func at(k:Vector2i)->Vector2:return REGION.position+Vector2(k)*GRID
func key(v:Vector2)->Vector2i:return Vector2i(((v-REGION.position)/GRID).round())
func mesh_body(mesh:Mesh,pose:Transform3D,layer:int,label:String,as_ground:=false)->void:
 var b:=StaticBody3D.new();stage.add_child(b);b.name=label;b.transform=pose;b.collision_layer=layer
 var solid:=ConcavePolygonShape3D.new();solid.set_faces(FACES.extract(mesh));solid.backface_collision=not as_ground
 var c:=CollisionShape3D.new();c.shape=solid;b.add_child(c)
 if as_ground:ground_rids.append(b.get_rid())
func native_ground(v:Vector2)->Dictionary:
 if heights.has(v):return heights[v]
 var skip:Array[RID]=ignores.duplicate();skip.append_array(cave_rids)
 var h:=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(v.x,70,v.y),Vector3(v.x,-30,v.y),1,skip))
 if h.is_empty() or not ground_rids.has(h.rid):return {}
 heights[v]=h;return h
func h_at(v:Vector2)->float:
 var h:=native_ground(v);return h.position.y if not h.is_empty() else INF
func native_floor(v:Vector2)->Dictionary:
 var y:=h_at(v)
 if not is_finite(y):return {}
 return space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(v.x,y+2.4,v.y),Vector3(v.x,y-.5,v.y),1,ignores))
func can_fit(h:Dictionary)->bool:
 if h.is_empty() or h.normal.y<.76:return false
 var q:=PhysicsShapeQueryParameters3D.new();q.shape=shape;q.collision_mask=POLICY.BODY_MASK|16
 var skip:Array[RID]=ignores.duplicate();skip.append_array(ground_rids);q.exclude=skip
 q.transform=Transform3D(Basis.IDENTITY,h.position+Vector3.UP*(shape.size.y*.5+.08))
 return space.intersect_shape(q,1).is_empty()
func node(k:Vector2i)->Dictionary:
 if memo.has(k):return memo[k]
 var v:=at(k);var h:Dictionary={}
 if REGION.has_point(v):
  h=native_floor(v)
  if h.is_empty() or not ground_rids.has(h.rid) or not can_fit(h):h={}
 memo[k]=h;return h
func edge(a:Dictionary,b:Dictionary)->bool:
 if a.is_empty() or b.is_empty():return false
 var p:Vector3=a.position;var z:Vector3=b.position
 if absf(p.y-z.y)>.36:return false
 for t in [.25,.50,.75]:
  var pt:=p.lerp(z,t);var mid:=native_floor(xz(pt))
  if mid.is_empty() or not ground_rids.has(mid.rid) or not can_fit(mid):return false
 return true
func graph(start:Vector2,goal:Vector2)->Array:
 var base:=key(start);var first:=Vector2i(99999,99999);var near:=INF
 for dx in range(-3,4):
  for dz in range(-3,4):
   var k:=base+Vector2i(dx,dz);var h:=node(k)
   if h.is_empty():continue
   var d:float=at(k).distance_to(start)
   if d<near and d<=.72:near=d;first=k
 var h0:=native_floor(at(base));print("WEAVER SUMMIT exact previous source rounded start ",at(base)," actual floor ",h0," selected nearby source ",at(first) if first.x!=99999 else Vector2.INF)
 if first.x==99999:return []
 var queue:Array[Vector2i]=[first];parents[first]=first;var i:=0;var end:=Vector2i(99999,99999)
 while i<queue.size():
  var k:=queue[i];i+=1;var a:=node(k)
  if a.is_empty():continue
  if at(k).distance_to(goal)<.34:end=k;break
  for off:Vector2i in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1),Vector2i(1,1),Vector2i(1,-1),Vector2i(-1,1),Vector2i(-1,-1)]:
   var n:=k+off
   if parents.has(n):continue
   var b:=node(n)
   if not edge(a,b):continue
   parents[n]=k;queue.append(n)
 var result:Array=[]
 if end.x!=99999:
  var k:=end
  while parents.has(k):
   result.push_front(node(k).position)
   if k==parents[k]:break
   k=parents[k]
 print("WEAVER SUMMIT native local graph ",parents.size()," / ",memo.size()," route ",result.size()," from ",start," to ",goal)
 return result
func v3(text:String)->Vector3:
 var a:=text.trim_prefix("(").trim_suffix(")").split(",");return Vector3(float(a[0]),float(a[1]),float(a[2]))
func build_source_scatter()->void:
 var dress=load("res://scripts/land/dress.gd");var model=source.land();var count:=0
 for kind:Dictionary in dress.chosen(model):
  if not source.strewn.has(kind.name):continue
  for batch:Array in source.strewn[kind.name]:
   for item:Array in batch[2]:
    var pose:Transform3D=item[0]
    if not REGION.grow(3.).has_point(xz(pose.origin)):continue
    var mesh:Mesh=dress.meshes(model,kind,kind.has("plain"))[batch[0]]
    var physical_mesh:Mesh=dress.meshes(model,kind,kind.get("rock",false) and kind.has("plain"))[batch[0]]
    for id:int in TREADS:
     if str(pose)!=TREADS[id]:continue
     var original:=load("res://assets/models/dungeons/weaver_summit_treads/summit_tread_plain_original_%d.res"%id) as Mesh
     var derived:=load("res://assets/models/dungeons/weaver_summit_treads/summit_tread_plain_edited_%d.res"%id) as Mesh
     var current:=mesh.surface_get_arrays(0);var old:=original.surface_get_arrays(0);var new:=derived.surface_get_arrays(0)
     var source_same:bool=current[Mesh.ARRAY_VERTEX]==old[Mesh.ARRAY_VERTEX] and current[Mesh.ARRAY_INDEX]==old[Mesh.ARRAY_INDEX]
     var derivative_same:bool=old[Mesh.ARRAY_TEX_UV]==new[Mesh.ARRAY_TEX_UV] and old[Mesh.ARRAY_COLOR]==new[Mesh.ARRAY_COLOR] and old[Mesh.ARRAY_INDEX]==new[Mesh.ARRAY_INDEX]
     print("SUMMIT original exact plain tread source ",id," mesh unchanged ",source_same," derivative UV/color/index unchanged ",derivative_same)
     if source_same and derivative_same:mesh=derived;tread_matches[id]=true
    var aabb:=pose*mesh.get_aabb()
    if not kind.name in ["grass","winter grass","flowers","plumes","fern","reeds","stones","pebbles","cobbles","litter"]:
     original_visual.append({"kind":kind.name,"pose":pose,"mesh":mesh,"bounds":aabb})
    # Each fitted exact rock envelope is independent; never reject or
    # overlap an original tree simply because its untouched space is
    # inside one larger recess bounding box.
    if kind.get("trees",false):
     for spec:Array in SHELL.strata():
      var reserve: AABB=Transform3D(Basis(Vector3.UP,YAW),ORIGIN)*spec[2]
      if aabb.intersects(reserve):
       tree_overlap+=1;print("WEAVER SUMMIT meaningful original tree intersects proposed rock ",spec[1]," ",kind.name," ",pose.origin," bounds ",aabb)
    # Review-only exact major visible meshes block graph selection but
    # are never given actual gameplay collision or copied to production.
    if kind.get("trees",false) or (kind.get("rock",false) and maxf(aabb.size.x,aabb.size.z)>1.8):mesh_body(mesh,pose,16,"OriginalMajorVisual")
    if not kind.has("solid"):continue
    var sh:Shape3D
    if kind.name=="stump":
     sh=ConcavePolygonShape3D.new();sh.backface_collision=true;sh.set_faces(FACES.extract(mesh))
    elif kind.solid is float:
     sh=CylinderShape3D.new();sh.radius=maxf(snappedf(float(kind.solid)*pose.basis.x.length(),.05),.05);sh.height=4.;pose=Transform3D(Basis.IDENTITY,pose.origin+Vector3.UP*1.7)
    elif kind.solid is String:
     sh=physical_mesh.create_trimesh_shape() if kind.name in ["crag","spire"] else physical_mesh.create_convex_shape(true,false)
    if sh==null:continue
    var b:=StaticBody3D.new();stage.add_child(b);b.name="OriginalScatter";b.transform=pose;b.collision_layer=8
    var col:=CollisionShape3D.new();col.shape=sh;b.add_child(col);count+=1
 print("WEAVER SUMMIT actual original source scatter collision ",count)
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
func exact_source_visual_route(route:Array)->bool:
 var samples:Array[Vector3]=[]
 for i in route.size()-1:
  var a:Vector3=route[i];var b:Vector3=route[i+1]
  for t:float in [0.,.25,.5,.75]:samples.append(a.lerp(b,t))
 samples.append(route[-1])
 var hits:Array=[]
 for thing:Dictionary in original_visual:
  for pos:Vector3 in samples:
   var box:=AABB(pos+Vector3(-.66,.035,-.66),Vector3(1.32,1.7118,1.32))
   if not thing.bounds.intersects(box):continue
   if triangles_hit(thing.mesh,thing.pose,box):
    hits.append({"kind":thing.kind,"pose":str(thing.pose),"bounds":str(thing.bounds)});break
 print("WEAVER SUMMIT exact original source visual triangle route contacts ",hits)
 var file:=FileAccess.open("/tmp/weaver-summit-exact-visual-plain-route.json",FileAccess.WRITE);file.store_string(JSON.stringify({"hits":hits,"route":route}));file.close()
 return hits.is_empty()
func road_distance(p:Vector2,line:Array)->float:
 var gap:=INF
 for i in line.size()-1:gap=minf(gap,p.distance_to(Geometry2D.get_closest_point_to_segment(p,line[i],line[i+1])))
 return gap
func mount_original_strata_guards()->void:
 var faces=PackedVector3Array();var count=0
 for j in range(SOURCE_ROAD.size()-1):
  var i:=8+j
  var a:Vector2=SOURCE_ROAD[j];var b:Vector2=SOURCE_ROAD[j+1]
  var dir:=Vector3(b.x-a.x,0.,b.y-a.y).normalized()
  var across:=Vector3(-dir.z,0.,dir.x)
  var length:=a.distance_to(b)
  for k in range(0,int(length)-4,9):
   var c:=Vector3(a.x,0.,a.y)+dir*(k+4.)
   if not REGION.grow(10.).has_point(Vector2(c.x,c.z)):continue
   # Exact source PADS and AlfFarm clear path alongside this region.
   if Vector2(c.x,c.z).distance_to(Vector2(-82,-418))<30. or road_distance(Vector2(c.x,c.z),FORTRESS_ROAD)<3.7:continue
   var h=native_ground(Vector2(c.x,c.z))
   if h.is_empty():continue
   c.y=h.position.y;var seed_=53*i+k
   var side=across*(1. if sin(seed_*3.12)>0. else -1.)
   var bank=c+side*4.75
   var bank_floor=native_ground(Vector2(bank.x,bank.z))
   if bank_floor.is_empty():continue
   var rise:float=bank_floor.position.y-c.y
   if rise>.25 or (k%18!=0 and rise>=-1.8):continue
   var last=Vector3.INF
   for n in 4:
    var seat=c+side*2.81+dir*(n-1.5)*2.06
    var floor=native_ground(Vector2(seat.x,seat.z))
    if floor.is_empty() or absf(floor.position.y-c.y)>1.34 or road_distance(Vector2(seat.x,seat.z),SOURCE_ROAD)<2.5:
     last=Vector3.INF;continue
    seat.y=floor.position.y
    if last.is_finite():
     var lip=Vector3.UP*1.04
     var z0=last-Vector3.UP*.12;var z1=seat-Vector3.UP*.12
     faces.append_array(PackedVector3Array([z0,z1,last+lip,last+lip,z1,seat+lip]));count+=1
    last=seat
 if not faces.is_empty():
  var sh=ConcavePolygonShape3D.new();sh.backface_collision=true;sh.set_faces(faces);var body:=StaticBody3D.new();body.collision_layer=8;body.name="SourceStrataGuardStrips";stage.add_child(body);var col:=CollisionShape3D.new();col.shape=sh;body.add_child(col)
 print("Original Strata source guard strips in scope ",count)
func shell_source_contact()->bool:
 var found:Dictionary={}
 for body:StaticBody3D in cave.find_children("*","StaticBody3D",true,false):
  if not body.has_meta("weaver_summit_rock_shell"):continue
  var faces:PackedVector3Array=body.get_child(0).shape.get_faces();var count:=0;var samples:=0;var low:=0;var rooted:=0
  var bottom:=INF
  for local:Vector3 in faces:bottom=minf(bottom,local.y)
  for i in range(0,faces.size(),maxi(3,ceili(faces.size()/1600.))):
   var p:Vector3=body.to_global(faces[i]);var native:=h_at(xz(p));samples+=1
   if is_finite(native) and p.y<native+.08:count+=1
   if faces[i].y<bottom+1.0:
    low+=1;rooted+=int(is_finite(native) and p.y<native+.08)
  found[str(body.name)]=rooted if low>0 and float(rooted)/low>=.35 else 0
  print("WEAVER SUMMIT genuine rock contact ",body.name," native terrain embedded samples ",count,"/",samples," bottom band embedded ",rooted,"/",low," exact triangle vertices ",faces.size())
 return found.size()==8 and int(found.get("EastRearRootedCliffNativeSculpture",0))>0 and int(found.get("InsetRearCaveStoneNativeSculpture",0))>0 and int(found.get("RearSummitMassNativeSculpture",0))>0 and int(found.get("WesternSnowStrataNativeSculpture",0))>0 and int(found.get("WestStoneButtressNativeSculpture",0))>0
func native_fit(p,pt:Vector3)->bool:
 var q:=PhysicsShapeQueryParameters3D.new();q.shape=p.col.shape;q.collision_mask=POLICY.BODY_MASK;var skip:Array[RID]=[p.get_rid()]
 for other in actors:
  if other!=p:skip.append(other.get_rid())
 q.exclude=skip
 q.transform=p.col.global_transform;q.transform.origin+=pt+Vector3.UP*.065-p.global_position
 var contacts:=space.intersect_shape(q,8);print("SUMMIT actual native return box ",p.char_name," ",p.col.shape.size," at ",pt," contacts ",contacts);return contacts.is_empty()
func walk(p,points:Array,tol:=.12)->bool:
 for point:Vector3 in points:
  var ok:=false
  for f in 420:
   await physics_frame
   var d:Vector3=(point-p.global_position).slide(Vector3.UP)
   if d.length()<tol and p.is_on_floor():ok=true;break
   p.forced={"move":d.normalized()*clampf(d.length()*.65,.19,.52)}
  if not ok:print("WEAVER SUMMIT native walk BLOCK ",p.char_name," target=",point," actual=",p.global_position);p.forced={"move":Vector3.ZERO};return false
 p.forced={"move":Vector3.ZERO};await frames(4);return true
func visibility()->bool:
 var public:Array[Vector3]=[]
 var road:Array[Vector2]=[Vector2(14,-232),Vector2(70,-262),Vector2(130,-290)]
 for i in road.size()-1:
  var a:=road[i];var b:=road[i+1];var n:=maxi(1,ceili(a.distance_to(b)/1.20))
  for j in range(n+1):
   var pt:=a.lerp(b,float(j)/n)
   for lateral:float in [-.8,0.,.8]:
    var pp:=pt+Vector2(-(b-a).normalized().y,(b-a).normalized().x)*lateral
    if pp.distance_to(site)>37. or pp.y>-241.:continue
    var hit:=native_ground(pp)
    if not hit.is_empty():public.append(hit.position)
 var core:=0;var roof:=0;var hits:=0;var total:=0;var witness:Array=[];var all_witness:Array=[];var roof_witness:Array=[];var near_core:=0;var near_total:=0
 for from:Vector3 in public:
  for eye:float in [1.45,2.30]:
   var eye_pos:=from+Vector3.UP*eye;total+=1
   for i in 2:
    var point:=ORIGIN+Vector3.UP*(1.65 if i==0 else 3.95)
    var h:=space.intersect_ray(PhysicsRayQueryParameters3D.create(eye_pos,point,POLICY.BODY_MASK,ignores))
    var visible:bool=h.is_empty() or (cave.is_ancestor_of(h.collider) and not h.collider.has_meta("weaver_summit_rock_shell"))
    if i==0:
     core+=int(visible)
     if eye_pos.distance_to(point)<=22.:near_total+=1;near_core+=int(visible)
     all_witness.append({"eye":str(eye_pos),"local":str(cave.to_local(eye_pos)),"target":str(cave.to_local(point)),"visible":visible,"hit":str(h.collider) if not h.is_empty() else "empty","hit_local":str(cave.to_local(h.position)) if not h.is_empty() else "empty"})
     if visible and witness.size()<12:witness.append({"eye":eye_pos,"local":cave.to_local(eye_pos),"target":cave.to_local(point),"hit":str(h.collider) if not h.is_empty() else "empty","hit_local":str(cave.to_local(h.position)) if not h.is_empty() else "empty"})
     if not h.is_empty() and h.collider.has_meta("weaver_summit_rock_shell"):hits+=1
    else:
     roof+=int(visible);roof_witness.append({"eye":str(eye_pos),"local":str(cave.to_local(eye_pos)),"target":str(cave.to_local(point)),"visible":visible,"hit":str(h.collider) if not h.is_empty() else "empty","hit_local":str(cave.to_local(h.position)) if not h.is_empty() else "empty"})
 print("WEAVER SUMMIT true ordinary road eyes ",total," core visible ",core," roof visible ",roof," actual original rock/recess core occlusion ",hits," actual visible witnesses ",witness," portal visual distance near rays ",near_core,"/",near_total)
 var vf:=FileAccess.open("/tmp/weaver-summit-native-plain-core-witnesses.json",FileAccess.WRITE);vf.store_string(JSON.stringify(all_witness));vf.close()
 vf=FileAccess.open("/tmp/weaver-summit-native-plain-roof-witnesses.json",FileAccess.WRITE);vf.store_string(JSON.stringify(roof_witness));vf.close()
 return total>50 and core==0 and float(roof)/total<=.25 and hits>0
func done(code:int)->void:
 print("WEAVER SUMMIT PLAIN SCOPE SUMMARY ",checks-failures,"/",checks)
 for p in actors:p.queue_free()
 stage.queue_free();await frames(8);quit(code)
func run()->void:
 stage=Node3D.new();root.add_child(stage);source=load("res://assets/land/high_mountain.res");source.ours()
 for pair:Array in source.cells:
  var m:Mesh=pair[0];var aabb:=m.get_aabb()
  if REGION.grow(30.).intersects(Rect2(aabb.position.x,aabb.position.z,aabb.size.x,aabb.size.z)):mesh_body(m,Transform3D.IDENTITY,1,"OriginalSourceGround",true)
 for char_name in ["stiffles","larry"]:
  var p=load("res://scripts/pet.gd").new();p.setup(char_name,"p1_" if char_name=="stiffles" else "p2_");p.controlled=true;stage.add_child(p);p.position=Vector3(100,150,-500);p.set_physics_process(false);actors.append(p);ignores.append(p.get_rid())
 var a:Vector3=actors[0].col.shape.size;var b:Vector3=actors[1].col.shape.size;shape=BoxShape3D.new();shape.size=Vector3(maxf(a.x,b.x)+.14,maxf(a.y,b.y),maxf(a.z,b.z)+.14)
 build_source_scatter();await frames(6);space=stage.get_world_3d().direct_space_state
 var source_pad:=native_ground(xz(SOURCE_RETURN));print("SUMMIT prior native return ",source_pad.position if not source_pad.is_empty() else Vector3.INF," exact expected ",SOURCE_RETURN)
 if not check(not source_pad.is_empty() and absf(source_pad.position.y-SOURCE_RETURN.y)<.04,"actual source matches prior exact authentic Summit return"):await done(1);return
 if not check(tread_matches.size()==3,"exact three ordinary existing snow derivative source records verified and no others changed"):await done(2);return
 if not check(tree_overlap==0,"all existing meaningful source pines remain unmodified outside each genuine rock footprint"):await done(3);return
 var original:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/summit_upper_genuine_footing_route_candidate.json"))
 var route:Array=[]
 for strp:String in original.route:route.append(v3(strp))
 var face:=Basis(Vector3.UP,YAW);var local:=face.inverse()*(SOURCE_RETURN-ORIGIN);var pad_size:=Vector2.ZERO;var lo:=INF;var hi:=-INF;var top:=INF
 for size_:Vector2 in [Vector2(1.90,1.70),Vector2(1.75,1.60),Vector2(1.65,1.50),Vector2(1.55,1.45)]:
  lo=INF;hi=-INF
  for x:float in [-.49,-.245,0.,.245,.49]:
   for z:float in [-.49,-.245,0.,.245,.49]:
    var yy:=h_at(xz(ORIGIN+face*(local+Vector3(x*size_.x,0,z*size_.y))));lo=minf(lo,yy);hi=maxf(hi,yy)
  top=hi+.045;local.y=top-ORIGIN.y
  print("SUMMIT actual source slab size ",size_," height min/max ",lo,"/",hi," top ",top," jamb delta ",local.y-.382505)
  if is_finite(lo) and is_finite(hi) and top-lo<.72 and absf(local.y-.382505)<.60:pad_size=size_;break
 if not check(pad_size!=Vector2.ZERO,"visible native original stone pad rests on actual source slope"):await done(3);return
 var step:=Vector3(local.x-pad_size.x*.5-.50,0,local.z);var step_lo:=INF;var step_hi:=-INF
 for x:float in [-.51,-.255,0.,.255,.51]:
  for z:float in [-.65,-.325,0.,.325,.65]:
   var yy:=h_at(xz(ORIGIN+face*(step+Vector3(x,0,z))));step_lo=minf(step_lo,yy);step_hi=maxf(step_hi,yy)
 var step_top:=maxf(step_hi+.045,top-.23);step.y=step_top-ORIGIN.y
 print("SUMMIT actual measured adjacent stone step ",step," true source floor span ",step_lo,"/",step_hi," step top ",step_top," pad rise ",top-step_top)
 var step_depth:=0.
 # The exact east shoulder is already higher than this flat return pad.
 # It is not a missing lower step: preserve native hillside and require
 # actual whole-body normal native descent onto the slab. Only add stone
 # on a real lower shoulder where the original positive rise requires it.
 if top-step_top>=.08:
  if not check(is_finite(step_lo) and is_finite(step_hi) and step_top-step_lo<.62 and top-step_top<=.30,"native visible stone approach step on existing slope without open gap"):await done(4);return
  step_depth=step_top-step_lo+.16
 else:
  if not check(is_finite(step_lo) and is_finite(step_hi) and step_top-top<=.30,"native original east shoulder already supports ordinary descent, no invented step"):await done(4);return
 for j in range(ceili(REGION.size.y/GRID)+1):
  for i in range(ceili(REGION.size.x/GRID)+1):native_ground(at(Vector2i(i,j)))
 cave=SHELL.new();stage.add_child(cave)
 if not check(cave.build(ORIGIN,local,YAW,pad_size,top-lo+.16,step,step_depth),"actual original compact gate with exact 220-referenced authentic lower stone courses, extra .15m course keeps old lowest footprint"):await done(4);return
 await frames(6)
 for collider:CollisionObject3D in cave.find_children("*","CollisionObject3D",true,false):cave_rids.append(collider.get_rid())
 check(cave.shell.size()==8 and shell_source_contact(),"actual original rock rear foundation and rooted western flank")
 check(visibility(),"actual original public road core hidden by genuine rear-west cliff and sparse roof glimpse")
 var landing:=POLICY.inspect_landing(cave.return_pad,ignores)
 print("SUMMIT actual native landing ",landing," expected exact prior cutoff ",local)
 if not check(not landing.is_empty() and POLICY.face_clear(cave.threshold,landing,Vector2(1.50,2.25),ignores),"actual compact gate aperture and physical return native preflight"):await done(5);return
 if not check(native_fit(actors[0],landing.floor) and native_fit(actors[1],landing.floor),"unchanged native actual Stiffles and Larry transport poses fit"):await done(6);return
 if step_depth>0.:route[-1]=ORIGIN+face*step;route.append(cave.return_pad.global_position)
 else:route[-1]=cave.return_pad.global_position
 route.append(cave.threshold.to_global(Vector3(.20,0,1.15)))
 check(exact_source_visual_route(route),"original exact visible snow and branch route triangle clearance")
 # The previously proved route already curved EAST around the actual
 # original gateway, and the new rocks explicitly preserve that lane.
 # Walk the original mapped native curve first; no graph shortcut.
 for p in actors:
  p.global_position=route[0]+Vector3.UP*.10;p.velocity=Vector3.ZERO;p.set_physics_process(true);p.forced={"move":Vector3.ZERO};await frames(22)
  var ok:bool=p.is_on_floor() and await walk(p,route,.14)
  check(ok and POLICY.in_front(cave.threshold,p,Vector2(1.50,2.25)),"actual "+p.char_name+" original complete eastern source curve and entrance")
  var reverse:=route.duplicate();reverse.reverse();check(ok and await walk(p,reverse,.14),"actual "+p.char_name+" original complete eastern source physical return")
  p.set_physics_process(false);p.global_position=Vector3(0,100,0);await frames(3)
 var file:=FileAccess.open("/tmp/weaver-summit-native-plain-route.json",FileAccess.WRITE);file.store_string(JSON.stringify({"origin":ORIGIN,"yaw":YAW,"pad":local,"pad_size":pad_size,"pad_depth":top-lo+.16,"step":step,"step_depth":step_depth,"route":route,"native_physical":failures==0}));file.close()
 await done(int(failures>0))
