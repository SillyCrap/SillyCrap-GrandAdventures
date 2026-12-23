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
func seam_pos(m:MeshInstance3D,s:Skeleton3D)->PackedVector3Array:
 # Cap rows may be reordered by importer; recover seam by exact source positions.
 var rest:PackedVector3Array=m.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX];var moved=pos(m,s);var result:=PackedVector3Array()
 for p:Vector3 in [Vector3(-.34199616,.58579415,.22211054),Vector3(-.34083375,.5778092,.23151048),Vector3(-.34948343,.5796557,.22418614),Vector3(-.33685407,.58011913,.22492957)]:
  var found=-1
  for i in rest.size():
   if rest[i].distance_to(p)<.000001:found=i;break
  assert(found>=0)
  result.append(moved[found])
 return result
func normdist(a:PackedVector3Array,b:PackedVector3Array,ids:Array[int])->float:
 var maxerr:=0.
 for i in range(ids.size()-1):
  var x=ids[i];var y=ids[i+1]
  maxerr=maxf(maxerr,absf(a[x].distance_to(a[y])-b[x].distance_to(b[y])))
 return maxerr
func run()->void:
 var args=OS.get_cmdline_user_args();var src=raw(args[0]);var new=raw(args[1])
 check(src!=null and new!=null,"Both exact source GLBs import")
 if bad:quit(bad);return
 var a=src.instantiate();var b=new.instantiate();root.add_child(a);root.add_child(b)
 var s=rig(b);var ch=b.find_child("GrannyRam_HangingWindChime",true,false) as MeshInstance3D
 var body:MeshInstance3D=surfaces(b).filter(func(m):return m!=ch)[0]
 check(rig(a).get_bone_count()==23 and s.get_bone_count()==23,"All original joints retained")
 check(ch!=null and ch.skin!=null and ch.get_node_or_null(ch.skeleton)==s,"Actual independent named hanging mesh")
 var f0=face_data(a);var f1=face_data(b);var ok=true;var total0:=0;var total1:=0
 for k in f0:ok=ok and f1.get(k,0)>=f0[k];total0+=f0[k]
 for k in f1:total1+=f1[k]
 check(ok and total0==8475 and total1==8479,"Every original textured exterior triangle preserved; four cap triangles added")
 check(ch.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()==909*3,"907 actual extracted faces plus two cap faces")
 check(ch.mesh.surface_get_material(0)==body.mesh.surface_get_material(0),"Shared authentic material and UVs")
 s.reset_bone_poses();s.force_update_all_bone_transforms()
 var bp=pos(body,s);var cp=pos(ch,s);var sp=seam_pos(ch,s)
 check(max_delta(seam_pos(body,s),sp)<.000001,"Reconstructed caps adjoin exactly at rest")
 var h=s.find_bone("chime.hang");var ids:Array[int]=[]
 var rest:PackedVector3Array=ch.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
 for i in rest.size():
  if rest[i].y<.545:ids.append(i)
 var worst:=0.;var bodydrift:=0.;var gap:=0.;var motion:=0.
 for angle in [-30.,30.]:
  s.set_bone_pose_rotation(h,s.get_bone_rest(h).basis.get_rotation_quaternion()*Quaternion(Vector3.FORWARD,deg_to_rad(angle)));s.force_update_all_bone_transforms()
  var q=pos(ch,s);worst=maxf(worst,normdist(cp,q,ids));bodydrift=maxf(bodydrift,max_delta(bp,pos(body,s)));motion=maxf(motion,max_delta(cp,q));gap=maxf(gap,max_delta(seam_pos(body,s),seam_pos(ch,s)))
 print("RIGID PIPE errors ",worst," body drift ",bodydrift," seam gap ",gap," motion ",motion)
 check(worst<.000002 and motion>.10,"Hanging chime articulates as rigid assembly at ±30 degrees")
 check(bodydrift<.000001 and gap<.000001,"Independent swing does not deform body or split capped cord junction")
 a.free();b.free()
 new.take_over_path("res://assets/models/folk/ram.glb")
 var floor=StaticBody3D.new();var c=CollisionShape3D.new();var box=BoxShape3D.new();box.size=Vector3(100,1,100);c.shape=box;floor.add_child(c);root.add_child(floor)
 var pet=load("res://scripts/pet.gd");var p=pet.new();var q=pet.new()
 p.setup(Characters.named("Granny Ram"),"p1_");q.setup(Characters.named("Granny Ram"),"p2_");root.add_child(p);root.add_child(q)
 p.global_position=Vector3(-4,1.3,-4);q.global_position=Vector3(-4,1.3,4)
 for k in [p,q]:k.controlled=true;k.forced={"move":Vector3.ZERO}
 var pc=p.model.find_child("GrannyRam_HangingWindChime",true,false) as MeshInstance3D
 var qc=q.model.find_child("GrannyRam_HangingWindChime",true,false) as MeshInstance3D
 check(pc!=null and qc!=null and pc!=qc,"Two real player instances use separate chime nodes")
 pc.hide();check(not pc.visible and qc.visible,"Independent seat visibility");pc.show()
 for i in 60:await physics_frame
 check(p.is_on_floor() and q.is_on_floor(),"Both real Pet seats on floor")
 p.forced={"move":Vector3.RIGHT*.25}
 for i in 30:await physics_frame
 check(p.cur_anim=="walk" and q.cur_anim=="idle","Real walk/idle independent")
 var ps=rig(p.model);var ph=ps.find_bone("chime.hang");var swing:=0.
 for i in 32:
  await physics_frame
  swing=maxf(swing,ps.get_bone_pose_rotation(ph).angle_to(ps.get_bone_rest(ph).basis.get_rotation_quaternion()))
 check(swing>.02,"Original walk clip still drives articulated chime")
 p.forced={"move":Vector3.RIGHT,"sprint":true}
 for i in 35:await physics_frame
 check(p.cur_anim=="run" and q.cur_anim=="idle","Actual run isolated")
 p.forced={"move":Vector3.ZERO,"jump":true,"hold":true}
 for i in 12:await physics_frame
 check(not p.is_on_floor() and q.is_on_floor() and p.cur_anim=="air","Actual jump isolated")
 print("GRANNY CHIME ",good,"/",good+bad)
 quit(bad)
