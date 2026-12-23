extends SceneTree
## Original exterior identity, sealed extracted cord junction, independent
## source joint and actual two-seat Pet animation.
var good:=0
var bad:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
 if ok:good+=1;print("PASS ",label)
 else:bad+=1;push_error(label)
func raw(path:String)->PackedScene:
 var d=GLTFDocument.new();var s=GLTFState.new()
 if d.append_from_file(path,s)!=OK:return null
 var n=d.generate_scene(s)
 if n==null:return null
 var p=PackedScene.new();p.pack(n);n.free();return p
func rig(n:Node)->Skeleton3D:return n.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
func surfaces(n:Node)->Array:
 return n.find_children("*","MeshInstance3D",true,false).filter(func(m):return m.skin!=null)
func face_data(n:Node)->Dictionary:
 var o:Dictionary={}
 for m:MeshInstance3D in surfaces(n):
  for i in m.mesh.get_surface_count():
   var a=m.mesh.surface_get_arrays(i);var p:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var nor:PackedVector3Array=a[Mesh.ARRAY_NORMAL];var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV];var ind:PackedInt32Array=a[Mesh.ARRAY_INDEX];var v:Array[String]=[]
   for j in p.size():v.append(str(p[j],nor[j],uv[j]))
   for j in range(0,ind.size(),3):
    var key=v[ind[j]]+"|"+v[ind[j+1]]+"|"+v[ind[j+2]]
    o[key]=o.get(key,0)+1
 return o
func pos(m:MeshInstance3D,s:Skeleton3D)->PackedVector3Array:
 var a=m.mesh.surface_get_arrays(0);var p:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var j:PackedInt32Array=a[Mesh.ARRAY_BONES];var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS];var result:=PackedVector3Array();var transforms:Array[Transform3D]=[]
 for bi in m.skin.get_bind_count():
  var i=s.find_bone(m.skin.get_bind_name(bi))
  if i<0:i=m.skin.get_bind_bone(bi)
  transforms.append(s.get_bone_global_pose(i)*m.skin.get_bind_pose(bi))
 var stride:=int(j.size()/p.size())
 for i in p.size():
  var v:=Vector3.ZERO
  for n in stride:v+=transforms[j[i*stride+n]]*p[i]*w[i*stride+n]
  result.append(v)
 return result
func max_delta(a:PackedVector3Array,b:PackedVector3Array)->float:
 var result:=0.
 for i in a.size():result=maxf(result,a[i].distance_to(b[i]))
 return result
func run()->void:
 var args=OS.get_cmdline_user_args();var src=raw(args[0]);var new=raw(args[1])
 check(src!=null and new!=null,"Both exact source GLBs import")
 if bad:quit(bad);return
 var a=src.instantiate();var b=new.instantiate();root.add_child(a);root.add_child(b)
 var s=rig(b);var cane=b.find_child("GrannyRam_CompleteCane",true,false) as MeshInstance3D
 var ch=b.find_child("GrannyRam_HangingWindChime",true,false) as MeshInstance3D
 var body:MeshInstance3D=surfaces(b).filter(func(m):return m!=cane and m!=ch)[0]
 check(rig(a).get_bone_count()==23 and s.get_bone_count()==24,"Original 23 joints retained and independent fitted cane joint")
 check(cane!=null and ch!=null and cane.skin!=null and cane.get_node_or_null(cane.skeleton)==s and ch.get_node_or_null(ch.skeleton)==s,"Independent cane and existing chime share correct source skeleton")
 var f0=face_data(a);var f1=face_data(b);var ok=true;var total0:=0;var total1:=0
 for k in f0:ok=ok and f1.get(k,0)>=f0[k];total0+=f0[k]
 for k in f1:total1+=f1[k]
 check(ok and total0==8479 and total1==8527,"Every original exterior triangle preserved; 34 covered grip and 14 cap triangles added")
 check(cane.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()==144*3,"144 actual closed cane faces")
 check(cane.mesh.surface_get_material(0)==body.mesh.surface_get_material(0),"Original source texture material")
 var cb=s.find_bone("cane.prop");var parent=s.find_bone("hand_cane.R")
 check(s.get_bone_parent(cb)==parent and s.get_bone_global_rest(cb).origin.distance_to(Vector3(.184,.458,.225))<.0001,"Measured cane pivot placed in original grip")
 s.reset_bone_poses();s.force_update_all_bone_transforms()
 var bp=pos(body,s);var cp=pos(cane,s);var hp=pos(ch,s)
 var ca=cane.mesh.surface_get_arrays(0);var rest:PackedVector3Array=ca[Mesh.ARRAY_VERTEX]
 check(max_delta(rest,cp)<.00001,"Cane exact rest shape under native skin")
 var rigid:=0.;var motion:=0.;var bodydrift:=0.;var chdrift:=0.
 for angle in [-30.,30.]:
  s.set_bone_pose_rotation(cb,s.get_bone_rest(cb).basis.get_rotation_quaternion()*Quaternion(Vector3.FORWARD,deg_to_rad(angle)));s.force_update_all_bone_transforms()
  var q=pos(cane,s);motion=maxf(motion,max_delta(cp,q));bodydrift=maxf(bodydrift,max_delta(bp,pos(body,s)));chdrift=maxf(chdrift,max_delta(hp,pos(ch,s)))
  for i in range(cp.size()-1):rigid=maxf(rigid,absf(cp[i].distance_to(cp[i+1])-q[i].distance_to(q[i+1])))
 print("CANE rigid error ",rigid," body drift ",bodydrift," chime drift ",chdrift," motion ",motion)
 check(rigid<.000002 and motion>.10,"Cane independently articulates rigidly at ±30 degrees")
 check(bodydrift<.000001 and chdrift<.000001,"Independent cane swing leaves held hand and chime unchanged")
 a.free();b.free()
 new.take_over_path("res://assets/models/folk/ram.glb")
 var floor=StaticBody3D.new();var c=CollisionShape3D.new();var box=BoxShape3D.new();box.size=Vector3(100,1,100);c.shape=box;floor.add_child(c);root.add_child(floor)
 var pet=load("res://scripts/pet.gd");var p=pet.new();var q=pet.new()
 p.setup(Characters.named("Granny Ram"),"p1_");q.setup(Characters.named("Granny Ram"),"p2_");root.add_child(p);root.add_child(q)
 p.global_position=Vector3(-4,1.3,-4);q.global_position=Vector3(-4,1.3,4)
 for k in [p,q]:k.controlled=true;k.forced={"move":Vector3.ZERO}
 var pc=p.model.find_child("GrannyRam_CompleteCane",true,false) as MeshInstance3D
 var qc=q.model.find_child("GrannyRam_CompleteCane",true,false) as MeshInstance3D
 check(pc!=null and qc!=null and pc!=qc,"Both production player seats use true separated cane")
 pc.hide();check(not pc.visible and qc.visible,"Independent seat visibility");pc.show()
 for i in 60:await physics_frame
 check(p.is_on_floor() and q.is_on_floor(),"Both real Pet seats on floor")
 p.forced={"move":Vector3.RIGHT*.25}
 for i in 30:await physics_frame
 check(p.cur_anim=="walk" and q.cur_anim=="idle","Real walk/idle independent")
 var ps=rig(p.model);var ph=ps.find_bone("cane.prop");var move:=0.;var anchor:=ps.get_bone_global_pose(ph).origin
 for i in 32:
  await physics_frame
  move=maxf(move,ps.get_bone_global_pose(ph).origin.distance_to(anchor))
 check(move>.001,"Original walk clip carries new cane with actual hand")
 p.forced={"move":Vector3.RIGHT,"sprint":true}
 for i in 35:await physics_frame
 check(p.cur_anim=="run" and q.cur_anim=="idle","Actual run isolated")
 p.forced={"move":Vector3.ZERO,"jump":true,"hold":true}
 for i in 12:await physics_frame
 check(not p.is_on_floor() and q.is_on_floor() and p.cur_anim=="air","Actual jump isolated")
 print("GRANNY CANE ",good,"/",good+bad)
 quit(bad)
