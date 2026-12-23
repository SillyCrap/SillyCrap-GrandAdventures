extends SceneTree
## Native raw authored clips, complete source skeleton and true independent
## texture-only Casey hat and ear correction; no live world fixture or gameplay claims.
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
func run()->void:
 var args=OS.get_cmdline_user_args();var a=raw(args[0]);var b=raw(args[1])
 check(a!=null and b!=null,"Both exact raw source GLTF imports")
 if bad:quit(bad);return
 root.add_child(a);root.add_child(b)
 var sa=rig(a);var sb=rig(b);var am=meshes(a);var bm=meshes(b)
 check(sa.get_bone_count()==77 and sb.get_bone_count()==77 and am.size()==6 and bm.size()==6,"All 77 controls and six actual source meshes retained")
 check(triangles(a)==triangles(b),"All triangles unchanged")
 var exact=true;var restok=true
 for i in 77:
  restok=restok and sa.get_bone_name(i)==sb.get_bone_name(i) and sa.get_bone_rest(i)==sb.get_bone_rest(i)
 check(restok,"Exact skeletal rest names and transforms")
 var bodyuv=0;var hatuv=0;var bodycount=0;var hatcount=0
 for i in am.size():
  var x:MeshInstance3D=am[i];var y:MeshInstance3D=bm[i];exact=exact and x.name==y.name and x.mesh.get_surface_count()==y.mesh.get_surface_count()
  for s in x.mesh.get_surface_count():
   var u=x.mesh.surface_get_arrays(s);var v=y.mesh.surface_get_arrays(s)
   # Godot may derive tangents from UV, but original geometry, indices and
   # actual imported skin weights retain exact equality.
   for k in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_INDEX,Mesh.ARRAY_WEIGHTS,Mesh.ARRAY_BONES]:
    exact=exact and u[k]==v[k]
   var changed=0
   for j in u[Mesh.ARRAY_TEX_UV].size():
    if u[Mesh.ARRAY_TEX_UV][j]!=v[Mesh.ARRAY_TEX_UV][j]:changed+=1
   if str(x.name).begins_with("CaseyDetachedHat"):hatuv+=changed;hatcount+=u[Mesh.ARRAY_TEX_UV].size()
   elif s==0 and str(x.name).begins_with("Meshy"):bodyuv+=changed;bodycount+=u[Mesh.ARRAY_TEX_UV].size()
   else:exact=exact and changed==0
 check(exact,"Every imported actual position, normal, index and skin weight and all other surface UVs exact")
 print("UV changes hat ",hatuv,"/",hatcount," body ",bodyuv,"/",bodycount)
 check(hatuv==506 and bodyuv==148,"Only 506 hat UV rows and 148 ear UV rows changed")
 var aa=anim(a);var ba=anim(b);var clips=aa.get_animation_list()
 check(clips==ba.get_animation_list() and clips.size()==9,"Nine original authored clips exact")
 var md=0.;var mb=0.;var drift=0.;var samples=0
 for clip in clips:
  var ca=aa.get_animation(clip);var cb=ba.get_animation(clip)
  check(ca.get_track_count()==cb.get_track_count() and ca.length==cb.length,"Original clip tracks and length "+clip)
  for t in [.0,.2,.4,.6,.8,.95]:
   aa.play(clip);ba.play(clip);aa.seek(ca.length*t,true);ba.seek(cb.length*t,true);aa.advance(0);ba.advance(0)
   sa.force_update_all_bone_transforms();sb.force_update_all_bone_transforms()
   for i in 77:
    var x=sa.get_bone_global_pose(i);var y=sb.get_bone_global_pose(i);md=maxf(md,x.origin.distance_to(y.origin));mb=maxf(mb,maxf(x.basis.x.distance_to(y.basis.x),maxf(x.basis.y.distance_to(y.basis.y),x.basis.z.distance_to(y.basis.z))))
   for i in am.size():
    for s in am[i].mesh.get_surface_count():drift=maxf(drift,delta(pos(am[i],sa,s),pos(bm[i],sb,s)))
   samples+=1
 print("54 clip samples: origin delta ",md," basis delta ",mb," all surface skin drift ",drift)
 check(samples==54 and md==0. and mb==0. and drift==0.,"All actual imported bone transforms and weighted positions identical across 54 clips")
 aa.stop();ba.stop()
 var posecount=0;var ext=0.
 for name in ["head","casey_ear.L","casey_ear.R","casey_hat","casey_upper_neck"]:
  var id=sa.find_bone(name)
  if id<0:continue
  for dir in [Vector3.RIGHT,Vector3.UP,Vector3.FORWARD]:
   for angle in [-25.,25.]:
    for sk in [sa,sb]:
     sk.reset_bone_poses();var axis=sk.get_bone_global_rest(id).basis.inverse()*dir
     sk.set_bone_pose_rotation(id,sk.get_bone_rest(id).basis.get_rotation_quaternion()*Quaternion(axis,deg_to_rad(angle)));sk.force_update_all_bone_transforms()
    for i in am.size():
     for s in am[i].mesh.get_surface_count():ext=maxf(ext,delta(pos(am[i],sa,s),pos(bm[i],sb,s)))
    posecount+=1
 print("Signed source pose count ",posecount," max actual weighted delta ",ext)
 check(posecount>=24 and ext==0.,"Signed head/ear/hat/upper-neck source poses retain exact geometry")
 a.free();b.free();print("CASEY HAT TEXTURE ",good,"/",good+bad);quit(bad)
