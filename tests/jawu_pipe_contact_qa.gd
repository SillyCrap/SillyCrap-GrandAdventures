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
 var bm=b.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
 var pm=b.find_child("JaWu_Pipe",true,false) as MeshInstance3D
 var cp=pos(bm,sb,2);var pp=pos(pm,sb);var bi=sb.find_bone("pipe.prop");var br=sb.get_bone_global_rest(bi);var inv=br.affine_inverse()
 var g=nearest(cp,Vector3(.299,.534,.177));var m=nearest(cp,Vector3(.1395,.6171,.1686));var rpoints=PackedVector3Array()
 for p in pp:rpoints.append(inv*p)
 var driver=preload("res://scripts/visual/jawu_pipe_contact.gd").attach(b,ba)
 check(driver!=null,"Actual Ja-Wu contact modifier attaches to unique pipe and skin caps")
 if driver==null:quit(1);return
 driver.active=false
 var maxdrift=0.;var maxbone=0.;var samples=0;var globalgrip=0.;var maxsettled=0.
 for clip in ["idle","walk","act","idle","run","air","crouch","special","fidget","idle","walk"]:
  aa.play(clip,.25);ba.play(clip,.25);var maxgrip=0.;var maxmouth=0.;var maxtransition=0.
  for frame in range(150):
   aa.advance(1./60.);ba.advance(1./60.);sa.force_update_all_bone_transforms();sb.force_update_all_bone_transforms()
   driver._process_modification_with_delta(1./60.);sb.force_update_all_bone_transforms()
   var c=pos(bm,sb,2);var tf=sb.get_bone_global_pose(bi);var local=tf.affine_inverse();var q=pos(pm,sb)
   for i in q.size():maxdrift=maxf(maxdrift,(local*q[i]).distance_to(rpoints[i]))
   var grip=point_seg(local*c[g],inv*Vector3(.1395,.6171,.1686),inv*Vector3(.342,.526,.175));maxgrip=maxf(maxgrip,grip);globalgrip=maxf(globalgrip,grip)
   if frame>30:maxmouth=maxf(maxmouth,c[m].distance_to(tf*(inv*cp[m])))
   else:maxtransition=maxf(maxtransition,grip)
   for i in sa.get_bone_count():
    var x=sa.get_bone_global_pose(i);var y=sb.get_bone_global_pose(sb.find_bone(sa.get_bone_name(i)));maxbone=maxf(maxbone,x.origin.distance_to(y.origin));maxbone=maxf(maxbone,maxf(x.basis.x.distance_to(y.basis.x),maxf(x.basis.y.distance_to(y.basis.y),x.basis.z.distance_to(y.basis.z))))
   samples+=1
  print(clip," actual blend max grip ",maxgrip," crossfade max grip ",maxtransition," settled mouth ",maxmouth)
  check(maxgrip<.013,clip+" 250ms crossfade retains hand grip")
  if clip in ["idle","fidget"]:check(maxmouth<.021,clip+" settled smoking pose bounded natural lip withdrawal")
  if clip=="walk":check(maxmouth<.050,"walk settled mouth withdrawal bounded")
 print("Frames ",samples," max local rigid vertex drift ",maxdrift," original bone drift ",maxbone," max hand axis offset ",globalgrip)
 check(samples==1650 and driver.fit_count==1650 and maxdrift<.000001 and maxbone<.000001,"1650 actual blended frames preserve original named bones and rigid pipe")
 a.free();b.free();print("JA-WU PIPE BLENDS ",good,"/",good+bad);quit(bad)
