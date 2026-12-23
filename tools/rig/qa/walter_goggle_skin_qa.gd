extends SceneTree
func _initialize():run.call_deferred()
var count=0
func check(v:bool,label:String):
 if not v:push_error(label);quit(1);return
 count+=1;print("PASS ",label)
func load_model(p:String)->Array:
 var d=GLTFDocument.new();var s=GLTFState.new();if d.append_from_file(p,s)!=OK:return []
 var a=d.generate_scene(s);root.add_child(a)
 var sk:Skeleton3D=a.find_children("*","Skeleton3D",true,false)[0]
 var mi:MeshInstance3D=a.find_children("*","MeshInstance3D",true,false)[0]
 return [sk,mi,a]
func deform(a:Array)->PackedVector3Array:
 var sk:Skeleton3D=a[0];var mi:MeshInstance3D=a[1];var arr=mi.mesh.surface_get_arrays(0)
 var p:PackedVector3Array=arr[Mesh.ARRAY_VERTEX];var j:PackedInt32Array=arr[Mesh.ARRAY_BONES];var w:PackedFloat32Array=arr[Mesh.ARRAY_WEIGHTS]
 var q=PackedVector3Array();q.resize(p.size())
 for i in p.size():
  for k in 4:
   if w[i*4+k]<1e-7:continue
   var bi=j[i*4+k];var nm=mi.skin.get_bind_name(bi);var b=sk.find_bone(nm) if nm!=&"" else mi.skin.get_bind_bone(bi)
   q[i]+=sk.get_bone_global_pose(b)*(mi.skin.get_bind_pose(bi)*p[i])*w[i*4+k]
 return q
func pose(a:Array,which:String,angle:float):
 var sk:Skeleton3D=a[0]
 sk.reset_bone_poses()
 var b=sk.find_bone(which);sk.set_bone_pose_rotation(b,sk.get_bone_rest(b).basis.get_rotation_quaternion()*Quaternion(Vector3.RIGHT,angle))
 sk.force_update_all_bone_transforms()
func run():
 var a=load_model(OS.get_environment("SOURCE"));var b=load_model(OS.get_environment("CANDIDATE"))
 check(a.size()==3 and b.size()==3,"real raw GLB imports")
 var sm:MeshInstance3D=a[1];var cm:MeshInstance3D=b[1];var sa=sm.mesh.surface_get_arrays(0);var ca=cm.mesh.surface_get_arrays(0)
 check(a[0].get_bone_count()==24 and b[0].get_bone_count()==24,"24 original bone controls retained")
 for k in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_INDEX]:
  check(sa[k]==ca[k],"original geometry/UV array exact "+str(k))
 var sr=deform(a);var cr=deform(b);var restmax=0.
 for i in sr.size():restmax=maxf(restmax,sr[i].distance_to(cr[i]))
 print("REST DELTA ",restmax);check(restmax<.00005,"assembled source rest matches candidate")
 var eye=[];var goggles=[];var mouth=[]
 var pp:PackedVector3Array=sa[Mesh.ARRAY_VERTEX]
 for i in pp.size():
  var p=pp[i]
  if p.y>.752 and p.y<.86 and p.z>.18 and abs(p.x)<.145:eye.append(i)
  if p.y>.865 and p.z>.10:goggles.append(i)
  if p.y<.7396 and p.z>.18 and abs(p.x)<.12:mouth.append(i)
 var worsts=0.;var worstc=0.
 var idx:PackedInt32Array=sa[Mesh.ARRAY_INDEX]
 var edges={}
 for i in range(0,idx.size(),3):
  for q in [[idx[i],idx[i+1]],[idx[i+1],idx[i+2]],[idx[i+2],idx[i]]]:
   edges[Vector2i(mini(q[0],q[1]),maxi(q[0],q[1]))]=true
 for bone in ["head","chest","upperarm.L","upperarm.R"]:
  for ang in [-.6,.6,-1.1,1.1]:
   pose(a,bone,ang);pose(b,bone,ang);var s=deform(a);var c=deform(b)
   var sc=0;var cc=0;var added=0;var corrected=0;var m1=1.;var m2=1.
   for e:Vector2i in edges:
    var len=sr[e.x].distance_to(sr[e.y]);if len<.001:continue
    var s1=s[e.x].distance_to(s[e.y])/len
    var s2=c[e.x].distance_to(c[e.y])/cr[e.x].distance_to(cr[e.y])
    if abs(s1-s2)<.001:continue
    m1=maxf(m1,s1);m2=maxf(m2,s2)
    if s1>1.6:sc+=1
    if s2>1.6:cc+=1
    if s2>1.6 and s1<=1.6:added+=1
    if s1>1.6 and s2<=1.6:corrected+=1
   print("LOCAL EDGE ",bone," ",ang," severe ",sc,"->",cc," added ",added," corrected ",corrected," max ",m1,"->",m2)
   check(added==0,"no newly severe edges")

 for bone in ["upperarm.L","upperarm.R"]:
  for ang in [-1.1,1.1]:
   pose(a,bone,ang);pose(b,bone,ang);var s=deform(a);var c=deform(b)
   var es=0.;var ec=0.;var gs=0.;var gc=0.;var md=0.
   for i in eye:es=maxf(es,s[i].distance_to(sr[i]));ec=maxf(ec,c[i].distance_to(cr[i]))
   for i in goggles:gs=maxf(gs,s[i].distance_to(sr[i]));gc=maxf(gc,c[i].distance_to(cr[i]))
   for i in mouth:md=maxf(md,s[i].distance_to(c[i]))
   print(bone," ",ang," eye ",es,"->",ec," goggles ",gs,"->",gc," mouth comparison ",md)
   check(ec<=es+.000001 and gc<.00001 and md<.000001,"flipper isolation for face/helmet, mouth exact")
 print("SCOPED ",count)
 quit()
