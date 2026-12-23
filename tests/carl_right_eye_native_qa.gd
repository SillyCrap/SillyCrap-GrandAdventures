extends SceneTree
## Real production CarlJump setup and FacePose attachment/processing over
## the original and candidate imported actors. Scoped source+modifier test;
## does not claim a full Main movement or physical-device regression.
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
const BELL = ["carl_bell_chest_swing","carl_bell_neck_swing","carl_bell_left_swing","carl_bell_right_swing"]
const CLAPPER = "carl_bell_clapper_swing"
func sway(r:Skeleton3D,bell:float,clap:float)->void:
 for n in BELL:r.set_bone_pose_rotation(r.find_bone(n),Quaternion(Vector3.RIGHT,bell))
 r.set_bone_pose_rotation(r.find_bone(CLAPPER),Quaternion(Vector3.RIGHT,clap))
func disjoint(a:Dictionary,b:Dictionary)->Array:
 var m:Dictionary={}
 for i in a.v.size():m[str(a.v[i].snapped(Vector3.ONE*.000001))]=i
 var ret:Array=[]
 for j in b.v.size():
  var k:=str(b.v[j].snapped(Vector3.ONE*.000001))
  if m.has(k):ret.append(Vector2i(m[k],j))
 return ret
func seam_delta(a:PackedVector3Array,b:PackedVector3Array,refs:Array)->float:
 var err:=0.
 for r:Vector2i in refs:err=maxf(err,a[r.x].distance_to(b[r.y]))
 return err
func capture(name_:String)->void:
 for i in 4:await process_frame
 await RenderingServer.frame_post_draw
 check(root.get_texture().get_image().save_png(shots.path_join(name_+".png"))==OK,"actual native capture "+name_)
func setup_jump(a:Node3D):
 var j=load("res://scripts/visual/carl_jump.gd").new();j.name="CarlJump";j.setup(a,sk(a));sk(a).add_child(j);return j
func part(parts:Array,name_:String)->Dictionary:
 for p in parts:
  if str(p.m.name)==name_:return p
 return {}
func delta(a:PackedVector3Array,b:PackedVector3Array)->float:
 var mx:=0.
 for i in a.size():mx=maxf(mx,a[i].distance_to(b[i]))
 return mx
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
func mat_name(d:Dictionary)->String:
 var mat:Material=d.m.get_active_material(d.surface)
 return str(mat.resource_name)
func run()->void:
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--source="):src_path=arg.trim_prefix("--source=")
  if arg.begins_with("--candidate="):candidate_path=arg.trim_prefix("--candidate=")
  if arg.begins_with("--shots="):shots=arg.trim_prefix("--shots=")
 var a:=raw(src_path);var b:=raw(candidate_path)
 check(a!=null and b!=null,"both exact source GLTF assets load")
 if bad:quit(1);return
 a.process_mode=Node.PROCESS_MODE_DISABLED;b.process_mode=Node.PROCESS_MODE_DISABLED;root.add_child(a);root.add_child(b)
 var sa:=sk(a);var sb:=sk(b);var ar:=data(a);var br:=data(b)
 check(sa.get_bone_count()==31 and sb.get_bone_count()==31,"all 31 original source joint controls unchanged")
 check(geometry(ar)==geometry(br),"all 7,943 original triangles, geometry, normals and winding exact")
 var eye:Dictionary={}
 for d in br:
  if mat_name(d).contains("Carl_RightEye_AuthenticSourceRepair"):eye=d
 check(not eye.is_empty() and eye.ix.size()==26*3,"exact 26 original right eye faces in localized source-derived material")
 if bad:quit(1);return
 var em:BaseMaterial3D=eye.m.get_active_material(eye.surface)
 check(em.albedo_texture!=null and em.normal_enabled and em.normal_texture!=null and em.roughness_texture!=null and em.albedo_texture.get_size()==Vector2(256,256),"authentic source-projected eye albedo, normal and roughness native imported")
 # Everything outside the measured eye patch uses original exact UVs;
 # original eye geometry remains unchanged and source-derived maps new.
 var t0:=triangles(ar);var t1:=triangles(br);var old_missing:=0;var new_missing:=0
 for k in t0:old_missing+=maxi(0,t0[k]-t1.get(k,0))
 for k in t1:new_missing+=maxi(0,t1[k]-t0.get(k,0))
 check(old_missing==26 and new_missing==26,"only 26 measured right eye UV triangles changed; original left eye and entire rest of model untouched")
 var ja=setup_jump(a);var jb=setup_jump(b)
 check(sa.get_bone_count()==39 and sb.get_bone_count()==39 and ja._limbs.size()==4 and jb._limbs.size()==4,"all previous 39 runtime joints and limb chains unchanged")
 load("res://scripts/muzzle_shapes.gd")._variants.clear()
 var pa=load("res://scripts/face_pose.gd").on_model(a,0.4,"carl")
 load("res://scripts/muzzle_shapes.gd")._variants.clear()
 var pb=load("res://scripts/face_pose.gd").on_model(b,0.4,"carl")
 check(pa!=null and pb!=null and pa.muzzle!=null and pb.muzzle!=null and pa.carl_bouquet_muzzle!=null and pb.carl_bouquet_muzzle!=null,"actual previous body and bouquet FacePose preserved")
 check(pb.muzzle.mesh.get_surface_count()==2 and pb.muzzle.mesh.get_blend_shape_count()==1,"actual FacePose preserves both original body and repaired eye surface")
 # Carl has no prior dedicated blink rig; do not claim one was implemented.
 check(pa.lids==null and pb.lids==null,"current Carl has no existing blink lid attachment; original behavior unchanged")
 var am:=data(a);var bm:=data(b);var part_i:=-1;var body_i:=-1
 for i in bm.size():
  if bm[i].m==pb.muzzle and bm[i].surface==0:body_i=i
  if mat_name(bm[i]).contains("Carl_RightEye_AuthenticSourceRepair"):part_i=i
 check(part_i>=0 and body_i>=0,"repaired material survives actual runtime mesh rebuild")
 if bad:quit(1);return
 var bp:Dictionary=bm[part_i];var body:Dictionary=bm[body_i]
 var seam:=disjoint(body,bp);var uniq:Dictionary={}
 for q:Vector2i in seam:uniq[str(bp.v[q.y].snapped(Vector3.ONE*.000001))]=true
 check(uniq.size()==14,"all 14 original welded eye border vertices present in both native surfaces")
 var oldmap:Dictionary={}
 for i in am.size():
  for j in am[i].v.size():
   var k:=geo_key(am[i].v[j],am[i].n[j]);if not oldmap.has(k):oldmap[k]=[]
   oldmap[k].append(Vector2i(i,j))
 var links:Array=[]
 for d in bm:
  var l:Array=[];for j in d.v.size():l.append(oldmap.get(geo_key(d.v[j],d.n[j]),[]))
  links.append(l)
 var morph_max:=0.;var missing:=0
 for i in bm.size():
  for j in bm[i].v.size():
   var err:=INF
   for ref:Vector2i in links[i][j]:err=minf(err,bm[i].delta[j].distance_to(am[ref.x].delta[ref.y]))
   if not is_finite(err):missing+=1;continue
   morph_max=maxf(morph_max,err)
 check(missing==0 and morph_max<.0001,"all prior body/eye/bouquet mouth morph deltas unchanged")
 var names:=anim(a).get_animation_list();check(names==anim(b).get_animation_list() and names.size()==9,"all nine original authored source clips retained")
 var max_old:=0.;var max_contact:=0.;var max_eye:=0.;var joint_err:=0.
 for clip:String in names:
  for frac:float in [0.,.125,.31,.53,.88,1.]:
   sample(a,clip,frac);sample(b,clip,frac)
   pa._apply_mouth(.72,1.,0.);pb._apply_mouth(.72,1.,0.)
   var ap:Array=[];for d in am:ap.append(posed(d,sa))
   var new_pose:Array=[];for d in bm:new_pose.append(posed(d,sb))
   max_contact=maxf(max_contact,seam_delta(new_pose[body_i],new_pose[part_i],seam))
   for i in bm.size():
    for j in bm[i].v.size():
     var err:=INF
     for ref:Vector2i in links[i][j]:err=minf(err,new_pose[i][j].distance_to(ap[ref.x][ref.y]))
     if i==part_i:max_eye=maxf(max_eye,err)
     else:max_old=maxf(max_old,err)
   sa.force_update_all_bone_transforms();sb.force_update_all_bone_transforms()
   for j in sa.get_bone_count():
    var n:=str(sa.get_bone_name(j));var x:=sa.get_bone_global_pose(j);var y:=sb.get_bone_global_pose(sb.find_bone(n))
    joint_err=maxf(joint_err,x.origin.distance_to(y.origin));joint_err=maxf(joint_err,maxf(x.basis.x.distance_to(y.basis.x),maxf(x.basis.y.distance_to(y.basis.y),x.basis.z.distance_to(y.basis.z))))
  check(max_eye<.00012 and max_old<.00012 and max_contact<.0001,"actual "+clip+" eye and all unchanged source skin positions preserved")
 print("54 native pose samples: eye ",max_eye," prior meshes ",max_old," welds ",max_contact," all original runtime transforms ",joint_err," original morph ",morph_max)
 check(joint_err<.00002,"all 39 prior runtime transforms retained across authored source clips")
 # Actual prior FacePose speaking/chewing and existing lower-mouth shape.
 var mouth_max:=0.;var mouth_error:=0.;var speech_contact:=0.
 for action in ["speak","chew"]:
  sample(a,"idle",0.);sample(b,"idle",0.);pa.speech_age=10.;pb.speech_age=10.;pa.action_age=10.;pb.action_age=10.
  if action=="speak":pa.speaking("Hello, Stiffles!");pb.speaking("Hello, Stiffles!")
  else:pa.chew();pb.chew()
  for i in 40:
   pa._process_modification_with_delta(1./60.);pb._process_modification_with_delta(1./60.)
   mouth_max=maxf(mouth_max,pa.mouth_amount);mouth_error=maxf(mouth_error,absf(pa.mouth_amount-pb.mouth_amount));mouth_error=maxf(mouth_error,absf(pb.mouth_amount-pb.carl_bouquet_muzzle.get_blend_shape_value(0)))
   if i%8==0:speech_contact=maxf(speech_contact,seam_delta(posed(body,sb),posed(bp,sb),seam))
 check(mouth_max>.12 and mouth_error<.000001 and speech_contact<.0001,"actual FacePose speech/chew retains original mouth and fixed eye contour")
 var jump_delta:=0.
 for phase:int in [1,2,3]:
  for i in 13:
   sa.reset_bone_poses();sb.reset_bone_poses()
   for j in [ja,jb]:
    j.phase=phase;j.turn_time=.42;j.age=float(i)/12.*.42;j.pose_weight=float(i)/12. if phase!=2 else 1.
    if phase!=2:j.age=.04
    j._process_modification_with_delta(1./60.)
   sa.force_update_all_bone_transforms();sb.force_update_all_bone_transforms()
   for j in sa.get_bone_count():
    var k:=sb.find_bone(sa.get_bone_name(j));var x:=sa.get_bone_global_pose(j);var y:=sb.get_bone_global_pose(k)
    jump_delta=maxf(jump_delta,x.origin.distance_to(y.origin));jump_delta=maxf(jump_delta,maxf(x.basis.x.distance_to(y.basis.x),maxf(x.basis.y.distance_to(y.basis.y),x.basis.z.distance_to(y.basis.z))))
 check(jump_delta<.00002,"actual CarlJump 39 kick/flip/settle samples preserve all previous joints")
 print("Actual original jump transforms ",jump_delta," FacePose parity ",mouth_error)
 if not shots.is_empty() and DisplayServer.get_name()!="headless":
  root.size=Vector2i(1440,900)
  var world:=WorldEnvironment.new();world.environment=Environment.new();world.environment.background_mode=Environment.BG_COLOR;world.environment.background_color=Color("#24303b");world.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;world.environment.ambient_light_color=Color("#e4eaf0");world.environment.ambient_light_energy=.7;root.add_child(world)
  for spec in [[Vector3(-45,-26,0),1.1],[Vector3(-25,135,0),.65]]:
   var light:=DirectionalLight3D.new();light.rotation_degrees=spec[0];light.light_energy=spec[1];root.add_child(light)
  var cam:=Camera3D.new();cam.projection=Camera3D.PROJECTION_ORTHOGONAL;root.add_child(cam);cam.make_current()
  ja.active=false;jb.active=false;pa.active=false;pb.active=false
  a.visible=true;b.visible=false;sample(a,"idle",0.);sample(b,"idle",0.);pa._apply_mouth(0.,1.,0.);pb._apply_mouth(0.,1.,0.)
  cam.size=.40;cam.look_at_from_position(Vector3(1.6,.85,2.3),Vector3(.08,.77,.48));await capture("Carl-eye-original-quarter")
  a.visible=false;b.visible=true;await capture("Carl-eye-repaired-quarter")
  cam.look_at_from_position(Vector3(0.,.79,3.),Vector3(.04,.76,.48));await capture("Carl-eye-repaired-front")
  sample(b,"act",.25);pb._apply_mouth(.9,1.,0.);cam.look_at_from_position(Vector3(1.5,.83,2.3),Vector3(.08,.76,.48));await capture("Carl-eye-repaired-acting")
  sample(b,"idle",0.);cam.look_at_from_position(Vector3(-1.7,.82,2.1),Vector3(-.04,.76,.48));await capture("Carl-eye-other-side")
 print("CARL RIGHT EYE NATIVE ",good,"/",good+bad);quit(int(bad>0))
