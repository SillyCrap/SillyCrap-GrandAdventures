extends SceneTree
var good:=0
var bad:=0
func check(ok:bool,msg:String):
 if ok:good+=1;print("PASS "+msg)
 else:bad+=1;push_error(msg)
func _initialize():run.call_deferred()
func raw(p:String)->Node3D:
 var d=GLTFDocument.new();var s=GLTFState.new()
 if d.append_from_file(p,s)!=OK:return null
 return d.generate_scene(s)
func body(node:Node3D)->MeshInstance3D:
 for m:MeshInstance3D in node.find_children("*","MeshInstance3D",true,false):
  if m.skin!=null and m.mesh.get_surface_count()==1:return m
 return null
func matrix_skin(m:MeshInstance3D,s:Skeleton3D,i:int=0)->PackedVector3Array:
 var a=m.mesh.surface_get_arrays(i);var p=a[Mesh.ARRAY_VERTEX] as PackedVector3Array;var j=a[Mesh.ARRAY_BONES] as PackedInt32Array;var w=a[Mesh.ARRAY_WEIGHTS] as PackedFloat32Array
 var out:=PackedVector3Array();out.resize(p.size());var ts:Array[Transform3D]=[]
 for b in m.skin.get_bind_count():
  var bi=s.find_bone(m.skin.get_bind_name(b))
  if bi<0:bi=m.skin.get_bind_bone(b)
  ts.append(s.get_bone_global_pose(bi)*m.skin.get_bind_pose(b))
 var stride:=int(j.size()/p.size())
 for q in p.size():
  var v:=Vector3.ZERO
  for k in stride:
   var weight=w[q*stride+k]
   if weight>0.:v+=(ts[j[q*stride+k]]*p[q])*weight
  out[q]=v
 return out
func make_edges(m:MeshInstance3D)->Array:
 var a=m.mesh.surface_get_arrays(0);var p=a[Mesh.ARRAY_VERTEX] as PackedVector3Array;var f=a[Mesh.ARRAY_INDEX] as PackedInt32Array
 var seen:Dictionary={};var e:Array=[]
 for i in range(0,f.size(),3):
  for k in 3:
   var u=mini(f[i+k],f[i+(k+1)%3]);var v=maxi(f[i+k],f[i+(k+1)%3]);var key=Vector2i(u,v)
   if seen.has(key):continue
   seen[key]=true;var l=p[u].distance_to(p[v])
   if l>.002:e.append([u,v,l])
 return e
func metric(p:PackedVector3Array,e:Array)->Vector3:
 var peak:=0.;var severe:=0;var physical:=0
 for k in e:
  var l=p[k[0]].distance_to(p[k[1]]);var r=l/k[2]
  if r>1.6:severe+=1
  if r>1.6 and l-k[2]>.006:physical+=1
  peak=maxf(peak,r)
 return Vector3(peak,severe,physical)
func run():
 var args=OS.get_cmdline_user_args();var a=raw(args[0]);var b=raw(args[1])
 check(a!=null and b!=null,"both exact native source rigs import")
 if a==null or b==null:quit(1);return
 root.add_child(a);root.add_child(b)
 var sa=a.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D;var sb=b.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
 var ma=body(a);var mb=body(b);var aa=a.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer;var ab=b.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
 check(sa.get_bone_count()==27 and sb.get_bone_count()==27 and ma!=null and mb!=null,"all 27 source controls and independent main coat surface remain")
 var same:=true
 for i in sa.get_bone_count():
  same=same and sa.get_bone_name(i)==sb.get_bone_name(i) and sa.get_bone_rest(i).is_equal_approx(sb.get_bone_rest(i))
 check(same,"all native original bind transforms exact")
 check(aa.get_animation_list()==ab.get_animation_list() and aa.get_animation_list().size()==8,"all eight authentic authored native clips retained")
 sa.reset_bone_poses();sb.reset_bone_poses();sa.force_update_all_bone_transforms();sb.force_update_all_bone_transforms()
 var pa=matrix_skin(ma,sa);var pb=matrix_skin(mb,sb);var neutral:=0.
 for i in pa.size():neutral=maxf(neutral,pa[i].distance_to(pb[i]))
 check(neutral<.0001,"native neutral source mesh within 0.1mm import quantization tolerance "+str(neutral))
 var e=make_edges(ma);var qa=Vector3.ZERO;var qb=Vector3.ZERO;var regress:=0;var physical_regress:=0;var samples:=0;var joint_error:=0.
 aa.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL;ab.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 for clip in aa.get_animation_list():
  var ca=aa.get_animation(clip);var cb=ab.get_animation(clip)
  check(ca.get_track_count()==cb.get_track_count() and is_equal_approx(ca.length,cb.length),"authored source clip exact tracks/length "+clip)
  var r1=Vector3.ZERO;var r2=Vector3.ZERO;var role_regress:=0
  for k in 17:
   aa.play(clip);ab.play(clip);aa.seek(ca.length*k/16.,true);ab.seek(cb.length*k/16.,true);aa.advance(0);ab.advance(0);sa.force_update_all_bone_transforms();sb.force_update_all_bone_transforms()
   for i in sa.get_bone_count():
    var before=sa.get_bone_global_pose(i);var after=sb.get_bone_global_pose(i)
    joint_error=maxf(joint_error,before.origin.distance_to(after.origin));joint_error=maxf(joint_error,before.basis.x.distance_to(after.basis.x))
   var x=metric(matrix_skin(ma,sa),e);var y=metric(matrix_skin(mb,sb),e)
   r1.x=maxf(r1.x,x.x);r2.x=maxf(r2.x,y.x);r1.y+=x.y;r2.y+=y.y;r1.z+=x.z;r2.z+=y.z
   if y.y>x.y:regress+=1;role_regress+=1
   if y.z>x.z:physical_regress+=1
   samples+=1
  print("NATIVE ",clip," original ",r1," candidate ",r2," counts regress ",role_regress)
  qa.x=maxf(qa.x,r1.x);qb.x=maxf(qb.x,r2.x);qa.y+=r1.y;qb.y+=r2.y;qa.z+=r1.z;qb.z+=r2.z
 print("NATIVE total authored ",samples," original ",qa," candidate ",qb," severe regress ",regress," physical regress ",physical_regress," joint error ",joint_error)
 check(samples==136 and joint_error<.000001,"136 native authored samples all rig transforms exact")
 check(qb.y<=qa.y and qb.z<=qa.z,"total native source stress and physical high strain do not increase")
 check(qb.x<=qa.x+.025 and regress<=2 and physical_regress==0,"native source pose peaks and real physical strain retained")
 print("RATKID SOURCE QA ",good,"/",good+bad);quit(1 if bad else 0)
