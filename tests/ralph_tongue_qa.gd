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
func run()->void:
 var args=OS.get_cmdline_user_args();var a=raw(args[0]);var b=raw(args[1]);var other=raw(args[1]);check(a!=null and b!=null and other!=null,"Original and two candidate source actors import")
 if bad:quit(bad);return
 root.add_child(a);root.add_child(b);root.add_child(other)
 var sa=rig(a);var sb=rig(b);var so=rig(other)
 check(sa.get_bone_count()==23 and sb.get_bone_count()==24 and so.get_bone_count()==24,"All 23 originals retained; one fitted tongue joint")
 var g=b.find_child("RalphRolledHoneyWeed",true,false) as MeshInstance3D;var go=other.find_child("RalphRolledHoneyWeed",true,false) as MeshInstance3D
 var body:MeshInstance3D=meshes(b).filter(func(m):return m!=g)[0]
 var body_a:MeshInstance3D=meshes(a).filter(func(m):return m.name!="RalphRolledHoneyWeed")[0]
 var body_o:MeshInstance3D=meshes(other).filter(func(m):return m!=go)[0]
 check(g!=null and g!=go and g.skin!=null and g.get_node_or_null(g.skeleton)==sb,"Authentic detached roll shares the actual rig")
 check(triangles(a)==triangles(b),"Source topology and accessory triangles unchanged")
 var h=sb.find_bone("head");var gb=sb.find_bone("tongue.base")
 check(sb.get_bone_parent(gb)==h and sb.get_bone_global_rest(gb).origin.distance_to(Vector3(.033,.773,.167))<.0001,"Tongue pivot fits front oral root")
 var restok=true
 for i in sa.get_bone_count():
  var j=sb.find_bone(sa.get_bone_name(i))
  restok=restok and j>=0 and sa.get_bone_global_rest(i).is_equal_approx(sb.get_bone_global_rest(j))
 check(restok,"Original 23 joint rest poses preserved")
 for s in [sa,sb,so]:s.reset_bone_poses();s.force_update_all_bone_transforms()
 var bp=pos(body,sb);var ap=pos(body_a,sa);var cp=pos(g,sb);var op=pos(body_o,so)
 print("REST SURFACE DRIFT ",delta(bp,ap));check(delta(bp,ap)<.00005,"Original rest surface native skin within 50 micrometres")
 var move=0.;var roll_drift=0.;var otherdrift=0.;var outside=0.;var changed:=0
 var selected=PackedByteArray()
 var arrays=body.mesh.surface_get_arrays(0);var js:PackedInt32Array=arrays[Mesh.ARRAY_BONES];var ws:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
 var stride=int(js.size()/bp.size());var bind=-1
 for i in body.skin.get_bind_count():
  if body.skin.get_bind_name(i)=="tongue.base" or body.skin.get_bind_bone(i)==gb:bind=i
 check(bind>=0 and stride==8,"Tongue uses actual native eight-influence skin")
 for i in bp.size():
  var affected=false
  for k in stride:affected=affected or (js[i*stride+k]==bind and ws[i*stride+k]>.0001)
  selected.append(1 if affected else 0)
  if affected:changed+=1
 for axis in [Vector3.RIGHT,Vector3.UP,Vector3.FORWARD]:
  for angle in [-25.,25.]:
   var local=sb.get_bone_global_rest(gb).basis.inverse()*axis
   sb.set_bone_pose_rotation(gb,sb.get_bone_rest(gb).basis.get_rotation_quaternion()*Quaternion(local,deg_to_rad(angle)));sb.force_update_all_bone_transforms()
   var q=pos(body,sb)
   for i in q.size():
    var ds=q[i].distance_to(bp[i])
    if selected[i]:move=maxf(move,ds)
    else:outside=maxf(outside,ds)
   roll_drift=maxf(roll_drift,delta(cp,pos(g,sb)));otherdrift=maxf(otherdrift,delta(op,pos(body_o,so)))
 print("TONGUE affected native rows ",changed," movement ",move," unselected drift ",outside," roll drift ",roll_drift," other actor drift ",otherdrift)
 check(changed>20 and move>.008,"Real independent original tongue movement")
 check(outside<.000002 and roll_drift<.000002 and otherdrift<.000002,"Unselected face/robe, weed roll, independent other actor untouched")
 sb.reset_bone_poses();sb.force_update_all_bone_transforms()
 var aa=anim(a);var ba=anim(b);var oa=anim(other);var clips=aa.get_animation_list()
 check(clips==ba.get_animation_list() and clips.size()==8,"All eight actual authored clips imported intact")
 var origin=sb.get_bone_global_pose(h).origin;var maxd=0.;var maxbasis=0.;var headmotion=0.;var samples=0;var surfacedrift=0.
 for clip in clips:
  var ca=aa.get_animation(clip);var cb=ba.get_animation(clip)
  check(ca.get_track_count()==cb.get_track_count() and is_equal_approx(ca.length,cb.length),"Actual clip tracks retained: "+clip)
  for u in [.0,.2,.4,.6,.8,.95]:
   aa.play(clip);ba.play(clip)
   aa.seek(ca.length*u,true);ba.seek(cb.length*u,true);aa.advance(0);ba.advance(0)
   sa.force_update_all_bone_transforms();sb.force_update_all_bone_transforms()
   for i in sa.get_bone_count():
    var j=sb.find_bone(sa.get_bone_name(i));var x=sa.get_bone_global_pose(i);var y=sb.get_bone_global_pose(j)
    maxd=maxf(maxd,x.origin.distance_to(y.origin));maxbasis=maxf(maxbasis,maxf(x.basis.x.distance_to(y.basis.x),maxf(x.basis.y.distance_to(y.basis.y),x.basis.z.distance_to(y.basis.z))))
   surfacedrift=maxf(surfacedrift,delta(pos(body_a,sa),pos(body,sb)))
   headmotion=maxf(headmotion,sb.get_bone_global_pose(h).origin.distance_to(origin));samples+=1
 check(samples==48 and maxd<.00001 and maxbasis<.000001,"48 real native clip samples keep every original joint pose")
 check(surfacedrift<.00005,"48 original clip surface samples unchanged within 50 micrometres")
 check(headmotion>.001,"Actual authored clips animate parent head")
 print("ORIGINAL CLIP POSES ",samples," max origin delta ",maxd," max matrix axis delta ",maxbasis," source surface drift ",surfacedrift)
 oa.play("idle");oa.seek(.1,true);oa.advance(0);so.force_update_all_bone_transforms()
 ba.play("walk");ba.seek(.2,true);ba.advance(0);sb.force_update_all_bone_transforms()
 check(ba.current_animation=="walk" and oa.current_animation=="idle","Native independent actor clip state maintained")
 a.free();b.free();other.free()
 print("RALPH TONGUE ",good,"/",good+bad)
 quit(bad)
