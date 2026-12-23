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
 check(sa.get_bone_count()==26 and sb.get_bone_count()==26,"all 26 original source controls remain, no additions or deletions")
 check(triangles(ar)==triangles(br),"all 7,943 original textured triangle positions, UVs and winding exact")
 for n in [BELL[2],BELL[3]]:
  check(sb.get_bone_parent(sb.find_bone(n))==sb.find_bone("neck") and absf(sa.get_bone_global_rest(sa.find_bone(n)).origin.distance_to(sb.get_bone_global_rest(sb.find_bone(n)).origin))<.00001,"fitted original "+n+" pivot now belongs to actual neck")
 check(sb.get_bone_parent(sb.find_bone(CLAPPER))==sb.find_bone(BELL[3]) and sa.get_bone_global_rest(sa.find_bone(CLAPPER)).origin.distance_to(sb.get_bone_global_rest(sb.find_bone(CLAPPER)).origin)<.00001,"independent clapper remains attached to its original fitted pivot")
 var ja=setup_jump(a);var jb=setup_jump(b)
 check(sa.get_bone_count()==34 and sb.get_bone_count()==34 and ja._limbs.size()==4 and jb._limbs.size()==4,"all 34 original runtime controls and exact four lower leg chains")
 load("res://scripts/muzzle_shapes.gd")._variants.clear()
 var pa=load("res://scripts/face_pose.gd").on_model(a,0.4,"carl")
 load("res://scripts/muzzle_shapes.gd")._variants.clear()
 var pb=load("res://scripts/face_pose.gd").on_model(b,0.4,"carl")
 check(pa!=null and pb!=null and pa.muzzle!=null and pb.muzzle!=null and pa.carl_bouquet_muzzle!=null and pb.carl_bouquet_muzzle!=null,"actual prior FacePose body and bouquet still found")
 if bad:quit(1);return
 var am:=data(a);var bm:=data(b)
 var ao:=part(am,"CarlCollarBell");var bo:=part(bm,"CarlCollarBell");var ac:=part(am,"CarlBellClapper");var bc:=part(bm,"CarlBellClapper")
 var ab:=part(am,str(pa.muzzle.name));var bb:=part(bm,str(pb.muzzle.name))
 var bs:=disjoint(bb,bo);var cs:=disjoint(bo,bc)
 var ub:Dictionary={};var uc:Dictionary={}
 for p:Vector2i in bs:ub[str(bo.v[p.y].snapped(Vector3.ONE*.000001))]=true
 for p:Vector2i in cs:uc[str(bc.v[p.y].snapped(Vector3.ONE*.000001))]=true
 check(ub.size()==11 and uc.size()==6,"all 11 original welded collar contacts and six clapper contacts retained")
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
 check(missing==0 and morph_max<.0001,"all source body/bouquet mouth morph deltas unchanged")
 # Neutral rest, all meshes, exact authored sculpture.
 sa.reset_bone_poses();sb.reset_bone_poses()
 var before_rest:Array=[];for d in am:before_rest.append(posed(d,sa))
 var rest_err:=0.
 for i in bm.size():
  var after:=posed(bm[i],sb)
  for j in after.size():
   var err:=INF
   for ref:Vector2i in links[i][j]:err=minf(err,after[j].distance_to(before_rest[ref.x][ref.y]))
   rest_err=maxf(rest_err,err)
 check(rest_err<.00014,"rest sculpture unchanged after anatomical reassignment")
 print("Native rest geometry max ",rest_err," morph ",morph_max)
 # Actual neck, shoulder & foreleg signed local rotation probes. Keep actual
 # production modifiers and bone hierarchy, compare old/new native skin.
 var ae:Array=[];var be:Array=[]
 for d in am:ae.append(edges(d))
 for d in bm:be.append(edges(d))
 var old_high:=0.;var new_high:=0.;var old_peak:=1.;var new_peak:=1.;var direct_old:=0.;var direct_new:=0.;var grip:=0.
 for n in ["chest","neck","frontupper.L","frontupper.R","frontlower.L","frontlower.R"]:
  var local_old:=0.;var local_new:=0.;var local_peak_old:=1.;var local_peak_new:=1.
  for axis:Vector3 in [Vector3.RIGHT,Vector3.UP,Vector3.BACK]:
   for degrees:float in [-25.,25.]:
    sa.reset_bone_poses();sb.reset_bone_poses();var ao0:=posed(ao,sa);var bo0:=posed(bo,sb)
    apply_angle(sa,n,axis,deg_to_rad(degrees));apply_angle(sb,n,axis,deg_to_rad(degrees))
    var ao1:=posed(ao,sa);var bo1:=posed(bo,sb)
    if n.begins_with("front"):
     direct_old=maxf(direct_old,delta(ao0,ao1));direct_new=maxf(direct_new,delta(bo0,bo1))
    for i in am.size():
     var s:=strain(am[i],sa,ae[i]);local_old+=s.y;local_peak_old=maxf(local_peak_old,s.x)
    for i in bm.size():
     var s:=strain(bm[i],sb,be[i]);local_new+=s.y;local_peak_new=maxf(local_peak_new,s.x)
    grip=maxf(grip,seam_delta(posed(bb,sb),bo1,bs));grip=maxf(grip,seam_delta(bo1,posed(bc,sb),cs))
  print("SIGNED ",n," high ",local_old,"->",local_new," peaks ",local_peak_old,"->",local_peak_new)
  old_high+=local_old;new_high+=local_new;old_peak=maxf(old_peak,local_peak_old);new_peak=maxf(new_peak,local_peak_new)
  check(local_new<=local_old,"no new native severe edges for "+n)
 check(direct_old>.02 and direct_new<.0001 and grip<.00012,"foreleg alone no longer drags original bell; both grips stay closed")
 print("Direct signed foreleg bell travel ",direct_old," -> ",direct_new," contact ",grip," high ",old_high," -> ",new_high," peak ",old_peak," -> ",new_peak)
 # Previous exact authored animations, then actual saved playable walk/run
 # installed through real CarlJump; monitor anatomy outside changed region.
 var names:=anim(a).get_animation_list();check(names==anim(b).get_animation_list() and names.size()==9,"all nine original authored source clips remain")
 var unchanged_err:=0.;var joint_err:=0.;var seam:=0.;var movement:=0.
 for use_saved in [false,true]:
  if use_saved:ja.install_gaits(anim(a));jb.install_gaits(anim(b))
  var clips:=["walk","run"] if use_saved else Array(names)
  for clip:String in clips:
   var local_bell:=0.;var local_clap:=0.
   for frac:float in [0.,.125,.31,.53,.88,1.]:
    sample(a,clip,frac);sample(b,clip,frac)
    pa._apply_mouth(.72,1.,0.);pb._apply_mouth(.72,1.,0.)
    var ap:Array=[];for d in am:ap.append(posed(d,sa))
    for i in bm.size():
     var d:Dictionary=bm[i]
     if d.m.name in ["CarlCollarBell","CarlBellClapper"] or d.m==pb.muzzle:continue
     var p:=posed(d,sb)
     for k in p.size():
      var err:=INF
      for ref:Vector2i in links[i][k]:err=minf(err,p[k].distance_to(ap[ref.x][ref.y]))
      unchanged_err=maxf(unchanged_err,err)
    sa.force_update_all_bone_transforms();sb.force_update_all_bone_transforms()
    for j in sa.get_bone_count():
     var n:=str(sa.get_bone_name(j));if n in [BELL[2],BELL[3],CLAPPER]:continue
     var x:=sa.get_bone_global_pose(j);var y:=sb.get_bone_global_pose(sb.find_bone(n))
     joint_err=maxf(joint_err,x.origin.distance_to(y.origin));joint_err=maxf(joint_err,maxf(x.basis.x.distance_to(y.basis.x),maxf(x.basis.y.distance_to(y.basis.y),x.basis.z.distance_to(y.basis.z))))
    var p0:=posed(bo,sb);var c0:=posed(bc,sb)
    seam=maxf(seam,seam_delta(posed(bb,sb),p0,bs));seam=maxf(seam,seam_delta(p0,c0,cs))
    local_bell=maxf(local_bell,sb.get_bone_pose_rotation(sb.find_bone(BELL[3])).angle_to(Quaternion.IDENTITY))
    local_clap=maxf(local_clap,sb.get_bone_pose_rotation(sb.find_bone(CLAPPER)).angle_to(Quaternion.IDENTITY))
   check(local_bell>.015 and local_clap>.01,"authored "+clip+(" saved gait" if use_saved else " source")+" keeps all original accessory swing keys")
 check(unchanged_err<.00015 and joint_err<.00002 and seam<.00012,"source and saved gait preserve mouth/ribbon/tag and 31 unchanged runtime controls, both contacts closed")
 print("Source/saved gait unchanged accessories ",unchanged_err," joints ",joint_err," grip ",seam)
 # Bell stays independently animatable while clapper retains direct motion.
 sample(b,"idle",0.);sway(sb,.15,0.)
 var b0:=posed(bo,sb);var c0:=posed(bc,sb);sway(sb,.15,.20)
 var b1:=posed(bo,sb);var c1:=posed(bc,sb)
 check(delta(c0,c1)>.0008 and b0==b1 and seam_delta(b1,c1,cs)<.0001,"actual independent clapper remains weighted and moves without opening seam")
 # Real FacePose and original CarlJump poses; limb transforms not touched.
 var mouth_max:=0.;var mouth_error:=0.;var speech_contact:=0.
 for action in ["speak","chew"]:
  sample(a,"idle",0.);sample(b,"idle",0.);pa.speech_age=10.;pb.speech_age=10.;pa.action_age=10.;pb.action_age=10.
  if action=="speak":pa.speaking("Hello, Stiffles!");pb.speaking("Hello, Stiffles!")
  else:pa.chew();pb.chew()
  for i in 40:
   pa._process_modification_with_delta(1./60.);pb._process_modification_with_delta(1./60.)
   mouth_max=maxf(mouth_max,pa.mouth_amount);mouth_error=maxf(mouth_error,absf(pa.mouth_amount-pb.mouth_amount));mouth_error=maxf(mouth_error,absf(pb.mouth_amount-pb.carl_bouquet_muzzle.get_blend_shape_value(0)))
   if i%8==0:speech_contact=maxf(speech_contact,seam_delta(posed(bb,sb),posed(bo,sb),bs))
 check(mouth_max>.12 and mouth_error<.000001 and speech_contact<.0001,"actual FacePose speech/chew unchanged with collar grip closed")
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
    var n:=str(sa.get_bone_name(j));if n in [BELL[2],BELL[3],CLAPPER]:continue
    var k:=sb.find_bone(n);var x:=sa.get_bone_global_pose(j);var y:=sb.get_bone_global_pose(k)
    jump_delta=maxf(jump_delta,x.origin.distance_to(y.origin));jump_delta=maxf(jump_delta,maxf(x.basis.x.distance_to(y.basis.x),maxf(x.basis.y.distance_to(y.basis.y),x.basis.z.distance_to(y.basis.z))))
 check(jump_delta<.00002,"actual CarlJump 39 kick/flip/settle samples keep all unaffected prior joint poses")
 print("Actual original jump transforms ",jump_delta," FacePose parity ",mouth_error)
 if not shots.is_empty() and DisplayServer.get_name()!="headless":
  root.size=Vector2i(1440,900)
  var world:=WorldEnvironment.new();world.environment=Environment.new();world.environment.background_mode=Environment.BG_COLOR;world.environment.background_color=Color("#24303b");world.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;world.environment.ambient_light_color=Color("#e4eaf0");world.environment.ambient_light_energy=.7;root.add_child(world)
  for spec in [[Vector3(-45,-26,0),1.1],[Vector3(-25,135,0),.65]]:
   var light:=DirectionalLight3D.new();light.rotation_degrees=spec[0];light.light_energy=spec[1];root.add_child(light)
  var cam:=Camera3D.new();cam.projection=Camera3D.PROJECTION_ORTHOGONAL;root.add_child(cam);cam.make_current()
  ja.active=false;jb.active=false;pa.active=false;pb.active=false
  a.visible=true;b.visible=true;a.position.x=-.47;b.position.x=.47
  sample(a,"idle",0.);sample(b,"idle",0.);pa._apply_mouth(0.,1.,0.);pb._apply_mouth(0.,1.,0.)
  cam.size=1.75;cam.look_at_from_position(Vector3(0.,.5,3.),Vector3(0.,.5,.27));await capture("Carl-collar-before-after-idle")
  sample(a,"run",.3);sample(b,"run",.3);await capture("Carl-collar-before-after-gait")
  anim(a).stop();anim(b).stop()
  for angle:float in [-25.,25.]:
   sa.reset_bone_poses();sb.reset_bone_poses();apply_angle(sa,"frontupper.R",Vector3.RIGHT,deg_to_rad(angle));apply_angle(sb,"frontupper.R",Vector3.RIGHT,deg_to_rad(angle))
   cam.look_at_from_position(Vector3(0.,.5,3.),Vector3(0.,.5,.27));await capture("Carl-collar-before-after-foreleg-"+str(int(angle)))
  sample(a,"run",.3);sample(b,"run",.3)
  a.visible=false;b.position.x=0.;cam.size=.72;cam.look_at_from_position(Vector3(1.6,.56,2.3),Vector3(.08,.53,.31));await capture("Carl-collar-repaired-posed-quarter")
  sample(b,"walk",.7);cam.look_at_from_position(Vector3(-1.7,.56,2.1),Vector3(-.04,.53,.31));await capture("Carl-collar-repaired-posed-left")
 print("CARL COLLAR NATIVE ",good,"/",good+bad);quit(int(bad>0))
