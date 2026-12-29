extends SceneTree
const ROOT="res://assets/models/dimension_capture/beasts/niu_hu_crushing_chasm/"
var passed:=0
var failed:=0
func check(ok:bool,label:String)->void:
 if ok:passed+=1
 else:failed+=1
 print(("PASS " if ok else "FAIL ")+label)
func _initialize()->void:call_deferred("run")
func get_mats(sk:Skeleton3D,skin:Skin)->Array[Transform3D]:
 var spans:Array[Transform3D]=[]
 for i in skin.get_bind_count():
  var b=skin.get_bind_bone(i)
  if b<0:b=sk.find_bone(skin.get_bind_name(i))
  spans.append(sk.get_bone_global_pose(b)*skin.get_bind_pose(i))
 return spans
func one_vertex(i:int,v:PackedVector3Array,w:PackedFloat32Array,j:PackedInt32Array,spans:Array[Transform3D],stride:int)->Vector3:
 var p:=Vector3.ZERO
 for k in stride:
  var weight=w[i*stride+k]
  if weight>0.0000001:p+=((spans[j[i*stride+k]]*v[i])*weight)
 return p
func all_vertices(v:PackedVector3Array,w:PackedFloat32Array,j:PackedInt32Array,spans:Array[Transform3D],stride:int)->PackedVector3Array:
 var out:=PackedVector3Array();out.resize(v.size())
 for i in v.size():out[i]=one_vertex(i,v,w,j,spans,stride)
 return out
func grid_key(p:Vector3)->Vector3i:return Vector3i(round(p.x*10000),round(p.y*10000),round(p.z*10000))
func find_point(p:Vector3,grid:Dictionary,v:PackedVector3Array)->int:
 var key=grid_key(p)
 var best=-1;var dist=1.0
 for x in range(-1,2):
  for y in range(-1,2):
   for z in range(-1,2):
    var k=key+Vector3i(x,y,z)
    if grid.has(k):
     for i in grid[k]:
      var d=v[i].distance_squared_to(p)
      if d<dist:best=i;dist=d
 return best if dist<0.0000000025 else -1
func native_target(fix:Dictionary,t:float)->Dictionary:
 var points:Array[Vector3]=[];var support:Array[bool]=[true,true,true,true]
 for p in fix.ready_targets:points.append(Vector3(p[0],p[1],p[2]))
 for order_i in fix.walk_order.size():
  var idx:int=fix.walk_order[order_i];var progress:float=clamp((t-order_i*.25)/.25,0,1)
  var advance=progress*progress*(3-2*progress)
  points[idx].z+=fix.stride*advance
  if progress>0 and progress<1:points[idx].y+=fix.lift*4*progress*(1-progress);support[idx]=false
 return {"points":points,"support":support}
func audit_edges(pos:PackedVector3Array,rest:PackedVector3Array,inds:PackedInt32Array)->Dictionary:
 var valid=0;var severe=0;var peak=0.0
 for i in range(0,inds.size(),3):
  for k in 3:
   var a=inds[i+k];var b=inds[i+(k+1)%3];var length=rest[a].distance_to(rest[b])
   if length<.002:continue
   var ratio=pos[a].distance_to(pos[b])/length
   valid+=1;peak=maxf(peak,ratio)
   if ratio>1.6:severe+=1
 return {"peak":peak,"severe":severe,"edges":valid}

func run()->void:
 var fix=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"locomotion/niu_contact_fixture.json")) as Dictionary
 var p=(load(ROOT+"locomotion/niu_hu_crushing_chasm_locomotion.gltf") as PackedScene)
 var model=p.instantiate() as Node3D;root.add_child(model)
 var mi=model.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
 var sk=model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
 var ap=model.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
 var a=mi.mesh.surface_get_arrays(0);var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS];var j:PackedInt32Array=a[Mesh.ARRAY_BONES];var stride=w.size()/v.size()
 var grid={}
 for i in v.size():
  var k=grid_key(v[i]);if not grid.has(k):grid[k]=[]
  grid[k].append(i)
 var contacts:Array[PackedInt32Array]=[]
 for foot in fix.contacts:
  var ids=PackedInt32Array()
  for point in foot:
   ids.append(find_point(Vector3(point[0],point[1],point[2]),grid,v))
  contacts.append(ids)
 for clip in ["Niu Hu — Grounded Ready Transition","Niu Hu — Raised Paw Preview"]:
  var length=ap.get_animation(clip).length
  print("SOURCE POSE PROBE ",clip)
  for part:int in range(0,11):
   ap.play(clip);ap.seek(length*part/10.,true);ap.pause();sk.force_update_all_bone_transforms()
   var spans=get_mats(sk,mi.skin);var result=[]
   for foot in contacts:
    var low=100.;var c=Vector3.ZERO
    for i:int in foot:
     var pp=one_vertex(i,v,w,j,spans,stride);c+=pp;low=minf(low,pp.y)
    c/=foot.size();result.append([snappedf(low-fix.ground_y,.0001),c])
   print("  f=",part/10.," paw gaps/centres ",result)
 for b in sk.get_bone_count():
  if sk.get_bone_name(b) in ["root","neck","head","jaw","ear.L","ear.R","chest","spine","tail.01"]:
   print("POSE BONE ",sk.get_bone_name(b)," rest basis ",sk.get_bone_rest(b).basis)
 model.free();quit(0)
