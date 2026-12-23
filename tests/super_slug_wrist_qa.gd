extends SceneTree
func _initialize()->void: run.call_deferred()
var failures:=0
func check(ok:bool,why:String)->void:
 if not ok: push_error(why);failures+=1
 else: print("PASS ",why)
func run()->void:
 var slug=load("res://scripts/honey_slug.gd").new().build(true)
 root.add_child(slug)
 await process_frame
 var sk:Skeleton3D=slug.rig
 var mi:MeshInstance3D=slug.actual.find_children("*","MeshInstance3D",true,false)[0]
 var arr=mi.mesh.surface_get_arrays(0)
 var verts:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
 var bones:PackedInt32Array=arr[Mesh.ARRAY_BONES]
 var weights:PackedFloat32Array=arr[Mesh.ARRAY_WEIGHTS]
 var stride: int=weights.size()/verts.size()
 check(stride==4 or stride==8,"all native influences carried")
 var binds:Array[Transform3D]=[]
 var right:=sk.find_bone("forearm.R")
 sk.reset_bone_poses()
 sk.set_bone_pose_rotation(sk.find_bone("shoulder.R"),Quaternion(Vector3.BACK,.09))
 sk.set_bone_pose_rotation(right,Quaternion(Vector3.BACK,-.70))
 sk.set_bone_pose_rotation(sk.find_bone("hand.R"),Quaternion(Vector3.RIGHT,.05))
 sk.force_update_all_bone_transforms()
 for i in mi.skin.get_bind_count():
  var bone:=mi.skin.get_bind_bone(i)
  if bone<0: bone=sk.find_bone(mi.skin.get_bind_name(i))
  binds.append(sk.get_bone_global_pose(bone)*mi.skin.get_bind_pose(i))
 var expected=[Vector3(.027719,.352368,.244498),Vector3(.027804,.348359,.244271)]
 var n:=0
 var stable:=0
 var moved:=0
 var error:=0.
 for pos in expected:
  var fixed:=0
  var mobile:=0
  var fixed_point:=Vector3.ZERO
  var mobile_point:=Vector3.ZERO
  for i in verts.size():
   if verts[i].distance_to(pos)>.000004:continue
   var p:=Vector3.ZERO
   for k in stride:p+=(binds[bones[i*stride+k]]*verts[i])*weights[i*stride+k]
   var delta:=p.distance_to(verts[i])
   if delta<.001:fixed+=1;fixed_point+=p
   elif delta>.08:mobile+=1;mobile_point+=p
   else: error=maxf(error,delta)
  check(fixed>=2 and mobile>=2,"coincident source surfaces separately bound at "+str(pos))
  if fixed>0 and mobile>0:
   check((fixed_point/fixed).distance_to(mobile_point/mobile)>.09,"lifted hand separates while rigid gold belt stays")
  stable+=fixed
  moved+=mobile
  n+=fixed+mobile
 check(error<.001,"no intermediate stuck seam weights")
 print("CONTACT ROWS stable=",stable," moving=",moved)
 sk.reset_bone_poses()
 slug.pose(.1,0.,1.)
 check(sk.get_bone_pose_rotation(right).angle_to(Quaternion.IDENTITY)>.60,"live flex uses restored articulation")
 check(slug.elbows.size()==2,"fitted power-up glove anchors retained")
 print("SUPER SLUG WRIST QA ", "PASS" if failures==0 else "FAIL")
 quit(failures)
