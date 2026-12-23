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
   result.append({"m":m,"v":v,"uv":uv,"w":w,"j":j,"ix":a[Mesh.ARRAY_INDEX],"stride":int(w.size()/v.size()),"delta":delta})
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
 check(sa.get_bone_count()==21 and sb.get_bone_count()==26,"original 21 controls plus exactly five fitted new pivots")
 check(triangles(ar)==triangles(br),"all 7,943 actual authored textured triangle positions/UV/winding exact")
 var bell:MeshInstance3D=b.find_child("CarlCollarBell",true,false)
 var clap:MeshInstance3D=b.find_child("CarlBellClapper",true,false)
 check(bell!=null and bell.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()==229*3 and bell.get_node_or_null(bell.skeleton)==sb,"actual 229-face bell body, same native skeleton")
 check(clap!=null and clap.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()==34*3 and clap.get_node_or_null(clap.skeleton)==sb,"actual 34-face clapper, same native skeleton")
 check(bell.get_active_material(0) is BaseMaterial3D and bell.get_active_material(0).albedo_texture!=null and clap.get_active_material(0).albedo_texture!=null,"original bell and clapper texture, not substitute")
 for k in BELL.size():
  check(sb.get_bone_parent(sb.find_bone(BELL[k]))==sb.find_bone(["chest","neck","frontupper.L","frontupper.R"][k]),"preserve exact prior inherited parent "+BELL[k])
 check(sb.get_bone_parent(sb.find_bone(CLAPPER))==sb.find_bone(BELL[3]),"clapper child of fitted dominant bell control")
 var ja=setup_jump(a);var jb=setup_jump(b)
 check(sa.get_bone_count()==29 and sb.get_bone_count()==34 and ja._limbs.size()==4 and jb._limbs.size()==4,"actual CarlJump setup retains eight measured limb controls in both")
 load("res://scripts/muzzle_shapes.gd")._variants.clear()
 var pa=load("res://scripts/face_pose.gd").on_model(a,0.4,"carl")
 load("res://scripts/muzzle_shapes.gd")._variants.clear()
 var pb=load("res://scripts/face_pose.gd").on_model(b,0.4,"carl")
 check(pa!=null and pb!=null and pa.muzzle!=null and pb.muzzle!=null and pa.carl_bouquet_muzzle!=null and pb.carl_bouquet_muzzle!=null,"prior production FacePose body and bouquet both survive")
 if bad:quit(1);return
 var am:=data(a);var bm:=data(b)
 var bi:=-1;var ci:=-1;var mi:=-1
 for k in bm.size():
  if bm[k].m==bell:bi=k
  if bm[k].m==clap:ci=k
  if bm[k].m==pb.muzzle:mi=k
 var bp:Dictionary=bm[bi];var cp:Dictionary=bm[ci];var body:Dictionary=bm[mi]
 check(bp.stride==8 and cp.stride==8 and bell.skin.get_bind_count()==34 and clap.skin.get_bind_count()==34,"8-weight bell/clapper and all original/runtime binds")
 var bs:=disjoint(body,bp);var cs:=disjoint(bp,cp)
 var ub:Dictionary={};var uc:Dictionary={}
 for p:Vector2i in bs:ub[str(bp.v[p.y].snapped(Vector3.ONE*.000001))]=true
 for p:Vector2i in cs:uc[str(cp.v[p.y].snapped(Vector3.ONE*.000001))]=true
 check(ub.size()==11 and uc.size()==6,"eleven fixed rope/bell contacts and six clapper grip contacts")
 var oldmap:Dictionary={}
 for i in am.size():
  for j in am[i].v.size():
   var k:=key(am[i].v[j],am[i].uv[j]);if not oldmap.has(k):oldmap[k]=[]
   oldmap[k].append(Vector2i(i,j))
 var links:Array=[]
 for d in bm:
  var l:Array=[];for j in d.v.size():l.append(oldmap.get(key(d.v[j],d.uv[j]),[]))
  links.append(l)
 var morph_max:=0.;var missing:=0
 for i in bm.size():
  for j in bm[i].v.size():
   var err:=INF
   for ref:Vector2i in links[i][j]:err=minf(err,bm[i].delta[j].distance_to(am[ref.x].delta[ref.y]))
   if not is_finite(err):missing+=1;continue
   morph_max=maxf(morph_max,err)
 check(missing==0 and morph_max<.0001,"all prior body/bouquet mouth morph source deltas exact")
 var names:=anim(a).get_animation_list();check(names==anim(b).get_animation_list() and names.size()==9,"all nine original authored source clips remain")
 var max_old:=0.;var max_clasp:=0.;var max_clasp2:=0.;var max_neutral:=0.;var max_bell:=0.;var max_clap:=0.
 for clip:String in names:
  var motion:=0.;var clapmotion:=0.
  for frac:float in [0.,.125,.31,.53,.88,1.]:
   sample(a,clip,frac);sample(b,clip,frac)
   var amount:=0.0 if frac==0.0 else .72
   pa._apply_mouth(amount,1.,0.);pb._apply_mouth(amount,1.,0.)
   motion=maxf(motion,sb.get_bone_pose_rotation(sb.find_bone(BELL[3])).angle_to(Quaternion.IDENTITY))
   clapmotion=maxf(clapmotion,sb.get_bone_pose_rotation(sb.find_bone(CLAPPER)).angle_to(Quaternion.IDENTITY))
   var old_pose:Array=[];for d in am:old_pose.append(posed(d,sa))
   var new_pose:Array=[];for d in bm:new_pose.append(posed(d,sb))
   max_clasp=maxf(max_clasp,seam_delta(new_pose[mi],new_pose[bi],bs));max_clasp2=maxf(max_clasp2,seam_delta(new_pose[bi],new_pose[ci],cs))
   for i in bm.size():
    for j in bm[i].v.size():
     var err:=INF
     for ref:Vector2i in links[i][j]:err=minf(err,new_pose[i][j].distance_to(old_pose[ref.x][ref.y]))
     if i==bi:max_bell=maxf(max_bell,err)
     elif i==ci:max_clap=maxf(max_clap,err)
     else:max_old=maxf(max_old,err)
   sway(sb,0.,0.)
   for i in [bi,ci]:
    var neutral:=posed(bm[i],sb)
    for j in neutral.size():
     var err:=INF
     for ref:Vector2i in links[i][j]:err=minf(err,neutral[j].distance_to(old_pose[ref.x][ref.y]))
     max_neutral=maxf(max_neutral,err)
  check(motion>.015 and clapmotion>.01,"actual "+clip+" animates both independent bell and clapper")
 print("Native previous poses ",max_old," rope ",max_clasp," clapper grip ",max_clasp2," neutral ",max_neutral," bell motion ",max_bell," clapper motion ",max_clap," morph ",morph_max)
 check(max_old<.00015 and max_clasp<.0001 and max_clasp2<.0001 and max_neutral<.00015 and max_bell>.003 and max_clap>.003,"54 source samples preserve all prior meshes plus both fixed contact contours")
 sample(b,"idle",0.);sway(sb,.15,0.)
 var b0:=posed(bp,sb);var c0:=posed(cp,sb);var m0:=posed(body,sb)
 sway(sb,.15,.20)
 var b1:=posed(bp,sb);var c1:=posed(cp,sb);var m1:=posed(body,sb)
 var independent:=0.
 for j in c0.size():independent=maxf(independent,c0[j].distance_to(c1[j]))
 check(independent>.0008 and b0==b1 and m0==m1 and seam_delta(b1,c1,cs)<.0001,"direct clapper moves independently with bell and body stationary and seam closed")
 print("Independent clapper delta ",independent)
 var mouth_max:=0.;var mouth_error:=0.;var speech_contact:=0.
 for action in ["speak","chew"]:
  sample(a,"idle",0.);sample(b,"idle",0.);pa.speech_age=10.;pb.speech_age=10.;pa.action_age=10.;pb.action_age=10.
  if action=="speak":pa.speaking("Hello, Stiffles!");pb.speaking("Hello, Stiffles!")
  else:pa.chew();pb.chew()
  for i in 40:
   pa._process_modification_with_delta(1./60.);pb._process_modification_with_delta(1./60.)
   mouth_max=maxf(mouth_max,pa.mouth_amount);mouth_error=maxf(mouth_error,absf(pa.mouth_amount-pb.mouth_amount));mouth_error=maxf(mouth_error,absf(pb.mouth_amount-pb.carl_bouquet_muzzle.get_blend_shape_value(0)))
   if i%8==0:speech_contact=maxf(speech_contact,seam_delta(posed(body,sb),posed(bp,sb),bs))
 check(mouth_max>.12 and mouth_error<.000001 and speech_contact<.0001,"actual FacePose speaking/chewing stays unchanged and bell grip remains closed")
 print("FacePose amount ",mouth_max," parity ",mouth_error," bell contact ",speech_contact)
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
 check(jump_delta<.00002,"actual CarlJump 39 kick/flip/settle modifier samples preserve all prior measured joint poses")
 print("Actual CarlJump old control max positional/basis-vector delta ",jump_delta)
 if not shots.is_empty() and DisplayServer.get_name()!="headless":
  root.size=Vector2i(1440,900)
  var world:=WorldEnvironment.new();world.environment=Environment.new();world.environment.background_mode=Environment.BG_COLOR;world.environment.background_color=Color("#24303b");world.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;world.environment.ambient_light_color=Color("#e4eaf0");world.environment.ambient_light_energy=.7;root.add_child(world)
  for spec in [[Vector3(-45,-26,0),1.1],[Vector3(-25,135,0),.65]]:
   var light:=DirectionalLight3D.new();light.rotation_degrees=spec[0];light.light_energy=spec[1];root.add_child(light)
  var cam:=Camera3D.new();cam.projection=Camera3D.PROJECTION_ORTHOGONAL;root.add_child(cam);cam.make_current()
  a.visible=false;b.position=Vector3.ZERO;sample(b,"idle",0.);pb._apply_mouth(0.,1.,0.);sway(sb,0.,0.)
  cam.size=.69;cam.look_at_from_position(Vector3(0,.50,3.),Vector3(.045,.48,.33));await capture("Carl-bell-front-rest")
  sway(sb,.20,.2);await capture("Carl-bell-front-posed")
  cam.size=.55;cam.look_at_from_position(Vector3(1.6,.48,2.3),Vector3(.065,.48,.33));await capture("Carl-bell-quarter-posed")
  cam.size=.32;cam.look_at_from_position(Vector3(.15,-.25,1.7),Vector3(.065,.4,.36));await capture("Carl-bell-clapper-underneath")
 print("CARL BELL NATIVE ",good,"/",good+bad);quit(int(bad>0))
