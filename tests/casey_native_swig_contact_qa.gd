extends SceneTree
var good:=0
var bad:=0
func check(ok:bool,msg:String):
 if ok:good+=1;print("PASS "+msg)
 else:bad+=1;push_error(msg)
func _initialize():run.call_deferred()
func raw(p:String)->Node3D:
 var d=GLTFDocument.new();var s=GLTFState.new()
 if d.append_from_file(p,s)!=OK:return null
 return d.generate_scene(s)
func body(node:Node3D)->MeshInstance3D:
 for m:MeshInstance3D in node.find_children("*","MeshInstance3D",true,false):
  if m.skin!=null and m.mesh.get_surface_count()==4:return m
 return null
func matrix_skin(m:MeshInstance3D,s:Skeleton3D,i:int=0)->PackedVector3Array:
 var a=m.mesh.surface_get_arrays(i);var p=a[Mesh.ARRAY_VERTEX] as PackedVector3Array;var j=a[Mesh.ARRAY_BONES] as PackedInt32Array;var w=a[Mesh.ARRAY_WEIGHTS] as PackedFloat32Array
 var out:=PackedVector3Array();out.resize(p.size());var ts:Array[Transform3D]=[]
 for b in m.skin.get_bind_count():
  var bi=s.find_bone(m.skin.get_bind_name(b))
  if bi<0:bi=m.skin.get_bind_bone(b)
  ts.append(s.get_bone_global_pose(bi)*m.skin.get_bind_pose(b))
 var stride:=int(j.size()/p.size())
 for q in p.size():
  var v:=Vector3.ZERO
  for k in stride:
   var weight=w[q*stride+k]
   if weight>0.:v+=(ts[j[q*stride+k]]*p[q])*weight
  out[q]=v
 return out
func make_edges(m:MeshInstance3D)->Array:
 var a=m.mesh.surface_get_arrays(0);var p=a[Mesh.ARRAY_VERTEX] as PackedVector3Array;var f=a[Mesh.ARRAY_INDEX] as PackedInt32Array
 var seen:Dictionary={};var e:Array=[]
 for i in range(0,f.size(),3):
  for k in 3:
   var u=mini(f[i+k],f[i+(k+1)%3]);var v=maxi(f[i+k],f[i+(k+1)%3]);var key=Vector2i(u,v)
   if seen.has(key):continue
   seen[key]=true;var l=p[u].distance_to(p[v])
   if l>.008:e.append([u,v,l])
 return e
func metric(p:PackedVector3Array,e:Array)->Vector3:
 var peak:=0.;var severe:=0;var physical:=0
 for k in e:
  var l=p[k[0]].distance_to(p[k[1]]);var r=l/k[2]
  if r>1.6:severe+=1
  if r>1.6 and l-k[2]>.01:physical+=1
  peak=maxf(peak,r)
 return Vector3(peak,severe,physical)

# Actual source cap center approximated by four original planar top vertices;
# lip is the measured original upper incisor surface point plus 5 mm forward.
const CAP:=Vector3(-.128027,.751469,-.144545)
const TOOTH_VERTS: Array[Vector3]=[Vector3(-.03859852254,.62079602480,.57113778591),Vector3(-.05863713846,.61657583714,.56940788031),Vector3(-.04236678407,.60238683224,.56536948681)]
const CAP_NORMAL:=Vector3(.13829249,.9864932,.08778587)
func tri_aabb(a:Vector3,b:Vector3,c:Vector3)->AABB:
 var lo=a.min(b).min(c);var hi=a.max(b).max(c);return AABB(lo,hi-lo).grow(.00002)
func hit_tri(a:Vector3,b:Vector3,c:Vector3,d:Vector3,e:Vector3,f:Vector3)->bool:
 return Geometry3D.segment_intersects_triangle(a,b,d,e,f)!=null or Geometry3D.segment_intersects_triangle(b,c,d,e,f)!=null or Geometry3D.segment_intersects_triangle(c,a,d,e,f)!=null or Geometry3D.segment_intersects_triangle(d,e,a,b,c)!=null or Geometry3D.segment_intersects_triangle(e,f,a,b,c)!=null or Geometry3D.segment_intersects_triangle(f,d,a,b,c)!=null
func intersects(a:PackedVector3Array,fa:Array,b:PackedVector3Array,fb:Array)->int:
 var box_a:Array[AABB]=[];var box_b:Array[AABB]=[]
 for f in fa:box_a.append(tri_aabb(a[f[0]],a[f[1]],a[f[2]]))
 for f in fb:box_b.append(tri_aabb(b[f[0]],b[f[1]],b[f[2]]))
 var result:=0
 for i in fa.size():
  for j in fb.size():
   if not box_a[i].intersects(box_b[j]):continue
   var u=fa[i];var v=fb[j]
   if hit_tri(a[u[0]],a[u[1]],a[u[2]],b[v[0]],b[v[1]],b[v[2]]):result+=1
 return result
func faces(mesh:MeshInstance3D,head_only:bool=false,body_only:bool=false)->Array:
 var ar=mesh.mesh.surface_get_arrays(0);var v=ar[Mesh.ARRAY_VERTEX] as PackedVector3Array;var idx=ar[Mesh.ARRAY_INDEX] as PackedInt32Array;var out:Array=[]
 for i in range(0,idx.size(),3):
  var f=[idx[i],idx[i+1],idx[i+2]]
  if head_only and not (v[f[0]].y>.52 and v[f[1]].y>.52 and v[f[2]].y>.52 and v[f[0]].z>.22 and v[f[1]].z>.22 and v[f[2]].z>.22):continue
  if body_only and maxf(v[f[0]].y,maxf(v[f[1]].y,v[f[2]].y))>.727:continue
  out.append(f)
 return out
func run():
 var d:Dictionary={}
 for c:Dictionary in Characters.ALL:
  if c.model=="casey":d=c;break
 var p=load("res://scripts/pet.gd").new();p.setup(d,"p1_");p.process_mode=Node.PROCESS_MODE_DISABLED;root.add_child(p);await process_frame
 var m=p._casey_overdrive;var sk=m.get_skeleton();var anim=p.anim
 var model=raw(OS.get_cmdline_user_args()[0]);var hat=model.find_child("CaseyDetachedHat",true,false) as MeshInstance3D;var jug=model.find_child("CaseySaddleJug",true,false) as MeshInstance3D;var coat=body(model)
 var fh=faces(hat);var fj=faces(jug);var noncap=faces(jug,false,true);var fc=faces(coat,true)
 var native=sk.find_bone("casey_saddle_bottle");var head=sk.find_bone("head");var cap_local=sk.get_bone_global_rest(native).affine_inverse()*CAP;var cap_normal_local=sk.get_bone_global_rest(native).basis.inverse()*CAP_NORMAL
 var vv=coat.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array;var ids:Array[int]=[]
 for x in TOOTH_VERTS:
  var i_best=-1;var nearest=INF
  for i in vv.size():
   var dist=vv[i].distance_squared_to(x)
   if dist<nearest:i_best=i;nearest=dist
  assert(nearest<.0000000001);ids.append(i_best)
 var j=load("res://scripts/props/booze.gd").new().build(p);j.scripted=true;j.keep_after_drink=true;j.saddle_mount=true;j.native_saddle_shell=true
 p.add_child(j);j.process_mode=Node.PROCESS_MODE_DISABLED;m.attached_bottle=j;m.bottle_anchor=Booze.TIE;j.bottle.visible=true
 anim.play("act");var duration=anim.get_animation("act").length;j.flip()
 var alignment_min:=1.;var drinks:=0;var n:=0;var rm:=0.;var rp:=0.;var rb:=0.;var hat_count:=0;var face_count:=0;var max_tie:=0.;var rows:Array=[];var max_step:=0.;var last_cap=Vector3.ZERO;var edge_cap:=Vector3.ZERO
 for k in 228:
  sk.reset_bone_poses();anim.seek(fposmod(k/60.,duration),true);anim.advance(0.);sk.force_update_all_bone_transforms()
  j._process(1./60.);m._process_modification_with_delta(1./60.)
  if is_instance_valid(j.tug) and j.tug.active:
   j.tug._process_modification_with_delta(1./60.);sk.force_update_all_bone_transforms();j._after_head_pose()
  sk.force_update_all_bone_transforms()
  var cap=sk.global_transform*sk.get_bone_global_pose(native)*cap_local
  if k>0 and not j.trick.is_empty():max_step=maxf(max_step,cap.distance_to(last_cap))
  last_cap=cap
  if j.trick.is_empty():continue
  var cp=matrix_skin(coat,sk)
  var normal=(cp[ids[1]]-cp[ids[0]]).cross(cp[ids[2]]-cp[ids[0]]).normalized()
  var target=sk.global_transform*((cp[ids[0]]+cp[ids[1]]+cp[ids[2]])/3.0+normal*.005)
  var world_normal=(sk.global_basis.inverse().transposed()*normal).normalized()
  var actual_capnormal=(sk.global_basis*sk.get_bone_global_pose(native).basis*cap_normal_local).normalized()
  var alignment=-actual_capnormal.dot(world_normal)
  var proxy=j.bottle.global_transform*Booze.RIM
  var mouth=j.mouth()
  var err=cap.distance_to(target);var px=proxy.distance_to(target);var old=mouth.distance_to(target)
  var tie=(sk.global_transform*sk.get_bone_global_pose(native).origin).distance_to(j.bottle.global_transform*Booze.TIE)
  var hp=matrix_skin(hat,sk);var jp=matrix_skin(jug,sk)
  var ih=intersects(jp,fj,hp,fh);var ic=intersects(jp,noncap,cp,fc)
  n+=1;hat_count+=ih;face_count+=ic;max_tie=maxf(max_tie,tie)
  if j.trick=="drink":rm=maxf(rm,err);rp=maxf(rp,px);rb=maxf(rb,old);drinks+=1;alignment_min=minf(alignment_min,alignment)
  print("SWIG ",j.trick," ",k," cap-target ",err," proxy-target ",px," marker-target ",old," normal-dot ",alignment," hat-pairs ",ih," noncap-head-pairs ",ic," tie ",tie)
  rows.append({"phase":j.trick,"frame":k,"cap_target":err,"surface_alignment":alignment,"proxy_target":px,"marker_target":old,"hat_pairs":ih,"noncap_head_pairs":ic,"tie":tie})
 print("SWIG SUMMARY ",n," cap max ",rm," proxy max ",rp," marker max ",rb," hat triangle pairs ",hat_count," noncap head pairs ",face_count," tie ",max_tie," cap frame max step ",max_step," drink samples ",drinks," cap-plane alignment min ",alignment_min)
 var out=FileAccess.open("res://swig_contact_results.json",FileAccess.WRITE);out.store_string(JSON.stringify(rows,"	"));out.close()
 if OS.get_cmdline_user_args().size()>1 and OS.get_cmdline_user_args()[1]=="candidate":
  check(n>=190 and drinks>=95,"every actual 60Hz flip/drink/drop phase sampled")
  check(rm<.00012 and rb<.00012,"actual native skin tooth-center/cap contact within 0.12mm import quantization")
  check(alignment_min>.998,"actual source cap plane faces animated true tooth normal")
  check(hat_count==0 and face_count==0,"zero actual source hat and noncap/head triangle intersections")
  check(max_tie<.00001,"actual original source tie stays attached")
  print("CASEY ACTUAL SWIG CONTACT ",good,"/",good+bad)
 model.free();p.free();quit(1 if bad else 0)
