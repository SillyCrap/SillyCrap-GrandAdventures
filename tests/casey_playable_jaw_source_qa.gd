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
  if m.skin!=null and m.mesh.get_surface_count()==4:return m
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
   if l>.008:e.append([u,v,l])
 return e
func metric(p:PackedVector3Array,e:Array)->Vector3:
 var peak:=0.;var severe:=0;var physical:=0
 for k in e:
  var l=p[k[0]].distance_to(p[k[1]]);var r=l/k[2]
  if r>1.6:severe+=1
  if r>1.6 and l-k[2]>.01:physical+=1
  peak=maxf(peak,r)
 return Vector3(peak,severe,physical)
func run():
 var args=OS.get_cmdline_user_args();var a=raw(args[0]);var b=raw(args[1])
 check(a!=null and b!=null,"both exact native source rigs import")
 if a==null or b==null:quit(1);return
 root.add_child(a);root.add_child(b)
 var sa=a.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D;var sb=b.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
 var ma=body(a);var mb=body(b);var aa=a.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer;var ab=b.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
 check(sa.get_bone_count()==77 and sb.get_bone_count()==78 and ma!=null and mb!=null,"all 77 original source controls plus one actual source-matched head-child jaw")
 var same:=true
 for i in sa.get_bone_count():
  var j=sb.find_bone(sa.get_bone_name(i));same=same and j>=0 and sa.get_bone_rest(i).is_equal_approx(sb.get_bone_rest(j))
 check(same,"all native original bind transforms exact")
 check(aa.get_animation_list()==ab.get_animation_list() and aa.get_animation_list().size()==9,"all nine authentic authored native clips retained")
 sa.reset_bone_poses();sb.reset_bone_poses();sa.force_update_all_bone_transforms();sb.force_update_all_bone_transforms()
 var pa=matrix_skin(ma,sa);var pb=matrix_skin(mb,sb);var neutral:=0.
 for i in pa.size():neutral=maxf(neutral,pa[i].distance_to(pb[i]))
 check(neutral<.0001,"native neutral source mesh within 0.1mm import quantization tolerance "+str(neutral))
 var jaw:=sb.find_bone("casey_playable_jaw")
 check(jaw>=0 and sb.get_bone_parent(jaw)==sb.find_bone("head"),"genuine existing source jaw attached under head")
 var ge=mb.mesh.surface_get_arrays(0);var vv=ge[Mesh.ARRAY_VERTEX] as PackedVector3Array;var js=ge[Mesh.ARRAY_BONES] as PackedInt32Array;var ww=ge[Mesh.ARRAY_WEIGHTS] as PackedFloat32Array;var width=int(js.size()/vv.size())
 var upper: Array[Vector3]=[Vector3(-0.089750,0.624852,0.539943),Vector3(-0.085263,0.615564,0.540538),Vector3(-0.079767,0.619290,0.557945),Vector3(-0.078664,0.609951,0.551986),Vector3(-0.069624,0.601670,0.556015),Vector3(-0.066925,0.606280,0.544030),Vector3(-0.058637,0.616576,0.569408),Vector3(-0.055695,0.604376,0.560085),Vector3(-0.044207,0.599722,0.555553),Vector3(-0.042367,0.602387,0.565370),Vector3(-0.038599,0.620796,0.571138),Vector3(-0.037888,0.599622,0.538725),Vector3(-0.032561,0.606042,0.560457),Vector3(-0.031240,0.594791,0.535364),Vector3(-0.024852,0.621000,0.567173),Vector3(-0.024592,0.606351,0.542369),Vector3(-0.021193,0.610595,0.559098),Vector3(-0.021086,0.616456,0.536090),Vector3(-0.017746,0.605096,0.534482),Vector3(-0.017387,0.616731,0.550861),Vector3(-0.015740,0.633034,0.550299),Vector3(-0.015179,0.617193,0.537979),Vector3(-0.011420,0.617658,0.526357),Vector3(-0.009271,0.635258,0.536588)]
 var pinned:=0;var active:=0;var nose_drift:=0.;var fixed_drift:=0.;var jaw_motion:=0.;var tongue_motion:=0.
 var rests=matrix_skin(mb,sb);var jaw_id=-1
 for i in mb.skin.get_bind_count():
  if mb.skin.get_bind_name(i)=="casey_playable_jaw":jaw_id=i
  elif mb.skin.get_bind_bone(i)==jaw:jaw_id=i
 var active_weight:PackedFloat32Array=PackedFloat32Array();active_weight.resize(vv.size())
 for i in vv.size():
  for k in width:
   if js[i*width+k]==jaw_id:active_weight[i]+=ww[i*width+k]
  if active_weight[i]>.001:active+=1
 check(active>=300 and jaw_id>=0,"native actual lower-mouth skin authority "+str(active))
 var unrelated: Array[MeshInstance3D]=[]
 var fixed_rest=[]
 for other:MeshInstance3D in b.find_children("*","MeshInstance3D",true,false):
  if other.skin==null:continue
  if other!=mb:unrelated.append(other);fixed_rest.append(matrix_skin(other,sb))
 var other_drift:=0.
 for angle in [-8.,6.]:
  sb.reset_bone_poses();sb.set_bone_pose_rotation(jaw,sb.get_bone_rest(jaw).basis.get_rotation_quaternion()*Quaternion(Vector3.RIGHT,deg_to_rad(angle)));sb.force_update_all_bone_transforms()
  var q=matrix_skin(mb,sb);pinned=0
  for i in vv.size():
   var v=vv[i];var is_tooth=false
   for x in upper:
    if v.distance_squared_to(x)<.0000000005:is_tooth=true;break
   if is_tooth:pinned+=1;nose_drift=maxf(nose_drift,q[i].distance_to(rests[i]))
   if active_weight[i]<.0001:fixed_drift=maxf(fixed_drift,q[i].distance_to(rests[i]))
   if active_weight[i]>.001:jaw_motion=maxf(jaw_motion,q[i].distance_to(rests[i]))
   if active_weight[i]>.35 and v.y<.555 and v.x<-.073 and v.z>.49:tongue_motion=maxf(tongue_motion,q[i].distance_to(rests[i]))
  for i in unrelated.size():
   var after_prop=matrix_skin(unrelated[i],sb)
   for j in after_prop.size():other_drift=maxf(other_drift,after_prop[j].distance_to(fixed_rest[i][j]))
 print("NATIVE exact pinned upper source rows ",pinned," upper drift ",nose_drift," all zero-jaw source drift ",fixed_drift," lower motion ",jaw_motion," actual tongue tip ",tongue_motion," gear drift ",other_drift)
 check(pinned>=50 and nose_drift<.000001 and fixed_drift<.000001 and other_drift<.000001,"actual original source upper teeth, upper muzzle, all unrelated face and gear fixed")
 check(jaw_motion>.015 and tongue_motion>.01,"actual lower lip/teeth/tongue move, not head or camera wiggle")
 sb.reset_bone_poses();sb.force_update_all_bone_transforms()
 var e=make_edges(ma);var qa=Vector3.ZERO;var qb=Vector3.ZERO;var regress:=0;var physical_regress:=0;var samples:=0;var joint_error:=0.
 aa.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL;ab.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 for clip in aa.get_animation_list():
  var ca=aa.get_animation(clip);var cb=ab.get_animation(clip)
  check(ca.get_track_count()==cb.get_track_count() and is_equal_approx(ca.length,cb.length),"authored source clip exact tracks/length "+clip)
  var r1=Vector3.ZERO;var r2=Vector3.ZERO;var role_regress:=0
  for k in 17:
   aa.play(clip);ab.play(clip);aa.seek(ca.length*k/16.,true);ab.seek(cb.length*k/16.,true);aa.advance(0);ab.advance(0);sa.force_update_all_bone_transforms();sb.force_update_all_bone_transforms()
   for i in sa.get_bone_count():
    var before=sa.get_bone_global_pose(i);var after=sb.get_bone_global_pose(sb.find_bone(sa.get_bone_name(i)))
    joint_error=maxf(joint_error,before.origin.distance_to(after.origin));joint_error=maxf(joint_error,before.basis.x.distance_to(after.basis.x))
   var x=metric(matrix_skin(ma,sa),e);var y=metric(matrix_skin(mb,sb),e)
   r1.x=maxf(r1.x,x.x);r2.x=maxf(r2.x,y.x);r1.y+=x.y;r2.y+=y.y;r1.z+=x.z;r2.z+=y.z
   if y.y>x.y:regress+=1;role_regress+=1
   if y.z>x.z:physical_regress+=1
   samples+=1
  print("NATIVE ",clip," original ",r1," candidate ",r2," counts regress ",role_regress)
  qa.x=maxf(qa.x,r1.x);qb.x=maxf(qb.x,r2.x);qa.y+=r1.y;qb.y+=r2.y;qa.z+=r1.z;qb.z+=r2.z
 print("NATIVE total authored ",samples," original ",qa," candidate ",qb," severe regress ",regress," physical regress ",physical_regress," joint error ",joint_error)
 check(samples==153 and joint_error<.000001,"153 native authored samples all rig transforms exact")
 check(qb.y<=qa.y and qb.z<=qa.z,"total native source stress and physical high strain do not increase")
 check(qb.x<=qa.x+.025 and regress<=2 and physical_regress==0,"native source pose peaks and real physical strain retained")
 print("CASEY JAW SOURCE QA ",good,"/",good+bad);quit(1 if bad else 0)
