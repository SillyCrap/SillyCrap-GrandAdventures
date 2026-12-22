extends RefCounted
## Seat the original scanned snowy verge boulder geometry by the actual
## low vertices, instead of planting a full bounding box on a steep slope.
static func install(parent:Node3D,terrain:Node,source_route:Array,public_route:Array)->Node3D:
 var node:=Node3D.new();node.name="RootedWestPassBoulders";parent.add_child(node)
 var helper=load("res://scripts/monk_pine_components.gd")
 var parts:Array=helper.parts("rocks_c")
 if parts.is_empty():return node
 var part:Dictionary=parts[0]
 var kit:Array=Terrain.kit_mesh("rocks_c")
 var source:Mesh=kit[0]
 var base_size:float=maxf(source.get_aabb().size.x,source.get_aabb().size.z)
 var surface:PackedVector3Array=terrain.visual_surface_vertices()
 var records:Array=[]
 for i in range(2,source_route.size()-1,2):
  var a:Vector3=source_route[i-1];var b:Vector3=source_route[i+1];var here:Vector3=source_route[i]
  var along:=Vector2(b.x-a.x,b.y-a.y).normalized()
  var verge:=Vector2(along.y,-along.x)
  var preferred:=Vector2(here.x,here.y)+verge*7.75
  var best:Dictionary={};var score:=INF;var candidates:Array=[]
  var guides:=parent.get_node_or_null("WestPassGuides")
  for width:float in [2.60,2.0,1.6,1.20,.90]:
   var scale_:float=width/base_size
   var radius:float=part.radius*scale_
   for side:float in [1.,-1.]:
    for shift:float in [0.,-1.6,1.6,-3.2,3.2,-4.5,4.5]:
     for off:float in [4.1,4.6,5.0,5.6,6.2,6.8,7.5]:
      var p:=Vector2(here.x,here.y)+along*shift+verge*off*side
      var dist:=_distance(public_route,p)
      if dist<3.15+radius or MedusaHollow.clear(p.x,p.y):continue
      if p.distance_to(Vector2(Valley.CAMP.x,Valley.CAMP.z))<6.3 or p.distance_to(Vector2(-76.054,-40.066))<3.8:continue
      var blocked:=false
      if guides:
       for marker in guides.get_children():
        if p.distance_to(Vector2(marker.position.x,marker.position.z))<radius+1.4:blocked=true;break
      if blocked:continue
      # Cheap coarse terrain tests rank candidates before evaluating
      # hundreds of actual mesh contacts on only a few best sites.
      var lo:float=terrain.ground_y(p.x,p.y);var hi:=lo
      for axis:Vector2 in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
       var q:=p+axis*radius*.78;var height_:float=terrain.ground_y(q.x,q.y)
       lo=minf(lo,height_);hi=maxf(hi,height_)
      if hi-lo>part.height*scale_*1.05:continue
      var rough_rank:float=(hi-lo)*.55+p.distance_to(preferred)*.14+(2.6-width)*.23
      candidates.append({"p":p,"scale":scale_,"width":width,"clearance":dist-radius,"rank":rough_rank})
  candidates.sort_custom(func(a,b):return a.rank<b.rank)
  var shortlist:Array=candidates.slice(0,16)
  for width:float in [2.6,2.,1.6,1.2,.9]:
   var same:=candidates.filter(func(c):return is_equal_approx(float(c.width),width))
   for candidate in same.slice(0,5):
    if not shortlist.has(candidate):shortlist.append(candidate)
  for entry in shortlist:
   var p:Vector2=entry.p;var scale_:float=entry.scale
   var rot:=Basis(Vector3.UP,i*.9)
   var low:=INF;var high:=-INF
   for q:Vector3 in part.contacts:
    var local:=rot*(q*scale_)
    var g:float=terrain.visual_surface_y(p.x+local.x,p.y+local.z,surface)-local.y
    low=minf(low,g);high=maxf(high,g)
   var burial:=high-low+.035
   # Rocks are naturally sunk into banks. Keep at least a third of
   # their original height above the highest contacted rock face.
   if burial>part.height*scale_*.66:continue
   var rank:float=burial*.5+p.distance_to(preferred)*.14+(2.6-float(entry.width))*.23
   if rank<score:
    score=rank;best={"p":p,"root":Vector3(p.x,low-.035,p.y),"rot":rot,"scale":scale_,"burial":burial,"distance":entry.clearance}
  if best.is_empty():continue
  var body:=StaticBody3D.new()
  body.name="RootedBoulder%02d"%i
  body.transform=Transform3D(best.rot.scaled(Vector3.ONE*float(best.scale)),best.root)
  var art:=MeshInstance3D.new();art.mesh=part.mesh;body.add_child(art)
  var col:=CollisionShape3D.new();var shape:Shape3D=part.mesh.create_trimesh_shape();col.shape=shape;body.add_child(col)
  node.add_child(body)
  records.append({"root":best.root,"basis":best.rot,"scale":best.scale,"contacts":part.contacts,"burial":best.burial,"path_clearance":best.distance})
 node.set_meta("root_records",records)
 return node
static func _distance(route:Array,p:Vector2)->float:
 var best:=INF
 for i in route.size()-1:
  var a:=Vector2(route[i].x,route[i].y);var b:=Vector2(route[i+1].x,route[i+1].y)
  var q:=Geometry2D.get_closest_point_to_segment(p,a,b)
  best=minf(best,p.distance_to(q))
 return best
