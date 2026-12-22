extends SceneTree
func _initialize()->void:call_deferred("run")
func seam(arr:Array,a:Vector3,b:Vector3,step:float)->Dictionary:
 var p:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
 var rows:=ceili((b.y-a.y)/step)+1
 var nx:=ceili((b.x-a.x)/step)+1
 var nz:=ceili((b.z-a.z)/step)+1
 var under:=rows*(2*nx+2*nz)
 var max_gap:=0.;var bad:=0;var samples:=0
 var y_edge:float=(a.y-b.y)*.5
 var rim:Array[Vector3]=[]
 for i in range(under,p.size()):
  if absf(p[i].y-y_edge)<.0001:rim.append(p[i])
 for i in under:
  if absf(p[i].y-y_edge)>.0001:continue
  var gap:=INF
  for point in rim:gap=minf(gap,p[i].distance_to(point))
  max_gap=maxf(max_gap,gap);samples+=1
  if gap>.002:bad+=1
 var bottom:=INF
 for v in p:
  var at:=v+(a+b)*.5
  if absf(at.x)<2.7:bottom=minf(bottom,at.y)
 return {"max_gap":max_gap,"bad":bad,"samples":samples,"bottom":bottom}
func run()->void:
 var crag=load("res://scripts/crag.gd")
 var a:=Vector3(-11,11.2,-89.6);var b:=Vector3(11,32.,-86.4)
 var m:ArrayMesh=crag.sides(a,b,0.96,1000.,true)
 var fixed:=seam(m.surface_get_arrays(0),a,b,crag.SPACING)
 var file:=FileAccess.open("/tmp/ice-canyon-native-terrain.bin",FileAccess.READ)
 if file!=null:
  var d:Dictionary=file.get_var()
  var old:=seam(d.arch_arrays,a,b,crag.SPACING)
  print("ORIGINAL ICE ARCH ",old)
 print("STITCHED ICE ARCH ",fixed)
 var frost:MultiMeshInstance3D=crag.arch_frost(a,b,.96)
 var roots:PackedVector3Array=frost.get_meta("native_roots")
 var tips:PackedVector3Array=frost.get_meta("native_tips")
 var verts:PackedVector3Array=m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
 var farthest:=0.;var lowest:=INF
 for i in roots.size():
  var gap:=INF
  for v in verts:gap=minf(gap,roots[i].distance_to(v+(a+b)*.5))
  farthest=maxf(farthest,gap);lowest=minf(lowest,tips[i].y)
 print("FROST ",roots.size()," native roots, max gap ",farthest," lowest declared tip ",lowest)
 frost.free()
 if fixed.bad!=0 or fixed.samples<100 or fixed.bottom<10.40 or roots.size()<12 or farthest>.002 or lowest<10.68:
  printerr("Ice arch seam or headroom failed");quit(1);return
 quit(0)
