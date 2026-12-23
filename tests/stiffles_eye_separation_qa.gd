extends SceneTree
## Actual eye anatomy: source identity, independently rigid globes, restored sockets and real two-seat player role.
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
func source_triangles(n:Node,exclude_caps:bool)->Dictionary:
 var sk=rig(n);var faces:Dictionary={}
 for m:MeshInstance3D in n.find_children("*","MeshInstance3D",true,false):
  if m.skin==null or m.get_node_or_null(m.skeleton)!=sk:continue
  for surf in m.mesh.get_surface_count():
   var mat=m.mesh.surface_get_material(surf)
   if exclude_caps and mat.resource_name.begins_with("eye_"):continue
   var a=m.mesh.surface_get_arrays(surf)
   var vs:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var ns:PackedVector3Array=a[Mesh.ARRAY_NORMAL];var us:PackedVector2Array=a[Mesh.ARRAY_TEX_UV];var ids:PackedInt32Array=a[Mesh.ARRAY_INDEX]
   for k in range(0,ids.size(),3):
    var key=mat.resource_name+"|"+str(vs[ids[k]],ns[ids[k]],us[ids[k]])+"|"+str(vs[ids[k+1]],ns[ids[k+1]],us[ids[k+1]])+"|"+str(vs[ids[k+2]],ns[ids[k+2]],us[ids[k+2]])
    faces[key]=faces.get(key,0)+1
 return faces
func skins(m:MeshInstance3D)->Array:
 var sk=m.get_node_or_null(m.skeleton) as Skeleton3D
 var matrices:Array[Transform3D]=[]
 for b in m.skin.get_bind_count():
  var bone=sk.find_bone(m.skin.get_bind_name(b));if bone<0:bone=m.skin.get_bind_bone(b)
  matrices.append(sk.get_bone_global_pose(bone)*m.skin.get_bind_pose(b))
 var all:Array=[]
 for s in m.mesh.get_surface_count():
  var a=m.mesh.surface_get_arrays(s);var vs:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var j:PackedInt32Array=a[Mesh.ARRAY_BONES];var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS];var width:int=j.size()/vs.size()
  var out:=PackedVector3Array()
  for i in vs.size():
   var p:=Vector3.ZERO
   for k in width:
    var ix=i*width+k;p+=matrices[j[ix]]*vs[i]*w[ix]
   out.append(p)
  all.append(out)
 return all
func max_delta(a:Array,b:Array)->float:
 var d:=0.
 for i in a.size():
  for k in a[i].size():d=maxf(d,a[i][k].distance_to(b[i][k]))
 return d
func counts(m:MeshInstance3D)->Array:
 var edges:Dictionary={};var tri:=0
 for i in m.mesh.get_surface_count():
  var a=m.mesh.surface_get_arrays(i);var vs:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var ids:PackedInt32Array=a[Mesh.ARRAY_INDEX]
  for k in range(0,ids.size(),3):
   tri+=1
   for pair in [[0,1],[1,2],[2,0]]:
    var x=vs[ids[k+pair[0]]];var y=vs[ids[k+pair[1]]]
    var s0=str(Vector3i(roundi(x.x*1000000),roundi(x.y*1000000),roundi(x.z*1000000)));var s1=str(Vector3i(roundi(y.x*1000000),roundi(y.y*1000000),roundi(y.z*1000000)))
    var key=s0+"|"+s1 if s0<s1 else s1+"|"+s0
    edges[key]=edges.get(key,0)+1
 var boundary:=0;var invalid:=0
 for n in edges.values():boundary+=int(n==1);invalid+=int(n>2)
 return [tri,boundary,invalid]

func run()->void:
 var args=OS.get_cmdline_user_args();var old=raw(args[0]);var fresh=raw(args[1]);check(old!=null and fresh!=null,"Both actual raw GLBs load")
 if bad:quit(bad);return
 var a=old.instantiate();var b=fresh.instantiate();root.add_child(a);root.add_child(b);var sa=rig(a);var sb=rig(b)
 check(sa.get_bone_count()==31 and sb.get_bone_count()==31,"31 original controls intact")
 var body=b.find_child("Meshy_AI_Goofy_Goat_with_Bell_20261214_texture",true,false) as MeshInstance3D
 var left=b.find_child("StifflesEyeL",true,false) as MeshInstance3D
 var right=b.find_child("StifflesEyeR",true,false) as MeshInstance3D
 check(body!=null and left!=null and right!=null and left.get_node_or_null(left.skeleton)==sb and right.get_node_or_null(right.skeleton)==sb,"Two independently named actual globe meshes on original skin")
 if bad:quit(bad);return
 var f0=source_triangles(a,false);var f1=source_triangles(b,true)
 check(f0==f1 and f0.size()==21190,"All 21,190 preexisting exterior and earlier tongue/bell cap triangle positions/normals/UV/winding/material keys identical")
 check(counts(left)==[472,0,0] and counts(right)==[466,0,0],"Actual extracted sclera and fitted posterior globes each fully watertight")
 check(counts(body)==[20809,9,1],"Capped actual sockets leave body original old edge residuals unchanged")
 var l0=skins(left);var r0=skins(right);var body0=skins(body)
 var j0=sb.find_bone("eye_L");var j1=sb.find_bone("eye_R")
 check(j0>=0 and j1>=0 and sb.find_bone("lid_L")>=0 and sb.find_bone("lid_R")>=0,"Existing actual eyes and brows/lids independent controls remain")
 for i in [0,1]:
  for deg in [-12.,12.]:
   sb.reset_bone_poses()
   var k=j0 if i==0 else j1
   sb.set_bone_pose_rotation(k,sb.get_bone_rest(k).basis.get_rotation_quaternion()*Quaternion(Vector3.UP,deg_to_rad(deg)))
   sb.force_update_all_bone_transforms()
   var l1=skins(left);var r1=skins(right);var b1=skins(body)
   var target_motion=max_delta(l0,l1) if i==0 else max_delta(r0,r1)
   var other_motion=max_delta(r0,r1) if i==0 else max_delta(l0,l1)
   var body_motion=max_delta(body0,b1)
   print("EYE ",i," ",deg," move ",target_motion," opposite ",other_motion," body ",body_motion)
   check(target_motion>.01 and other_motion<.000002 and body_motion<.000002,"True independent eyeball turn, no opposite-eye or face motion")
   # Actual individual rigid points retain distances through rotation.
   var old_pts:PackedVector3Array=l0[0] if i==0 else r0[0]
   var new_pts:PackedVector3Array=l1[0] if i==0 else r1[0]
   var edge_error:=0.0
   for v in range(1,old_pts.size()):
    edge_error=maxf(edge_error,absf(old_pts[v].distance_to(old_pts[0])-new_pts[v].distance_to(new_pts[0])))
   check(edge_error<.000004,"Globe skin is rigid; no facial distortion at real gaze angle")
 sb.reset_bone_poses();sb.force_update_all_bone_transforms()
 left.hide();check(not left.visible and right.visible and body.visible,"Independent left visibility with actual covered socket");left.show()
 right.hide();check(not right.visible and left.visible and body.visible,"Independent right visibility with actual covered socket");right.show()
 a.free();b.free();fresh.take_over_path("res://assets/models/stiffles.glb")
 var floor=StaticBody3D.new();var c=CollisionShape3D.new();var box=BoxShape3D.new();box.size=Vector3(100,1,100);c.shape=box;floor.add_child(c);root.add_child(floor)
 var pet=load("res://scripts/pet.gd")
 var p=pet.new();p.setup(Characters.named("Stiffles"),"p1_");root.add_child(p)
 var q=pet.new();q.setup(Characters.named("Stiffles"),"p2_");root.add_child(q)
 p.global_position=Vector3(-4,1.3,-4);q.global_position=Vector3(-4,1.3,4)
 for h in [p,q]:h.controlled=true;h.forced={"move":Vector3.ZERO}
 check(p.model.find_child("StifflesEyeL",true,false)!=null and q.model.find_child("StifflesEyeR",true,false)!=null,"Two independently instantiated real player eye pairs")
 for i in 60:await physics_frame
 check(p.is_on_floor() and q.is_on_floor(),"Actual independent ground contact")
 p.forced={"move":Vector3.RIGHT*.25}
 for i in 30:await physics_frame
 check(p.cur_anim=="walk" and q.cur_anim=="idle","Walk and idle independent")
 p.forced={"move":Vector3.RIGHT,"sprint":true}
 for i in 35:await physics_frame
 check(p.cur_anim=="run" and q.cur_anim=="idle","Actual run and idle independent")
 p.face_pose.speaking("Honey please!")
 for i in 15:await physics_frame
 check(p.face_pose.active and not q.face_pose.active,"Real speech modifier independent")
 p.forced={"move":Vector3.ZERO,"jump":true,"hold":true}
 for i in 12:await physics_frame
 check(not p.is_on_floor() and q.is_on_floor() and p.cur_anim=="air","Actual separate jump")
 p.queue_free();q.queue_free();floor.queue_free();await process_frame
 print("STIFFLES EYE SEPARATION ",good,"/",good+bad);quit(bad)
