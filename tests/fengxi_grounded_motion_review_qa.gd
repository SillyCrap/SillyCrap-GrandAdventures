extends SceneTree
## Actual native import + real source weighted edge/hoof/tusk pose review.
## No live actor, damage, capture, owner grant or phase-step.
const ROOT="res://assets/models/dimension_capture/beasts/tusker_boar_demon_fengxi/"
const SOURCE=ROOT+"rig/tusker_boar_demon_fengxi_rig.gltf"
const LIB=ROOT+"motion_review/fengxi_grounded_motion_review.tres"
const READY="Tusker Boar Demon Fengxi — Idle Snort"
const ATTACK="Fengxi — Grounded Tusk-Sweep Study"
const RECOIL="Fengxi — Grounded Tusk Recoil Study"
const YIELD="Fengxi — Yielding Snout Bow Study"
const STABILIZE="Fengxi — Talisman Stabilization Breath Study"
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
var tusk_indices:PackedInt32Array
var original:PackedVector3Array
var rest_edges:PackedFloat32Array
func _initialize():
 create_timer(900.).timeout.connect(quit.bind(2));call_deferred("run")
func check(ok:bool,label:String):
 good+=int(ok);bad+=int(not ok);print("FENGXI NATIVE MOTION ","PASS " if ok else "FAIL ",label)
func run():
 var model=(load(SOURCE) as PackedScene).instantiate() as Node3D;root.add_child(model)
 sk=model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D;ap=model.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
 mi=model.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
 check(sk.get_bone_count()==39 and ap.has_animation(READY) and ap.get_animation_list().size()==2,"original native 39-joint Fengxi source and exactly its two untouched authentic clips")
 var a=mi.mesh.surface_get_arrays(0);verts=a[Mesh.ARRAY_VERTEX];weights=a[Mesh.ARRAY_WEIGHTS];joints=a[Mesh.ARRAY_BONES];indices=a[Mesh.ARRAY_INDEX];stride=weights.size()/verts.size()
 check(stride==8 and indices.size()/3==179823,"actual native imported original 8 influences and 179,823 weighted triangles")
 var lib=load(LIB) as AnimationLibrary
 check(lib!=null and lib.get_animation_list().size()==4,"actual independent new four-clip native resource")
 if lib==null:quit(1);return
 ap.add_animation_library("FengxiReview",lib)
 var manifest=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"motion_review/fengxi_review_motion_manifest.json"))
 check(manifest is Dictionary and manifest.model_id=="tusker_boar_demon_fengxi" and not manifest.production_combat_ready and not manifest.locomotion_ready,"native original model identity, review-only physical marker contract; no combat or locomotion readiness")
 if manifest is Dictionary:
  for role in manifest.roles:
   var row:Dictionary=manifest.roles[role]
   var clip=ap.get_animation(row.clip)
   var valid=clip!=null and absf(clip.length-float(row.duration))<.0001
   var last=-1.
   for marker:Array in row.markers:
    var at:float=marker[1]
    valid=valid and at>last and at>=0. and at<=float(row.duration)+.00001
    var keyed=false
    if clip!=null:
     for tr in clip.get_track_count():
      if clip.track_get_type(tr)!=Animation.TYPE_ROTATION_3D or clip.track_get_key_count(tr)<3:continue
      for k in clip.track_get_key_count(tr):
       if absf(clip.track_get_key_time(tr,k)-at)<.0001:keyed=true;break
      if keyed:break
    valid=valid and keyed;last=at
   check(valid,"actual native authored moving clip and ordered keyed review markers "+str(role))
 pose(READY,0.)
 original=skin_all()
 for name in ["fore_hoof.L","fore_hoof.R","hind_hoof.L","hind_hoof.R"]:
  var cohort=weighted_cohort([name],.35)
  var ys=PackedFloat32Array()
  for id in cohort:ys.append(original[id].y)
  ys.sort()
  if ys.is_empty():check(false,"real native hoof weighted source "+name);continue
  var band=ys[int(floor(ys.size()*.04))];var low=PackedInt32Array()
  for id in cohort:
   if original[id].y<=band+.05:low.append(id)
  patch_indices[name]=sample_ids(low,300)
  check(patch_indices[name].size()>180,"actual native weighted hoof patch "+name+" cohort "+str(cohort.size()))
 tusk_indices=sample_ids(weighted_cohort(["tusk.L","tusk.R"],.55),700)
 check(tusk_indices.size()>200,"actual native weighted tusk surface cohort")
 if patch_indices.size()!=4 or tusk_indices.is_empty():quit(1);return
 rest_edges.resize(indices.size())
 for i in range(0,indices.size(),3):
  for j in 3:
   rest_edges[i+j]=verts[indices[i+j]].distance_to(verts[indices[i+(j+1)%3]])
 var baseline=audit(original)
 print("FENGXI NATIVE ORIGINAL WEIGHTED BASE ",baseline)
 check(baseline.max_edge<1.02 and baseline.severe==0 and baseline.hoof_band<.012,"actual native original source ground support and full weighted edge baseline")
 var travel=[]
 for role in [[ATTACK,1.64,[.15,.60,.72,.88,1.02,1.18]],[RECOIL,.90,[.13,.27,.59]],[YIELD,1.50,[.22,.73,1.30]],[STABILIZE,1.28,[.33,.66,.91]]]:
  var name:String="FengxiReview/"+role[0];var duration:float=role[1];var times:Array=[0.,duration]
  times.append_array(role[2])
  for i in range(1,9):times.append(duration*float(i)/9.)
  times.sort()
  var accepted=true;var peak=0.;var band=0.;var n=0
  var prev=-1.
  for t:float in times:
   if absf(prev-t)<.000001:continue
   prev=t;pose(name,t);var pos=skin_all();var row=audit(pos)
   print("FENGXI NATIVE ROLE ",role[0]," phase ",t," ",row)
   accepted=accepted and row.severe==0 and row.hoof_band<=.018
   peak=maxf(peak,row.max_edge);band=maxf(band,row.hoof_band);n+=1
   if role[0]==ATTACK and (absf(t-.72)<.000001 or absf(t-1.02)<.000001):
    var patch=PackedVector3Array()
    for id in tusk_indices:patch.append(pos[id])
    travel.append(patch)
  check(accepted and peak<1.6,"actual native full weighted "+role[0]+" phases "+str(n)+", max edge "+str(peak)+", real hoof band "+str(band))
 if travel.size()==2:
  var ds=PackedFloat32Array()
  for i in travel[0].size():ds.append(travel[0][i].distance_to(travel[1][i]))
  ds.sort();var sweep=ds[int(ds.size()*.95)]
  check(sweep>.07,"actual native weighted tusk silhouette windup-to-sweep "+str(sweep)+" m")
 else:check(false,"actual distinct sweep markers both sampled")
 check(pose_error(READY,0.,"FengxiReview/"+ATTACK,0.)<.003 and pose_error(READY,0.,"FengxiReview/"+ATTACK,1.64)<.003,"native original pose continuity at actual new sweep start and recovery")
 check(pose_error("FengxiReview/"+YIELD,1.5,"FengxiReview/"+STABILIZE,0.)<.003 and pose_error("FengxiReview/"+YIELD,1.5,"FengxiReview/"+STABILIZE,1.28)<.003,"actual native yielded-to-stabilization source continuity")
 print("FENGXI NATIVE MOTION SUMMARY ",good,"/",good+bad)
 model.free();model=null;ap=null;sk=null;mi=null;lib=null
 var fx=root.get_node_or_null("Sfx")
 if is_instance_valid(fx):
  for audio_child in fx.get_children():
   if audio_child is AudioStreamPlayer or audio_child is AudioStreamPlayer3D:audio_child.stop();audio_child.stream=null
 for i in 12:await process_frame
 quit(int(bad>0))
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
func audit(pos:PackedVector3Array)->Dictionary:
 var severe=0;var edge_count=0;var peak=0.
 for i in range(0,indices.size(),3):
  for k in 3:
   var length=rest_edges[i+k]
   if length<.002:continue
   var ratio=pos[indices[i+k]].distance_to(pos[indices[i+(k+1)%3]])/length
   edge_count+=1;peak=maxf(peak,ratio);severe+=int(ratio>1.6)
 var bands={}
 for name in patch_indices:
  var ys=PackedFloat32Array()
  for id in patch_indices[name]:ys.append(pos[id].y)
  ys.sort();bands[name]=ys[int(floor(ys.size()*.04))]
 var high=-INF;var low=INF
 for y in bands.values():high=maxf(high,y);low=minf(low,y)
 return {"max_edge":peak,"severe":severe,"actual_edges":edge_count,"hoof_band":high-low,"hoof_bands":bands}
