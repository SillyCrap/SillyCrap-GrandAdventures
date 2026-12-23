extends SceneTree
## Native raw authored clips, complete source skeleton and true independent
## spectacles control; no world fixture or gameplay claims.
var good:=0
var bad:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
 if ok:good+=1;print("PASS ",label)
 else:bad+=1;push_error(label)
func raw(path:String)->Node3D:
 var d=GLTFDocument.new();var s=GLTFState.new()
 if d.append_from_file(path,s)!=OK:return null
 return d.generate_scene(s)
func rig(n:Node)->Skeleton3D:return n.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
func anim(n:Node)->AnimationPlayer:return n.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
func meshes(n:Node)->Array:
 return n.find_children("*","MeshInstance3D",true,false).filter(func(m):return m.skin!=null)
func triangles(n:Node)->int:
 var total=0
 for m:MeshInstance3D in meshes(n):
  for i in m.mesh.get_surface_count():total+=int(m.mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX].size()/3)
 return total
func pos(m:MeshInstance3D,s:Skeleton3D)->PackedVector3Array:
 var a=m.mesh.surface_get_arrays(0);var p:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var j:PackedInt32Array=a[Mesh.ARRAY_BONES];var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS];var out:=PackedVector3Array();var ts:Array[Transform3D]=[]
 for b in m.skin.get_bind_count():
  var i=s.find_bone(m.skin.get_bind_name(b))
  if i<0:i=m.skin.get_bind_bone(b)
  ts.append(s.get_bone_global_pose(i)*m.skin.get_bind_pose(b))
 var stride=int(j.size()/p.size())
 for i in p.size():
  var q:=Vector3.ZERO
  for k in stride:q+=ts[j[i*stride+k]]*p[i]*w[i*stride+k]
  out.append(q)
 return out
func delta(a:PackedVector3Array,b:PackedVector3Array)->float:
 var d=0.
 assert(a.size()==b.size())
 for i in a.size():d=maxf(d,a[i].distance_to(b[i]))
 return d
## Solve only the existing finger/hand/cane assembly using the original elbow
## around anatomical forward axis. Sample source idle and walk, preserve all
## other bones/lengths. Output deterministic authored quaternion tracks.
func min_after(points:PackedVector3Array,ids:Array,pivot:Vector3,deg:float)->float:
 var rot=Quaternion(Vector3.BACK,deg_to_rad(deg));var y=INF
 for i in ids:y=minf(y,(pivot+rot*(points[i]-pivot)).y)
 return y
func run():
 var args=OS.get_cmdline_user_args();var a=raw(args[0]);root.add_child(a);var sk=rig(a);var an=anim(a);var cane=a.find_child("GrannyRam_CompleteCane",true,false) as MeshInstance3D
 var body:MeshInstance3D=meshes(a).filter(func(m):return str(m.name).begins_with("Meshy"))[0]
 var restc=pos(cane,sk);var restb=pos(body,sk);var tipids=[]
 for i in restc.size():
  if restc[i].y<.012:tipids.append(i)
 var footids=[]
 for i in restb.size():
  if restb[i].y<.012:footids.append(i)
 var elbow=sk.find_bone("forearm.R");var ep=sk.get_bone_parent(elbow)
 var result={}
 for clip in ["idle","walk"]:
  var times=[];var rots=[];var angles=[];var targets=[];var gaps=[]
  var count=ceili(an.get_animation(clip).length*48.)
  for step in range(count+1):
   var phase=float(step)/float(count);var t=an.get_animation(clip).length*phase
   sk.reset_bone_poses();an.play(clip);an.seek(t,true);an.advance(0);sk.force_update_all_bone_transforms()
   var cp=pos(cane,sk);var bp=pos(body,sk);var floor=INF
   for i in footids:floor=minf(floor,bp[i].y)
   # World nominal support plane, never below nominal floor even if the
   # original hoof pose itself briefly penetrates. During opposite-leg
   # stance keep cane planted; lift it smoothly by up to 42 mm in recovery.
   var lift=0.
   if clip=="walk":
    var u=fposmod(phase-.50,1.)
    if u<.58:lift=.042*pow(sin(PI*u/.58),2.)
   var goal=maxf(0.,floor)+.002+lift;var pivot=sk.get_bone_global_pose(elbow).origin
   var start=min_after(cp,tipids,pivot,0.);var lower=min_after(cp,tipids,pivot,-35.)
   var lo=-35.;var hi=0.
   if start<=goal:lo=0.;hi=0.
   elif lower>goal:lo=-35.;hi=-35.
   else:
    for j in 20:
     var mid=(lo+hi)*.5
     if min_after(cp,tipids,pivot,mid)<goal:lo=mid
     else:hi=mid
   var deg=(lo+hi)*.5
   var parent_basis=sk.get_bone_global_pose(ep).basis.orthonormalized();var local_axis=parent_basis.inverse()*Vector3.BACK;var q=(Quaternion(local_axis,deg_to_rad(deg))*sk.get_bone_pose_rotation(elbow)).normalized()
   sk.set_bone_pose_rotation(elbow,q);sk.force_update_all_bone_transforms();var pp=pos(cane,sk);var actual=INF
   for i in tipids:actual=minf(actual,pp[i].y)
   times.append(t);rots.append([q.x,q.y,q.z,q.w]);angles.append(deg);targets.append(goal);gaps.append(actual-goal)
  print(clip," keys ",count+1," correction angles ",angles.min()," to ",angles.max()," goal error ",gaps.min()," to ",gaps.max())
  result[clip]={"times":times,"rotations":rots,"angles":angles,"targets":targets,"errors":gaps}
 a.free();var f=FileAccess.open(args[1],FileAccess.WRITE);f.store_string(JSON.stringify(result));quit()
