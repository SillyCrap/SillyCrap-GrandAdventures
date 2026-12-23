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

func run()->void:
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--source="):src_path=arg.trim_prefix("--source=")
  if arg.begins_with("--candidate="):candidate_path=arg.trim_prefix("--candidate=")
  if arg.begins_with("--output="):shots=arg.trim_prefix("--output=")
 if src_path.is_empty() or candidate_path.is_empty() or shots.is_empty():push_error("Provide --source=, --candidate=, --output=");quit(1);return
 var a:=raw(src_path);var b:=raw(candidate_path)
 root.add_child(a);root.add_child(b);a.process_mode=Node.PROCESS_MODE_DISABLED;b.process_mode=Node.PROCESS_MODE_DISABLED
 var sa:=sk(a);var sb:=sk(b);var aa:Dictionary=data(a)[0];var bb:Dictionary=data(b)[0]
 var lookup:Dictionary={}
 for i in bb.v.size():lookup[key(bb.v[i],bb.uv[i])]=i
 var links:=PackedInt32Array()
 for i in aa.v.size():links.append(lookup[key(aa.v[i],aa.uv[i])])
 var out:=FileAccess.open(shots,FileAccess.WRITE)
 out.store_32(aa.v.size());out.store_32(aa.ix.size());out.store_buffer(aa.ix.to_byte_array());var tail_weight:=PackedFloat32Array();var rooted:=PackedFloat32Array()
 for i in aa.v.size():
  var tail:=0.;var root_w:=0.
  for k in aa.stride:
   var w:float=aa.w[i*aa.stride+k];var bind:int=aa.j[i*aa.stride+k];var bone:=sa.find_bone(aa.m.skin.get_bind_name(bind))
   if bone<0:bone=aa.m.skin.get_bind_bone(bind)
   var n:=str(sa.get_bone_name(bone))
   if n=="root":root_w+=w
   elif n in ["tail","tail.mid","tail.tip"]:tail+=w
  tail_weight.append(tail);rooted.append(root_w)
 out.store_buffer(tail_weight.to_byte_array());out.store_buffer(rooted.to_byte_array());out.store_buffer(aa.v.to_byte_array())
 var run_length:=anim(b).get_animation("run").length
 var step_count:=ceili(run_length*120.);out.store_32(step_count)
 var tip_b:=sb.find_bone("tail.tip");var bm:MeshInstance3D=bb.m;var tip_bind:=Transform3D.IDENTITY
 for j in bm.skin.get_bind_count():
  var bone:=sb.find_bone(bm.skin.get_bind_name(j))
  if bone<0:bone=bm.skin.get_bind_bone(j)
  if bone==tip_b:tip_bind=bm.skin.get_bind_pose(j)
 var tip_weights:=PackedFloat32Array()
 for i in aa.v.size():
  var j:=links[i];var w:=0.
  for k in bb.stride:
   var bind:int=bb.j[j*bb.stride+k];var bone:=sb.find_bone(bm.skin.get_bind_name(bind))
   if bone<0:bone=bm.skin.get_bind_bone(bind)
   if bone==tip_b:w+=bb.w[j*bb.stride+k]
  tip_weights.append(w)
 out.store_buffer(tip_weights.to_byte_array())
 for k in range(step_count+1):
  var f:=float(k)/step_count;sample(a,"run",f);sample(b,"run",f)
  var ap:=posed(aa,sa);var bp:=posed(bb,sb);var br:=PackedVector3Array();br.resize(ap.size())
  var tp:=PackedVector3Array();tp.resize(ap.size());var tip_global:=sb.get_bone_global_pose(tip_b);var tip_mat:=tip_global*tip_bind
  for i in ap.size():
   br[i]=bp[links[i]];tp[i]=tip_mat*bb.v[links[i]]
  out.store_buffer(ap.to_byte_array());out.store_buffer(br.to_byte_array());out.store_buffer(tp.to_byte_array())
  var local:=sb.get_bone_pose_rotation(tip_b);var g:=tip_global.basis.orthonormalized().get_rotation_quaternion()
  for v in [local.x,local.y,local.z,local.w,g.x,g.y,g.z,g.w,tip_global.origin.x,tip_global.origin.y,tip_global.origin.z]:out.store_float(v)
 out.close();print("Actual source and candidate exact run overlap data exported ",step_count+1," frames")
 quit(0)
