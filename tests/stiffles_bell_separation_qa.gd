extends SceneTree
## Source GLTF native comparison and real production Pet roles.
var good:=0
var bad:=0
var cache:Array[PackedScene]=[]
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
 if ok:good+=1;print("PASS ",label)
 else:bad+=1;push_error(label)
func raw(path:String)->PackedScene:
 var doc=GLTFDocument.new();var state=GLTFState.new()
 if doc.append_from_file(path,state)!=OK:return null
 var n=doc.generate_scene(state)
 if n==null:return null
 var s=PackedScene.new();s.pack(n);n.free();cache.append(s);return s
func rig(n:Node)->Skeleton3D:
 return n.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
func face_data(n:Node)->Dictionary:
 var sk=rig(n);var faces:Dictionary={}
 for m:MeshInstance3D in n.find_children("*","MeshInstance3D",true,false):
  if m.skin==null or m.get_node_or_null(m.skeleton)!=sk:continue
  for surf in m.mesh.get_surface_count():
   var a=m.mesh.surface_get_arrays(surf)
   if a[Mesh.ARRAY_BONES]==null:continue
   var vs:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var ns:PackedVector3Array=a[Mesh.ARRAY_NORMAL];var us:PackedVector2Array=a[Mesh.ARRAY_TEX_UV];var js:PackedInt32Array=a[Mesh.ARRAY_BONES];var ws:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS];var ids:PackedInt32Array=a[Mesh.ARRAY_INDEX]
   var mat=m.mesh.surface_get_material(surf);assert(mat!=null)
   var mat_id=mat.resource_name
   var width=int(js.size()/vs.size())
   var mx:Array[Transform3D]=[]
   for b in m.skin.get_bind_count():
    var j=sk.find_bone(m.skin.get_bind_name(b))
    if j<0:j=m.skin.get_bind_bone(b)
    mx.append(sk.get_bone_global_pose(j)*m.skin.get_bind_pose(b))
   var keys:Array[String]=[]
   for i in vs.size():
    var p:=Vector3.ZERO
    var joint_weights:=[]
    for off in width:
     var index=i*width+off
     if ws[index]<=.00001:continue
     p+=mx[js[index]]*vs[i]*ws[index]
     joint_weights.append([js[index],ws[index]])
    keys.append(str(vs[i],ns[i],us[i],joint_weights,Vector3i(roundi(p.x*100000),roundi(p.y*100000),roundi(p.z*100000))))
   for i in range(0,ids.size(),3):
    var key=mat_id+"|"+keys[ids[i]]+"|"+keys[ids[i+1]]+"|"+keys[ids[i+2]]
    faces[key]=faces.get(key,0)+1
 return faces
func run()->void:
 var args=OS.get_cmdline_user_args()
 var orig=raw(args[0]);var split=raw(args[1])
 check(orig!=null and split!=null,"Original and separated GLBs import natively")
 if bad:quit(1);return
 var a=orig.instantiate();var b=split.instantiate();root.add_child(a);root.add_child(b)
 var sk_a=rig(a);var sk_b=rig(b)
 check(sk_a.get_bone_count()==31 and sk_b.get_bone_count()==31,"Original 31 controls preserved")
 var part=b.find_child("StifflesBrassBell",true,false) as MeshInstance3D
 check(part!=null and part.skin!=null and part.get_node_or_null(part.skeleton)==sk_b,"Independent named brass bell mesh shares authored skin")
 if part==null:quit(1);return
 var arr=part.mesh.surface_get_arrays(0)
 check(arr[Mesh.ARRAY_INDEX].size()==225*3,"225 original bell faces in separate native mesh")
 var bone=sk_b.find_bone("bell");var bound=true
 var jj:PackedInt32Array=arr[Mesh.ARRAY_BONES];var ww:PackedFloat32Array=arr[Mesh.ARRAY_WEIGHTS]
 for k in jj.size():
  if ww[k]>.00001:
   var bind=sk_b.find_bone(part.skin.get_bind_name(jj[k]))
   if bind<0:bind=part.skin.get_bind_bone(jj[k])
   bound=bound and bind==bone and is_equal_approx(ww[k],1.)
 check(bound,"Entire separated brass region rigidly bound to actual bell control")
 for sk in [sk_a,sk_b]:
  sk.reset_bone_poses();sk.force_update_all_bone_transforms()
 var fa=face_data(a);var fb=face_data(b)
 check(fa==fb and fa.size()==21122,"Exact native textured weighted triangle multiset in rest")
 for angle in [-25.,25.]:
  for sk in [sk_a,sk_b]:
   var i=sk.find_bone("bell")
   sk.set_bone_pose_rotation(i,sk.get_bone_rest(i).basis.get_rotation_quaternion()*Quaternion(Vector3.RIGHT,deg_to_rad(angle)))
   sk.force_update_all_bone_transforms()
  check(face_data(a)==face_data(b),"Exact native textured triangle multiset with animated bell %.0f"%angle)
 a.free();b.free()
 split.take_over_path("res://assets/models/stiffles.glb")
 var floor=StaticBody3D.new();var c=CollisionShape3D.new();var box=BoxShape3D.new();box.size=Vector3(100,1,100);c.shape=box;floor.add_child(c);root.add_child(floor)
 var pet=load("res://scripts/pet.gd")
 var p=pet.new();p.setup(Characters.named("Stiffles"),"p1_");root.add_child(p)
 var q=pet.new();q.setup(Characters.named("Stiffles"),"p2_");root.add_child(q)
 p.global_position=Vector3(-4,1.3,-4);q.global_position=Vector3(-4,1.3,4)
 for h in [p,q]:
  h.controlled=true;h.forced={"move":Vector3.ZERO}
 check(p.model.find_child("StifflesBrassBell",true,false)!=null and q.model.find_child("StifflesBrassBell",true,false)!=null,"Real independent player instances have separated bell")
 for i in 60:await physics_frame
 check(p.is_on_floor() and q.is_on_floor(),"Both actual actors grounded")
 p.forced={"move":Vector3.RIGHT*.25}
 for i in 30:await physics_frame
 check(p.cur_anim=="walk" and q.cur_anim=="idle","Actual walk/idle isolated")
 p.forced={"move":Vector3.RIGHT,"sprint":true}
 for i in 35:await physics_frame
 check(p.cur_anim=="run" and q.cur_anim=="idle","Actual run/idle isolated")
 p.forced={"move":Vector3.ZERO,"jump":true,"hold":true}
 for i in 12:await physics_frame
 check(not p.is_on_floor() and q.is_on_floor() and p.cur_anim=="air","Actual independent jump")
 p.queue_free();q.queue_free();floor.queue_free();await process_frame
 print("STIFFLES SEPARATION ",good,"/",good+bad)
 quit(bad)
