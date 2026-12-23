extends SceneTree
## Native raw-source comparison of original and newly articulated tag. No
## actual Main/player fixture; verifies every original authored clip directly.
var good:=0
var bad:=0
var source_path:=""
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
func meshdata(actor)->Array:
 var result:Array=[]
 for m:MeshInstance3D in actor.find_children("*","MeshInstance3D",true,false):
  for si in m.mesh.get_surface_count():
   var a=m.mesh.surface_get_arrays(si);var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV];var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS];var j:PackedInt32Array=a[Mesh.ARRAY_BONES]
   result.append({"m":m,"v":v,"uv":uv,"w":w,"j":j,"ix":a[Mesh.ARRAY_INDEX],"stride":int(w.size()/v.size())})
 return result
func key(v:Vector3,uv:Vector2)->String:
 return str(v.snapped(Vector3.ONE*.000001))+"|"+str(uv.snapped(Vector2.ONE*.000001))
func triangles(data:Array)->Dictionary:
 var result:Dictionary={}
 for a in data:
  var ix:PackedInt32Array=a.ix
  for t in range(0,ix.size(),3):
   var keys:Array[String]=[]
   for j in 3:keys.append(key(a.v[ix[t+j]],a.uv[ix[t+j]]))
   var opts:Array[String]=[keys[0]+";"+keys[1]+";"+keys[2],keys[1]+";"+keys[2]+";"+keys[0],keys[2]+";"+keys[0]+";"+keys[1]];opts.sort()
   result[opts[0]]=result.get(opts[0],0)+1
 return result
func posed(d:Dictionary,rig:Skeleton3D)->PackedVector3Array:
 var m:MeshInstance3D=d.m;rig.force_update_all_bone_transforms()
 var mat:Array[Transform3D]=[]
 for i in m.skin.get_bind_count():
  var b:=rig.find_bone(m.skin.get_bind_name(i))
  if b<0:b=m.skin.get_bind_bone(i)
  mat.append(rig.get_bone_global_pose(b)*m.skin.get_bind_pose(i))
 var result:=PackedVector3Array();result.resize(d.v.size())
 for i in d.v.size():
  var q:=Vector3.ZERO
  for k in d.stride:
   var w:float=d.w[i*d.stride+k]
   if w>.000001:q+=(mat[d.j[i*d.stride+k]]*d.v[i])*w
  result[i]=q
 return result
func sample(a:Node3D,clip:String,frac:float)->void:
 var s:=sk(a);s.reset_bone_poses()
 var p:=anim(a);p.play(clip,0.);p.seek(p.get_animation(clip).length*frac,true);p.advance(0.);s.force_update_all_bone_transforms()
func visual(cam:Camera3D,name_:String)->void:
 for i in 4:await process_frame
 await RenderingServer.frame_post_draw
 check(root.get_texture().get_image().save_png(shots.path_join(name_+".png"))==OK,"actual native capture "+name_)
func run()->void:
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--source="):source_path=arg.trim_prefix("--source=")
  if arg.begins_with("--candidate="):candidate_path=arg.trim_prefix("--candidate=")
  if arg.begins_with("--shots="):shots=arg.trim_prefix("--shots=")
 var a:=raw(source_path);var b:=raw(candidate_path)
 check(a!=null and b!=null,"both exact raw assets import")
 if bad:quit(1);return
 root.add_child(a);root.add_child(b)
 var sa:=sk(a);var sb:=sk(b);var am:=meshdata(a);var bm:=meshdata(b)
 var expected_b:=19+int(sb.find_bone("carl_bouquet_head_sway")>=0)+int(sb.find_bone("carl_bouquet_jaw_sway")>=0)+int(sb.find_bone("carl_bell_chest_swing")>=0)+int(sb.find_bone("carl_bell_neck_swing")>=0)+int(sb.find_bone("carl_bell_left_swing")>=0)+int(sb.find_bone("carl_bell_right_swing")>=0)+int(sb.find_bone("carl_bell_clapper_swing")>=0)
 check(sa.get_bone_count()==18 and sb.get_bone_count()==expected_b,"all 18 previous controls and exactly one added")
 var tag:MeshInstance3D=b.find_child("CarlGoldEarTag",true,false);var tag_i:=-1;var body_i:=-1
 for i in bm.size():
  if bm[i].m==tag:tag_i=i
  elif bm[i].m.name not in ["CarlChampionRibbon","CarlMouthBouquet","CarlCollarBell","CarlBellClapper"]:body_i=i
 check(tag!=null and tag_i>=0 and body_i>=0 and tag.get_node_or_null(tag.skeleton)==sb,"actual separate native ear-tag mesh with same skeleton")
 if bad:quit(1);return
 var part:Dictionary=bm[tag_i]
 check(part.ix.size()==96 and part.stride==8 and tag.skin.get_bind_count()==expected_b,"32 original faces and exact retained 8-weight capability")
 check(triangles(am)==triangles(bm),"identical complete original 7,943 textured triangles and winding")
 var pivot:=sb.find_bone("carl_ear_tag_swing")
 check(pivot>=0 and sb.get_bone_parent(pivot)==sb.find_bone("head"),"independent measured head-child tag control")
 check(tag.get_active_material(0) is BaseMaterial3D and tag.get_active_material(0).albedo_texture!=null,"original textured tag")
 var weighterr:=0.
 for i in part.v.size():
  var sm:=0.
  for k in part.stride:sm+=part.w[i*part.stride+k]
  weighterr=maxf(weighterr,absf(1.-sm))
 check(weighterr<.0002,"normalized native skin")
 # Build exact indexed correspondences once. Compare all preexisting ordinary
 # body and ribbon vertices and shared tag seam through all authored clips.
 var oldmap:Dictionary={}
 for i in am.size():
  var d:Dictionary=am[i]
  for j in d.v.size():
   var k:=key(d.v[j],d.uv[j]);if not oldmap.has(k):oldmap[k]=[]
   oldmap[k].append(Vector2i(i,j))
 var links:Array=[]
 for d in bm:
  var l:Array=[]
  for j in d.v.size():l.append(oldmap.get(key(d.v[j],d.uv[j]),[]))
  links.append(l)
 var body_points:Dictionary={}
 for v:Vector3 in bm[body_i].v:body_points[str(v.snapped(Vector3.ONE*.000001))]=true
 var seam:Array[int]=[]
 for i in part.v.size():
  if body_points.has(str(part.v[i].snapped(Vector3.ONE*.000001))):seam.append(i)
 check(seam.size()>=6,"six welded tag/ear contacts represented in both native meshes")
 var max_body:=0.;var max_seam:=0.;var max_tag:=0.;var max_neutral:=0.;var actual_angle:=0.;var missing:=0
 var names:=anim(a).get_animation_list()
 check(names==anim(b).get_animation_list() and names.size()==9,"all nine original authored clips retained")
 for clip:String in names:
  var clip_angle:=0.
  for frac:float in [0.,.11,.31,.53,.88,1.]:
   sample(a,clip,frac);sample(b,clip,frac)
   # A later separately validated bouquet is neutral for historical tag parity.
   for name_ in ["carl_bouquet_head_sway","carl_bouquet_jaw_sway","carl_bell_chest_swing","carl_bell_neck_swing","carl_bell_left_swing","carl_bell_right_swing","carl_bell_clapper_swing"]:
    var k_:=sb.find_bone(name_)
    if k_>=0:sb.set_bone_pose_rotation(k_,Quaternion.IDENTITY)
   var ap:Array=[];for d in am:ap.append(posed(d,sa))
   var bp:Array=[];for d in bm:bp.append(posed(d,sb))
   clip_angle=maxf(clip_angle,sb.get_bone_pose_rotation(pivot).angle_to(Quaternion.IDENTITY))
   for mi in bm.size():
    for i in bm[mi].v.size():
     var mm:float=INF
     for ref:Vector2i in links[mi][i]:mm=minf(mm,bp[mi][i].distance_to(ap[ref.x][ref.y]))
     if not is_finite(mm):missing+=1;continue
     if mi!=tag_i:max_body=maxf(max_body,mm)
     elif i in seam:max_seam=maxf(max_seam,mm)
     else:max_tag=maxf(max_tag,mm)
   # Crucially check neutral tag control recombines original four weights
   # during arbitrary inherited poses, not only rest.
   sb.set_bone_pose_rotation(pivot,Quaternion.IDENTITY);var neutral:=posed(part,sb)
   for i in neutral.size():
    var mm:=INF
    for ref:Vector2i in links[tag_i][i]:mm=minf(mm,neutral[i].distance_to(ap[ref.x][ref.y]))
    max_neutral=maxf(max_neutral,mm)
  check(clip_angle>.025,"authored "+clip+" has new independent tag swing")
  actual_angle=maxf(actual_angle,clip_angle)
 print("Native max unchanged body/ribbon ",max_body," seam ",max_seam," independent tag ",max_tag," neutral recombined ",max_neutral," active rad ",actual_angle," missing ",missing)
 check(missing==0 and max_body<.0001 and max_seam<.0001,"all older source body/ribbon and attachment poses preserved")
 check(max_tag>.003 and max_neutral<.00012,"independent tag articulates and zero new angle returns exact old pose")
 # Direct native control; opposite mesh never receives this local command.
 sample(a,"idle",0.);sample(b,"idle",0.)
 var p0:=posed(part,sb);var m0:=posed(bm[body_i],sb);sb.set_bone_pose_rotation(pivot,Quaternion(Vector3.RIGHT,.25))
 var p1:=posed(part,sb);var m1:=posed(bm[body_i],sb);var dist:=0.;var contact:=0.
 for i in p0.size():
  dist=maxf(dist,p0[i].distance_to(p1[i]));if i in seam:contact=maxf(contact,p0[i].distance_to(p1[i]))
 check(dist>.003 and contact<.0001 and m0==m1,"isolated direct control moves tag, not attached ear or original body")
 print("Direct tag delta ",dist," attachment delta ",contact)
 if not shots.is_empty() and DisplayServer.get_name()!="headless":
  root.size=Vector2i(1440,900)
  var world:=WorldEnvironment.new();world.environment=Environment.new();world.environment.background_mode=Environment.BG_COLOR;world.environment.background_color=Color("#24303b");world.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;world.environment.ambient_light_color=Color("#e4eaf0");world.environment.ambient_light_energy=.7;root.add_child(world)
  for spec in [[Vector3(-45,-26,0),1.1],[Vector3(-25,135,0),.65]]:
   var light:=DirectionalLight3D.new();light.rotation_degrees=spec[0];light.light_energy=spec[1];root.add_child(light)
  var cam:=Camera3D.new();cam.projection=Camera3D.PROJECTION_ORTHOGONAL;root.add_child(cam);cam.make_current()
  sample(a,"idle",0.);sample(b,"idle",0.);a.position.x=-.40;b.position.x=.40
  cam.size=1.10;cam.look_at_from_position(Vector3(0,.73,3.2),Vector3(0,.72,.4))
  await visual(cam,"Carl-ear-tag-native-front")
  a.visible=false;b.position.x=0.;sample(b,"act",.12)
  cam.size=.72;cam.look_at_from_position(Vector3(1.6,.83,2.3),Vector3(.10,.73,.43))
  await visual(cam,"Carl-ear-tag-native-three-quarter")
  cam.look_at_from_position(Vector3(2.3,.76,.65),Vector3(.12,.73,.43))
  await visual(cam,"Carl-ear-tag-native-right")
 print("CARL TAG QUALITY ",good,"/",good+bad)
 quit(int(bad>0))
