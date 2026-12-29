extends SceneTree
## Actual detached source station/ledge components, original authentic rail and
## parked wagon, original native convex far ledge/guard. Body-envelope graph
## only, not full Main route certification.
var stage:Node3D
var chasm:Node3D
var space:PhysicsDirectSpaceState3D
var arrival:=Vector3.ZERO
var target:=Vector3.ZERO
var dock_end:=Vector3.ZERO
var wagon:Node3D
var decks:Array[Node]=[]
var rejects:Dictionary={}
var connector_supported:=false
var shape:BoxShape3D
const CELL:=.12
const ORIGIN:=Vector2(300.0,-343.0)
const STEPUP:=preload("res://scripts/step_up.gd")
func _initialize()->void:run.call_deferred()
func frames(n:int)->void:
 for i in n:await physics_frame
func floor_at(v:Vector2)->Dictionary:
 var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(v.x,-192.9,v.y),Vector3(v.x,-196.0,v.y),1))
 if hit.is_empty() or hit.normal.y<.81 or absf(hit.position.y+194.5)>.75:return {}
 var n:=str(hit.collider.name)
 if n!="UpperGloomApproachSolidRamp" and not decks.has(hit.collider):return {}
 return hit
func body_at(v:Vector2)->Dictionary:
 var h:=floor_at(v)
 if h.is_empty():return {}
 var q:=PhysicsShapeQueryParameters3D.new();q.shape=shape;q.collision_mask=1|8|(1<<22)
 q.transform=Transform3D(Basis.IDENTITY,h.position+Vector3.UP*(shape.size.y*.5+.10))
 var bodies:=space.intersect_shape(q,6)
 if not bodies.is_empty():
  for b in bodies:
   var n:=str(b.collider.name);rejects[n]=int(rejects.get(n,0))+1
  return {}
 for dx:float in [-shape.size.x*.37,shape.size.x*.37]:
  for dz:float in [-shape.size.z*.37,shape.size.z*.37]:
   var c:=floor_at(v+Vector2(dx,dz))
   if c.is_empty() or absf(c.position.y-h.position.y)>.31:return {}
 return h
func near_key(p:Vector3,nodes:Dictionary,limit:=.25)->Vector2i:
 var key:=Vector2i(-1,-1);var best:=limit
 for u:Vector2i in nodes:
  var d:float=Vector2(p.x,p.z).distance_to(Vector2(nodes[u].position.x,nodes[u].position.z))
  if d<best:best=d;key=u
 return key
func graph(width:float,height:float)->Dictionary:
 rejects={};shape=BoxShape3D.new();shape.size=Vector3(width,height,width)
 var nodes:Dictionary={}
 for i in 78:
  for j in 76:
   var k:=Vector2i(i,j);var h:=body_at(ORIGIN+Vector2(k)*CELL)
   if not h.is_empty():nodes[k]=h
 var start:=near_key(arrival,nodes,.40)
 var end:=near_key(target,nodes,.50)
 print("GLOOM GUARD BODY ",width,"x",height," start=",start," target=",end," source blockers=",rejects," valid=",nodes.size())
 if start.x<0 or end.x<0:return {"path":[],"nodes":nodes.size()}
 var pred:Dictionary={start:start};var queue:Array[Vector2i]=[start];var cursor:=0
 while cursor<queue.size():
  var at:=queue[cursor];cursor+=1
  if at==end:break
  for off:Vector2i in [Vector2i(0,-1),Vector2i(-1,0),Vector2i(1,0),Vector2i(0,1)]:
   var n:=at+off
   if pred.has(n) or not nodes.has(n):continue
   var a:Vector3=nodes[at].position;var b:Vector3=nodes[n].position
   if absf(a.y-b.y)>.19:continue
   if body_at(Vector2((a.x+b.x)*.5,(a.z+b.z)*.5)).is_empty():continue
   pred[n]=at;queue.append(n)
 var path:Array[Vector3]=[]
 if pred.has(end):
  var k:=end
  while k!=start:path.append(nodes[k].position);k=pred[k]
  path.append(nodes[start].position);path.reverse()
 print("GLOOM GUARD GRAPH body=",width," reached=",pred.size()," route length=",path.size()," route=",path)
 return {"path":path,"nodes":nodes.size(),"connected":pred.size()}
func drive_native_pet(body,path:Array)->bool:
 if path.is_empty():return false
 for go:Vector3 in path:
  var arrived:=false
  for f in 100:
   await physics_frame
   var d:Vector3=(go-body.global_position).slide(Vector3.UP)
   if d.length()<.075 and body.is_on_floor():arrived=true;break
   body.forced={"move":d.normalized()*clampf(d.length()*2.,.20,.60)}
  if not arrived:
   print("GLOOM GUARD ACTUAL PET TRAVERSE FAIL at ",body.global_position," target=",go," floor=",body.is_on_floor())
   for i in body.get_slide_collision_count():
    var c=body.get_slide_collision(i);print("GLOOM GUARD ACTUAL PET CONTACT ",c.get_collider()," at ",c.get_position()," normal ",c.get_normal())
   return false
 body.forced={"move":Vector3.ZERO};return true
func walk_native(path:Array,width:float,height:float)->bool:
 if path.is_empty():return false
 var who:="stiffles" if width<1. else "larry"
 var body=load("res://scripts/pet.gd").new();body.setup(who,"p1_");body.controlled=true;root.add_child(body)
 body.global_position=path[0]+Vector3.UP*.10;body.forced={"move":Vector3.ZERO}
 await frames(16)
 print("GLOOM GUARD ACTUAL PET start ",who," shape=",body.col.shape.size," actual=",body.global_position," grounded=",body.is_on_floor())
 var ok:bool=body.is_on_floor() and await drive_native_pet(body,path)
 print("GLOOM GUARD ACTUAL PET inward ",who," actual=",body.global_position," pass=",ok)
 if ok:
  var back:Array=path.duplicate();back.reverse()
  ok=await drive_native_pet(body,back)
 print("GLOOM GUARD ACTUAL PET reverse ",who," actual=",body.global_position," pass=",ok)
 body.queue_free();await frames(4);return ok
func source_support_opening()->bool:
 var points:PackedVector3Array=chasm.far_strip
 var connector:StaticBody3D=decks[1]
 var excludes:Array[RID]=[]
 for node in stage.find_children("*","CollisionObject3D",true,false):
  if node!=connector:excludes.append(node.get_rid())
 var good:=0;var total:=0;var largest:=0.
 for i in range(points.size()-4,points.size()-1):
  var a:Vector3=points[i];var b:Vector3=points[i+1]
  var previous:Vector3=(points[i+1]-points[i-1]).normalized().cross(Vector3.UP).normalized()
  var next:Vector3=(points[mini(i+2,points.size()-1)]-a).normalized().cross(Vector3.UP).normalized()
  var start:Vector3=chasm.to_global(a+previous*1.70);var finish:Vector3=chasm.to_global(b+next*1.70)
  for j in 21:
   var p:Vector3=start.lerp(finish,float(j)/20.);total+=1
   var h:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*.45,p-Vector3.UP*.6,1,excludes))
   if h.is_empty() or h.collider!=connector:continue
   largest=maxf(largest,absf(h.position.y-p.y));good+=1
 print("GLOOM GUARD removed exact segment source connector native support ",good,"/",total," maximum native y delta=",largest)
 return good==total and largest<.35
func run()->void:
 stage=Node3D.new();root.add_child(stage)
 var plan=load("res://scripts/jade_secret_plan.gd")
 var line=load("res://scripts/jade_long_line.gd").new().build(plan.EAST,Color("#f19c47"),0,true,true);stage.add_child(line)
 chasm=load("res://scripts/golden_chasm_room.gd").new().build();stage.add_child(chasm);chasm.global_position=Vector3(280.8,-208.7,-281.9)
 var path:PackedVector3Array=line.track
 var end:Vector3=chasm.to_global(Vector3(24,14.2,-57)).lerp(chasm.to_global(Vector3(21,13.45,-51.75)),.26)-Vector3.UP*.025
 var fwd:Vector3=(path[-6]-path[-1]).slide(Vector3.UP).normalized();var side:=fwd.cross(Vector3.UP)
 if side.dot(end-path[-1])<0.:side=-side
 arrival=path[-1]+side*2.1;dock_end=end
 var link=load("res://scripts/jade_secret_link.gd")
 link._deck(stage,arrival-fwd*2.12,arrival+fwd*2.85,2.20,false);decks.append(stage.get_child(stage.get_child_count()-1))
 link._deck(stage,end,arrival,2.64,false);decks.append(stage.get_child(stage.get_child_count()-1))
 wagon=load("res://scripts/jade_shuttle_cart.gd").new().build(path,Vector3.INF,Vector3.INF,true,false);stage.add_child(wagon);wagon.set_physics_process(false);wagon._distance=wagon._len;wagon._pose(0.)
 target=chasm.to_global(Vector3(22.8,14.0,-54.9))
 await frames(8);space=stage.get_world_3d().direct_space_state
 print("GLOOM GUARD exact arrival=",arrival," dock end=",dock_end," target=",target," native parked wagon=",wagon._cart.global_position)
 connector_supported=source_support_opening()
 var rows:Array=[]
 for dims:Vector2 in [Vector2(.90,.945),Vector2(1.10,1.305)]:
  var g:=graph(dims.x,dims.y);var passed:=await walk_native(g.path,dims.x,dims.y)
  g["native_pass"]=passed;g["connector_supported"]=connector_supported;rows.append(g)
 var dest:=FileAccess.open("/tmp/gloom-guard-source-graph.json",FileAccess.WRITE);dest.store_string(JSON.stringify(rows));dest.close()
 stage.queue_free();await frames(12);quit(0 if connector_supported and rows[0].native_pass and rows[1].native_pass else 1)
