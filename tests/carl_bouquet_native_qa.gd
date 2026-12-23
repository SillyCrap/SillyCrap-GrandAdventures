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
func zero_sway(r:Skeleton3D)->void:
 for n in ["carl_bouquet_head_sway","carl_bouquet_jaw_sway"]:
  var i:=r.find_bone(n)
  if i>=0:r.set_bone_pose_rotation(i,Quaternion.IDENTITY)
func sway(r:Skeleton3D,angle:float)->void:
 for n in ["carl_bouquet_head_sway","carl_bouquet_jaw_sway"]:r.set_bone_pose_rotation(r.find_bone(n),Quaternion(Vector3.RIGHT,angle))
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
 var expected:=21
 for name_ in ["carl_bell_chest_swing","carl_bell_neck_swing","carl_bell_left_swing","carl_bell_right_swing","carl_bell_clapper_swing"]:
  expected+=int(sb.find_bone(name_)>=0)
 check(sa.get_bone_count()==19 and sb.get_bone_count()==expected,"original 19 controls plus exactly two independent bouquet parents")
 check(triangles(ar)==triangles(br),"all 7,943 actual authored textured triangle positions/UV/winding exact")
 var bouquet:MeshInstance3D=b.find_child("CarlMouthBouquet",true,false)
 check(bouquet!=null and bouquet.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()==1943*3 and bouquet.get_node_or_null(bouquet.skeleton)==sb,"actual 1,943-face flower/stem mesh on original skeleton")
 check(bouquet.get_active_material(0) is BaseMaterial3D and bouquet.get_active_material(0).albedo_texture!=null,"original flower material and UV textures")
 var bh:=sb.find_bone("carl_bouquet_head_sway");var bj:=sb.find_bone("carl_bouquet_jaw_sway")
 check(bh>=0 and bj>=0 and sb.get_bone_parent(bh)==sb.find_bone("head") and sb.get_bone_parent(bj)==sb.find_bone("carl_jaw"),"new pivots under both original source parent systems")
 var ja=setup_jump(a);var jb=setup_jump(b)
 check(sa.get_bone_count()==27 and sb.get_bone_count()==expected+8 and ja._limbs.size()==4 and jb._limbs.size()==4,"actual CarlJump setup retains eight measured limb controls in both")
 load("res://scripts/muzzle_shapes.gd")._variants.clear()
 var pa=load("res://scripts/face_pose.gd").on_model(a,0.4,"carl")
 load("res://scripts/muzzle_shapes.gd")._variants.clear()
 var pb=load("res://scripts/face_pose.gd").on_model(b,0.4,"carl")
 check(pa!=null and pb!=null and pa.muzzle!=null and pb.muzzle!=null and pa.carl_bouquet_muzzle==null and pb.carl_bouquet_muzzle==bouquet,"actual production FacePose synchronizes only named candidate bouquet")
 if bad:quit(1);return
 var am:=data(a);var bm:=data(b)
 var part_i:=-1;var body_i:=-1
 for k in bm.size():
  if bm[k].m==bouquet:part_i=k
  if bm[k].m==pb.muzzle:body_i=k
 var part:Dictionary=bm[part_i]
 check(part.stride==8 and bouquet.skin.get_bind_count()==expected+8 and bouquet.mesh.get_blend_shape_count()==1,"actual 8-weight bouquet and all runtime binds with one original mouth shape")
 var oldmap:Dictionary={}
 for mi in am.size():
  for i in am[mi].v.size():
   var k:=key(am[mi].v[i],am[mi].uv[i]);if not oldmap.has(k):oldmap[k]=[]
   oldmap[k].append(Vector2i(mi,i))
 var links:Array=[]
 for d in bm:
  var l:Array=[]
  for j in d.v.size():l.append(oldmap.get(key(d.v[j],d.uv[j]),[]))
  links.append(l)
 var body_points:Dictionary={}
 for v:Vector3 in bm[body_i].v:body_points[str(v.snapped(Vector3.ONE*.000001))]=true
 var seam:Array[int]=[];var unique_seam:Dictionary={}
 for i in part.v.size():
  var k:=str(part.v[i].snapped(Vector3.ONE*.000001))
  if body_points.has(k):seam.append(i);unique_seam[k]=true
 check(unique_seam.size()==60,"all 60 welded stem-grip contacts represented in both actual meshes")
 # Compare full preserved MuzzleOpen deltas regardless of raw array ordering.
 var max_morph:=0.;var max_grip_morph:=0.;var missing:=0
 for mi in bm.size():
  for i in bm[mi].v.size():
   var err:=INF
   for ref:Vector2i in links[mi][i]:err=minf(err,bm[mi].delta[i].distance_to(am[ref.x].delta[ref.y]))
   if not is_finite(err):missing+=1;continue
   max_morph=maxf(max_morph,err)
   if mi==part_i and i in seam:max_grip_morph=maxf(max_grip_morph,err)
 print("Legacy MuzzleOpen all-vertex source delta max ",max_morph," grip ",max_grip_morph," missing ",missing)
 check(missing==0 and max_morph<.0001 and max_grip_morph<.0001,"exact existing real lower-mouth expression preserved on both separate meshes")
 var names:=anim(a).get_animation_list();check(names==anim(b).get_animation_list() and names.size()==9,"all nine old authored source clips remain")
 var max_old_body:=0.;var max_grip:=0.;var max_neutral:=0.;var max_moving:=0.;var angle_max:=0.
 for clip:String in names:
  var motion:=0.
  for frac:float in [0.,.125,.31,.53,.88,1.]:
   sample(a,clip,frac);sample(b,clip,frac)
   for name_ in ["carl_bell_chest_swing","carl_bell_neck_swing","carl_bell_left_swing","carl_bell_right_swing","carl_bell_clapper_swing"]:
    var i_:=sb.find_bone(name_)
    if i_>=0:sb.set_bone_pose_rotation(i_,Quaternion.IDENTITY)
   var amount:float=0.0 if frac==0.0 else .72
   pa._apply_mouth(amount,1.,0.);pb._apply_mouth(amount,1.,0.)
   motion=maxf(motion,sb.get_bone_pose_rotation(bh).angle_to(Quaternion.IDENTITY))
   var old_pose:Array=[];for d in am:old_pose.append(posed(d,sa))
   var new_pose:Array=[];for d in bm:new_pose.append(posed(d,sb))
   for mi in bm.size():
    for i in bm[mi].v.size():
     var mm:=INF
     for ref:Vector2i in links[mi][i]:mm=minf(mm,new_pose[mi][i].distance_to(old_pose[ref.x][ref.y]))
     if mi!=part_i:max_old_body=maxf(max_old_body,mm)
     elif i in seam:max_grip=maxf(max_grip,mm)
     else:max_moving=maxf(max_moving,mm)
   zero_sway(sb);var neutral:=posed(part,sb)
   for i in neutral.size():
    var mm:=INF
    for ref:Vector2i in links[part_i][i]:mm=minf(mm,neutral[i].distance_to(old_pose[ref.x][ref.y]))
    max_neutral=maxf(max_neutral,mm)
  check(motion>.015,"actual "+clip+" independent bouquet pendulum")
  angle_max=maxf(angle_max,motion)
 print("Native source clips body/old accessories ",max_old_body," grip ",max_grip," neutral bouquet ",max_neutral," moving ",max_moving," sway rad ",angle_max)
 check(max_old_body<.00015 and max_grip<.00015 and max_neutral<.00015 and max_moving>.003,"54 original clip comparisons preserve old body/contacts/expression exactly; flower moves independently")
 # Direct existing jaw movement at a restrained 7 degrees both ways, with
 # real full open/closed lower-mouth profile and outward paired sway.
 var max_direct:=0.;var direct_contact:=0.;var direct_body:=0.
 for jaw_angle:float in [-.12,0.,.12]:
  for mouth:float in [0.,.35,1.]:
   sample(a,"idle",0.);sample(b,"idle",0.)
   sa.set_bone_pose_rotation(sa.find_bone("carl_jaw"),Quaternion(Vector3.RIGHT,jaw_angle))
   sb.set_bone_pose_rotation(sb.find_bone("carl_jaw"),Quaternion(Vector3.RIGHT,jaw_angle))
   pa._apply_mouth(mouth,1.,0.);pb._apply_mouth(mouth,1.,0.)
   zero_sway(sb);var p0:=posed(part,sb);var m0:=posed(bm[body_i],sb)
   sway(sb,-.15);var p1:=posed(part,sb);var m1:=posed(bm[body_i],sb)
   for i in p0.size():
    max_direct=maxf(max_direct,p0[i].distance_to(p1[i]))
    if i in seam:direct_contact=maxf(direct_contact,p0[i].distance_to(p1[i]))
   for i in m0.size():direct_body=maxf(direct_body,m0[i].distance_to(m1[i]))
 check(max_direct>.004 and direct_contact<.00001 and direct_body<.00001,"restrained actual existing jaw + full mouth morph: independent sway and fixed stem contacts")
 print("Direct jaw/open-closed maximum sway ",max_direct," grip ",direct_contact," body ",direct_body)
 # Real FacePose speech and chew update, both actors independently driven
 # with the same explicit original action parameters.
 var mouth_max:=0.;var mouth_error:=0.;var speech_contact:=0.
 for action in ["speak","chew"]:
  sample(a,"idle",0.);sample(b,"idle",0.);pa.speech_age=10.;pb.speech_age=10.;pa.action_age=10.;pb.action_age=10.
  if action=="speak":pa.speaking("Hello, Stiffles!");pb.speaking("Hello, Stiffles!")
  else:pa.chew();pb.chew()
  for i in 40:
   pa._process_modification_with_delta(1./60.);pb._process_modification_with_delta(1./60.)
   mouth_max=maxf(mouth_max,pa.mouth_amount);mouth_error=maxf(mouth_error,absf(pa.mouth_amount-pb.mouth_amount));mouth_error=maxf(mouth_error,absf(pb.mouth_amount-bouquet.get_blend_shape_value(0)))
   if i%8==0:
    var q0:=posed(part,sb);var q1:=posed(bm[body_i],sb)
    for qi in seam:
     var err:=INF
     for j in bm[body_i].v.size():
      if bm[body_i].v[j].distance_to(part.v[qi])<.000001:err=minf(err,q0[qi].distance_to(q1[j]))
     speech_contact=maxf(speech_contact,err)
 check(mouth_max>.12 and mouth_error<.000001 and speech_contact<.0001,"actual FacePose speaking/chewing synchronizes both mouth morphs and keeps every contact closed")
 print("Actual FacePose max amount ",mouth_max," control error ",mouth_error," seam ",speech_contact)
 # Earlier approved native CarlJump modifier pose table, same actual code;
 # verify every 27 existing runtime control in 39 kick/flip/settle samples.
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
  a.visible=false;b.position=Vector3.ZERO;sample(b,"idle",0.);pb._apply_mouth(0.,1.,0.);zero_sway(sb)
  cam.size=.62;cam.look_at_from_position(Vector3(0,.68,3.),Vector3(.025,.655,.54));await capture("Carl-bouquet-native-front-closed")
  pb._apply_mouth(1.,1.,0.);sway(sb,-.15);await capture("Carl-bouquet-native-front-open")
  cam.look_at_from_position(Vector3(1.6,.75,2.3),Vector3(.08,.64,.53));await capture("Carl-bouquet-native-three-quarter-open")
  cam.look_at_from_position(Vector3(-1.8,.68,2.1),Vector3(-.045,.64,.53));await capture("Carl-bouquet-native-left-open")
 print("CARL BOUQUET NATIVE ",good,"/",good+bad);quit(int(bad>0))
