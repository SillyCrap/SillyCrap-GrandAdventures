extends SceneTree
## Raw source, closed real tongue, restored floor, and actual two-seat Pet.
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
   if exclude_caps and mat.resource_name.begins_with("Larry - "):continue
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
 check(sa.get_bone_count()==32 and sb.get_bone_count()==32,"All 32 controls preserved")
 var tongue=b.find_child("LarryArticulatedTongue",true,false) as MeshInstance3D
 var body=b.find_child("Meshy_AI_Llama_Squad_Adventurer_20261214_texture",true,false) as MeshInstance3D
 check(tongue!=null and tongue.get_node_or_null(tongue.skeleton)==sb and body!=null,"Tongue and llama share original authored skeleton")
 if bad:quit(bad);return
 var f0=source_triangles(a,false);var f1=source_triangles(b,true)
 check(f0==f1 and f0.size()==23140,"All 23,140 original exterior triangle position/normal/UV/winding/material keys unchanged")
 var topo=counts(tongue)
 check(topo==[368,0,0],"322 original tongue faces and 46 cap triangles; no open or nonmanifold tongue edge")
 var bc=counts(body);check(bc[0]==22864 and bc[1]==534 and bc[2]==54,"Root oral floor restored; no new body boundary or nonmanifold edge")
 var rest_t=skins(tongue);var rest_b=skins(body);var jaw=sb.find_bone("jaw");var t1=sb.find_bone("tongue");var t2=sb.find_bone("tongue_2");var t3=sb.find_bone("tongue_3")
 check(jaw>=0 and t1>=0 and t2>=0 and t3>=0,"Original jaw and three tongue articulation controls")
 for deg in [-25.,25.]:
  sb.reset_bone_poses()
  for i in [t1,t2,t3]:sb.set_bone_pose_rotation(i,sb.get_bone_rest(i).basis.get_rotation_quaternion()*Quaternion(Vector3.RIGHT,deg_to_rad(deg/3.)))
  sb.force_update_all_bone_transforms()
  var ta=skins(tongue);var ba=skins(body);var movement=max_delta(rest_t,ta);var bod=max_delta(rest_b,ba)
  print("tongue pose ",deg," independent motion ",movement," body ",bod)
  check(movement>.012 and bod<.000001,"Actual tongue flex, no motion leaks to body "+str(deg))
  # Matching cap ring positions are exactly preserved since neither cap's root
  # uses the moving tongue chain. Both roots are checked against rest.
  var prox:=0;var proximal_error:=0.0
  for i in rest_t[1].size():
   if rest_t[1][i].z<.585:
    prox+=1;proximal_error=maxf(proximal_error,rest_t[1][i].distance_to(ta[1][i]))
  check(prox>=2 and proximal_error<.000002 and max_delta([rest_b[2]],[ba[2]])<.000001,"Proximal tongue root stays attached, covered distal floor fixed "+str(deg))
 # Move jaw and tongue together: actual corresponding rebuilt anchor points stay co-located.
 for deg in [-12.,12.]:
  sb.reset_bone_poses()
  for i in [jaw,t1,t2,t3]:
   sb.set_bone_pose_rotation(i,sb.get_bone_rest(i).basis.get_rotation_quaternion()*Quaternion(Vector3.RIGHT,deg_to_rad(deg/2.)))
  sb.force_update_all_bone_transforms()
  var troot:PackedVector3Array=skins(tongue)[1]
  var broot:PackedVector3Array=skins(body)[2]
  var seam_error:=0.0
  for i in troot.size():
   if rest_t[1][i].z>=.585:continue
   var pt=troot[i]
   var near:=INF
   for bt in broot:near=minf(near,pt.distance_to(bt))
   seam_error=maxf(seam_error,near)
  check(seam_error<.000002,"Actual proximal tongue root follows jaw, seam error "+str(seam_error))
 sb.reset_bone_poses();sb.force_update_all_bone_transforms()
 tongue.hide();check(not tongue.visible and body.visible,"Independent native mouth-floor and tongue visibility");tongue.show()
 a.free();b.free();fresh.take_over_path("res://assets/models/larry.glb")
 var floor=StaticBody3D.new();var c=CollisionShape3D.new();var box=BoxShape3D.new();box.size=Vector3(100,1,100);c.shape=box;floor.add_child(c);root.add_child(floor)
 var pet=load("res://scripts/pet.gd")
 var p=pet.new();p.setup(Characters.named("Larry"),"p1_");root.add_child(p)
 var q=pet.new();q.setup(Characters.named("Larry"),"p2_");root.add_child(q)
 p.global_position=Vector3(-4,1.3,-4);q.global_position=Vector3(-4,1.3,4)
 for h in [p,q]:h.controlled=true;h.forced={"move":Vector3.ZERO}
 check(p.model.find_child("LarryArticulatedTongue",true,false)!=null and q.model.find_child("LarryArticulatedTongue",true,false)!=null,"Two real separate player tongues")
 for i in 60:await physics_frame
 check(p.is_on_floor() and q.is_on_floor(),"Actual independent ground contact")
 p.forced={"move":Vector3.RIGHT*.25}
 for i in 30:await physics_frame
 check(p.cur_anim=="walk" and q.cur_anim=="idle","Walk and idle remain independent")
 p.forced={"move":Vector3.RIGHT,"sprint":true}
 for i in 35:await physics_frame
 check(p.cur_anim=="run" and q.cur_anim=="idle","Actual run and idle remain independent")
 p.face_pose.speaking("Honey please!")
 for i in 15:await physics_frame
 check(p.face_pose.active and not q.face_pose.active,"Speech modifier remains independent")
 p.forced={"move":Vector3.ZERO,"jump":true,"hold":true}
 for i in 12:await physics_frame
 check(not p.is_on_floor() and q.is_on_floor() and p.cur_anim=="air","Actual separate jump")
 p.queue_free();q.queue_free();floor.queue_free();await process_frame
 print("LARRY TONGUE ",good,"/",good+bad);quit(bad)
