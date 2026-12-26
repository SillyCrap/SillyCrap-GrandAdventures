extends SceneTree
## Offline candidate author, never writes production land. Exact raw source pinned.
const SOURCE:="res://assets/land/high_mountain.res"
const SOURCE_SHA:="f4a529990cebd6ed3b344cffdfb0288acff387acc299ba16dd2caa18d1f14711"
var cuts:Array=[]
var arrays:Array=[]
var changed:=0
var removed:=0
var fields:Array=[Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_COLOR,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2]
func _initialize():call_deferred("run")
func point(path:PackedVector3Array,d:float)->Vector3:
 for i in path.size()-1:
  var length:=path[i].distance_to(path[i+1])
  if d<=length:return path[i].lerp(path[i+1],d/length)
  d-=length
 return path[-1]
func add_cut(path:PackedVector3Array,pair:Array)->void:
 var a:=point(path,pair[0]);var b:=point(path,pair[1]);cuts.append([a,b]);print("APERTURE ",pair," ",a," ",b)
func inside(p:Vector3,pad:=0.)->bool:
 for pair in cuts:
  var a:Vector3=pair[0];var b:Vector3=pair[1];var d:Vector3=(b-a).slide(Vector3.UP)
  var t:=clampf((p-a).dot(d)/d.length_squared(),0.,1.);var v:=p-a.lerp(b,t)
  var top:=3.88 if a.x< -330. else 3.28
  if v.y>-.08-pad and v.y<top+pad and v.slide(Vector3.UP).length_squared()<=pow(2.30+pad,2):return true
 return false
func mid(a:int,b:int)->int:
 var i:int=arrays[Mesh.ARRAY_VERTEX].size()
 for f in fields:
  if arrays[f]==null or arrays[f].size()==0:continue
  var v=arrays[f][a].lerp(arrays[f][b],.5)
  if f==Mesh.ARRAY_NORMAL:v=v.normalized()
  arrays[f].append(v)
 var tangent=arrays[Mesh.ARRAY_TANGENT]
 if tangent!=null and not tangent.is_empty():
  var v:Vector3=Vector3(tangent[a*4]+tangent[b*4],tangent[a*4+1]+tangent[b*4+1],tangent[a*4+2]+tangent[b*4+2]).normalized()
  tangent.append_array([v.x,v.y,v.z,tangent[a*4+3]])
  arrays[Mesh.ARRAY_TANGENT]=tangent
 return i
func split(a:int,b:int,c:int,idx:PackedInt32Array,depth:int)->void:
 var pa:Vector3=arrays[Mesh.ARRAY_VERTEX][a];var pb:Vector3=arrays[Mesh.ARRAY_VERTEX][b];var pc:Vector3=arrays[Mesh.ARRAY_VERTEX][c];var center:Vector3=(pa+pb+pc)/3.
 var r:=maxf(pa.distance_to(center),maxf(pb.distance_to(center),pc.distance_to(center)))
 if not inside(center,r):idx.append_array([a,b,c]);return
 if inside(pa) and inside(pb) and inside(pc) and inside(center):removed+=1;return
 if depth<=0 or r<.22:
  if inside(center):removed+=1
  else:idx.append_array([a,b,c])
  return
 var ab:=mid(a,b);var bc:=mid(b,c);var ca:=mid(c,a)
 split(a,ab,ca,idx,depth-1);split(ab,b,bc,idx,depth-1);split(ca,bc,c,idx,depth-1);split(ab,bc,ca,idx,depth-1)
func carve(m:ArrayMesh)->ArrayMesh:
 var box:=m.get_aabb();var near:=false
 for pair in cuts:
  var bounded:=AABB(pair[0],Vector3.ZERO).expand(pair[1]).grow(5.)
  if box.intersects(bounded):near=true;break
 if not near:return m
 arrays=m.surface_get_arrays(0)
 var old:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
 if old.is_empty():return m
 var idx:=PackedInt32Array();var count:=removed
 for i in range(0,old.size(),3):split(old[i],old[i+1],old[i+2],idx,6)
 if count==removed:return m
 arrays[Mesh.ARRAY_INDEX]=idx;changed+=1
 var out:=ArrayMesh.new();out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES);if out.get_surface_count()!=1:push_error("Native mesh creation failed");quit(2);return m
 out.surface_set_material(0,m.surface_get_material(0));return out
func run():
 var args:=OS.get_cmdline_user_args()
 if args.size()!=1 or not args[0].is_absolute_path() or not args[0].ends_with(".res") or args[0].simplify_path().begins_with(ProjectSettings.globalize_path("res://").simplify_path()) or FileAccess.get_sha256(SOURCE)!=SOURCE_SHA:
  push_error("Require pinned source and an isolated absolute .res destination outside the project");quit(2);return
 var bore=load("res://scripts/jade_bores.gd");var raw=load(SOURCE);var path:PackedVector3Array=bore.line(bore.SECRET.WEST)
 for pair in [[44.,54.],[348.,358.],[497.,506.],[586.5,596.]]:add_cut(path,pair)
 # Falls source mouth apron, local opening only approaching the existing bridge.
 var fall_route:Array=load("res://scripts/high_lake_rail_plan.gd").TRACK
 add_cut(bore.line(fall_route),[171.,178.5])
 var original:Array=raw.cells.duplicate();var before:PackedFloat32Array=raw.h;var scatter:Dictionary=raw.strewn
 raw.press(load("res://scripts/world/mountain_rock.gd").bee_lantis())
 var out:Array[Array]=[]
 for i in raw.cells.size():
  var pair:Array=raw.cells[i];var a:=carve(pair[0]);var b:=carve(pair[1]);out.append([original[i][0] if a==pair[0] else a,original[i][1] if b==pair[1] else b])
 raw.h=before;raw.strewn=scatter;raw.cells=out;raw.notes.mouths=carve(raw.notes.mouths)
 print("TERRAIN cut native meshes ",changed," removed tiny triangles ",removed," (source height grid unchanged)")
 var output:=args[0];var code:=ResourceSaver.save(raw,output,ResourceSaver.FLAG_COMPRESS);print("TERRAIN saved ",code," ",output);quit(code)
