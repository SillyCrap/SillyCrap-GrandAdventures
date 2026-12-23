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
func point_triangle(p:Vector3,a:Vector3,b:Vector3,c:Vector3)->float:
 var ab=b-a;var ac=c-a;var n=ab.cross(ac);var ln=n.length_squared()
 if ln<1e-12:return minf(p.distance_to(a),minf(p.distance_to(b),p.distance_to(c)))
 var q=p-n*n.dot(p-a)/ln
 if n.dot(ab.cross(q-a))>=-1e-10 and n.dot((c-b).cross(q-b))>=-1e-10 and n.dot((a-c).cross(q-c))>=-1e-10:return p.distance_to(q)
 return minf(p.distance_to(Geometry3D.get_closest_point_to_segment(p,a,b)),minf(p.distance_to(Geometry3D.get_closest_point_to_segment(p,b,c)),p.distance_to(Geometry3D.get_closest_point_to_segment(p,c,a))))
func attach_gap(cap:MeshInstance3D,body:MeshInstance3D,s:Skeleton3D,surf:int)->float:
 var cp=pos(cap,s);var coat=pos(body,s,surf);var ii:PackedInt32Array=body.mesh.surface_get_arrays(surf)[Mesh.ARRAY_INDEX];var best=INF
 # Actual source-derived cap backing centroid is last vertex, same source ordering.
 var p=cp[cp.size()-1]
 for j in range(0,ii.size(),3):best=minf(best,point_triangle(p,coat[ii[j]],coat[ii[j+1]],coat[ii[j+2]]))
 return best
func run()->void:
 var args=OS.get_cmdline_user_args();var a=raw(args[0]);var b=raw(args[1]);var other=raw(args[1]);check(a!=null and b!=null and other!=null,"Original and two candidate source actors import")
 if bad:quit(bad);return
 root.add_child(a);root.add_child(b);root.add_child(other)
 var sa=rig(a);var sb=rig(b);var so=rig(other)
 check(sa.get_bone_count()==75 and sb.get_bone_count()==77 and so.get_bone_count()==77,"All 75 original controls plus two fitted cap controls")
 var cr=b.find_child("CaseyNeckBottleCap_R",true,false) as MeshInstance3D;var cl=b.find_child("CaseyNeckBottleCap_L",true,false) as MeshInstance3D
 var coro=other.find_child("CaseyNeckBottleCap_R",true,false) as MeshInstance3D;var colo=other.find_child("CaseyNeckBottleCap_L",true,false) as MeshInstance3D
 var hair=b.find_child("CaseyCrownHair",true,false) as MeshInstance3D;var hat=b.find_child("CaseyDetachedHat",true,false) as MeshInstance3D;var jug=b.find_child("CaseySaddleJug",true,false) as MeshInstance3D
 var ha=a.find_child("CaseyCrownHair",true,false) as MeshInstance3D;var hta=a.find_child("CaseyDetachedHat",true,false) as MeshInstance3D;var ja=a.find_child("CaseySaddleJug",true,false) as MeshInstance3D
 var body:MeshInstance3D=meshes(b).filter(func(m):return m!=hair and m!=hat and m!=jug and m!=cr and m!=cl)[0]
 check(cr!=null and cl!=null and cr.skin!=null and cl.skin!=null and body.mesh.get_surface_count()==4,"Separate actual bottle caps; two local material surfaces of original coat")
 check(triangles(b)-triangles(a)==1152 and cr.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()==576*3 and cl.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()==576*3,"Two fitted 576-triangle ridged caps, original body triangle count unchanged")
 check(cr.mesh.surface_get_material(0)==body.mesh.surface_get_material(0) and cl.mesh.surface_get_material(0)==body.mesh.surface_get_material(0),"Authentic source material and original atlas badge motif")
 var br=sb.find_bone("casey_neck_badge.R");var bl=sb.find_bone("casey_neck_badge.L")
 check(sb.get_bone_parent(br)==sb.find_bone("casey_upper_neck") and sb.get_bone_parent(bl)==sb.find_bone("neck"),"Caps parented to dominant actual local blended neck controls")
 var restok=true
 for i in sa.get_bone_count():
  var j=sb.find_bone(sa.get_bone_name(i));restok=restok and j>=0 and sa.get_bone_global_rest(i).is_equal_approx(sb.get_bone_global_rest(j))
 check(restok,"All prior 75 rest poses unchanged")
 var seven=true
 for k in 9:
  for j in 3:seven=seven and sb.find_bone("casey_lock_%d_%d"%[k,j])>=0
 check(seven,"All nine original flowing three-joint hair locks retained")
 for s in [sa,sb,so]:s.reset_bone_poses();s.force_update_all_bone_transforms()
 var cp=pos(cr,sb);var lp=pos(cl,sb);var bp=pos(body,sb);var rp=pos(body,sb,2);var qp=pos(body,sb,3);var hp=pos(hair,sb);var htp=pos(hat,sb);var jp=pos(jug,sb);var op=pos(coro,so);var olp=pos(colo,so)
 check(delta(hp,pos(ha,sa))<.000001 and delta(htp,pos(hta,sa))<.000001 and delta(jp,pos(ja,sa))<.000001,"Exact original hair, detached hat, and saddle jug rest shapes")
 var rest_gap_r=attach_gap(cr,body,sb,2);var rest_gap_l=attach_gap(cl,body,sb,3)
 print("BADGE attachment rest gap R ",rest_gap_r," L ",rest_gap_l)
 check(maxf(rest_gap_r,rest_gap_l)<.004,"Both cap backs attached at real source neck marking surfaces")
 var motion=0.;var untouched=0.;var stretch=0.
 for i in [br,bl]:
  for angle in [-20.,20.]:
   var axis=sb.get_bone_global_rest(i).basis.inverse()*Vector3.UP
   sb.set_bone_pose_rotation(i,sb.get_bone_rest(i).basis.get_rotation_quaternion()*Quaternion(axis,deg_to_rad(angle)));sb.force_update_all_bone_transforms()
   var cap=cr if i==br else cl;var before=cp if i==br else lp;var q=pos(cap,sb)
   motion=maxf(motion,delta(before,q))
   for j in range(before.size()-1):
    var l=before[j].distance_to(before[j+1])
    if l>.0002:stretch=maxf(stretch,absf(q[j].distance_to(q[j+1])/l-1.))
   untouched=maxf(untouched,delta(bp,pos(body,sb)));untouched=maxf(untouched,delta(rp,pos(body,sb,2)));untouched=maxf(untouched,delta(qp,pos(body,sb,3)));untouched=maxf(untouched,delta(hp,pos(hair,sb)));untouched=maxf(untouched,delta(htp,pos(hat,sb)));untouched=maxf(untouched,delta(jp,pos(jug,sb)));untouched=maxf(untouched,delta(op,pos(coro,so)));untouched=maxf(untouched,delta(olp,pos(colo,so)))
   untouched=maxf(untouched,delta(lp,pos(cl,sb)) if i==br else delta(cp,pos(cr,sb)))
  sb.reset_bone_poses();sb.force_update_all_bone_transforms()
 print("BADGE motion ",motion," maximum length change fraction ",stretch," all other meshes drift ",untouched)
 check(motion>.001 and stretch<.025,"Actual independent cap rotation; source-blended accessory stays near-rigid")
 check(untouched<.000002,"Body, prior accessories, opposite cap and independent actor unaffected")
 var aa=anim(a);var ba=anim(b);var oa=anim(other);var clips=aa.get_animation_list()
 check(clips==ba.get_animation_list() and clips.size()==9,"All nine actual authored clips retained")
 var md=0.;var mb=0.;var maxgap=0.;var props=0.;var samples=0
 for clip in clips:
  var ca=aa.get_animation(clip);var cb=ba.get_animation(clip)
  check(ca.get_track_count()==cb.get_track_count() and is_equal_approx(ca.length,cb.length),"Actual clip tracks retained: "+clip)
  for u in [.0,.2,.4,.6,.8,.95]:
   aa.play(clip);ba.play(clip);aa.seek(ca.length*u,true);ba.seek(cb.length*u,true);aa.advance(0);ba.advance(0);sa.force_update_all_bone_transforms();sb.force_update_all_bone_transforms()
   for i in sa.get_bone_count():
    var j=sb.find_bone(sa.get_bone_name(i));var x=sa.get_bone_global_pose(i);var y=sb.get_bone_global_pose(j)
    md=maxf(md,x.origin.distance_to(y.origin));mb=maxf(mb,maxf(x.basis.x.distance_to(y.basis.x),maxf(x.basis.y.distance_to(y.basis.y),x.basis.z.distance_to(y.basis.z))))
   props=maxf(props,delta(pos(hair,sb),pos(ha,sa)));props=maxf(props,delta(pos(hat,sb),pos(hta,sa)));props=maxf(props,delta(pos(jug,sb),pos(ja,sa)))
   maxgap=maxf(maxgap,maxf(attach_gap(cr,body,sb,2),attach_gap(cl,body,sb,3)));samples+=1
 check(samples==54 and md<.00001 and mb<.000001,"54 actual source clip samples preserve all 75 old joint matrices")
 check(props<.000002,"Hat, hair and jug native source motions exact across all clips")
 check(maxgap<.012,"Both source-blended badge backs remain close to neck through actual authored motion")
 print("ORIGINAL CLIP POSES ",samples," origin delta ",md," basis delta ",mb," prior prop drift ",props," cap back maxgap ",maxgap)
 ba.stop();sb.reset_bone_poses();sb.force_update_all_bone_transforms()
 var extreme_gap=0.
 for name in ["neck","casey_upper_neck","casey_withers"]:
  var i=sb.find_bone(name)
  for axis0 in [Vector3.RIGHT,Vector3.UP,Vector3.FORWARD]:
   for angle in [-25.,25.]:
    var axis=sb.get_bone_global_rest(i).basis.inverse()*axis0
    sb.set_bone_pose_rotation(i,sb.get_bone_rest(i).basis.get_rotation_quaternion()*Quaternion(axis,deg_to_rad(angle)));sb.force_update_all_bone_transforms()
    extreme_gap=maxf(extreme_gap,maxf(attach_gap(cr,body,sb,2),attach_gap(cl,body,sb,3)))
   sb.reset_bone_poses();sb.force_update_all_bone_transforms()
 print("NECK signed ±25 XYZ fitted cap backs maxgap ",extreme_gap)
 check(extreme_gap<.016,"Actual blended neck controls retain cap attachment under scoped signed ±25° poses")
 oa.play("idle");oa.seek(.1,true);oa.advance(0);so.force_update_all_bone_transforms();ba.play("walk");ba.seek(.2,true);ba.advance(0);sb.force_update_all_bone_transforms()
 check(ba.current_animation=="walk" and oa.current_animation=="idle","Native independent actor clip state preserved")
 a.free();b.free();other.free();print("CASEY NECK BADGES ",good,"/",good+bad);quit(bad)
