extends SceneTree
## Actual imported original crane source, five distinct authored suspended
## native clips, dense full weighted edges and actual source surface motion.
## No grounded gait, bridge choice, attack contact, Battle or receipt.
const ROOT="res://assets/models/dimension_capture/beasts/shadow_wing_crane_xianhe/"
const SOURCE=ROOT+"rig/shadow_wing_crane_xianhe_motion.gltf"
const LIB=ROOT+"motion_review/xianhe_hover_combat_motion_review.tres"
const READY="Xianhe — Idle Watchful Breath"
const BEAK="XianheReview/Xianhe — Suspended Beak Lunge Study"
const WING="XianheReview/Xianhe — Left Wing Rake Study"
const RECOIL="XianheReview/Xianhe — Suspended Recoil Study"
const YIELD="XianheReview/Xianhe — Yielding Long-Neck Bow Study"
const STABILIZE="XianheReview/Xianhe — Suspended Talisman Breath Study"
var good=0
var bad=0
var ap:AnimationPlayer
var sk:Skeleton3D
var mi:MeshInstance3D
var verts:PackedVector3Array
var weights:PackedFloat32Array
var joints:PackedInt32Array
var indices:PackedInt32Array
var stride:int
var patch_indices:Dictionary={}
var original:PackedVector3Array
var rest_edges:PackedFloat32Array
func _initialize():
 create_timer(900.).timeout.connect(quit.bind(2));call_deferred("run")
func check(ok:bool,label:String):
 good+=int(ok);bad+=int(not ok);print("XIANHE NATIVE MOTION ","PASS " if ok else "FAIL ",label)
func run():
 var model=(load(SOURCE) as PackedScene).instantiate() as Node3D;root.add_child(model)
 sk=model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D;ap=model.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
 mi=model.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
 var expected=[READY,"Xianhe — Wing and Feather Preview","Xianhe — Watchful Neck Scan","Xianhe — Suspended Wingbeat"]
 check(sk.get_bone_count()==45 and ap.get_animation_list().size()==4 and expected.all(func(a):return ap.has_animation(a)),"original native exact 45-joint Xianhe and unchanged four authentic source clips")
 var a=mi.mesh.surface_get_arrays(0);verts=a[Mesh.ARRAY_VERTEX];weights=a[Mesh.ARRAY_WEIGHTS];joints=a[Mesh.ARRAY_BONES];indices=a[Mesh.ARRAY_INDEX];stride=weights.size()/verts.size()
 check(stride==8 and indices.size()/3==179795,"actual native original 8 influences and 179,795 indexed triangles")
 var lib=load(LIB) as AnimationLibrary
 check(lib!=null and lib.get_animation_list().size()==5,"actual independent five authored native motion clips")
 if lib==null:quit(1);return
 ap.add_animation_library("XianheReview",lib)
 var manifest=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"motion_review/xianhe_hover_motion_manifest.json"))
 check(manifest is Dictionary and manifest.model_id=="shadow_wing_crane_xianhe" and not manifest.production_combat_ready and not manifest.locomotion_ready and not manifest.location_selected and not manifest.grounded_gait,"native exact model contract, location/combat/grounded gait still unapproved")
 if manifest is Dictionary:
  for role in manifest.roles:
   var row:Dictionary=manifest.roles[role];var clip=ap.get_animation(row.clip)
   var valid=clip!=null and absf(clip.length-float(row.duration))<.0001;var last=-1.
   for marker:Array in row.markers:
    var at:float=marker[1];valid=valid and at>last and at>=0. and at<=float(row.duration)+.00001
    var keyed=false
    if clip!=null:
     for tr in clip.get_track_count():
      if clip.track_get_type(tr)!=Animation.TYPE_ROTATION_3D or clip.track_get_key_count(tr)<3:continue
      for k in clip.track_get_key_count(tr):
       if absf(clip.track_get_key_time(tr,k)-at)<.0001:keyed=true;break
      if keyed:break
    valid=valid and keyed;last=at
   check(valid,"actual native authored moving clip and ordered keyed source markers "+str(role));clip=null
 pose(READY,0.);original=skin_all()
 var groups={"beak":["upper_beak","lower_beak"],"left_wing":["primary_feather_01.L","primary_feather_02.L","primary_feather_03.L","wing_wrist.L","wing_claw.L"],"right_wing":["primary_feather_01.R","primary_feather_02.R","primary_feather_03.R","wing_wrist.R","wing_claw.R"],"left_talon":["foot.L","talons.L"],"right_talon":["foot.R","talons.R"],"head":["head","upper_beak","lower_beak","crest_base","crest_tip"]}
 for name in groups:
  var cohort=weighted_cohort(groups[name],.45)
  patch_indices[name]=sample_ids(cohort,1000)
  check(cohort.size()>500 and patch_indices[name].size()>500,"actual native asymmetrical source weighted "+name+" cohort "+str(cohort.size()))
 if patch_indices.size()!=6:quit(1);return
 rest_edges.resize(indices.size())
 for i in range(0,indices.size(),3):
  for j in 3:rest_edges[i+j]=verts[indices[i+j]].distance_to(verts[indices[i+(j+1)%3]])
 var baseline=audit(original)
 print("XIANHE NATIVE ORIGINAL WEIGHTED BASE ",baseline)
 check(baseline.max_edge<1.02 and baseline.severe==0 and baseline.actual_edges>500000,"actual original native full weighted edge baseline, no ground claim")
 var frames={}
 var roles=[[BEAK,1.36,[.14,.48,.56,.70,.82,1.04]],[WING,1.55,[.17,.49,.60,.77,.91,1.12]],[RECOIL,.90,[.13,.29,.55]],[YIELD,1.50,[.22,.72,1.30]],[STABILIZE,1.40,[.33,.66,1.02]]]
 for role in roles:
  var name:String=role[0];var duration:float=role[1];var times:Array=[0.,duration];times.append_array(role[2])
  for i in range(1,13):times.append(duration*float(i)/13.)
  times.sort();var accepted=true;var peak=0.;var foot=0.;var n=0;var prev=-1.
  for t:float in times:
   if absf(prev-t)<.000001:continue
   prev=t;pose(name,t);var pos=skin_all();var row=audit(pos)
   print("XIANHE NATIVE ROLE ",name," phase ",t," ",row)
   accepted=accepted and row.severe==0 and row.talons_xz<.027 and row.talons_y<.045
   peak=maxf(peak,row.max_edge);foot=maxf(foot,row.talons_xz);n+=1
   if name==BEAK and absf(t-.56)<.000001:frames["beak_windup"]=patches(pos)
   if name==BEAK and absf(t-.70)<.000001:frames["beak_peak"]=patches(pos)
   if name==WING and absf(t-.60)<.000001:frames["wing_windup"]=patches(pos)
   if name==WING and absf(t-.91)<.000001:frames["wing_peak"]=patches(pos)
   if name==RECOIL and absf(t-.13)<.000001:frames["recoil_peak"]=patches(pos)
   if name==YIELD and absf(t-duration)<.000001:frames["yield_end"]=patches(pos)
  check(accepted and peak<1.6,"actual native full weighted "+name+" phases "+str(n)+", max edge "+str(peak)+", suspended talon planar motion "+str(foot))
 var p0=patches(original)
 var ba=frames.get("beak_windup",{});var bb=frames.get("beak_peak",{})
 var wa=frames.get("wing_windup",{});var wb=frames.get("wing_peak",{})
 var recoil=frames.get("recoil_peak",{});var yi=frames.get("yield_end",{})
 if not ba.is_empty() and not bb.is_empty():
  pose(READY,0.);var chest=sk.get_bone_global_pose(sk.find_bone("chest")).origin
  var forward=(center(p0.beak)-chest).slide(Vector3.UP).normalized()
  var advance=(center(bb.beak)-center(ba.beak)).dot(forward);var displacement=movement(ba.beak,bb.beak)
  print("XIANHE GENUINE BEAK SURFACE ",displacement," forward ",advance," anatomical direction ",forward)
  check(displacement>.075 and advance>.035,"actual weighted beak visibly thrusts forward from authored windup, not a relabeled idle")
 else:check(false,"actual weighted beak exact marker samples available")
 if not wa.is_empty() and not wb.is_empty():
  var left=movement(wa.left_wing,wb.left_wing);var right=movement(wa.right_wing,wb.right_wing)
  print("XIANHE GENUINE WING SURFACE left ",left," right counterbalance ",right)
  check(left>.095 and left>right*1.4,"actual source asymmetric weighted primary wing sweep with visible counterbalance")
 else:check(false,"actual weighted wing exact marker samples available")
 if not recoil.is_empty():
  var body=(center(recoil.left_talon)+center(recoil.right_talon)-center(p0.left_talon)-center(p0.right_talon))*.5
  var relative=PackedVector3Array()
  for at in recoil.head:relative.append(at-body)
  var absolute=movement(p0.head,recoil.head);var local=movement(p0.head,relative)
  print("XIANHE ACTUAL RECOIL WITNESS absolute ",absolute," relative to actual weighted talons ",local," suspended body displacement ",body)
  check(absolute>.045 and local>.035,"actual visible weighted head recoil including independent deformation relative to suspended body")
 else:check(false,"actual recoil marker sample")
 if not yi.is_empty():
  var lower=center(p0.head).y-center(yi.head).y;var visible=movement(p0.head,yi.head);print("XIANHE ACTUAL WEIGHTED BOW lower ",lower," silhouette ",visible)
  check(lower>.022 and visible>.055,"actual weighted suspended lower head yield and visible silhouette")
 else:check(false,"actual terminal yield sample")
 check([BEAK,WING,RECOIL].all(func(x):return pose_error(READY,0.,x,0.)<.003 and pose_error(READY,0.,x,ap.get_animation(x).length)<.003),"actual exact original idle continuity at distinct attack/recoil starts and recoveries")
 check(pose_error(YIELD,1.50,STABILIZE,0.)<.003 and pose_error(YIELD,1.50,STABILIZE,1.40)<.003,"native original suspended yield to separate stabilization breathing continuity")
 print("XIANHE NATIVE MOTION SUMMARY ",good,"/",good+bad)
 ap.stop();ap.remove_animation_library("XianheReview");lib=null
 model.queue_free();model=null;ap=null;sk=null;mi=null
 # End the native test stack first; no retained Animation/mesh/source
 # references should survive the normal queued model teardown.
 _finish_exit.call_deferred(int(bad>0))
func _finish_exit(status:int)->void:
 var fx=root.get_node_or_null("Sfx")
 if is_instance_valid(fx):
  for audio_child in fx.get_children():
   if audio_child is AudioStreamPlayer or audio_child is AudioStreamPlayer3D:audio_child.stop();audio_child.stream=null
 for i in 20:await process_frame
 quit(status)
func patches(pos:PackedVector3Array)->Dictionary:
 var out={}
 for name in patch_indices:
  var points=PackedVector3Array()
  for id in patch_indices[name]:points.append(pos[id])
  out[name]=points
 return out
func center(points:PackedVector3Array)->Vector3:
 var v=Vector3.ZERO
 for p in points:v+=p
 return v/maxi(points.size(),1)
func movement(a:PackedVector3Array,b:PackedVector3Array)->float:
 var vals=PackedFloat32Array()
 for i in a.size():vals.append(a[i].distance_to(b[i]))
 vals.sort();return vals[int(vals.size()*.95)]
func audit(pos:PackedVector3Array)->Dictionary:
 var severe=0;var edge_count=0;var peak=0.
 for i in range(0,indices.size(),3):
  for k in 3:
   var length=rest_edges[i+k]
   if length<.002:continue
   var ratio=pos[indices[i+k]].distance_to(pos[indices[i+(k+1)%3]])/length
   edge_count+=1;peak=maxf(peak,ratio);severe+=int(ratio>1.6)
 var dxz=0.;var dy=0.
 for name in ["left_talon","right_talon"]:
  for id in patch_indices[name]:
   var move=pos[id]-original[id];dxz=maxf(dxz,move.slide(Vector3.UP).length());dy=maxf(dy,absf(move.y))
 return {"max_edge":peak,"severe":severe,"actual_edges":edge_count,"talons_xz":dxz,"talons_y":dy}
func pose(name:String,t:float):
 ap.play(name);ap.seek(t,true);ap.pause();sk.force_update_all_bone_transforms()
func pose_error(a:String,ta:float,b:String,tb:float)->float:
 pose(a,ta);var before=skin_all();pose(b,tb);var after=skin_all();var error=0.
 for i in before.size():error=maxf(error,before[i].distance_to(after[i]))
 return error
func skin_all()->PackedVector3Array:
 var skin=mi.skin;var spans:Array[Transform3D]=[]
 for i in skin.get_bind_count():
  var bone=skin.get_bind_bone(i)
  if bone<0:bone=sk.find_bone(skin.get_bind_name(i))
  spans.append(sk.get_bone_global_pose(bone)*skin.get_bind_pose(i))
 var out=PackedVector3Array();out.resize(verts.size())
 for i in verts.size():
  var p=Vector3.ZERO
  for k in stride:
   var w=weights[i*stride+k]
   if w>.0000001:p+=(spans[joints[i*stride+k]]*verts[i])*w
  out[i]=p
 return out
func weighted_cohort(names:Array,threshold:float)->PackedInt32Array:
 var valid={}
 for i in mi.skin.get_bind_count():
  var bone=mi.skin.get_bind_bone(i)
  if bone<0:bone=sk.find_bone(mi.skin.get_bind_name(i))
  if sk.get_bone_name(bone) in names:valid[i]=true
 var out=PackedInt32Array()
 for i in verts.size():
  var influence=0.
  for k in stride:
   if valid.has(joints[i*stride+k]):influence+=weights[i*stride+k]
  if influence>=threshold:out.append(i)
 return out
func sample_ids(ids:PackedInt32Array,max_n:int)->PackedInt32Array:
 if ids.size()<=max_n:return ids
 var out=PackedInt32Array()
 for i in max_n:out.append(ids[int(i*float(ids.size()-1)/(max_n-1))])
 return out
