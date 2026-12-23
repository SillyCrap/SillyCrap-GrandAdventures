extends SceneTree
var good:=0
var bad:=0
func check(ok:bool,label:String):
 if ok:good+=1;print("PASS ",label)
 else:bad+=1;push_error(label)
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
func tri(m:MeshInstance3D,s:Skeleton3D,surf:int)->PackedVector3Array:
 var p=pos(m,s,surf);var idx:PackedInt32Array=m.mesh.surface_get_arrays(surf)[Mesh.ARRAY_INDEX];var out=PackedVector3Array()
 for i in idx:out.append(p[i])
 return out
func triangle_drift(a:PackedVector3Array,b:PackedVector3Array)->float:
 assert(a.size()==b.size());var drift=0.
 for i in a.size():drift=maxf(drift,a[i].distance_to(b[i]))
 return drift
func run():
 var arg=OS.get_cmdline_user_args();var a=raw(arg[0]);var b=raw(arg[1]);root.add_child(a);root.add_child(b)
 var sa=rig(a);var sb=rig(b);var aa=anim(a);var ba=anim(b)
 var am=a.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
 var bm=b.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
 var pm=b.find_child("JaWu_Pipe",true,false) as MeshInstance3D
 check(pm!=null and sa.get_bone_count()==26 and sb.get_bone_count()==27,"26 original controls and one genuine independent pipe child")
 check(bm.mesh.get_surface_count()==3 and pm.mesh.get_surface_count()==1 and pm.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()==240,"Complete body, eye, closed skin-cap surfaces and 80-triangle physical pipe")
 check(sb.get_bone_name(sb.get_bone_parent(sb.find_bone("pipe.prop")))=="pipe_grip.R","New physical control attached to original grip without replacing hand control")

 var ap=pos(am,sa);var bp=pos(bm,sb,2);var pp=pos(pm,sb)
 var body_rest=pos(bm,sb);var seams=[]
 for i in bp.size():
  var j=nearest(body_rest,bp[i])
  if bp[i].distance_to(body_rest[j])<.000001:seams.append([i,j])
 check(seams.size()>=13,"Actual imported cap boundary shares original body positions")
 var mouth:Vector3=Vector3(.1395,.6171,.1686)
 var grip:Vector3=Vector3(.299,.534,.177)
 var mid:Vector3=Vector3(.299,.544,.174)
 var tip:Vector3=Vector3(.129885,.61695,.169916)
 var bowl:Vector3=Vector3(.396,.546,.188)
 var t=nearest(pp,tip);var z=nearest(pp,bowl);var k=nearest(pp,mid)
 var h=nearest(bp,mouth);var g=nearest(bp,grip)
 var st=nearest(ap,tip);var sz=nearest(ap,bowl);var sg=nearest(ap,grip)
 print("rest t,z,k,h,g ",pp[t],pp[z],pp[k],bp[h],bp[g]," source rest ",ap[st],ap[sz],ap[sg])
 var cut=[8053, 8542, 9006, 9020, 9279, 9305, 9324, 9370, 9570, 10204, 10351, 10431, 10500, 10668, 10771, 10861, 10903, 11028, 11136, 11151, 11176, 11246, 11298, 11315, 11328, 11344, 11472, 11536, 11556, 11603, 11648, 11678, 11688, 11690, 11721, 11752, 11764, 11766, 11779, 11812, 11825, 11831, 11838, 11841, 11853, 11856, 11857, 11862, 11877, 11882, 11886, 11892, 11895, 11898, 11908, 11909, 11910, 11911, 11912, 11913, 11921, 11923, 11926, 11927, 11928, 11929, 11930, 11931, 11932, 11933, 11934, 11935, 11936, 11937, 11938, 11945, 11952, 11956, 11958, 11962, 11966]
 var maxseam=0.;var maxbody=0.;var maxeye=0.;var samples=0
 var L=pp[t].distance_to(pp[z]);var LS=ap[st].distance_to(ap[sz]);var maxdrift=0.;var maxbone=0.;var bi=sb.find_bone("pipe.prop");var br=sb.get_bone_global_rest(bi);var rpoints=PackedVector3Array()
 for p in pp:rpoints.append(br.affine_inverse()*p)
 for clip in aa.get_animation_list():
  var aa_len=aa.get_animation(clip).length
  var min_s=INF;var max_s=0.;var min_g=INF;var max_g=0.;var min_m=INF;var max_m=0.;var max_c=0.
  
  for phase in range(25):
   for player in [aa,ba]:
    if player==aa:sa.reset_bone_poses()
    else:sb.reset_bone_poses()
    player.play(clip);player.seek(aa_len*phase/25.,true);player.advance(0)
   sa.force_update_all_bone_transforms();sb.force_update_all_bone_transforms()
   var q=pos(pm,sb);var c=pos(bm,sb,2);var o=pos(am,sa)
   var body=pos(bm,sb)
   for z0 in seams:maxseam=maxf(maxseam,c[z0[0]].distance_to(body[z0[1]]))
   # Exact original source triangle order minus the 81 cut faces.
   var old_tri=tri(am,sa,0);var new_tri=tri(bm,sb,0);var nf=0
   for f in range(old_tri.size()/3):
    if f in cut:continue
    for j in 3:maxbody=maxf(maxbody,old_tri[f*3+j].distance_to(new_tri[nf*3+j]))
    nf+=1
   maxeye=maxf(maxeye,triangle_drift(tri(am,sa,1),tri(bm,sb,1)))
   samples+=1
   var sr=o[st].distance_to(o[sz]);var cr=q[t].distance_to(q[z]);min_s=minf(min_s,sr);max_s=maxf(max_s,sr);max_c=maxf(max_c,absf(cr-L));var e=0.
   for i in q.size():e=maxf(e,(sb.get_bone_global_pose(bi).affine_inverse()*q[i]).distance_to(rpoints[i]))
   maxdrift=maxf(maxdrift,e)
   var tf=sb.get_bone_global_pose(bi);var local_g=tf.affine_inverse()*c[g];var gp=point_seg(local_g,br.affine_inverse()*Vector3(.1395,.6171,.1686),br.affine_inverse()*Vector3(.342,.526,.175));var mp=c[h].distance_to(tf*(br.affine_inverse()*bp[h]));min_g=minf(min_g,gp);max_g=maxf(max_g,gp);min_m=minf(min_m,mp);max_m=maxf(max_m,mp)
   for i in range(sa.get_bone_count()):
    var x=sa.get_bone_global_pose(i);var y=sb.get_bone_global_pose(sb.find_bone(sa.get_bone_name(i)));maxbone=maxf(maxbone,x.origin.distance_to(y.origin));maxbone=maxf(maxbone,maxf(x.basis.x.distance_to(y.basis.x),maxf(x.basis.y.distance_to(y.basis.y),x.basis.z.distance_to(y.basis.z))))

  check(min_g>.006 and max_g<.010,clip+" retained hand contact within source tube radius")
  if clip in ["idle","fidget"]:check(max_m<.0001,clip+" smoking tip aligned at mouth cap")
  if clip=="walk":check(max_m<.021,"walk bounded natural withdrawal from mouth")
  print(clip," source whole length range ",min_s," ",max_s," candidate length ",L," max rigidity drift ",max_c," grip to actual stem axis ",min_g," ",max_g," mouth cap to tip ",min_m," ",max_m)
 print("max local rigid vertex drift ",maxdrift," max bone drift ",maxbone," source rest length ",LS)
 check(samples==200 and maxbone<.000001,"All 200 real authored samples preserve every original named bone")
 check(maxdrift<.000001,"Every actual pipe vertex rigid in its independent local space")
 print("CAP seam max delta ",maxseam," original body triangle drift ",maxbody," original pupil drift ",maxeye)
 check(maxseam<.000001,"Both actual closed skin cap seams exact during all original authored poses")
 check(maxbody<.000001 and maxeye<.000001,"All unaffected actual native source triangles and original pupil exact across authored motion")
 aa.stop();ba.stop();sa.reset_bone_poses();sb.reset_bone_poses();sb.force_update_all_bone_transforms()
 var restbody=pos(bm,sb);var resteye=pos(bm,sb,1);var restcaps=pos(bm,sb,2);var restpipe=pos(pm,sb)
 for v in [Vector3.RIGHT,Vector3.UP,Vector3.FORWARD]:
  for angle in [-30.,30.]:
   sb.reset_bone_poses();var rot=sb.get_bone_rest(bi).basis.get_rotation_quaternion()*Quaternion(v,deg_to_rad(angle));sb.set_bone_pose_rotation(bi,rot);sb.force_update_all_bone_transforms()
   var body=pos(bm,sb);var eye=pos(bm,sb,1);var caps=pos(bm,sb,2);var pp0=pos(pm,sb)
   check(triangle_drift(restbody,body)==0. and triangle_drift(resteye,eye)==0. and triangle_drift(restcaps,caps)==0. and triangle_drift(restpipe,pp0)>.01,"Independent pipe pose leaves hand, mouth, pupil and all body undisturbed")
 a.free();b.free();print("JA-WU PIPE ",good,"/",good+bad);quit(bad)
