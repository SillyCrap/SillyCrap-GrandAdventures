extends SceneTree
## Native raw authored clips, complete source skeleton and true independent
## localized true pupil repair with exact actual native source geometry parity.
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
func pos(m:MeshInstance3D,s:Skeleton3D,surface:int=0)->PackedVector3Array:
 var a=m.mesh.surface_get_arrays(surface);var p:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var j:PackedInt32Array=a[Mesh.ARRAY_BONES];var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS];var out:=PackedVector3Array();var ts:Array[Transform3D]=[]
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
var cut=[6578,6488,6670,6781,6971,7042,6807,6996,6962,12218,12239,12350,12449,12557,12608,12991,12946,12900,13027,12571]
func tripos(m:MeshInstance3D,s:Skeleton3D,surf:int)->PackedVector3Array:
 var p=pos(m,s,surf);var arr=m.mesh.surface_get_arrays(surf);var ix:PackedInt32Array=arr[Mesh.ARRAY_INDEX];var o:=PackedVector3Array()
 o.resize(ix.size())
 for i in ix.size():o[i]=p[ix[i]]
 return o
func tri_compare(asrc:MeshInstance3D,adst:MeshInstance3D,sa:Skeleton3D,sb:Skeleton3D)->float:
 var src=tripos(asrc,sa,0);var same=tripos(adst,sb,0);var patch=tripos(adst,sb,2);var n=0;var drift=0.
 for t in range(src.size()/3):
  if t in cut:continue
  for j in 3:drift=maxf(drift,src[t*3+j].distance_to(same[n*3+j]))
  n+=1
 for i in cut.size():
  for j in 3:drift=maxf(drift,src[cut[i]*3+j].distance_to(patch[i*3+j]))
 return maxf(drift,delta(tripos(asrc,sa,1),tripos(adst,sb,1)))
func run()->void:
 var args=OS.get_cmdline_user_args();var a=raw(args[0]);var b=raw(args[1]);check(a!=null and b!=null,"Both actual raw Chef sources import")
 if bad:quit(bad);return
 root.add_child(a);root.add_child(b);var sa=rig(a);var sb=rig(b);var am=meshes(a);var bm=meshes(b)
 check(sa.get_bone_count()==29 and sb.get_bone_count()==29 and am.size()==2 and bm.size()==2,"29 source controls and both attached source meshes")
 check(triangles(a)==triangles(b),"All actual imported triangle counts unchanged")
 var bodya:MeshInstance3D=am.filter(func(m):return not str(m.name).begins_with("ChefHatCrown"))[0]
 var bodyb:MeshInstance3D=bm.filter(func(m):return not str(m.name).begins_with("ChefHatCrown"))[0]
 var hata:MeshInstance3D=am.filter(func(m):return str(m.name).begins_with("ChefHatCrown"))[0]
 var hatb:MeshInstance3D=bm.filter(func(m):return str(m.name).begins_with("ChefHatCrown"))[0]
 check(bodya.mesh.get_surface_count()==2 and bodyb.mesh.get_surface_count()==3 and bodyb.mesh.surface_get_arrays(2)[Mesh.ARRAY_INDEX].size()==60,"Only 20 localized eye triangles added to isolated material; no triangle lost")
 var restok=true
 for i in 29:restok=restok and sa.get_bone_name(i)==sb.get_bone_name(i) and sa.get_bone_rest(i)==sb.get_bone_rest(i)
 check(restok,"All actual rest joints exact")
 var rest=tri_compare(bodya,bodyb,sa,sb)
 print("Rest triangle positional drift ",rest)
 check(rest==0.,"All actual native eye/coat triangle positions exact")
 var aa=anim(a);var ba=anim(b);var clips=aa.get_animation_list()
 check(clips==ba.get_animation_list(),"Original authored animation names exact")
 var md=0.;var mb=0.;var drift=0.;var samples=0
 for clip in clips:
  var ca=aa.get_animation(clip);var cb=ba.get_animation(clip)
  check(ca.get_track_count()==cb.get_track_count() and ca.length==cb.length,"Original clip tracks and length "+clip)
  for t in [.0,.25,.5,.75,.95]:
   aa.play(clip);ba.play(clip);aa.seek(ca.length*t,true);ba.seek(cb.length*t,true);aa.advance(0);ba.advance(0)
   sa.force_update_all_bone_transforms();sb.force_update_all_bone_transforms()
   for i in 29:
    var x=sa.get_bone_global_pose(i);var y=sb.get_bone_global_pose(i);md=maxf(md,x.origin.distance_to(y.origin));mb=maxf(mb,maxf(x.basis.x.distance_to(y.basis.x),maxf(x.basis.y.distance_to(y.basis.y),x.basis.z.distance_to(y.basis.z))))
   drift=maxf(drift,tri_compare(bodya,bodyb,sa,sb))
   for s in hata.mesh.get_surface_count():drift=maxf(drift,delta(tripos(hata,sa,s),tripos(hatb,sb,s)))
   samples+=1
 print("Authored sample count ",samples," bone origin delta ",md," basis delta ",mb," all body and hat triangle drift ",drift)
 check(md==0. and mb==0. and drift==0.,"All actual source-authored motion remains exactly identical")
 aa.stop();ba.stop();var posecount=0;var ext=0.
 for name in ["head","jaw","tongue","ear.L","ear.R","chef_hat_crown"]:
  var id=sa.find_bone(name);check(id>=0,"Actual existing articulated "+name)
  for dir in [Vector3.RIGHT,Vector3.UP,Vector3.FORWARD]:
   for angle in [-25.,25.]:
    for sk in [sa,sb]:
     sk.reset_bone_poses();var axis=sk.get_bone_global_rest(id).basis.inverse()*dir
     sk.set_bone_pose_rotation(id,sk.get_bone_rest(id).basis.get_rotation_quaternion()*Quaternion(axis,deg_to_rad(angle)));sk.force_update_all_bone_transforms()
    ext=maxf(ext,tri_compare(bodya,bodyb,sa,sb))
    for s in hata.mesh.get_surface_count():ext=maxf(ext,delta(tripos(hata,sa,s),tripos(hatb,sb,s)))
    posecount+=1
 print("Signed local pose count ",posecount," actual geometry drift ",ext)
 check(posecount==36 and ext==0.,"All signed head/jaw/tongue/ear/hat pose triangle positions exact")
 a.free();b.free();print("CHEF PUPILS ",good,"/",good+bad);quit(bad)
