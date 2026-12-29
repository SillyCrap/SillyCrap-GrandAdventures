extends SceneTree
## Actual original 45-joint Huli Jing source, five distinct native combat
## motion studies and dense weighted edge/visible-source tests only.
const ROOT="res://assets/models/dimension_capture/beasts/phantom_blizzard_fox/"
const SOURCE=ROOT+"rig/phantom_blizzard_fox_rig.gltf"
const LIB=ROOT+"motion_review/huli_jing_phantom_combat_motion_review.tres"
const READY="Phantom Blizzard Fox — Idle Plume Drift"
const BITE="HuliReview/Huli Jing — Phantom Jaw Lunge Study"
const SWEEP="HuliReview/Huli Jing — Right Phantom Plume Sweep Study"
const RECOIL="HuliReview/Huli Jing — Phantom Recoil Study"
const YIELD="HuliReview/Huli Jing — Yielding Fox Bow Study"
const STABILIZE="HuliReview/Huli Jing — Talisman Plume Breath Study"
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
func _initialize():create_timer(900.).timeout.connect(quit.bind(2));call_deferred("run")
func check(ok:bool,label:String):
 good+=int(ok);bad+=int(not ok);print("HULI JING NATIVE MOTION ","PASS " if ok else "FAIL ",label)
func run():
 var model=(load(SOURCE) as PackedScene).instantiate() as Node3D;root.add_child(model)
 sk=model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D;ap=model.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer;mi=model.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
 check(sk.get_bone_count()==45 and ap.get_animation_list().size()==2 and ap.has_animation(READY) and ap.has_animation("Phantom Blizzard Fox — Tail Fan Preview"),"actual original exact 45-joint fox and unchanged two source animations")
 var a=mi.mesh.surface_get_arrays(0);verts=a[Mesh.ARRAY_VERTEX];weights=a[Mesh.ARRAY_WEIGHTS];joints=a[Mesh.ARRAY_BONES];indices=a[Mesh.ARRAY_INDEX];stride=weights.size()/verts.size()
 check(stride==8 and indices.size()/3==179998,"actual original 8 weighted influences, 179998 native indexed source triangles")
 var lib=load(LIB) as AnimationLibrary
 if lib==null:check(false,"actual independent native motion library");quit(1);return
 check(lib.get_animation_list().size()==5,"actual independent five authored source-native clips")
 ap.add_animation_library("HuliReview",lib)
 var manifest=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"motion_review/huli_jing_phantom_motion_manifest.json"))
 check(manifest is Dictionary and manifest.model_id=="phantom_blizzard_fox" and manifest.owner_name=="Huli Jing" and not manifest.production_combat_ready and not manifest.grounded_gait and not manifest.location_selected,"exact confirmed owner identity but no live/ground/location enrollment")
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
   check(valid,"actual source keyed authored motion markers "+str(role));clip=null
 pose(READY,0.);original=skin_all()
 var groups={"head":["head","jaw"],"jaw":["jaw"],"torso":["chest","pelvis"],"fore_l":["fore.L_paw","fore.L_claws"],"fore_r":["fore.R_paw","fore.R_claws"],"hind_l":["hind.L_paw","hind.L_claws"],"hind_r":["hind.R_paw","hind.R_claws"]}
 for stem in ["tail_outer_high","tail_inner_high","tail_right_high","tail_right_low","tail_sweeping_low"]:
  groups[stem]=[stem+"_02",stem+"_03",stem+"_04"]
 for name in groups:
  var cohort=weighted_cohort(groups[name],.45);patch_indices[name]=sample_ids(cohort,1000)
  check(cohort.size()>150,"actual source weighted anatomical cohort "+name+" "+str(cohort.size()))
 rest_edges.resize(indices.size())
 for i in range(0,indices.size(),3):
  for j in 3:rest_edges[i+j]=verts[indices[i+j]].distance_to(verts[indices[i+(j+1)%3]])
 var baseline=audit(original);print("HULI JING ORIGINAL NATIVE FULL EDGE BASE ",baseline)
 check(baseline.max_edge<1.025 and baseline.min_edge>.97 and baseline.severe==0 and baseline.compressed==0 and baseline.actual_edges>500000,"actual unchanged full original weighted idle baseline (measured original max1.020072/min.97949), no severe/compressed edges")
 var witnesses={}
 var roles=[[BITE,1.42,[.16,.44,.54,.70,.84,1.10]],[SWEEP,1.62,[.18,.46,.57,.76,.94,1.15]],[RECOIL,.96,[.14,.32,.58]],[YIELD,1.56,[.20,.72,1.35]],[STABILIZE,1.45,[.31,.68,1.05]]]
 for role in roles:
  var name:String=role[0];var duration:float=role[1];var times:Array=[0.,duration];times.append_array(role[2])
  for i in range(1,13):times.append(duration*float(i)/13.)
  times.sort();var accepted=true;var peak=0.;var low=INF;var n=0;var previous=-1.
  for t:float in times:
   if absf(previous-t)<.000001:continue
   previous=t;pose(name,t);var pos=skin_all();var row=audit(pos)
   print("HULI JING SOURCE NATIVE ROLE ",name," phase ",t," ",row)
   accepted=accepted and row.severe==0 and row.compressed==0 and row.paws_xz<.060 and row.paws_y<.045
   peak=maxf(peak,row.max_edge);low=minf(low,row.min_edge);n+=1
   if name==BITE and absf(t-.54)<.000001:witnesses.bite_wind=patches(pos)
   if name==BITE and absf(t-.70)<.000001:witnesses.bite_peak=patches(pos)
   if name==SWEEP and absf(t-.57)<.000001:witnesses.sweep_wind=patches(pos)
   if name==SWEEP and absf(t-.94)<.000001:witnesses.sweep_peak=patches(pos)
   if name==RECOIL and absf(t-.14)<.000001:witnesses.recoil=patches(pos)
   if name==YIELD and absf(t-duration)<.000001:witnesses.yielded=patches(pos)
  check(accepted and peak<1.6 and low>.6,"actual dense full weighted "+name+" phases "+str(n)+" edge range "+str(low)+"–"+str(peak)+", limited source paws (not a grounded gait)")
 var p0=patches(original)
 if witnesses.has("bite_wind") and witnesses.has("bite_peak"):
  var a0=witnesses.bite_wind;var b0=witnesses.bite_peak
  var forward=(center(p0.head)-center(p0.torso)).slide(Vector3.UP).normalized()
  var advance=(center(b0.head)-center(a0.head)).dot(forward);var visible=movement(a0.head,b0.head)
  print("HULI JING TRUE WEIGHTED JAW LUNGE visible ",visible," forward ",advance)
  check(visible>.05 and advance>.025,"actual weighted head/jaw readable forward lunge, not a renamed idle")
 else:check(false,"actual source jaw marker witnesses")
 if witnesses.has("sweep_wind") and witnesses.has("sweep_peak"):
  var a0=witnesses.sweep_wind;var b0=witnesses.sweep_peak
  var swing=movement(a0.tail_right_high,b0.tail_right_high);var other=0.
  for tail in ["tail_outer_high","tail_inner_high","tail_right_low","tail_sweeping_low"]:other=maxf(other,movement(a0[tail],b0[tail]))
  print("HULI JING TRUE WEIGHTED PLUME SWEEP right ",swing," counterbalance ",other)
  check(swing>.08 and swing>other*1.35,"actual visible distinct right source plume sweep and four counterbalancing sculpted tail chains")
 else:check(false,"actual source plume sweep marker witnesses")
 if witnesses.has("recoil"):
  var r=witnesses.recoil;var root_shift=center(r.torso)-center(p0.torso);var rel=PackedVector3Array()
  for point in r.head:rel.append(point-root_shift)
  var a0=movement(p0.head,r.head);var b0=movement(p0.head,rel);print("HULI JING TRUE RECOIL absolute ",a0," relative source body ",b0)
  check(a0>.035 and b0>.025,"actual weighted head recoil and independent body-relative visible movement")
 else:check(false,"actual source recoil marker")
 if witnesses.has("yielded"):
  var y=witnesses.yielded;var lower=center(p0.head).y-center(y.head).y;var show=movement(p0.head,y.head);print("HULI JING TRUE YIELD lower ",lower," silhouette ",show)
  check(lower>.022 and show>.045,"actual weighted head visibly lowers into distinct yielding bow")
 else:check(false,"actual source end-yield witness")
 check([BITE,SWEEP,RECOIL].all(func(x):return pose_error(READY,0.,x,0.)<.003 and pose_error(READY,0.,x,ap.get_animation(x).length)<.003),"native original idle starts and recoveries continuous")
 check(pose_error(YIELD,1.56,STABILIZE,0.)<.003 and pose_error(YIELD,1.56,STABILIZE,1.45)<.003,"actual separate original yield-to-device breathing continuity")
 print("HULI JING NATIVE MOTION SUMMARY ",good,"/",good+bad)
 ap.stop();ap.remove_animation_library("HuliReview");lib=null;model.queue_free();model=null;ap=null;sk=null;mi=null
 _finish_exit.call_deferred(int(bad>0))
func _finish_exit(status:int):
 var fx=root.get_node_or_null("Sfx")
 if is_instance_valid(fx):
  for child in fx.get_children():
   if child is AudioStreamPlayer or child is AudioStreamPlayer3D:child.stop();child.stream=null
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
 var severe=0;var compressed=0;var edge_count=0;var peak=0.;var low=INF
 for i in range(0,indices.size(),3):
  for k in 3:
   var length=rest_edges[i+k]
   if length<.002:continue
   var ratio=pos[indices[i+k]].distance_to(pos[indices[i+(k+1)%3]])/length
   edge_count+=1;peak=maxf(peak,ratio);low=minf(low,ratio);severe+=int(ratio>1.6);compressed+=int(ratio<.6)
 var dxz=0.;var dy=0.
 for name in ["fore_l","fore_r","hind_l","hind_r"]:
  for id in patch_indices[name]:
   var move=pos[id]-original[id];dxz=maxf(dxz,move.slide(Vector3.UP).length());dy=maxf(dy,absf(move.y))
 return {"max_edge":peak,"min_edge":low,"severe":severe,"compressed":compressed,"actual_edges":edge_count,"paws_xz":dxz,"paws_y":dy}
func pose(name:String,t:float):
 ap.stop();sk.reset_bone_poses();ap.play(name);ap.seek(t,true);ap.pause();sk.force_update_all_bone_transforms()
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
