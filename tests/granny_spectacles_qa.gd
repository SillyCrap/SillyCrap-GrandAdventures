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
 check(sa.get_bone_count()==24 and sb.get_bone_count()==25 and so.get_bone_count()==25,"All 24 originals retained; one fitted spectacles joint")
 var g=b.find_child("GrannyRam_Spectacles",true,false) as MeshInstance3D;var go=other.find_child("GrannyRam_Spectacles",true,false) as MeshInstance3D
 var ch=b.find_child("GrannyRam_HangingWindChime",true,false) as MeshInstance3D;var cane=b.find_child("GrannyRam_CompleteCane",true,false) as MeshInstance3D
 var body:MeshInstance3D=meshes(b).filter(func(m):return m!=g and m!=ch and m!=cane)[0]
 check(g!=null and g!=go and g.skin!=null and g.get_node_or_null(g.skeleton)==sb and ch.get_node_or_null(ch.skeleton)==sb and cane.get_node_or_null(cane.skeleton)==sb,"Separate glasses, cane and chime share the real rig")
 check(triangles(a)==8527 and triangles(b)==8595 and g.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()==162*3,"Original face counts retained; 114 frame faces +48 reconstruct, 20 face cap triangles")
 check(g.mesh.surface_get_material(0)==body.mesh.surface_get_material(0),"Uses original embedded native PBR material")
 var h=sb.find_bone("head");var gb=sb.find_bone("spectacles.prop")
 check(sb.get_bone_parent(gb)==h and sb.get_bone_global_rest(gb).origin.distance_to(Vector3(-.033,.825,.303))<.0001,"New prop pivot fits actual spectacle bridge")
 var restok=true
 for i in sa.get_bone_count():
  var j=sb.find_bone(sa.get_bone_name(i))
  restok=restok and j>=0 and sa.get_bone_global_rest(i).is_equal_approx(sb.get_bone_global_rest(j))
 check(restok,"Original 24 joint rest poses preserved")
 for s in [sa,sb,so]:s.reset_bone_poses();s.force_update_all_bone_transforms()
 var orig:PackedVector3Array=g.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX];var gp=pos(g,sb)
 check(delta(orig,gp)<.00001,"Fitted glasses retain exact source rest shape")
 var bp=pos(body,sb);var hp=pos(ch,sb);var cp=pos(cane,sb);var op=pos(go,so)
 var rigid=0.;var bodydrift=0.;var chdrift=0.;var canedrift=0.;var move=0.;var otherdrift=0.
 for angle in [-30.,30.]:
  sb.set_bone_pose_rotation(gb,sb.get_bone_rest(gb).basis.get_rotation_quaternion()*Quaternion(Vector3.FORWARD,deg_to_rad(angle)));sb.force_update_all_bone_transforms()
  var q=pos(g,sb)
  move=maxf(move,delta(gp,q));bodydrift=maxf(bodydrift,delta(bp,pos(body,sb)));chdrift=maxf(chdrift,delta(hp,pos(ch,sb)));canedrift=maxf(canedrift,delta(cp,pos(cane,sb)));otherdrift=maxf(otherdrift,delta(op,pos(go,so)))
  for i in range(gp.size()-1):rigid=maxf(rigid,absf(gp[i].distance_to(gp[i+1])-q[i].distance_to(q[i+1])))
 print("GLASSES rigid ",rigid," movement ",move," body ",bodydrift," cane ",canedrift," chime ",chdrift," other instance ",otherdrift)
 check(rigid<.000002 and move>.01,"Independent ±30 degree frame movement remains rigid")
 check(maxf(maxf(bodydrift,chdrift),maxf(canedrift,otherdrift))<.000001,"Unaffected body, cane, chime and other seat native skin")
 g.hide();check(not g.visible and go.visible and body.visible,"Independent visibility, face and other actor retained");g.show()
 sb.reset_bone_poses();sb.force_update_all_bone_transforms()
 var aa=anim(a);var ba=anim(b);var oa=anim(other)
 var clips=aa.get_animation_list()
 check(clips==ba.get_animation_list() and clips.size()==8,"All eight actual authored clips imported intact")
 var origin=sb.get_bone_global_pose(h).origin;var maxd=0.;var maxangle=0.;var maxbasis=0.;var headmotion=0.;var samples=0
 for clip in clips:
  var ca=aa.get_animation(clip);var cb=ba.get_animation(clip)
  var same=ca.get_track_count()==cb.get_track_count() and is_equal_approx(ca.length,cb.length)
  check(same,"Actual clip tracks retained: "+clip)
  for u in [.0,.2,.4,.6,.8,.95]:
   aa.play(clip);ba.play(clip)
   aa.seek(ca.length*u,true);ba.seek(cb.length*u,true);aa.advance(0);ba.advance(0)
   sa.force_update_all_bone_transforms();sb.force_update_all_bone_transforms()
   for i in sa.get_bone_count():
    var j=sb.find_bone(sa.get_bone_name(i));var x=sa.get_bone_global_pose(i);var y=sb.get_bone_global_pose(j)
    maxd=maxf(maxd,x.origin.distance_to(y.origin));maxangle=maxf(maxangle,x.basis.get_rotation_quaternion().angle_to(y.basis.get_rotation_quaternion()));maxbasis=maxf(maxbasis,maxf(x.basis.x.distance_to(y.basis.x),maxf(x.basis.y.distance_to(y.basis.y),x.basis.z.distance_to(y.basis.z))))
   headmotion=maxf(headmotion,sb.get_bone_global_pose(h).origin.distance_to(origin));samples+=1
 check(samples==48 and maxd<.00001 and maxbasis<.000001,"48 real native clip samples keep every original joint pose")
 check(headmotion>.001,"Actual authored clips animate parent head")
 print("ORIGINAL CLIP POSES ",samples," max origin delta ",maxd," max matrix axis delta ",maxbasis," max quaternion angle ",maxangle)
 oa.play("idle");oa.seek(.1,true);oa.advance(0);so.force_update_all_bone_transforms()
 ba.play("walk");ba.seek(.2,true);ba.advance(0);sb.force_update_all_bone_transforms()
 check(ba.current_animation=="walk" and oa.current_animation=="idle","Native independent actor clip state maintained")
 a.free();b.free();other.free()
 print("GRANNY SPECTACLES ",good,"/",good+bad)
 quit(bad)
