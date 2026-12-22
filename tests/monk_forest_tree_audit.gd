extends SceneTree
func _initialize()->void:run.call_deferred()
func run()->void:
 var ground=load("res://scripts/high_mountain.gd").new()
 var terrain=load("res://scripts/terrain.gd")
 for kind in ["pines","pine_clump","bamboo","bush_snow"]:
  var kit:Array=terrain.kit_mesh(kind);var m:Mesh=kit[0];var n:=0
  for i in m.get_surface_count():
   var a:Array=m.surface_get_arrays(i)
   var ix:PackedInt32Array=a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
   n+=ix.size()/3 if not ix.is_empty() else a[Mesh.ARRAY_VERTEX].size()/3
  print("KIT ",kind," tris ",n," bounds ",m.get_aabb()," scale ",kit[1])
 var plan=load("res://scripts/snow_city_plan.gd")
 ground.w=int((ground.X1-ground.X0)/ground.STEP)+1;ground.d=int((ground.Z1-ground.Z0)/ground.STEP)+1;ground.heights.resize(ground.w*ground.d)
 for j in ground.d:
  for i in ground.w:
   var x:float=ground.X0+i*ground.STEP;var z:float=ground.Z0+j*ground.STEP
   if x>=-100. and x<=4. and z>=-496. and z<=-396.:ground.heights[j*ground.w+i]=ground.height_at(x,z)
 root.add_child(ground)
 var city=load("res://scripts/snow_city.gd").new();city.terrain=ground;city.body=StaticBody3D.new();city.add_child(city.body);root.add_child(city)
 city._monk_grove()
 var grove=city.get_node("StifflesMonkForest")
 var records:Array=grove.get_meta("pine_root_records",[])
 var stats:Dictionary=grove.get_meta("pine_root_stats",{})
 var worst_float:=-INF;var max_burial:=0.;var count:=0;var failed:=0
 for record in records:
  for p:Vector3 in record.contacts:
   var q:Vector3=record.root+record.basis*(p*record.scale)
   var gap:float=q.y-ground.land_face_y(q.x,q.z)
   worst_float=maxf(worst_float,gap);max_burial=maxf(max_burial,-gap);count+=1
   if gap>.002 or gap<-.59:failed+=1
  if record.path_distance<2.65 or plan.forest_reserved(Vector2(record.root.x,record.root.z)):failed+=1
 print("FOREST ACTUAL ROOTS ",records.size()," contact probes=",count," max float=",worst_float," max burial=",max_burial," failed=",failed)
 print("FOREST STATS ",stats)
 if records.size()<400:failed+=1
 quit(1 if failed else 0)
