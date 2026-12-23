extends SceneTree
## Native exact authored source shape and current speech modifier's open/half/
## closed transforms. Measures localized indexed mouth-edge strain, not full
## character gait or a repaired oral cavity.
func _initialize()->void:run.call_deferred()
func run()->void:
 var path:=OS.get_environment("WALTER_SOURCE")
 if path.is_empty():printerr("set WALTER_SOURCE=<exact current GLB>");quit(2);return
 var d:=GLTFDocument.new();var st:=GLTFState.new()
 if d.append_from_file(path,st)!=OK:quit(2);return
 var a:=d.generate_scene(st);root.add_child(a)
 var sk:Skeleton3D=a.find_children("*","Skeleton3D",true,false)[0]
 var mi:MeshInstance3D=a.find_children("*","MeshInstance3D",true,false)[0]
 var arr:=mi.mesh.surface_get_arrays(0)
 var pos:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
 var weights:PackedFloat32Array=arr[Mesh.ARRAY_WEIGHTS]
 var bones:PackedInt32Array=arr[Mesh.ARRAY_BONES]
 var tri:PackedInt32Array=arr[Mesh.ARRAY_INDEX]
 var jaw=sk.find_bone("walter_jaw");var tongue=sk.find_bone("walter_tongue")
 var edges:Dictionary={}
 for i in range(0,tri.size(),3):
  for e in [[tri[i],tri[i+1]],[tri[i+1],tri[i+2]],[tri[i+2],tri[i]]]:
   edges[Vector2i(mini(e[0],e[1]),maxi(e[0],e[1]))]=true
 var baseline:PackedVector3Array
 for f in [0.,.25,.5,.75,1.]:
  sk.reset_bone_poses()
  sk.set_bone_pose_rotation(jaw,sk.get_bone_rest(jaw).basis.get_rotation_quaternion().slerp(Quaternion(Vector3.RIGHT,-.85),f))
  sk.set_bone_pose_rotation(tongue,sk.get_bone_rest(tongue).basis.get_rotation_quaternion().slerp(Quaternion(Vector3.RIGHT,.10),f))
  sk.set_bone_pose_position(tongue,sk.get_bone_rest(tongue).origin+Vector3(.035,.12,-.04)*f)
  sk.force_update_all_bone_transforms()
  var deform:=PackedVector3Array();deform.resize(pos.size())
  for i in pos.size():
   var p:=Vector3.ZERO
   for k in 4:
    var w:=weights[i*4+k]
    if w<.000001:continue
    var bi:=bones[i*4+k]
    var n:=mi.skin.get_bind_name(bi)
    var b:=sk.find_bone(n) if n!=&"" else mi.skin.get_bind_bone(bi)
    p+=(sk.get_bone_global_pose(b)*(mi.skin.get_bind_pose(bi)*pos[i]))*w
   deform[i]=p
  if f==0.:baseline=deform
  var maxr=1.0;var peak=Vector2i.ZERO;var high=0;var severe=0;var total=0
  for e:Vector2i in edges:
   var c:Vector3=(baseline[e.x]+baseline[e.y])*.5
   if absf(c.x)>.12 or c.y<.61 or c.y>.755 or c.z<.205:continue
   var l=baseline[e.x].distance_to(baseline[e.y])
   if l<.003:continue
   var r=deform[e.x].distance_to(deform[e.y])/l
   if r>1.6:high+=1
   if r>2.0:severe+=1
   if r>maxr:maxr=r;peak=e
   total+=1
  var bw=[]
  for v in [peak.x,peak.y]:
   var details=[]
   for k in 4:
    if weights[v*4+k]>.003:
     var bn:=mi.skin.get_bind_name(bones[v*4+k])
     if bn==&"":bn=sk.get_bone_name(mi.skin.get_bind_bone(bones[v*4+k]))
     details.append([bn,weights[v*4+k]])
   bw.append(details)
  print("WALTER_ORAL ",f," measured ",total," high ",high," severe ",severe," peak ",maxr," rest endpoints ",baseline[peak.x]," ",baseline[peak.y]," weights ",bw)
 quit(0)
