extends SceneTree
func _initialize()->void:run.call_deferred()
var failures:=0
func check(ok:bool,why:String)->void:
 if not ok:push_error(why);failures+=1
 else:print("PASS ",why)
func sample(sk:Skeleton3D, mi:MeshInstance3D, verts:PackedVector3Array, bones:PackedInt32Array, weights:PackedFloat32Array, edges:Array[Vector2i], stride:int)->Vector3:
 sk.force_update_all_bone_transforms()
 var binds:Array[Transform3D]=[]
 for i in mi.skin.get_bind_count():
  var bone:=mi.skin.get_bind_bone(i)
  if bone<0:bone=sk.find_bone(mi.skin.get_bind_name(i))
  binds.append(sk.get_bone_global_pose(bone)*mi.skin.get_bind_pose(i))
 var dp:=PackedVector3Array();dp.resize(verts.size())
 for i in verts.size():
  var p:=Vector3.ZERO
  for k in stride:
   var index:=i*stride+k
   p+=(binds[bones[index]]*verts[i])*weights[index]
  dp[i]=p
 var ratios:=PackedFloat32Array()
 var count:=0
 for e in edges:
  var ratio:=dp[e.x].distance_to(dp[e.y])/verts[e.x].distance_to(verts[e.y])
  ratios.append(ratio)
  if ratio>1.6:count+=1
 ratios.sort()
 return Vector3(ratios[ratios.size()-1],ratios[int(ratios.size()*.99)],count)
func run()->void:
 var slug=load("res://scripts/honey_slug.gd").new().build(true)
 root.add_child(slug);await process_frame
 var sk:Skeleton3D=slug.rig
 var mi:MeshInstance3D=slug.actual.find_children("*","MeshInstance3D",true,false)[0]
 var arr=mi.mesh.surface_get_arrays(0)
 var verts:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
 var bones:PackedInt32Array=arr[Mesh.ARRAY_BONES]
 var weights:PackedFloat32Array=arr[Mesh.ARRAY_WEIGHTS]
 var stride:int=weights.size()/verts.size()
 check(stride==8 and bones.size()==weights.size(),"native Godot eight-influence skin")
 if stride!=8:quit(1);return
 var serial:PackedInt32Array=arr[Mesh.ARRAY_INDEX]
 var region:=PackedByteArray();region.resize(verts.size())
 for i in verts.size():
  var p:=verts[i]
  if p.x>-.045 and p.y>.23 and p.y<.64 and p.z>.02:region[i]=1
 var unique:Dictionary={}
 for i in range(0,serial.size(),3):
  for k in 3:
   var a:=serial[i+k];var b:=serial[i+(k+1)%3]
   if not (region[a] or region[b]) or verts[a].distance_to(verts[b])<=.0002:continue
   var e:=Vector2i(mini(a,b),maxi(a,b));unique[e]=true
 var edges:Array[Vector2i]=[]
 edges.assign(unique.keys())
 check(edges.size()>10000,"sufficient actual imported source edges")
 for angle in [-.7,-.35,.7]:
  sk.reset_bone_poses()
  sk.set_bone_pose_rotation(sk.find_bone("shoulder.R"),Quaternion(Vector3.BACK,.09))
  sk.set_bone_pose_rotation(sk.find_bone("forearm.R"),Quaternion(Vector3.BACK,angle))
  sk.set_bone_pose_rotation(sk.find_bone("hand.R"),Quaternion(Vector3.RIGHT,.05))
  var value:=sample(sk,mi,verts,bones,weights,edges,stride)
  print("right arm angle=",angle," max/p99/count=",value)
  if angle<0.:check(value.x<1.60 and value.y<1.25 and value.z==0,"actual isolated bending without high-strain edge")
  else:check(value.x<1.85 and value.y<1.28 and value.z<40.,"opposite stress direction controlled")
 sk.reset_bone_poses()
 slug.pose(.1,0.,1.)
 var live:=sample(sk,mi,verts,bones,weights,edges,stride)
 print("actual flex max/p99/count=",live)
 check(live.x<1.70 and live.y<1.25 and live.z<10.,"composed live flex remains controlled")
 sk.reset_bone_poses()
 slug.swig=1.3
 slug.pose(.10,1.,0.,true)
 check(sk.get_bone_pose_rotation(sk.find_bone("forearm.L")).angle_to(Quaternion.IDENTITY)>.70,"actual sip motion and flight still composed")
 check(slug.elbows.size()==2,"equipment still on both real hands")
 print("SUPER SLUG SHOULDER QA ", "PASS" if failures==0 else "FAIL")
 quit(failures)
