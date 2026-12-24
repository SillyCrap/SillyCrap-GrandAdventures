extends SceneTree
const P="res://assets/models/general_pom_kai/"
var total:=0;var failures:=0
func check(ok:bool,msg:String):
 total+=1
 if not ok:failures+=1
 print(("PASS " if ok else "FAIL ")+msg)
func _initialize():call_deferred("run")
func source_positions(mi:MeshInstance3D,sk:Skeleton3D)->PackedVector3Array:
 var a=mi.mesh.surface_get_arrays(0);var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var j:PackedInt32Array=a[Mesh.ARRAY_BONES];var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS];var span:Array[Transform3D]=[]
 for i in mi.skin.get_bind_count():
  var k=mi.skin.get_bind_bone(i)
  if k<0:k=sk.find_bone(mi.skin.get_bind_name(i))
  span.append(sk.get_bone_global_pose(k)*mi.skin.get_bind_pose(i))
 var result:=PackedVector3Array();result.resize(v.size());var stride=w.size()/v.size()
 for i in v.size():
  var p:=Vector3.ZERO
  for k in stride:
   var f=w[i*stride+k]
   if f>0.000001:p+=(span[j[i*stride+k]]*v[i])*f
  result[i]=p
 return result
func run():
 var new=load(P+"general_pom_kai_neutral.gltf") as PackedScene;var old=load(P+"general_pom_kai_source_reference.gltf") as PackedScene
 check(new!=null and old!=null,"native neutral and original source both import")
 if new==null or old==null:quit(1);return
 var nn=new.instantiate();var oo=old.instantiate();root.add_child(nn);root.add_child(oo)
 var sk=nn.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D;var oks=oo.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
 var mi=nn.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D;var omi=oo.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
 var ap=nn.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
 check(sk.get_bone_count()==67 and oks.get_bone_count()==67,"all original anatomical joints preserved")
 check(ap.has_animation("SourceGuardReference") and not ap.has_animation("attack"),"authoring only; unverified old production roles not enabled")
 var a=mi.mesh.surface_get_arrays(0);var o=omi.mesh.surface_get_arrays(0);var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var ov:PackedVector3Array=o[Mesh.ARRAY_VERTEX];var index:PackedInt32Array=a[Mesh.ARRAY_INDEX]
 check(v.size()==ov.size() and index==o[Mesh.ARRAY_INDEX] and index.size()/3==179809,"exact source triangle topology")
 check(a[Mesh.ARRAY_TEX_UV]==o[Mesh.ARRAY_TEX_UV],"exact original texture UVs")
 sk.reset_bone_poses();sk.force_update_all_bone_transforms();oks.reset_bone_poses();oks.force_update_all_bone_transforms()
 var rest=source_positions(mi,sk);var old_rest=source_positions(omi,oks);var delta:=0.;var severe:=0;var peak:=0.
 for i in v.size():delta=maxf(delta,rest[i].distance_to(v[i]))
 check(delta<.0002,"native re-bound inverse matrices neutral identity "+str(delta))
 for i in range(0,index.size(),3):
  for j in 3:
   var ia=index[i+j];var ib=index[i+(j+1)%3];var l=old_rest[ia].distance_to(old_rest[ib]);if l<.002:continue
   var r=rest[ia].distance_to(rest[ib])/l;peak=maxf(peak,r)
   if r>1.6:severe+=1
 check(severe==0 and peak<1.6,"neutral full-source native edge strain peak "+str(peak)+" severe "+str(severe))
 for side in ["L","R"]:
  var u=sk.find_bone("upper_arm."+side);var f=sk.find_bone("forearm."+side);var h=sk.find_bone("hand."+side)
  var U=sk.get_bone_global_pose(u).origin;var F=sk.get_bone_global_pose(f).origin;var H=sk.get_bone_global_pose(h).origin
  var A=(F-U).normalized();var B=(H-F).normalized();var angle=rad_to_deg(acos(clampf(A.dot(B),-1,1)));var from_horizontal=rad_to_deg(asin(abs(A.y)))
  check(angle<12 and from_horizontal<21 and abs(A.z)<.03,side+" actual reconstructed neutral arm extension/elbow "+str(angle)+" shoulder "+str(from_horizontal))
  check(abs(U.distance_to(F)-oks.get_bone_global_pose(u).origin.distance_to(oks.get_bone_global_pose(f).origin))<.00001,side+" original humerus length preserved")
 ap.play("SourceGuardReference");ap.seek(.5,true);ap.pause();sk.force_update_all_bone_transforms();var guard=source_positions(mi,sk);var err:=0.
 for i in guard.size():err=maxf(err,guard[i].distance_to(old_rest[i]))
 check(err<.0002,"original sculpt reconstructed by real native guard skin "+str(err))
 print("AUTHORING_NEUTRAL_NATIVE ",total-failures,"/",total);quit(1 if failures else 0)
