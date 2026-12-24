extends SceneTree
var passed:=0
var failed:=0
func check(ok:bool,label:String)->void:
 if ok: passed+=1
 else: failed+=1
 print(("PASS " if ok else "FAIL ")+label)
func _initialize()->void: call_deferred("run")
func skin_vertices(v:PackedVector3Array,w:PackedFloat32Array,j:PackedInt32Array,sk:Skeleton3D,skin:Skin)->PackedVector3Array:
 var spans:Array[Transform3D]=[]
 for b in skin.get_bind_count():
  var bone=skin.get_bind_bone(b)
  if bone<0: bone=sk.find_bone(skin.get_bind_name(b))
  spans.append(sk.get_bone_global_pose(bone)*skin.get_bind_pose(b))
 var stride=w.size()/v.size()
 var out:=PackedVector3Array();out.resize(v.size())
 for i in v.size():
  var p:=Vector3.ZERO
  for k in stride:
   var weight=w[i*stride+k]
   if weight>0.0000001:p+=((spans[j[i*stride+k]]*v[i])*weight)
  out[i]=p
 return out
func run()->void:
 var args=OS.get_cmdline_user_args()
 var id=args[0]
 var static_path="res://assets/models/dimension_capture/beasts/"+id+"/"+id+".gltf"
 var rig_path="res://assets/models/dimension_capture/beasts/"+id+"/rig/"+id+"_motion.gltf"
 var first_rig=load("res://assets/models/dimension_capture/beasts/"+id+"/rig/"+id+"_rig.gltf") as PackedScene
 check(first_rig!=null,"first-pass original rig still imports independently")
 var orig=load(static_path) as PackedScene
 var pack=load(rig_path) as PackedScene
 check(orig!=null and pack!=null,"untouched static and rigged resource both import")
 if orig==null or pack==null:quit(1);return
 var old=orig.instantiate();var node=pack.instantiate()
 root.add_child(old);root.add_child(node)
 var meshes=node.find_children("*","MeshInstance3D",true,false)
 var sks=node.find_children("*","Skeleton3D",true,false)
 var aps=node.find_children("*","AnimationPlayer",true,false)
 check(meshes.size()==1 and sks.size()==1 and aps.size()==1,"one native mesh, skeleton and animation player")
 if meshes.size()!=1 or sks.size()!=1 or aps.size()!=1:quit(1);return
 var mi=meshes[0] as MeshInstance3D;var sk=sks[0] as Skeleton3D;var ap=aps[0] as AnimationPlayer
 var src=old.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
 var a=mi.mesh.surface_get_arrays(0);var b=src.mesh.surface_get_arrays(0)
 var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var indices:PackedInt32Array=a[Mesh.ARRAY_INDEX]
 var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS];var j:PackedInt32Array=a[Mesh.ARRAY_BONES]
 var stride=w.size()/v.size()
 check(indices.size()==b[Mesh.ARRAY_INDEX].size(),"exact original triangle count "+str(indices.size()/3))
 check(stride==8 or stride==4,"native skin array coverage "+str(stride))
 var finite=true;var maxerr=0.0
 var counts:=PackedInt32Array();counts.resize(sk.get_bone_count())
 for i in v.size():
  var total=0.0
  for k in stride:
   var p=i*stride+k
   if not is_finite(w[p]) or w[p]<0 or j[p]<0 or j[p]>=mi.skin.get_bind_count():finite=false
   total+=w[p]
   if w[p]>.08 and j[p]<counts.size():counts[j[p]]+=1
  maxerr=maxf(maxerr,absf(total-1.0))
 check(finite and maxerr<.003,"finite normalized actual Godot skin weights, max err "+str(maxerr))
 check(sk.get_bone_count()==45,"fitted named joint controls "+str(sk.get_bone_count()))
 for i in sk.get_bone_count():print("JOINT ",sk.get_bone_name(i)," weighted vertices >.08 ",counts[i])
 var mat=mi.mesh.surface_get_material(0) as StandardMaterial3D
 check(mat!=null and mat.albedo_texture!=null and mat.albedo_texture.get_size()==Vector2(2048,2048),"original source 2K material")
 check(mat.albedo_texture.get_image().has_mipmaps(),"native lossless mipmapped texture")
 var clips=ap.get_animation_list()
 var actual_clips:Array[String]=[]
 for c in clips:
  if c!="RESET":actual_clips.append(c)
 check(actual_clips.size()==4,"native distinct readiness clips "+str(actual_clips))
 var show=args.size()>1 and args[1]=="render"
 if show:
  var env:=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("#293744");env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color.WHITE;env.environment.ambient_light_energy=.5;root.add_child(env)
  var light:=DirectionalLight3D.new();light.rotation_degrees=Vector3(-35,-35,0);light.light_energy=1.5;root.add_child(light)
  var camera:=Camera3D.new();root.add_child(camera);var bounds=src.global_transform*src.get_aabb();var center=bounds.get_center();var radius=bounds.size.length();camera.position=center+Vector3(1.3,.65,1.8).normalized()*radius*1.65;camera.look_at(center);camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.size=radius*.92;camera.current=true
 old.visible=false
 for c in actual_clips:
  var clip=ap.get_animation(c)
  ap.play(c);ap.seek(0,true);ap.pause();sk.force_update_all_bone_transforms()
  var neutral=skin_vertices(v,w,j,sk,mi.skin)
  var neutralerr=0.0
  for i in v.size():neutralerr=maxf(neutralerr,(neutral[i]-v[i]).length())
  check(neutralerr<.00025,c+" neutral bind vertex parity "+str(neutralerr))
  var advanced=c.contains("Scan") or c.contains("Wingbeat")
  var fractions=[.1,.2,.25,.33,.5,.67,.75,.8,.9] if advanced else [.16,.33,.5,.67,.83]
  for fraction in fractions:
   var time=clip.length*fraction
   ap.play(c);ap.seek(time,true);ap.pause();sk.force_update_all_bone_transforms()
   var pose=skin_vertices(v,w,j,sk,mi.skin);var motion=0.0
   for i in v.size(): motion=maxf(motion,(pose[i]-neutral[i]).length())
   check(motion>.004 or (fraction==.5 and c.contains("Idle")),c+" at "+str(fraction)+" actual skinned surface moves "+str(motion))
   var severe=0;var compressed=0;var peak=0.0;var floor_ratio=10.0;var valid=0
   for i in range(0,indices.size(),3):
    for k in 3:
     var p=indices[i+k];var q=indices[i+(k+1)%3];var length=(neutral[p]-neutral[q]).length()
     if length<.002:continue
     var ratio=(pose[p]-pose[q]).length()/length
     peak=maxf(peak,ratio);floor_ratio=minf(floor_ratio,ratio);valid+=1
     if ratio>1.6:severe+=1
     if ratio<.6:compressed+=1
   print("NATIVE EDGE ",c," fraction=",fraction," peak=",peak," min=",floor_ratio," severe=",severe," compressed=",compressed," measured=",valid)
   check(severe==0 and compressed==0,c+" at "+str(fraction)+" no measured edge stretch >1.6x or collapse <.6x")
   if show and advanced and (fraction==.25 or fraction==.75):
    await process_frame;await process_frame;await RenderingServer.frame_post_draw
    var image=root.get_texture().get_image();check(image.save_png("res://"+id+"_"+c.replace(" ","_")+"_"+str(fraction)+".png")==OK,c+" native pose rendered")
  if advanced:
   ap.play(c);ap.seek(clip.length,true);ap.pause();sk.force_update_all_bone_transforms()
   var final_pose=skin_vertices(v,w,j,sk,mi.skin);var closure=0.0
   for i in v.size():closure=maxf(closure,(final_pose[i]-neutral[i]).length())
   check(closure<.0003,c+" native cycle closure "+str(closure))
 print("CAPTURE_RIG_QA ",id," PASS=",passed," FAIL=",failed)
 quit(1 if failed else 0)
