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

func subset(d:Dictionary,rig:Skeleton3D,ids:Array[int])->PackedVector3Array:
 var m:MeshInstance3D=d.m;rig.force_update_all_bone_transforms()
 var mat:Array[Transform3D]=[]
 for i in m.skin.get_bind_count():
  var b:=rig.find_bone(m.skin.get_bind_name(i))
  if b<0:b=m.skin.get_bind_bone(i)
  mat.append(rig.get_bone_global_pose(b)*m.skin.get_bind_pose(i))
 var result:=PackedVector3Array()
 for i in ids:
  var v:Vector3=d.v[i];var z:=Vector3.ZERO
  for k in d.stride:
   var w:float=d.w[i*d.stride+k]
   if w>.000001:z+=(mat[d.j[i*d.stride+k]]*v)*w
  result.append(z)
 return result
func lowest(p:PackedVector3Array)->float:
 var y:=INF
 for v in p:y=minf(y,v.y)
 return y
func run()->void:
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--source="):src_path=arg.trim_prefix("--source=")
  if arg.begins_with("--candidate="):candidate_path=arg.trim_prefix("--candidate=")
  if arg.begins_with("--output="):shots=arg.trim_prefix("--output=")
 if src_path.is_empty() or candidate_path.is_empty():push_error("Provide --source= and --candidate= raw GLB files");quit(1);return
 var a:=raw(src_path);var b:=raw(candidate_path)
 root.add_child(a);root.add_child(b);a.process_mode=Node.PROCESS_MODE_DISABLED;b.process_mode=Node.PROCESS_MODE_DISABLED
 var sa:=sk(a);var sb:=sk(b);var aa:Dictionary=data(a)[0];var bb:Dictionary=data(b)[0]
 var oldmap:Dictionary={}
 for i in aa.v.size():oldmap[key(aa.v[i],aa.uv[i])]=i
 var tail_a:Array[int]=[];var tail_b:Array[int]=[];var feet:Array[int]=[]
 for i in bb.v.size():
  var v:Vector3=bb.v[i]
  if v.y<.065 and absf(v.x)<.25 and v.z>.0:feet.append(i)
  if v.x>-.25 or v.y>.09:continue
  var oldi:int=oldmap[key(v,bb.uv[i])];var root_share:=0.;var tail_share:=0.;var other:=0.
  for k in aa.stride:
   var w:float=aa.w[oldi*aa.stride+k];var bind:int=aa.j[oldi*aa.stride+k];var bone:=sa.find_bone(aa.m.skin.get_bind_name(bind))
   if bone<0:bone=aa.m.skin.get_bind_bone(bind)
   var n:=str(sa.get_bone_name(bone))
   if n=="root":root_share+=w
   elif n in ["tail","tail.mid","tail.tip"]:tail_share+=w
   else:other+=w
  if root_share>.2 and tail_share>.1 and other<.005:tail_a.append(oldi);tail_b.append(i)
 var tip:=sb.find_bone("tail.tip");print("native affected ",tail_b.size()," paw rows ",feet.size())
 var results:Dictionary={}
 for clip in ["idle","crouch","run"]:
  var length:=anim(b).get_animation(clip).length
  var frames:=ceili(length*60.)
  var times:Array[float]=[];var rotations:Array=[];var max_shift:=0.;var old_worst:=0.;var new_worst:=0.;var corrected_worst:=0.;var old_rel:=0.;var corrected_rel:=0.;var regressed:=0
  for frame in range(frames+1):
   var f:=float(frame)/float(frames);sample(a,clip,f);sample(b,clip,f)
   var old_tail:=subset(aa,sa,tail_a);var new_tail:=subset(bb,sb,tail_b);var floor_y:=lowest(subset(bb,sb,feet))
   var old_y:=lowest(old_tail);var new_y:=lowest(new_tail)
   var base:=sb.get_bone_pose_rotation(tip);var centre:=Vector3.ZERO
   for p in new_tail:centre+=p
   centre/=new_tail.size()
   var direction:=centre-sb.get_bone_global_pose(tip).origin
   var axis:=direction.cross(Vector3.UP).normalized();var local:Vector3=sb.get_bone_global_pose(tip).basis.orthonormalized().inverse()*axis
   # Preserve old authored floor bound first; raise toward current paw plane when
   # a small anatomically valid distal bend suffices. No adjustment to air clip.
   var target:=maxf(old_y, floor_y-.004)
   var best:=base;var best_y:=new_y;var best_angle:=0.
   if new_y<target-.001:
    for step in range(1,25):
     var theta:=deg_to_rad(8.)*float(step)/24.
     sb.set_bone_pose_rotation(tip,base*Quaternion(local,theta));sb.force_update_all_bone_transforms()
     var y:=lowest(subset(bb,sb,tail_b))
     if y>best_y:best_y=y;best=sb.get_bone_pose_rotation(tip);best_angle=theta
     if y>=target-.001:break
   sb.set_bone_pose_rotation(tip,best);sb.force_update_all_bone_transforms()
   max_shift=maxf(max_shift,rad_to_deg(best_angle));old_worst=minf(old_worst,old_y);new_worst=minf(new_worst,new_y);corrected_worst=minf(corrected_worst,best_y);old_rel=minf(old_rel,old_y-floor_y);corrected_rel=minf(corrected_rel,best_y-floor_y)
   if best_y<old_y-.002:regressed+=1
   times.append(f*length);rotations.append([best.x,best.y,best.z,best.w])
  print(clip," source ",old_worst," full ",new_worst," corrected ",corrected_worst," old rel ",old_rel," corrected rel ",corrected_rel," max shift degrees ",max_shift," avoidable regressions ",regressed)
  results[clip]={"times":times,"rotations":rotations,"max_shift_degrees":max_shift,"old_worst":old_worst,"new_worst":new_worst,"corrected_worst":corrected_worst,"old_rel":old_rel,"corrected_rel":corrected_rel,"regressed":regressed}
 var out:=FileAccess.open(shots,FileAccess.WRITE);out.store_string(JSON.stringify(results));out.close()
 quit(0)
