extends SceneTree
## Exact native source and actual production Pet/Npc behavior on an isolated floor.
## Diagnostic composed flip poses are the real CarlJump modifier, not gameplay inputs.
const PATH="res://assets/models/folk/carl.glb"
var pass_count:=0
var failures:=0
var scenes:Array[PackedScene]=[]
var src_path:=""
var candidate_path:=""
var shots:=""
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
 if ok:pass_count+=1;print("PASS ",label)
 else:failures+=1;printerr("FAIL ",label)
func ticks(n:int)->void:
 for i in n:await physics_frame
func raw(path:String)->PackedScene:
 var doc:=GLTFDocument.new();var state:=GLTFState.new()
 if doc.append_from_file(path,state)!=OK:return null
 var node=doc.generate_scene(state)
 var scene:=PackedScene.new()
 if node==null or scene.pack(node)!=OK:return null
 node.free();scenes.append(scene);return scene
func install(s:PackedScene)->void:
 s.take_over_path(PATH)
 # Raw imported runtime meshes have empty resource paths, so test process
 # must clear the shared per-path muzzle variant between distinct revisions.
 load("res://scripts/muzzle_shapes.gd")._variants.clear()
func actor(s:PackedScene,seat:String,at:Vector3,disabled:bool)->Node3D:
 install(s)
 var pet=load("res://scripts/pet.gd").new();pet.setup(Characters.named("Carl"),seat)
 if disabled:pet.process_mode=Node.PROCESS_MODE_DISABLED
 root.add_child(pet);pet.global_position=at;return pet
func rig(owner)->Skeleton3D:
 return owner.model.find_children("*","Skeleton3D",true,false)[0]
func ribbon(owner)->MeshInstance3D:
 return owner.model.find_child("CarlChampionRibbon",true,false) as MeshInstance3D
func triangles(owner)->Dictionary:
 var result:Dictionary={}
 for m:MeshInstance3D in owner.model.find_children("*","MeshInstance3D",true,false):
  if m.mesh==null:continue
  for si in m.mesh.get_surface_count():
   var a=m.mesh.surface_get_arrays(si);var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV];var n:PackedVector3Array=a[Mesh.ARRAY_NORMAL];var ix:PackedInt32Array=a[Mesh.ARRAY_INDEX]
   for i in range(0,ix.size(),3):
    var parts:Array[String]=[]
    for k in 3:
     var j:=ix[i+k]
     parts.append(str(v[j].snapped(Vector3.ONE*.000001))+"|"+str(uv[j].snapped(Vector2.ONE*.000001)))
    var a1:=parts[0]+";"+parts[1]+";"+parts[2];var a2:=parts[1]+";"+parts[2]+";"+parts[0];var a3:=parts[2]+";"+parts[0]+";"+parts[1]
    var keys:Array[String]=[a1,a2,a3];keys.sort();var key:=keys[0]
    result[key]=result.get(key,0)+1
 return result
func mesh(owner)->MeshInstance3D:
 return owner.model.find_children("*","MeshInstance3D",true,false)[0]
func skindata(owner,m:MeshInstance3D=null)->Dictionary:
 if m==null:m=mesh(owner)
 var a:=m.mesh.surface_get_arrays(0);var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var inds:PackedInt32Array=a[Mesh.ARRAY_INDEX]
 var edge:Dictionary={}
 for i in range(0,inds.size(),3):
  for k in 3:
   var x:=inds[i+k];var y:=inds[i+(k+1)%3]
   var k2:=Vector2i(mini(x,y),maxi(x,y))
   if not edge.has(k2):
    var d:=v[x].distance_to(v[y])
    if d>.008:edge[k2]=d
 return {"v":v,"j":a[Mesh.ARRAY_BONES],"w":a[Mesh.ARRAY_WEIGHTS],"m":m,"sk":rig(owner),"edge":edge}
func poses(d:Dictionary)->PackedVector3Array:
 var sk:Skeleton3D=d.sk;var m:MeshInstance3D=d.m;sk.force_update_all_bone_transforms()
 var matrices:Array[Transform3D]=[]
 for i in m.skin.get_bind_count():
  var b:=sk.find_bone(m.skin.get_bind_name(i));if b<0:b=m.skin.get_bind_bone(i)
  matrices.append(sk.get_bone_global_pose(b)*m.skin.get_bind_pose(i))
 var width:=int(d.j.size()/d.v.size());var out:=PackedVector3Array();out.resize(d.v.size())
 for i in d.v.size():
  var pos:=Vector3.ZERO
  for k in width:
   var w:float=d.w[i*width+k]
   if w>.000001:pos+=(matrices[d.j[i*width+k]]*d.v[i])*w
  out[i]=pos
 return out
func metric(d:Dictionary)->Vector2:
 var p:=poses(d);var mx:=0.;var high:=0
 for e:Vector2i in d.edge:
  var ratio:float=p[e.x].distance_to(p[e.y])/d.edge[e]
  mx=maxf(mx,ratio);high+=int(ratio>1.6)
 return Vector2(mx,high)
func rest(d:Dictionary)->float:
 var p:=poses(d);var err:=0.
 for i in p.size():err=maxf(err,p[i].distance_to(d.v[i]))
 return err
func actual_pose(owner,phase:int,frac:float)->void:
 var sk:=rig(owner);owner.anim.stop();sk.reset_bone_poses()
 var jump=owner._carl_jump
 jump.phase=phase;jump.turn_time=.42;jump.age=frac*.42;jump.pose_weight=frac if phase!=2 else 1.
 # For kick/settle, direct weight sweep uses precisely the production joint tables.
 if phase!=2:jump.age=.04
 jump._process_modification_with_delta(1./60.);sk.force_update_all_bone_transforms()
func make_view()->Camera3D:
 root.size=Vector2i(1400,840)
 var env:=WorldEnvironment.new();env.environment=Environment.new()
 env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("#24303b")
 env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color("#d6e5f2");env.environment.ambient_light_energy=.7
 root.add_child(env)
 for spec in [[Vector3(-36,-23,0),1.1],[Vector3(-25,145,0),.6]]:
  var l:=DirectionalLight3D.new();l.rotation_degrees=spec[0];l.light_energy=spec[1];root.add_child(l)
 var cam:=Camera3D.new();cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=2.75;root.add_child(cam);cam.look_at_from_position(Vector3(0,.7,6),Vector3(0,.7,0));cam.make_current()
 return cam
func capture(name_:String)->void:
 for i in 3:await process_frame
 await RenderingServer.frame_post_draw
 check(root.get_texture().get_image().save_png(shots.path_join(name_+".png"))==OK,"native visual "+name_)
func run()->void:
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--source="):src_path=arg.trim_prefix("--source=")
  if arg.begins_with("--candidate="):candidate_path=arg.trim_prefix("--candidate=")
  if arg.begins_with("--shots="):shots=arg.trim_prefix("--shots=")
 if candidate_path.is_empty():candidate_path=PATH
 if src_path.is_empty():src_path=candidate_path
 var before:=raw(src_path);var after:=raw(candidate_path)
 check(before!=null and after!=null,"raw importer generated two exact source scenes")
 if failures:quit(1);return
 var a=actor(before,"p1_",Vector3(-1.15,0,0),true)
 var b=actor(after,"p2_",Vector3(1.15,0,0),true)
 await process_frame
 var sa:=rig(a);var sb:=rig(b)
 var expected_b:=26+int(sb.find_bone("carl_ear_tag_swing")>=0)+int(sb.find_bone("carl_bouquet_head_sway")>=0)+int(sb.find_bone("carl_bouquet_jaw_sway")>=0)+int(sb.find_bone("carl_bell_chest_swing")>=0)+int(sb.find_bone("carl_bell_neck_swing")>=0)+int(sb.find_bone("carl_bell_left_swing")>=0)+int(sb.find_bone("carl_bell_right_swing")>=0)+int(sb.find_bone("carl_bell_clapper_swing")>=0)+int(sb.find_bone("carl_bird_chest_bob")>=0)+int(sb.find_bone("carl_bird_neck_bob")>=0)+int(sb.find_bone("carl_bird_head_bob")>=0)+int(sb.find_bone("carl_bird_look")>=0)+int(sb.find_bone("carl_bird_tail_flick")>=0)
 check(sa.get_bone_count()==25 and sb.get_bone_count()==expected_b and sa!=sb,"both actual Pet rigs retain all 25 previous controls plus one new independent ribbon")
 check(mesh(a).skin.get_bind_count()==25 and mesh(b).skin.get_bind_count()==expected_b,"all runtime articulations bind")
 var da:=skindata(a);var db:=skindata(b)
 check(ribbon(a)==null and ribbon(b)!=null,"actual extracted native Carl award ribbon")
 var ta:=triangles(a);var tb:=triangles(b);print("Native triangle multiset counts ",ta.size()," ",tb.size());check(ta==tb,"exact original native textured triangle/winding multiset (positions and UVs)")
 var r:=ribbon(b)
 check(r.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()==900 and r.get_node_or_null(r.skeleton)==sb and r.skin.get_bind_count()==expected_b,"300 authentic ribbon triangles, same production skin")
 check(sb.get_bone_parent(sb.find_bone("carl_ribbon_flutter"))==sb.find_bone("head"),"fitted independent child of correct head")
 var dr:=skindata(b,r)
 sb.reset_bone_poses();var rest_r:=poses(dr);var rest_body:=poses(db)
 var bi:=sb.find_bone("carl_ribbon_flutter");sb.set_bone_pose_rotation(bi,Quaternion(Vector3.FORWARD,.18));var bent_r:=poses(dr);var bent_body:=poses(db)
 var delta:=0.;var mounted_delta:=0.
 for i in rest_r.size():
  delta=maxf(delta,rest_r[i].distance_to(bent_r[i]))
  if dr.v[i].y>.68:mounted_delta=maxf(mounted_delta,rest_r[i].distance_to(bent_r[i]))
 check(delta>.004 and mounted_delta<.00001 and bent_body==rest_body,"isolated ribbon tips articulate; mount and entire cow body remain fixed")
 print("Ribbon independent travel ",delta," mounted error ",mounted_delta)
 check(r.get_active_material(0) is BaseMaterial3D and r.get_active_material(0).albedo_texture!=null,"authored ribbon texture retained")
 r.visible=false;check(mesh(b).visible and mesh(a).visible and not r.visible,"ribbon can be selected or hidden without cow body or other seat");r.visible=true
 sa.reset_bone_poses();sb.reset_bone_poses()
 var ra:=rest(da);var rb:=rest(db)
 print("Rest errors ",ra," ",rb," vertices ",da.v.size()," ",db.v.size()," edges ",da.edge.size()," ",db.edge.size())
 check(ra<.00012 and rb<.00012,"unchanged geometry and actual native bind-rest")
 var beforemax:=0.;var aftermax:=0.;var beforehigh:=0;var afterhigh:=0
 for phase in [1,2,3]:
  for i in range(13):
   actual_pose(a,phase,float(i)/12.);actual_pose(b,phase,float(i)/12.)
   var m0:=metric(da);var m1:=metric(db)
   beforemax=maxf(beforemax,m0.x);aftermax=maxf(aftermax,m1.x)
   beforehigh+=int(m0.y);afterhigh+=int(m1.y)
 print("CARL NATIVE MODIFIER 39 samples before ",beforemax," count ",beforehigh," after ",aftermax," count ",afterhigh)
 check(aftermax<=beforemax+.001 and afterhigh<=beforehigh,"actual production kick/flip/settle strain no aggregate regression")
 check(afterhigh==beforehigh and absf(aftermax-beforemax)<.001,"same body deformation across original 39 kick/flip poses")
 # Real visual using current Pet geometry on both sides; disable processing and manually pose.
 if not shots.is_empty() and DisplayServer.get_name()!="headless":
  make_view()
  for pet in [a,b]:
   pet.model_root.rotation.y=deg_to_rad(75.)
  for i in 2:
   var l:=Label3D.new();l.position=Vector3(-1.15+2.30*i,.12,1.);l.font_size=38;l.pixel_size=.0035;l.outline_size=6;l.text="PRIOR" if i==0 else "RIBBON SEPARATED";root.add_child(l)
  sa.reset_bone_poses();sb.reset_bone_poses();await capture("Carl - Native rest")
  actual_pose(a,2,.5);actual_pose(b,2,.5);await capture("Carl - Native tuck")
  actual_pose(a,1,1.);actual_pose(b,1,1.);await capture("Carl - Native kick")
  sa.reset_bone_poses();sb.reset_bone_poses();ribbon(b).visible=false
  await capture("Carl - Ribbon hidden")
 a.free();b.free()
 # Actual candidate source NPC with preserved 17-joint role and source clips.
 install(after)
 var npc=load("res://scripts/npc.gd").new()
 npc.setup({"name":"Carl","role":"carl","model":"carl","height":1.35,"at":Vector3.ZERO,"vary":false},null)
 npc.process_mode=Node.PROCESS_MODE_DISABLED;root.add_child(npc)
 var nsk:=rig(npc)
 var npc_expected:=18+int(nsk.find_bone("carl_ear_tag_swing")>=0)+int(nsk.find_bone("carl_bouquet_head_sway")>=0)+int(nsk.find_bone("carl_bouquet_jaw_sway")>=0)+int(nsk.find_bone("carl_bell_chest_swing")>=0)+int(nsk.find_bone("carl_bell_neck_swing")>=0)+int(nsk.find_bone("carl_bell_left_swing")>=0)+int(nsk.find_bone("carl_bell_right_swing")>=0)+int(nsk.find_bone("carl_bell_clapper_swing")>=0)+int(nsk.find_bone("carl_bird_chest_bob")>=0)+int(nsk.find_bone("carl_bird_neck_bob")>=0)+int(nsk.find_bone("carl_bird_head_bob")>=0)+int(nsk.find_bone("carl_bird_look")>=0)+int(nsk.find_bone("carl_bird_tail_flick")>=0)
 check(nsk.get_bone_count()==npc_expected and mesh(npc).skin.get_bind_count()==npc_expected,"real Carl NPC retains 17 original controls and one ribbon control")
 for clip in ["idle","walk","run","act"]:
  check(npc.anim.has_animation(clip),"NPC retained "+clip)
  if npc.anim.has_animation(clip):
   npc.anim.play(clip,0.);npc.anim.seek(npc.anim.get_animation(clip).length*.41,true)
   check(nsk.get_bone_global_pose(nsk.find_bone("frontlower.L")).origin.is_finite(),"NPC "+clip+" has finite pose")
 # Sample actual installed NPC clips, not a synthetic scene.
 var nb:=nsk.find_bone("carl_ribbon_flutter")
 for clip in ["idle","walk","run","act"]:
  npc.anim.play(clip,0.);npc.anim.seek(.042,true);var q0:=nsk.get_bone_pose_rotation(nb);npc.anim.seek(npc.anim.get_animation(clip).length*.23,true)
  check(q0.angle_to(nsk.get_bone_pose_rotation(nb))>.025,"actual NPC clip animates independent ribbon: "+clip)
 npc.free()
 var floor:=StaticBody3D.new();var shape:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(100,1,100);shape.shape=box;floor.add_child(shape);root.add_child(floor)
 var p=actor(after,"p1_",Vector3(-9,1.2,-5),false)
 var q=actor(after,"p2_",Vector3(-9,1.2,5),false)
 for pet in [p,q]:
  pet.controlled=true;pet.forced={"move":Vector3.ZERO};pet.facing=Vector3.RIGHT
 await ticks(50)
 var r1:=ribbon(p);var r2:=ribbon(q);check(r1!=r2 and r1!=null and r2!=null,"independent live player ribbon meshes")
 check(p.is_on_floor() and q.is_on_floor(),"both independent actors grounded")
 var collision:Transform3D=p.col.transform
 p.forced={"move":Vector3.RIGHT*.24}
 var walk_peak:=0.;var psk:=rig(p);var rb_idx:=psk.find_bone("carl_ribbon_flutter")
 for i in 24:
  await physics_frame
  walk_peak=maxf(walk_peak,psk.get_bone_pose_rotation(rb_idx).angle_to(Quaternion.IDENTITY))
 check(walk_peak>.04,"actual playable authored walk animates ribbon")
 check(p.cur_anim=="walk" and q.cur_anim=="idle","native playable walk / other idle")
 p.forced={"move":Vector3.RIGHT*.89}
 var run_peak:=0.
 for i in 28:
  await physics_frame
  run_peak=maxf(run_peak,psk.get_bone_pose_rotation(rb_idx).angle_to(Quaternion.IDENTITY))
 check(run_peak>.07,"actual playable authored run animates ribbon")
 print("Live ribbon peaks walk/run ",walk_peak," ",run_peak)
 check(p.cur_anim=="run" and q.cur_anim=="idle","native playable run / other idle")
 p.forced={"move":Vector3.ZERO};await ticks(30)
 var base:float=p.global_position.y;var other_at:Vector3=q.global_position
 p.forced={"move":Vector3.ZERO,"jump":true,"hold":true};await ticks(5)
 check(p._carl_jump.phase==1 and q._carl_jump.phase==0,"owner first kick only")
 p.forced.jump=true;await ticks(2)
 check(p._carl_jump.phase==2,"owner second jump starts true flip")
 var peak:=0.;var spin:=0.;var plant:=false
 for i in range(95):
  await physics_frame;peak=maxf(peak,p.global_position.y-base)
  if p._carl_jump.phase==2:spin=minf(spin,p._carl_jump.pitch)
  if p._carl_jump.phase==3:plant=plant or (p.is_on_floor() and p._carl_jump.pitch<-.5)
 check(peak>2.3 and spin<-TAU and plant and p.is_on_floor() and p._carl_jump.phase==0,"true full flip, hind plant, grounded settle")
 check(p.col.transform.is_equal_approx(collision) and q.global_position.distance_to(other_at)<.1 and q._carl_jump.phase==0,"independent controller/collision unchanged")
 p.free();q.free();floor.free()
 print("CARL RIBBON QUALITY ",pass_count,"/",pass_count+failures);quit(int(failures>0))

