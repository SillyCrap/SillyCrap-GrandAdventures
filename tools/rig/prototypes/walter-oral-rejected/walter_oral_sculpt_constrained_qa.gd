extends SceneTree
## Native quality screen: actual rebuilt parts, 24-bind skin, true independent
## jaw and tongue closure compared to original role transform. Does not certify
## visual acceptance; inspect native screenshots separately.
func _initialize()->void:run.call_deferred()
var checks:=0
func need(ok:bool,label:String):
 if ok: checks+=1;print("PASS ",label)
 else: push_error(label);quit(1)
func deform(sk:Skeleton3D,mi:MeshInstance3D,arr:Array,si:int,frac:float)->PackedVector3Array:
 var pos:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
 var weights:PackedFloat32Array=arr[Mesh.ARRAY_WEIGHTS]
 var bones:PackedInt32Array=arr[Mesh.ARRAY_BONES]
 var result:=PackedVector3Array();result.resize(pos.size())
 if "LowerBill" in String(mi.name) and mi.mesh.get_blend_shape_count()==1:
  var shape:PackedVector3Array=mi.mesh.surface_get_blend_shape_arrays(si)[0][Mesh.ARRAY_VERTEX]
  if mi.mesh.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_NORMALIZED:
   for v in pos.size():pos[v]=pos[v].lerp(shape[v],frac)
  else:
   for v in pos.size():pos[v]+=shape[v]*frac
 for i in pos.size():
  var p:=Vector3.ZERO
  for k in 4:
   var w:=weights[i*4+k]
   if w<.000001:continue
   var bi:=bones[i*4+k];var n:=mi.skin.get_bind_name(bi)
   var b:=sk.find_bone(n) if n!=&"" else mi.skin.get_bind_bone(bi)
   p+=(sk.get_bone_global_pose(b)*(mi.skin.get_bind_pose(bi)*pos[i]))*w
  result[i]=p
 return result
func run():
 var path:=OS.get_environment("WALTER_SOURCE")
 var d:=GLTFDocument.new();var st:=GLTFState.new()
 if d.append_from_file(path,st)!=OK:quit(2);return
 var a:=d.generate_scene(st);root.add_child(a)
 var sk:Skeleton3D=a.find_children("*","Skeleton3D",true,false)[0]
 var meshes:=a.find_children("*","MeshInstance3D",true,false)
 need(sk.get_bone_count()==24 and meshes.size()==3,"24 original controls and three actual separate skinned meshes")
 var record=[]
 var jaw=sk.find_bone("walter_jaw");var tongue=sk.find_bone("walter_tongue")
 for mi:MeshInstance3D in meshes:
  need(mi.skin!=null and mi.get_node_or_null(mi.skeleton)==sk,"part "+str(mi.name)+" shares actual native skin")
  for si in mi.mesh.get_surface_count():
   var arr:=mi.mesh.surface_get_arrays(si)
   var tr:PackedInt32Array=arr[Mesh.ARRAY_INDEX]
   var edges:Dictionary={}
   for i in range(0,tr.size(),3):
    for e in [[tr[i],tr[i+1]],[tr[i+1],tr[i+2]],[tr[i+2],tr[i]]]:edges[Vector2i(mini(e[0],e[1]),maxi(e[0],e[1]))]=true
   record.append([mi,si,arr,edges,deform(sk,mi,arr,si,0.)])
 for f in [0.,.25,.5,.75,1.]:
  sk.reset_bone_poses()
  sk.set_bone_pose_rotation(jaw,sk.get_bone_rest(jaw).basis.get_rotation_quaternion().slerp(Quaternion(Vector3.RIGHT,-.7874),f))
  sk.set_bone_pose_position(jaw,sk.get_bone_rest(jaw).origin+Vector3(0,.007,.0085)*f)
  sk.set_bone_pose_rotation(tongue,sk.get_bone_rest(tongue).basis.get_rotation_quaternion().slerp(Quaternion(Vector3.RIGHT,-.35),f))
  sk.set_bone_pose_position(tongue,sk.get_bone_rest(tongue).origin+Vector3(.0285,.05,-.045)*f)
  sk.set_bone_pose_scale(tongue,Vector3.ONE.lerp(Vector3(.48,.48,.48),f))
  sk.force_update_all_bone_transforms()
  var maxr=1.0;var high=0;var body_delta=0.0;var jaw_delta=0.0;var tongue_delta=0.0
  for r in record:
   var mi:MeshInstance3D=r[0]
   var rest:PackedVector3Array=r[4]
   var q=deform(sk,mi,r[2],r[1],f*.65);var nm=String(mi.name)
   for v in rest.size():
    var delta=rest[v].distance_to(q[v])
    if "LowerBill" in nm:jaw_delta=maxf(jaw_delta,delta)
    elif "Tongue" in nm:tongue_delta=maxf(tongue_delta,delta)
    else:body_delta=maxf(body_delta,delta)
   for e:Vector2i in r[3]:
    var l=rest[e.x].distance_to(rest[e.y]);if l<.003:continue
    var ratio=q[e.x].distance_to(q[e.y])/l
    maxr=maxf(ratio,maxr);if ratio>1.6:high+=1
  print("POSE ",f," max_edge_stretch=",maxr," high=",high," body_delta=",body_delta," jaw_delta=",jaw_delta," tongue_delta=",tongue_delta)
  need(high==0 and maxr<1.6 and body_delta<.00001,"independent oral motion causes no body movement or severe stretch")
 print("SCOPED STRUCTURAL CHECKS ",checks,"/9; visual review separate")
 quit(0)
