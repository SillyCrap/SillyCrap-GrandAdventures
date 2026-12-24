extends SceneTree
const ROOT="res://assets/models/dimension_capture/beasts/niu_hu_crushing_chasm/"
var passed:=0
var failed:=0
func check(ok:bool,label:String)->void:
 if ok:passed+=1
 else:failed+=1
 print(("PASS " if ok else "FAIL ")+label)
func _initialize()->void:call_deferred("run")
func get_mats(sk:Skeleton3D,skin:Skin)->Array[Transform3D]:
 var spans:Array[Transform3D]=[]
 for i in skin.get_bind_count():
  var b=skin.get_bind_bone(i)
  if b<0:b=sk.find_bone(skin.get_bind_name(i))
  spans.append(sk.get_bone_global_pose(b)*skin.get_bind_pose(i))
 return spans
func one_vertex(i:int,v:PackedVector3Array,w:PackedFloat32Array,j:PackedInt32Array,spans:Array[Transform3D],stride:int)->Vector3:
 var p:=Vector3.ZERO
 for k in stride:
  var weight=w[i*stride+k]
  if weight>0.0000001:p+=((spans[j[i*stride+k]]*v[i])*weight)
 return p
func all_vertices(v:PackedVector3Array,w:PackedFloat32Array,j:PackedInt32Array,spans:Array[Transform3D],stride:int)->PackedVector3Array:
 var out:=PackedVector3Array();out.resize(v.size())
 for i in v.size():out[i]=one_vertex(i,v,w,j,spans,stride)
 return out
func grid_key(p:Vector3)->Vector3i:return Vector3i(round(p.x*10000),round(p.y*10000),round(p.z*10000))
func find_point(p:Vector3,grid:Dictionary,v:PackedVector3Array)->int:
 var key=grid_key(p)
 var best=-1;var dist=1.0
 for x in range(-1,2):
  for y in range(-1,2):
   for z in range(-1,2):
    var k=key+Vector3i(x,y,z)
    if grid.has(k):
     for i in grid[k]:
      var d=v[i].distance_squared_to(p)
      if d<dist:best=i;dist=d
 return best if dist<0.0000000025 else -1
func native_target(fix:Dictionary,t:float)->Dictionary:
 var points:Array[Vector3]=[];var support:Array[bool]=[true,true,true,true]
 for p in fix.ready_targets:points.append(Vector3(p[0],p[1],p[2]))
 for order_i in fix.walk_order.size():
  var idx:int=fix.walk_order[order_i];var progress:float=clamp((t-order_i*.25)/.25,0,1)
  var advance=progress*progress*(3-2*progress)
  points[idx].z+=fix.stride*advance
  if progress>0 and progress<1:points[idx].y+=fix.lift*4*progress*(1-progress);support[idx]=false
 return {"points":points,"support":support}
func audit_edges(pos:PackedVector3Array,rest:PackedVector3Array,inds:PackedInt32Array)->Dictionary:
 var valid=0;var severe=0;var peak=0.0
 for i in range(0,inds.size(),3):
  for k in 3:
   var a=inds[i+k];var b=inds[i+(k+1)%3];var length=rest[a].distance_to(rest[b])
   if length<.002:continue
   var ratio=pos[a].distance_to(pos[b])/length
   valid+=1;peak=maxf(peak,ratio)
   if ratio>1.6:severe+=1
 return {"peak":peak,"severe":severe,"edges":valid}
func run()->void:
 var fix=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"locomotion/niu_contact_fixture.json")) as Dictionary
 var p=load(ROOT+"locomotion/niu_hu_crushing_chasm_locomotion.gltf") as PackedScene
 var original=load(ROOT+"niu_hu_crushing_chasm.gltf") as PackedScene
 check(p!=null and original!=null,"separate locomotion and untouched original static scenes import")
 var node=p.instantiate() as Node3D;var orig=original.instantiate() as Node3D;root.add_child(node);root.add_child(orig);orig.visible=false
 var mi=node.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
 var sk=node.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
 var ap=node.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
 var source=orig.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
 var a=mi.mesh.surface_get_arrays(0)
 var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS];var j:PackedInt32Array=a[Mesh.ARRAY_BONES];var inds:PackedInt32Array=a[Mesh.ARRAY_INDEX]
 var stride=w.size()/v.size()
 check(inds.size()==source.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size() and inds.size()/3==180000,"same source triangles and rigged surface")
 check(sk.get_bone_count()==36 and stride==8,"corrected fitted 36-joint anatomy and native 8 weights")
 var mat=mi.mesh.surface_get_material(0) as StandardMaterial3D
 check(mat.albedo_texture.resource_path==(source.mesh.surface_get_material(0) as StandardMaterial3D).albedo_texture.resource_path and mat.albedo_texture.get_width()==2048,"same exact original source texture reference")
 var grid:Dictionary={}
 for i in v.size():
  var k=grid_key(v[i]);if not grid.has(k):grid[k]=[]
  grid[k].append(i)
 var contacts:Array[PackedInt32Array]=[]
 var found=0;var wanted=0
 for foot in fix.contacts:
  var index:=PackedInt32Array()
  for point in foot:
   wanted+=1
   var i=find_point(Vector3(point[0],point[1],point[2]),grid,v)
   if i>=0:index.append(i);found+=1
  contacts.append(index)
 check(found==wanted,"all "+str(wanted)+" original physical paw sample vertices mapped to native skin: "+str(found))
 if found!=wanted:
  quit(1);return
 # Preserve both existing preview clips; actual first-frame neutral and motion.
 for clip in ["Niu Hu — Idle Breathing","Niu Hu — Raised Paw Preview"]:
  check(ap.has_animation(clip),"prior clip retained "+clip)
  ap.play(clip);ap.seek(0,true);ap.pause();sk.force_update_all_bone_transforms()
  var neutral=all_vertices(v,w,j,get_mats(sk,mi.skin),stride)
  var err=0.0
  for i in v.size():err=maxf(err,neutral[i].distance_to(v[i]))
  check(err<.00025,clip+" neutral bind parity "+str(err))
  ap.play(clip);ap.seek(ap.get_animation(clip).length*.33,true);ap.pause();sk.force_update_all_bone_transforms()
  var moving=all_vertices(v,w,j,get_mats(sk,mi.skin),stride)
  var mm=0.0
  for i in v.size():mm=maxf(mm,moving[i].distance_to(neutral[i]))
  var ed=audit_edges(moving,neutral,inds)
  check(mm>.004 and ed.severe==0,clip+" native motion/strain "+str(ed))
 var clips=["Niu Hu — Grounded Ready Transition","Niu Hu — Contact Walk Preview"]
 for clip in clips:check(ap.has_animation(clip),"separate contact clip "+clip)
 var max_marker=0.0;var max_slide=0.0;var max_gap=0.0;var max_severe=0;var max_peak=0.0;var min_swing=100.0;var max_lift=0.0
 var max_ready_gap=0.0;var max_ready_marker=0.0;var ready_strain=0;var native_samples=0
 var show="render" in OS.get_cmdline_user_args()
 var camera:Camera3D=null
 if show:
  var env:=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("#293744");env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color.WHITE;env.environment.ambient_light_energy=.65;root.add_child(env)
  var light:=DirectionalLight3D.new();light.rotation_degrees=Vector3(-38,-40,0);light.light_energy=1.5;root.add_child(light)
  var floor_node:=MeshInstance3D.new();var floor_mesh:=PlaneMesh.new();floor_mesh.size=Vector2(4,4);floor_node.mesh=floor_mesh;floor_node.position.y=fix.ground_y-.006
  var fm:=StandardMaterial3D.new();fm.albedo_color=Color("#8c9499");fm.roughness=.9;floor_node.material_override=fm;root.add_child(floor_node)
  camera=Camera3D.new();root.add_child(camera);camera.position=Vector3(2.3,1.2,2.35);camera.look_at(Vector3(0,-.03,.08));camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.size=2.3;camera.current=true
 for clip in clips:
  var length=ap.get_animation(clip).length
  for frame in range(49):
   ap.play(clip);ap.seek(length*frame/48.0,true);ap.pause();sk.force_update_all_bone_transforms()
   var spans=get_mats(sk,mi.skin)
   var is_walk=clip==clips[1]
   if is_walk or frame>=24:
    var tar=native_target(fix,(frame/48.0) if is_walk else 0.0)
    for f in 4:
     var center=Vector3.ZERO;var low=100.0
     for i in contacts[f]:
      var pp=one_vertex(i,v,w,j,spans,stride);center+=pp;low=minf(low,pp.y)
     center/=contacts[f].size()
     var target:Vector3=tar.points[f]
     if tar.support[f]:
      var merr=center.distance_to(target);var horizontal=Vector2(center.x-target.x,center.z-target.z).length();var gap=absf(low-fix.ground_y)
      if is_walk:
       max_marker=maxf(max_marker,merr);max_slide=maxf(max_slide,horizontal);max_gap=maxf(max_gap,gap)
      else:
       max_ready_gap=maxf(max_ready_gap,gap);max_ready_marker=maxf(max_ready_marker,merr)
     elif is_walk:
      max_lift=maxf(max_lift,low-fix.ground_y);min_swing=minf(min_swing,low-fix.ground_y)
   if frame%4==0 or (is_walk and frame%4==2):
    var pos=all_vertices(v,w,j,spans,stride);var ed=audit_edges(pos,v,inds);native_samples+=1
    if is_walk:max_severe=maxi(max_severe,ed.severe);max_peak=maxf(max_peak,ed.peak)
    else:ready_strain=maxi(ready_strain,ed.severe)
    print("NATIVE STRAIN ",clip," frame ",frame+1," ",ed)
   if show and (not is_walk and frame==24 or is_walk and frame in [0,6,18,30,42,48]):
    await process_frame;await process_frame;await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png("res://niu_"+("walk_" if is_walk else "ready_")+str(frame+1)+".png")
 print("NATIVE CONTACT marker=",max_marker," horizontal_slide=",max_slide," floor_gap=",max_gap," swing_max=",max_lift," swing_min=",min_swing," ready_marker=",max_ready_marker," ready_gap=",max_ready_gap," strain_samples=",native_samples," walk_peak=",max_peak," severe=",max_severe," ready_severe=",ready_strain)
 check(max_ready_marker<.012 and max_ready_gap<.015,"four actual paws in ready contact")
 check(max_marker<.012 and max_slide<.012 and max_gap<.015,"walk planted-paw centroid/slide/ground clearance measured")
 check(max_lift>.025 and min_swing>-.015,"actual airborne paw swing, no excessive ground penetration")
 check(ready_strain==0 and max_severe==0,"all tested native ready/walk poses have zero >1.6x non-tiny edges")
 var apwalk=ap.get_animation(clips[1])
 ap.play(clips[1]);ap.seek(0,true);ap.pause();sk.force_update_all_bone_transforms();var start=sk.get_bone_global_pose(sk.find_bone("root")).origin
 var before:Array[Quaternion]=[]
 for b in sk.get_bone_count():before.append(sk.get_bone_pose_rotation(b))
 ap.play(clips[1]);ap.seek(apwalk.length,true);ap.pause();sk.force_update_all_bone_transforms();var finish=sk.get_bone_global_pose(sk.find_bone("root")).origin
 var seam=0.0
 for b in sk.get_bone_count():seam=maxf(seam,before[b].angle_to(sk.get_bone_pose_rotation(b)))
 var delta=finish-start
 check(seam<.002 and absf(delta.x)<.001 and absf(delta.y)<.001 and absf(delta.z-fix.stride)<.001,"full-cycle relative pose seam and exact root stride "+str(seam)+" "+str(delta))
 check(finish.z-start.z>.09 and finish.z-start.z<.16,"meaningful measured forward root travel "+str(finish.z-start.z))
 print("NIU_CONTACT_QA PASS=",passed," FAIL=",failed)
 quit(1 if failed else 0)
