extends SceneTree
## Native adult Rat distal tail scope. No full-world or device claims.
var good:=0
var bad:=0
var src_path:=""
var candidate_path:=""
var shots:=""
func _initialize()->void:run.call_deferred()
func check(ok:bool,n:String)->void:
 if ok:good+=1;print("PASS ",n)
 else:bad+=1;printerr("FAIL ",n)
func raw(path:String)->Node3D:
 var doc:=GLTFDocument.new();var state:=GLTFState.new()
 if doc.append_from_file(path,state)!=OK:return null
 return doc.generate_scene(state)
func sk(actor)->Skeleton3D:
 return actor.find_children("*","Skeleton3D",true,false)[0]
func anim(actor)->AnimationPlayer:
 return actor.find_children("*","AnimationPlayer",true,false)[0]
func data(actor)->Array:
 var result:Array=[]
 for m:MeshInstance3D in actor.find_children("*","MeshInstance3D",true,false):
  for si in m.mesh.get_surface_count():
   var a=m.mesh.surface_get_arrays(si);var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV];var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS];var j:PackedInt32Array=a[Mesh.ARRAY_BONES]
   var delta:=PackedVector3Array();delta.resize(v.size())
   if m.mesh.get_blend_shape_count()>0:
    delta=m.mesh.surface_get_blend_shape_arrays(si)[0][Mesh.ARRAY_VERTEX]
   result.append({"m":m,"surface":si,"n":a[Mesh.ARRAY_NORMAL],"v":v,"uv":uv,"w":w,"j":j,"ix":a[Mesh.ARRAY_INDEX],"stride":int(w.size()/v.size()),"delta":delta})
 return result
func key(v:Vector3,uv:Vector2)->String:
 return str(v.snapped(Vector3.ONE*.000001))+"|"+str(uv.snapped(Vector2.ONE*.000001))
func triangles(parts:Array)->Dictionary:
 var result:Dictionary={}
 for d in parts:
  var ix:PackedInt32Array=d.ix
  for t in range(0,ix.size(),3):
   var kk:Array[String]=[]
   for j in 3:kk.append(key(d.v[ix[t+j]],d.uv[ix[t+j]]))
   var opts:Array[String]=[kk[0]+";"+kk[1]+";"+kk[2],kk[1]+";"+kk[2]+";"+kk[0],kk[2]+";"+kk[0]+";"+kk[1]];opts.sort()
   result[opts[0]]=result.get(opts[0],0)+1
 return result
func posed(d:Dictionary,rig:Skeleton3D)->PackedVector3Array:
 var m:MeshInstance3D=d.m;rig.force_update_all_bone_transforms()
 var amount:=m.get_blend_shape_value(0) if m.mesh.get_blend_shape_count()>0 else 0.
 var mat:Array[Transform3D]=[]
 for i in m.skin.get_bind_count():
  var b:=rig.find_bone(m.skin.get_bind_name(i))
  if b<0:b=m.skin.get_bind_bone(i)
  mat.append(rig.get_bone_global_pose(b)*m.skin.get_bind_pose(i))
 var result:=PackedVector3Array();result.resize(d.v.size())
 for i in d.v.size():
  var v:Vector3=d.v[i]+d.delta[i]*amount
  var q:=Vector3.ZERO
  for k in d.stride:
   var w:float=d.w[i*d.stride+k]
   if w>.000001:q+=(mat[d.j[i*d.stride+k]]*v)*w
  result[i]=q
 return result
func sample(a:Node3D,clip:String,frac:float)->void:
 var s:=sk(a);s.reset_bone_poses()
 var p:=anim(a);p.play(clip,0.);p.seek(p.get_animation(clip).length*frac,true);p.advance(0.);s.force_update_all_bone_transforms()
func edges(d:Dictionary)->Dictionary:
 var e:Dictionary={}
 for k in range(0,d.ix.size(),3):
  for i in 3:
   var a:int=d.ix[k+i];var b:int=d.ix[k+(i+1)%3];var key_:=Vector2i(mini(a,b),maxi(a,b))
   var l:float=d.v[a].distance_to(d.v[b])
   if l>.01064895:e[key_]=l
 return e
func strain(d:Dictionary,r:Skeleton3D,e:Dictionary)->Vector2:
 var p:=posed(d,r);var mx:=1.;var high:=0.
 for k:Vector2i in e:
  var ratio:float=p[k.x].distance_to(p[k.y])/e[k];mx=maxf(mx,ratio);high+=float(ratio>1.6)
 return Vector2(mx,high)
func apply_angle(r:Skeleton3D,n:String,axis:Vector3,angle:float)->void:
 var i:=r.find_bone(n);var old:=r.get_bone_pose_rotation(i)
 r.set_bone_pose_rotation(i,old*Quaternion(axis,angle));r.force_update_all_bone_transforms()
func geo_key(v:Vector3,n:Vector3)->String:
 return str(v.snapped(Vector3.ONE*.000001))+"|"+str(n.snapped(Vector3.ONE*.000001))
func geometry(parts:Array)->Dictionary:
 var result:Dictionary={}
 for d in parts:
  for i in range(0,d.ix.size(),3):
   var k:Array[String]=[]
   for j in 3:k.append(geo_key(d.v[d.ix[i+j]],d.n[d.ix[i+j]]))
   var opts:Array[String]=[k[0]+";"+k[1]+";"+k[2],k[1]+";"+k[2]+";"+k[0],k[2]+";"+k[0]+";"+k[1]];opts.sort()
   result[opts[0]]=result.get(opts[0],0)+1
 return result
func pose_error(a:Skeleton3D,b:Skeleton3D,skip_tip:=false)->float:
 var e:=0.
 for j in a.get_bone_count():
  if skip_tip and a.get_bone_name(j)=="tail.tip":continue
  var x:=a.get_bone_global_pose(j);var y:=b.get_bone_global_pose(j)
  e=maxf(e,maxf(x.origin.distance_to(y.origin),maxf(x.basis.x.distance_to(y.basis.x),maxf(x.basis.y.distance_to(y.basis.y),x.basis.z.distance_to(y.basis.z)))))
 return e
func run()->void:
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--source="):src_path=arg.trim_prefix("--source=")
  if arg.begins_with("--candidate="):candidate_path=arg.trim_prefix("--candidate=")
 var a:=raw(src_path);var b:=raw(candidate_path)
 check(a!=null and b!=null,"both actual source GLTF models load")
 if bad:quit(1);return
 root.add_child(a);root.add_child(b);a.process_mode=Node.PROCESS_MODE_DISABLED;b.process_mode=Node.PROCESS_MODE_DISABLED
 var sa:=sk(a);var sb:=sk(b);var ar:=data(a);var br:=data(b)
 check(sa.get_bone_count()==27 and sb.get_bone_count()==27,"all 27 original controls preserved")
 check(geometry(ar)==geometry(br) and triangles(ar)==triangles(br),"all original geometry, normals, winding and UV triangles unchanged")
 check(ar.size()==1 and br.size()==1,"same single authentic native body material")
 var aa:Dictionary=ar[0];var bb:Dictionary=br[0]
 check(aa.ix.size()==8477*3 and bb.ix.size()==aa.ix.size(),"all 8,477 triangles retained")
 var used:Dictionary={};var norm_err:=0.
 for i in bb.v.size():
  var total:=0.
  for k in bb.stride:
   var weight:float=bb.w[i*bb.stride+k];total+=weight
   if weight>.02:used[bb.j[i*bb.stride+k]]=true
  norm_err=maxf(norm_err,absf(total-1.))
 var mat:BaseMaterial3D=bb.m.get_active_material(bb.surface)
 check(mat.albedo_texture!=null and mat.normal_texture!=null and mat.roughness_texture!=null and used.size()==27 and norm_err<.003,"native visible albedo, normals, roughness and all weighted controls normalized")
 print("Raw native weighted ",bb.v.size()," textured ",bb.v.size()," used ",used.size()," max norm error ",norm_err," stride ",bb.stride)
 var pa=load("res://scripts/face_pose.gd").on_model(a,.35,"rat")
 var pb=load("res://scripts/face_pose.gd").on_model(b,.35,"rat")
 check(pa!=null and pb!=null and pa.jaw==pb.jaw and pa.jaw>=0 and pa.head==pb.head,"actual FacePose old head and jaw articulation preserved")
 var lookup:Dictionary={}
 for i in aa.v.size():lookup[key(aa.v[i],aa.uv[i])]=i
 var links:=PackedInt32Array();links.resize(bb.v.size())
 var missing:=0
 for i in bb.v.size():
  var k:=key(bb.v[i],bb.uv[i]);links[i]=lookup.get(k,-1)
  if links[i]<0:missing+=1
 check(missing==0,"all native vertex rows correspond by exact geometry/UV")
 var e0:=edges(aa);var e1:=edges(bb)
 var original_all:=0.;var candidate_all:=0.;var joint_err:=0.
 var names:=anim(a).get_animation_list();check(names==anim(b).get_animation_list() and names.size()==8,"all eight original authored clips retained")
 for clip:String in names:
  var high_a:=0.;var high_b:=0.;var max_a:=1.;var max_b:=1.
  for f:float in [0.,.125,.3,.53,.88,1.]:
   sample(a,clip,f);sample(b,clip,f)
   joint_err=maxf(joint_err,pose_error(sa,sb,clip in ["idle","crouch","run"]))
   var v0:=strain(aa,sa,e0);var v1:=strain(bb,sb,e1)
   if clip in ["act","fidget","run"]:print("FRAME ",clip," ",f," high ",v0.y," -> ",v1.y," max ",v0.x," -> ",v1.x)
   max_a=maxf(max_a,v0.x);max_b=maxf(max_b,v1.x);high_a+=v0.y;high_b+=v1.y
  original_all+=high_a;candidate_all+=high_b
  print("Actual authored clip ",clip," high ",high_a," -> ",high_b," max ",max_a," -> ",max_b)
 check(joint_err<.00002,"48 authored native poses preserve every original non-tail-tip transform")
 check(candidate_all<=original_all,"actual full authored motion severe-edge aggregate does not rise")
 print("Actual authored total ",original_all," -> ",candidate_all," original native transforms ",joint_err)
 var old_high:=0.;var new_high:=0.
 for n in ["hips","tail","tail.mid","tail.tip","thigh.L","thigh.R","jaw"]:
  var ha:=0.;var hb:=0.;var ma:=1.;var mb:=1.
  for axis in [Vector3.RIGHT,Vector3.UP,Vector3.FORWARD]:
   for angle in [-25.,25.]:
    sa.reset_bone_poses();sb.reset_bone_poses()
    apply_angle(sa,n,axis,deg_to_rad(angle));apply_angle(sb,n,axis,deg_to_rad(angle))
    var va:=strain(aa,sa,e0);var vb:=strain(bb,sb,e1)
    ha+=va.y;hb+=vb.y;ma=maxf(ma,va.x);mb=maxf(mb,vb.x)
  print("Signed actual local ",n," high ",ha," -> ",hb," max ",ma," -> ",mb)
  if n in ["hips","tail","tail.mid"]:check(hb<=ha and mb<=ma+.0001,"original signed "+n+" deformation not worsened")
  else:check(hb<=ha and mb<=ma+.0001,"original signed "+n+" deformation not worsened")
  if n in ["hips","tail","tail.mid"]:old_high+=ha;new_high+=hb
 print("Native signed tail hierarchy aggregate ",old_high," -> ",new_high)
 check(new_high<old_high*.25,"actual signed tail hierarchy severe edges reduced at least 75 percent")
 # Use native corresponding source vertex rows selected by exact rest position,
 # genuine distal tail and original root influence (no foot rows).
 var tail_ids:Array[int]=[]
 var orig_tip:=sa.find_bone("tail.tip");var new_tip:=sb.find_bone("tail.tip")
 for i in bb.v.size():
  var p:Vector3=bb.v[i]
  if p.x>-.25 or p.y>.09:continue
  var oldi:int=links[i];var root_share:=0.;var tip_share:=0.;var other:=0.
  # Native mesh weights reference skin binds; resolve actual native bone names.
  for k in aa.stride:
   var w:float=aa.w[oldi*aa.stride+k];var bind:int=aa.j[oldi*aa.stride+k];var bone:=sa.find_bone(aa.m.skin.get_bind_name(bind))
   if bone<0:bone=aa.m.skin.get_bind_bone(bind)
   var bname:String=sa.get_bone_name(bone)
   if bname=="root":root_share+=w
   elif bname in ["tail","tail.mid","tail.tip"]:tip_share+=w
   else:other+=w
  if root_share>.2 and tip_share>.1 and other<.005:tail_ids.append(i)
 check(tail_ids.size()>20,"authentic source distal tail root-pinned native vertices identified")
 sa.reset_bone_poses();sb.reset_bone_poses()
 var r0:=posed(aa,sa);var r1:=posed(bb,sb);var old_err:=0.;var new_err:=0.
 # Whole tail rotation should carry distal geometry rigidly through the tail chain.
 for angle in [-25.,25.]:
  sa.reset_bone_poses();sb.reset_bone_poses();apply_angle(sa,"tail",Vector3.RIGHT,deg_to_rad(angle));apply_angle(sb,"tail",Vector3.RIGHT,deg_to_rad(angle))
  var t:=sb.find_bone("tail");var transform:=sb.get_bone_global_pose(t)*sb.get_bone_global_rest(t).affine_inverse()
  var va:=posed(aa,sa);var vb:=posed(bb,sb)
  for k in tail_ids:
   old_err+=va[links[k]].distance_to(transform*r0[links[k]])
   new_err+=vb[k].distance_to(transform*r1[k])
 print("Actual source distal pinned error ",old_err," -> ",new_err," native tail rows ",tail_ids.size())
 check(new_err<old_err*.1,"native distal tail follows true tail chain, not pinned to actor root")
 var floor_a:=0.;var floor_b:=0.
 for clip in names:
  var low_a:=0.;var low_b:=0.;var rel_a:=0.;var rel_b:=0.
  for f in [0.,.125,.3,.53,.88,1.]:
   sample(a,clip,f);sample(b,clip,f);var xa:=posed(aa,sa);var xb:=posed(bb,sb)
   var foot_floor:=INF
   for i in bb.v.size():
    var p:Vector3=bb.v[i]
    if p.y<.065 and absf(p.x)<.25 and p.z>.0:foot_floor=minf(foot_floor,xb[i].y)
   for k in tail_ids:
    low_a=minf(low_a,xa[links[k]].y);low_b=minf(low_b,xb[k].y)
    rel_a=minf(rel_a,xa[links[k]].y-foot_floor);rel_b=minf(rel_b,xb[k].y-foot_floor)
  print("Authored tail ground ",clip," absolute ",low_a," -> ",low_b," relative foot ",rel_a," -> ",rel_b)
  floor_a=minf(floor_a,rel_a);floor_b=minf(floor_b,rel_b)
 print("Authored lowest tail vs paw ",floor_a," -> ",floor_b)
 sample(a,"idle",0.);sample(b,"idle",0.);pa.speech_age=10.;pb.speech_age=10.;pa.speaking("Work, work, work!");pb.speaking("Work, work, work!")
 var max_mouth:=0.;var mouth_error:=0.
 for i in 40:
  pa._process_modification_with_delta(1./60.);pb._process_modification_with_delta(1./60.)
  max_mouth=maxf(max_mouth,pa.mouth_amount);mouth_error=maxf(mouth_error,absf(pa.mouth_amount-pb.mouth_amount));sa.force_update_all_bone_transforms();sb.force_update_all_bone_transforms();mouth_error=maxf(mouth_error,pose_error(sa,sb,true))
 check(max_mouth>.12 and mouth_error<.00002,"actual native speaking action preserves original mouth, head and jaw transforms")
 print("Native mouth peak ",max_mouth," exact speech error ",mouth_error)
 print("ADULT_RAT_TAIL_NATIVE ",good," passed, ",bad," failed")
 quit(1 if bad else 0)
