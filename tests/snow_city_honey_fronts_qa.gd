extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
 var high=load("res://scripts/high_mountain.gd").new()
 high.w=int((high.X1-high.X0)/high.STEP)+1;high.d=int((high.Z1-high.Z0)/high.STEP)+1;high.heights.resize(high.w*high.d)
 for j in range(int((-494.-high.Z0)/high.STEP),int((-294.-high.Z0)/high.STEP)+2):
  for i in range(int((-98.-high.X0)/high.STEP),int((162.-high.X0)/high.STEP)+2):
   high.heights[j*high.w+i]=high.height_at(high.X0+i*high.STEP,high.Z0+j*high.STEP)
 root.add_child(high)
 var city=load("res://scripts/snow_city.gd").new().build(high);high.add_child(city)
 await process_frame
 var art=city.get_node_or_null("HoneyMarketStreetDetails")
 if not art or art.lanterns.size()!=city.shops*2 or art.spills<8 or art.puddles<5 or art.props<1:printerr("CITY DETAIL incorrect market set ",art);quit(1);return
 var samples:=0;var max_error:=0.;var no_attach:=0
 for record in art.attachments:
  var block:Node3D=record[0];var hood:Node3D=block.get_node("MarketArcadeRoof")
  var mesh:MeshInstance3D=hood.get_child(0)
  var faces:PackedVector3Array=mesh.mesh.get_faces()
  var ribbon:MeshInstance3D=block.get_node("RoofHoneySmear")
  for q:Vector3 in ribbon.mesh.get_faces():
   var best:=INF
   for i in range(0,faces.size(),3):
    var a:Vector3=hood.transform*faces[i];var b:Vector3=hood.transform*faces[i+1];var c:Vector3=hood.transform*faces[i+2]
    var hit=Geometry3D.ray_intersects_triangle(q+Vector3.UP*.05,Vector3.DOWN,a,b,c)
    if hit!=null:best=minf(best,absf(q.y-Vector3(hit).y))
   if not is_finite(best):no_attach+=1;continue
   samples+=1;max_error=maxf(max_error,best)
 if no_attach>0 or max_error>.07:printerr("CITY HONEY roof contact problem ",no_attach," max gap ",max_error);quit(2);return
 var purple:=0;var amber:=0
 for l in art.lanterns:
  var paper:MeshInstance3D=l.body.get_child(1).get_child(0)
  if paper.material_override==art.purple:purple+=1
  elif paper.material_override==art.amber:amber+=1
 if purple<3 or amber<3:printerr("Missing lantern colors");quit(3);return
 print("CITY HONEY PASS ",art.spills," roof flows ",art.puddles," ground spills ",art.props," brew barrels ",purple," purple / ",amber," amber lanterns ",samples," attached roof vertices max gap ",max_error)
 quit()
