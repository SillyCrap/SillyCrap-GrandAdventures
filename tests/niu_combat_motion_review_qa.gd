extends SceneTree
const GATE=preload("res://scripts/story/niu_capture_motion_contract.gd")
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

const REVIEW=ROOT+"motion_review/"
var ap:AnimationPlayer
var sk:Skeleton3D
func pose(clip:String,t:float)->void:
 ap.play(clip);ap.seek(t,true);ap.pause();sk.force_update_all_bone_transforms()
func pose_vector(clip:String,t:float)->Array:
 pose(clip,t)
 var out=[]
 for b in sk.get_bone_count():out.append([sk.get_bone_pose_position(b),sk.get_bone_pose_rotation(b),sk.get_bone_pose_scale(b)])
 return out
func pose_error(a:Array,b:Array)->float:
 var error=0.
 for i in a.size():
  error=maxf(error,a[i][0].distance_to(b[i][0]))
  error=maxf(error,a[i][1].angle_to(b[i][1]))
  error=maxf(error,a[i][2].distance_to(b[i][2]))
 return error
func run()->void:
 var fix=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"locomotion/niu_contact_fixture.json")) as Dictionary
 var p=load(ROOT+"locomotion/niu_hu_crushing_chasm_locomotion.gltf") as PackedScene
 var model=p.instantiate() as Node3D;root.add_child(model)
 var mi=model.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
 sk=model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
 ap=model.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
 check(not GATE.inspect(model,GATE.current_preview()).ready,"original GLTF alone still lacks combat motions")
 var lib=load(REVIEW+"niu_combat_motion_review.tres") as AnimationLibrary
 var manifest=JSON.parse_string(FileAccess.get_file_as_string(REVIEW+"niu_review_motion_manifest.json")) as Dictionary
 check(lib!=null and lib.get_animation_list().size()==4,"four separate newly authored native animation resources")
 if lib==null:quit(1);return
 ap.add_animation_library("NiuhuReview",lib)
 var audit=GATE.inspect(model,manifest)
 print("NATIVE NEW SOURCE AUDIT ",audit)
 check(audit.ready,"explicit new authored native moving roles and ordered marker coverage (review source only)")
 if not audit.ready:quit(1);return
 var a=mi.mesh.surface_get_arrays(0);var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS];var j:PackedInt32Array=a[Mesh.ARRAY_BONES];var inds:PackedInt32Array=a[Mesh.ARRAY_INDEX];var stride=w.size()/v.size()
 check(sk.get_bone_count()==36 and stride==8 and inds.size()/3==180000,"authentic original native rig and all 8 influences/180k triangles")
 var grid={}
 for i in v.size():
  var key=grid_key(v[i]);if not grid.has(key):grid[key]=[]
  grid[key].append(i)
 var contacts:Array[PackedInt32Array]=[]
 var found=0;var wanted=0
 for foot in fix.contacts:
  var index=PackedInt32Array()
  for point in foot:
   wanted+=1
   var ix=find_point(Vector3(point[0],point[1],point[2]),grid,v)
   if ix>=0:index.append(ix);found+=1
  contacts.append(index)
 check(found==wanted and found==848,"all original paw contact vertices mapped to weighted native skin")
 if found!=wanted:quit(1);return
 var ready:String=audit.roles.ready.clip
 var attack:String=audit.roles.attack.clip;var recoil:String=audit.roles.recoil.clip;var yield_clip:String=audit.roles.yield.clip;var stabilize:String=audit.roles.stabilize.clip
 var baseline=pose_vector(ready,ap.get_animation(ready).length)
 var attack_start=pose_vector(attack,0.);var attack_end=pose_vector(attack,ap.get_animation(attack).length)
 var recoil_start=pose_vector(recoil,0.);var recoil_end=pose_vector(recoil,ap.get_animation(recoil).length)
 var yield_start=pose_vector(yield_clip,0.);var yielded=pose_vector(yield_clip,ap.get_animation(yield_clip).length)
 var stabilize_start=pose_vector(stabilize,0.);var stabilize_end=pose_vector(stabilize,ap.get_animation(stabilize).length)
 var seam=maxf(pose_error(baseline,attack_start),maxf(pose_error(baseline,attack_end),maxf(pose_error(baseline,recoil_start),maxf(pose_error(baseline,recoil_end),pose_error(baseline,yield_start)))))
 var yielded_seam=maxf(pose_error(yielded,stabilize_start),pose_error(yielded,stabilize_end))
 print("NATIVE MOTION SEAMS ready ",seam," yielded ",yielded_seam)
 check(seam<.003 and yielded_seam<.003,"grounded ready attack/recoil/yield and yielded stabilization pose endpoints match")
 var head_index=sk.find_bone("head")
 pose(ready,ap.get_animation(ready).length);var head_rest=sk.get_bone_global_pose(head_index).origin
 var all_support_gap=0.;var support_slide=0.;var peak_lift=0.;var contact_gap=INF;var contact_off_gap=INF;var commit_gap=0.;var worst_edge=0.;var total_severe=0;var strain_samples=0;var foot_samples=0
 var head_moves={}
 var visible_moves={}
 var face_region=PackedInt32Array();var selected_joints={}
 for k in mi.skin.get_bind_count():
  var bone=mi.skin.get_bind_bone(k);if bone<0:bone=sk.find_bone(mi.skin.get_bind_name(k))
  if sk.get_bone_name(bone) in ["head","jaw","horn.L","horn.R","ear.L","ear.R"]:selected_joints[k]=true
 for i in v.size():
  var face_weight=0.
  for k in stride:
   if selected_joints.has(j[i*stride+k]):face_weight+=w[i*stride+k]
  if face_weight>.5:face_region.append(i)
 check(face_region.size()==61914,"actual original skin head/horn/jaw/ear visible region has 61,914 weighted vertices")
 var recoil_peak=0.;var recoil_settled_gap=INF
 for role:String in ["attack","recoil","yield","stabilize"]:
  var clip:String=audit.roles[role].clip
  var length:float=ap.get_animation(clip).length
  var times:Array[float]=[]
  for frame:int in range(ceili(length*60.)+1):times.append(minf(frame/60.,length))
  for mark:Array in audit.roles[role].markers:
   if float(mark[1]) not in times:times.append(float(mark[1]))
  times.sort()
  var head_max=0.;var role_edge=0.;var role_severe=0;var visible_peak=0.
  pose(clip,0.);var role_baseline=all_vertices(v,w,j,get_mats(sk,mi.skin),stride)
  for n:int in times.size():
   var t:float=times[n];pose(clip,t);var spans=get_mats(sk,mi.skin)
   head_max=maxf(head_max,head_rest.distance_to(sk.get_bone_global_pose(head_index).origin))
   for f:int in 4:
    var center=Vector3.ZERO;var low=INF
    for i:int in contacts[f]:
     var position=one_vertex(i,v,w,j,spans,stride);center+=position;low=minf(low,position.y)
    center/=contacts[f].size();var gap=low-float(fix.ground_y)
    if role=="attack" and f==1:
     peak_lift=maxf(peak_lift,gap)
     if absf(t-.78)<.000001:commit_gap=gap
     if absf(t-.94)<.000001:contact_gap=gap
     if absf(t-1.1)<.000001:contact_off_gap=gap
     if t>.14 and t<.94:continue
    if role=="recoil" and f==1:
     recoil_peak=maxf(recoil_peak,gap)
     if absf(t-length)<.000001:recoil_settled_gap=gap
     # Intentional small left-fore-paw unload during recoil, while
     # all three other paws remain in native support.
     if t>.045 and t<.43 and gap>.012:continue
    all_support_gap=maxf(all_support_gap,absf(gap))
    var target:Vector3=Vector3(fix.ready_targets[f][0],fix.ready_targets[f][1],fix.ready_targets[f][2])
    support_slide=maxf(support_slide,Vector2(center.x-target.x,center.z-target.z).length());foot_samples+=1
   # All original non-tiny edges at representative full native poses,
   # plus exact authored events. Skin contact itself is 60Hz above.
   if n%12==0 or n==times.size()-1 or (role=="attack" and (absf(t-.78)<.000001 or absf(t-.94)<.000001)):
    var positions=all_vertices(v,w,j,spans,stride);var row=audit_edges(positions,v,inds)
    strain_samples+=1;role_edge=maxf(role_edge,row.peak);role_severe+=row.severe
    var visible_displacement=PackedFloat32Array()
    for idx in face_region:visible_displacement.append(positions[idx].distance_to(role_baseline[idx]))
    visible_displacement.sort()
    visible_peak=maxf(visible_peak,visible_displacement[int(visible_displacement.size()*.95)])
  visible_moves[role]=visible_peak
  worst_edge=maxf(worst_edge,role_edge);total_severe+=role_severe
  head_moves[role]=head_max
  print("NATIVE ROLE ",role," max head pivot displacement ",head_max," max sampled visible face/horn region p95 ",visible_peak," peak edge ",role_edge," severe sampled instances ",role_severe)
 print("NATIVE NEW WEIGHTED FOOT SUPPORT ",foot_samples," max gap ",all_support_gap," max lateral drift ",support_slide," attack paw peak ",peak_lift," commit ",commit_gap," contact_on ",contact_gap," contact_off ",contact_off_gap)
 print("NATIVE NEW STRAIN full-edge samples ",strain_samples," worst edge ratio ",worst_edge," severe ",total_severe)
 check(all_support_gap<.020 and support_slide<.015,"actual planted paw support retained across all four new 60Hz motions")
 check(peak_lift>.09 and commit_gap>.09,"new left paw genuinely anticipates airborne rather than an idle alias")
 check(absf(contact_gap)<.012 and absf(contact_off_gap)<.012 and commit_gap-contact_gap>.075,"actual stamped paw lands at explicit authored contact-on/off markers")
 print("NATIVE RECOIL actual left-paw unloading ",recoil_peak," settled floor gap ",recoil_settled_gap)
 check(recoil_peak>.035 and absf(recoil_settled_gap)<.012,"actual recoil unloads/returns left paw while remaining three keep contact")
 # The visibly weighted face/horn region is measured relative to each
 # motion's own native start pose, not the pivot location. Centimetre
 # thresholds are deliberately restrained for this 1.7m fitted model.
 check(visible_moves.attack>.05 and visible_moves.recoil>.045 and visible_moves.yield>.025 and visible_moves.stabilize>.018,"measured visible face/horn skin deformation: attack/recoil/yield/stabilization all have real silhouette motion")
 check(total_severe==0 and worst_edge<1.6,"all tested actual native 180k-triangle source skin full edges below 1.6x")
 model.free();sk=null;ap=null;lib=null;p=null;mi=null
 await process_frame
 print("NIU AUTHORED MOTION QA PASS=",passed," FAIL=",failed)
 quit(1 if failed else 0)
