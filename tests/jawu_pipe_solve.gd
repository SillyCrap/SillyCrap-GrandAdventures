extends SceneTree
func _initialize():run.call_deferred()
func raw(path:String)->Node3D:
 var d=GLTFDocument.new();var s=GLTFState.new();assert(d.append_from_file(path,s)==OK);return d.generate_scene(s)
func rig(n:Node)->Skeleton3D:return n.find_children("*","Skeleton3D",true,false)[0]
func anim(n:Node)->AnimationPlayer:return n.find_children("*","AnimationPlayer",true,false)[0]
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
func nearest(a:PackedVector3Array,p:Vector3)->int:
 var i:=0
 for j in a.size():
  if a[j].distance_squared_to(p)<a[i].distance_squared_to(p):i=j
 return i
func point_seg(p:Vector3,a:Vector3,b:Vector3)->float:
 return p.distance_to(Geometry3D.get_closest_point_to_segment(p,a,b))
func run():
 var arg=OS.get_cmdline_user_args();var a=raw(arg[0]);var b=raw(arg[1]);root.add_child(a);root.add_child(b)
 var sa=rig(a);var sb=rig(b);var aa=anim(a);var ba=anim(b)
 var am=a.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
 var bm=b.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
 var pm=b.find_child("JaWu_Pipe",true,false) as MeshInstance3D
 assert(pm!=null)
 var ap=pos(am,sa);var bp=pos(bm,sb,2);var pp=pos(pm,sb)
 var mouth:Vector3=Vector3(.1395,.6171,.1686)
 var grip:Vector3=Vector3(.299,.534,.177)
 var mid:Vector3=Vector3(.299,.544,.174)
 var tip:Vector3=Vector3(.129885,.61695,.169916)
 var bowl:Vector3=Vector3(.396,.546,.188)
 var t=nearest(pp,tip);var z=nearest(pp,bowl);var k=nearest(pp,mid)
 var h=nearest(bp,mouth);var g=nearest(bp,grip)
 var st=nearest(ap,tip);var sz=nearest(ap,bowl);var sg=nearest(ap,grip)
 print("rest t,z,k,h,g ",pp[t],pp[z],pp[k],bp[h],bp[g]," source rest ",ap[st],ap[sz],ap[sg])

 var bi=sb.find_bone("pipe.prop");assert(bi>=0)
 var rest=sb.get_bone_global_rest(bi);var bi_par=sb.get_bone_parent(bi);var rest_local=sb.get_bone_rest(bi)
 var rest_target=rest.affine_inverse()*bp[h]
 var grip_target=rest.affine_inverse()*bp[g]
 print("rest pivot ",rest.origin," mouth local ",rest_target," len ",rest_target.length())

 var result={}
 for clip in ba.get_animation_list():
  var cliplen=ba.get_animation(clip).length;var angles=[];var distances=[];var residual=[];var shifts=[];var rots=[];var tracks=[];var times=[]
  var enabled=clip in ["idle","walk","fidget"]
  var count=ceili(cliplen*48.)
  for step in range(count+1):
   var tm=cliplen*float(step)/float(count)
   sb.reset_bone_poses();ba.play(clip);ba.seek(tm,true);ba.advance(0);sb.force_update_all_bone_transforms()
   var c=pos(bm,sb,2);var x=sb.get_bone_global_pose(bi);var now=x.affine_inverse()*c[h]
   var q=Quaternion.IDENTITY;var shift=0.;var local_pos=rest_local.origin
   var now_grip=x.affine_inverse()*c[g];var rest_vec=rest_target-grip_target;var now_vec=now-now_grip
   if enabled:
    q=Quaternion(rest_vec.normalized(),now_vec.normalized()).normalized()
    shift=clampf(now_vec.length()-rest_vec.length(),-.03 if clip=="fidget" else -.022,.017)
   var align=now_grip-q*grip_target
   local_pos+=rest_local.basis*(align+now_vec.normalized()*shift)
   var rot=(rest_local.basis.get_rotation_quaternion()*q).normalized()
   sb.set_bone_pose_rotation(bi,rot);sb.set_bone_pose_position(bi,local_pos);sb.force_update_all_bone_transforms()
   var mouth_new=sb.get_bone_global_pose(bi)*rest_target
   angles.append(rad_to_deg(q.get_angle()));shifts.append(shift);residual.append(mouth_new.distance_to(c[h]))
   rots.append([rot.x,rot.y,rot.z,rot.w]);tracks.append([local_pos.x,local_pos.y,local_pos.z]);times.append(tm)
  print(clip," angles ",angles.min()," ",angles.max()," shift ",shifts.min()," ",shifts.max()," contact residual ",residual.min()," ",residual.max())
  result[clip]={"times":times,"rotation":rots,"translation":tracks,"angles":angles,"shifts":shifts,"residual":residual}
 var f=FileAccess.open(arg[2],FileAccess.WRITE);f.store_string(JSON.stringify(result));a.free();b.free();quit()
