extends SceneTree
## Isolated original source author for one confirmed loose visual drift.
## Preserve original native ground, mesh topology/UV/color, pose and rows.
const FACES:=preload("res://scripts/land/collision_faces.gd")
const ORIGIN:=Vector3(109.364,169.391,-864.5164)
const ROOT:="res://assets/models/dungeons/dragon_highlake_tread/"
const REGION:=Rect2(106.,-868.,10.,10.)
const ROUTE:=[Vector2(111.9,-866.2),Vector2(111.75,-865.7),Vector2(111.75,-864.8),Vector2(111.55,-864.2),Vector2(111.30,-863.6),Vector2(111.15,-863.0),Vector2(110.85,-862.1)]
var world:Node3D
var space:PhysicsDirectSpaceState3D
func _initialize()->void:run.call_deferred()
func ground(at:Vector2)->Dictionary:return space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x,230,at.y),Vector3(at.x,100,at.y),1))
func distance(at:Vector2)->float:
 var best:=INF
 for i in ROUTE.size()-1:best=minf(best,at.distance_to(Geometry2D.get_closest_point_to_segment(at,ROUTE[i],ROUTE[i+1])))
 return best
func sculpt(mesh:Mesh,pose:Transform3D,profile:String)->ArrayMesh:
 var out:=ArrayMesh.new();var moves:=0;var total:=0;var max_cut:=0.
 for i in mesh.get_surface_count():
  var arr:=mesh.surface_get_arrays(i);var old:PackedVector3Array=arr[Mesh.ARRAY_VERTEX];var verts:=old.duplicate();var orig_norm:PackedVector3Array=arr[Mesh.ARRAY_NORMAL];var normals:=orig_norm.duplicate();var indices:PackedInt32Array=arr[Mesh.ARRAY_INDEX];var changed:Dictionary={}
  for j in verts.size():
   total+=1;var p:=pose*verts[j];var at:=Vector2(p.x,p.z);var d:=distance(at)
   if d>1.28:continue
   var h:=ground(at)
   if h.is_empty():continue
   var top:float=h.position.y-.09
   for dx:float in [-.67,0.,.67]:
    for dz:float in [-.67,0.,.67]:
     var near:=ground(at+Vector2(dx,dz))
     if not near.is_empty():top=minf(top,near.position.y-.09)
   var dest:=lerpf(p.y,minf(p.y,top),1.-smoothstep(.90,1.28,d))
   if absf(p.y-dest)<.00001:continue
   max_cut=maxf(max_cut,p.y-dest);p.y=dest;verts[j]=pose.affine_inverse()*p;changed[j]=true;moves+=1
  # Retain exact untouched normals; recalculate true changed local
  # surface normals weighted by original indexed triangle area.
  var accum:=PackedVector3Array();accum.resize(verts.size())
  for k in range(0,indices.size(),3):
   var a:=indices[k];var b:=indices[k+1];var c:=indices[k+2]
   var n:Vector3=(verts[b]-verts[a]).cross(verts[c]-verts[a])
   # Godot original winding normal orientation is explicit against
   # the original authored local normal, not assumed from exporter.
   if n.dot(orig_norm[a]+orig_norm[b]+orig_norm[c])<0.:n=-n
   accum[a]+=n;accum[b]+=n;accum[c]+=n
  for j:int in changed:
   if accum[j].length_squared()>.00000001:normals[j]=accum[j].normalized()
  arr[Mesh.ARRAY_VERTEX]=verts;arr[Mesh.ARRAY_NORMAL]=normals
  out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr);out.surface_set_material(i,mesh.surface_get_material(i))
 print("DRAGON exact ",profile," source vertices lowered ",moves,"/",total," max visual edge cut ",max_cut)
 return out if moves>0 and moves<total else null
func run()->void:
 var source=load("res://assets/land/high_mountain.res");source.ours();var land=source.land();var dress=load("res://scripts/land/dress.gd")
 world=Node3D.new();root.add_child(world);var cells:=0
 for q:Array in source.cells:
  var mesh:Mesh=q[0];var b:=mesh.get_aabb()
  if not REGION.grow(12.).intersects(Rect2(b.position.x,b.position.z,b.size.x,b.size.z)):continue
  var body:=StaticBody3D.new();world.add_child(body);var shape:=ConcavePolygonShape3D.new();shape.set_faces(FACES.extract(mesh));var col:=CollisionShape3D.new();col.shape=shape;body.add_child(col);cells+=1
 for i in 4:await physics_frame
 space=world.get_world_3d().direct_space_state
 var matched:=0
 for k:Dictionary in dress.chosen(land):
  if k.name!="drift" or not k.get("loose",false) or not k.has("plain"):continue
  for batch:Array in source.strewn[k.name]:
   for item:Array in batch[2]:
    var pose:Transform3D=item[0]
    if pose.origin.distance_to(ORIGIN)>.005:continue
    print("DRAGON exact original loose drift source pose ",pose," native variant ",batch[0]," actual source cells ",cells)
    for plain:bool in [false,true]:
     var profile:="plain" if plain else "high";var old:Mesh=dress.meshes(land,k,plain)[batch[0]];var new:=sculpt(old,pose,profile)
     if new==null:quit(3);return
     for i in old.get_surface_count():
      var a:=old.surface_get_arrays(i);var b:=new.surface_get_arrays(i)
      if a[Mesh.ARRAY_VERTEX].size()!=b[Mesh.ARRAY_VERTEX].size() or a[Mesh.ARRAY_INDEX]!=b[Mesh.ARRAY_INDEX] or a[Mesh.ARRAY_TEX_UV]!=b[Mesh.ARRAY_TEX_UV] or a[Mesh.ARRAY_COLOR]!=b[Mesh.ARRAY_COLOR]:quit(4);return
     if ResourceSaver.save(old,ROOT+"drift_"+profile+"_original.res")!=OK or ResourceSaver.save(new,ROOT+"drift_"+profile+"_edited.res")!=OK:quit(5);return
    matched+=1
 print("DRAGON original loose visual exact native high/plain derivative author ",matched,"/1")
 world.queue_free();await physics_frame;await physics_frame;quit(int(matched!=1))
