extends SceneTree
## Native exact rock mesh in the local wet tunnel/market exit cells.
## Check a conservative 1.1m square Pet body swept through the portal.
func _initialize()->void:run.call_deferred()
func run()->void:
 var high=load("res://scripts/high_mountain.gd").new()
 var bores=load("res://scripts/jade_bores.gd")
 var market=load("res://scripts/high_lake_market_plan.gd")
 var wet=load("res://scripts/high_lake_south_wet_plan.gd")
 high.w=roundi((high.X1-high.X0)/high.STEP)+1
 high.d=roundi((high.Z1-high.Z0)/high.STEP)+1
 high.heights.resize(high.w*high.d)
 root.add_child(high)
 var vertices:=PackedVector3Array()
 var indices:=PackedInt32Array()
 var cols:=10
 var rows:=12
 for z in rows:
  for x in cols:
   var p:=Vector2(-40.+4.*x,-792.+4.*z)
   var y:float=high.height_at(p.x,p.y)
   vertices.append(Vector3(p.x,y,p.y))
   high.heights[roundi((p.y-high.Z0)/high.STEP)*high.w+roundi((p.x-high.X0)/high.STEP)]=y
 for z in rows-1:
  for x in cols-1:
   var a:=z*cols+x
   indices.append_array(PackedInt32Array([a,a+1,a+cols,a+1,a+cols+1,a+cols]))
 var surface:Array=[];surface.resize(Mesh.ARRAY_MAX);surface[Mesh.ARRAY_VERTEX]=vertices;surface[Mesh.ARRAY_INDEX]=indices
 bores.carve(high,surface)
 var rock:StaticBody3D=high.get_node("RockAroundMine")
 await physics_frame;await physics_frame
 var path:Array=market.rounded_join(market.SOUTH_JOIN[0].slice(5))
 var shape:=BoxShape3D.new();shape.size=Vector3(1.1,1.10,1.1)
 var faults:=0;var count:=0;var index:=0;var distance:=0.
 for i in path.size()-1:
  var a:Vector3=path[i];var b:Vector3=path[i+1]
  var n:=maxi(1,ceili(a.distance_to(b)*10.))
  for j in n:
   var p:=a.lerp(b,float(j)/n)
   if distance+a.distance_to(p)>6.:break
   # Lowest foot on the continuous paving; test from 6cm above it
   # to avoid a legitimate tiny terrain edge below the sole.
   var query:=PhysicsShapeQueryParameters3D.new();query.shape=shape
   query.transform=Transform3D(Basis.IDENTITY,p+Vector3.UP*.61)
   query.collision_mask=1
   var blockers:Array=high.get_world_3d().direct_space_state.intersect_shape(query)
   count+=1
   if blockers.any(func(hit):return hit.collider==rock):
    faults+=1;print("EXIT BLOCK ",p)
  distance+=a.distance_to(b)
  if distance>6.:break
 print("WET EXIT NATIVE clearance probes=",count," faults=",faults," old curtain air=",bores.contains(Vector3(-23.75,166.7541,-778.25),true))
 high.queue_free();await process_frame
 quit(0 if faults==0 and count>45 else 1)
