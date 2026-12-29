extends SceneTree
## Original grounded ram source, true source horn/hoof silhouettes and
## independent native source stabilization review. Contact still gated.
const BASE="res://assets/models/dimension_capture/beasts/thunderhorn_bellwraith/"
const SOURCE=BASE+"rig/thunderhorn_bellwraith_motion.gltf"
const LIB=BASE+"motion_review/yang_yanguai_talisman_motion_review.tres"
const READY="Thunderhorn — Heavy Vigil"
const STOMP="Thunderhorn — Warning Stomp"
const HORN="Thunderhorn — Horn Sweep"
const RECOIL="Thunderhorn — Ram Recoil"
const YIELD="Thunderhorn — Yielding Kneel"
const STABILIZE="YangReview/Yang Yanguai — Bell-Bound Talisman Vigil Study"
const HOOVES=["fore_near_hoof","fore_far_hoof","hind_near_hoof","hind_far_hoof"]
var good=0
var bad=0
func check(ok:bool,label:String):
 good+=int(ok);bad+=int(not ok);print("YANG YANGUAI NATIVE MOTION ","PASS " if ok else "FAIL ",label)
func _initialize():create_timer(600.).timeout.connect(quit.bind(2));call_deferred("run")
func spans(sk:Skeleton3D,skin:Skin)->Array[Transform3D]:
 var out:Array[Transform3D]=[]
 for i in skin.get_bind_count():
  var b:=skin.get_bind_bone(i)
  if b<0:b=sk.find_bone(skin.get_bind_name(i))
  out.append(sk.get_bone_global_pose(b)*skin.get_bind_pose(i))
 return out
func vertices(v:PackedVector3Array,w:PackedFloat32Array,j:PackedInt32Array,mats:Array[Transform3D],stride:int,xf:Transform3D)->PackedVector3Array:
 var out:=PackedVector3Array();out.resize(v.size())
 for i in v.size():
  var q:=Vector3.ZERO
  for k in stride:
   if w[i*stride+k]>.0000001:q+=(mats[j[i*stride+k]]*v[i])*w[i*stride+k]
  out[i]=xf*q
 return out
func edge_audit(bind:PackedVector3Array,p:PackedVector3Array,inds:PackedInt32Array)->Dictionary:
 var peak:=0.;var small:=0;var physical:=0
 for a in range(0,inds.size(),3):
  for k in 3:
   var i:=inds[a+k];var j:=inds[a+(k+1)%3]
   var length:=bind[i].distance_to(bind[j])
   if length<.002:continue
   var new_len:=p[i].distance_to(p[j]);var ratio:=new_len/length
   peak=maxf(peak,ratio)
   if ratio>1.6:
    small+=1
    if new_len-length>.009:physical+=1
 return {"peak":peak,"short":small,"physical":physical}
func pose(ap:AnimationPlayer,sk:Skeleton3D,clip:String,t:float)->void:
 ap.stop();sk.reset_bone_poses();ap.play(clip,0.);ap.advance(0.0);ap.seek(t,true);ap.advance(0.0);sk.force_update_all_bone_transforms()
func cohort(sk:Skeleton3D,skin:Skin,j:PackedInt32Array,w:PackedFloat32Array,stride:int,names:Array,threshold:float)->PackedInt32Array:
 var wanted={}
 for i in skin.get_bind_count():
  var b=skin.get_bind_bone(i)
  if b<0:b=sk.find_bone(skin.get_bind_name(i))
  if sk.get_bone_name(b) in names:wanted[i]=true
 var out=PackedInt32Array()
 for i in w.size()/stride:
  var score=0.
  for k in stride:
   if wanted.has(j[i*stride+k]):score+=w[i*stride+k]
  if score>=threshold:out.append(i)
 return out
func lowest(ids:PackedInt32Array,points:PackedVector3Array)->float:
 var low=INF
 for i in ids:low=minf(low,points[i].y)
 return low
func movement(ids:PackedInt32Array,a:PackedVector3Array,b:PackedVector3Array)->float:
 var values=PackedFloat32Array()
 for i in ids:values.append(a[i].distance_to(b[i]))
 values.sort();return values[int(values.size()*.95)]
func run():
 var model=(load(SOURCE) as PackedScene).instantiate() as Node3D;root.add_child(model)
 var sk=model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
 var ap=model.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
 var mi=model.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
 var original_clips=["Thunderhorn — Idle Vigil","Thunderhorn — Listening Preview",READY,STOMP,HORN,RECOIL,YIELD]
 check(sk.get_bone_count()==24 and ap.get_animation_list().size()==7 and original_clips.all(func(a):return ap.has_animation(a)),"actual authentic source original 24 controls and seven untouched native clips")
 var a=mi.mesh.surface_get_arrays(0);var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS];var j:PackedInt32Array=a[Mesh.ARRAY_BONES];var indices:PackedInt32Array=a[Mesh.ARRAY_INDEX];var stride:int=w.size()/v.size()
 check(stride==8 and indices.size()/3==179826,"actual original native ram source 179826 triangles and eight influences")
 var lib=load(LIB) as AnimationLibrary
 if lib==null:check(false,"native source independent talisman animation library");quit(1);return
 check(lib.get_animation_list().size()==1,"only new separate source-derived talisman vigil, no existing source clip overwritten")
 ap.add_animation_library("YangReview",lib)
 var manifest=JSON.parse_string(FileAccess.get_file_as_string(BASE+"motion_review/yang_yanguai_motion_manifest.json"))
 check(manifest is Dictionary and manifest.owner_name=="Yang Yanguai" and manifest.model_id=="thunderhorn_bellwraith" and not manifest.location_selected and not manifest.production_combat_ready,"confirmed canonical owner identity, no selected site or campaign")
 for role in manifest.roles:
  var row:Dictionary=manifest.roles[role];var clip=ap.get_animation(row.clip);var ok=clip!=null and absf(clip.length-float(row.duration))<.0001;var last=-1.
  for m in row.markers:
   var t=float(m[1]);ok=ok and t>last and t>=0 and t<=float(row.duration)+.0001;last=t
   if role=="stabilize":
    var keyed=false
    for tr in clip.get_track_count():
     if clip.track_get_type(tr)!=Animation.TYPE_ROTATION_3D or clip.track_get_key_count(tr)<3:continue
     for k in clip.track_get_key_count(tr):
      if absf(clip.track_get_key_time(tr,k)-t)<.0001:keyed=true;break
     if keyed:break
    ok=ok and keyed
  check(ok,"native source clip and ordered prospective review marker times "+role);clip=null
 var xf=mi.global_transform;var bind=PackedVector3Array()
 for point in v:bind.append(xf*point)
 pose(ap,sk,READY,0.)
 var ground=vertices(v,w,j,spans(sk,mi.skin),stride,xf)
 var soles:Array[PackedInt32Array]=[];var levels:Array[float]=[]
 for name in HOOVES:
  var candidates=cohort(sk,mi.skin,j,w,stride,[name],.50);var low=lowest(candidates,bind);var sole=PackedInt32Array()
  for i in candidates:
   if bind[i].y<low+.03:sole.append(i)
  soles.append(sole);levels.append(lowest(sole,ground));check(sole.size()>50,"actual native original hoof sole "+name+" "+str(sole.size()))
 check(levels.max()-levels.min()<.012,"actual original planted stance four native hoof supports")
 var heads=cohort(sk,mi.skin,j,w,stride,["head"],.55)
 var head=sk.to_global(sk.get_bone_global_pose(sk.find_bone("head")).origin)
 var pelvis=sk.to_global(sk.get_bone_global_pose(sk.find_bone("pelvis")).origin)
 var forward=(head-pelvis).slide(Vector3.UP).normalized();var side=Vector3.UP.cross(forward)
 var horn_left=PackedInt32Array();var horn_right=PackedInt32Array()
 # Source horn surfaces are physically part of the head skin. Select
 # actual upper lateral weighted geometry independently, not fake bones.
 for i in heads:
  var p=ground[i]-head
  if p.y<.04:continue
  var x=p.dot(side)
  if x>.12:horn_left.append(i)
  if x<-.12:horn_right.append(i)
 print("YANG ACTUAL SOURCE HORN COHORTS ",horn_left.size()," ",horn_right.size()," head ",heads.size())
 check(horn_left.size()>100 and horn_right.size()>100,"actual weighted independent source lateral upper horns, fused original head skin")
 pose(ap,sk,STOMP,.76);var raised=vertices(v,w,j,spans(sk,mi.skin),stride,xf)
 pose(ap,sk,STOMP,.94);var contact=vertices(v,w,j,spans(sk,mi.skin),stride,xf)
 var lift=lowest(soles[0],raised)-levels[0];var drop=lowest(soles[0],raised)-lowest(soles[0],contact)
 print("YANG ACTUAL SOURCE STOMP lifted ",lift," drop ",drop," contact floor ",lowest(soles[0],contact)-levels[0])
 check(lift>.07 and drop>.045 and absf(lowest(soles[0],contact)-levels[0])<.035,"actual source warning stomp genuine weighted near fore hoof raises and returns to native grounded stance")
 pose(ap,sk,HORN,.50);var wind=vertices(v,w,j,spans(sk,mi.skin),stride,xf)
 pose(ap,sk,HORN,.86);var peak=vertices(v,w,j,spans(sk,mi.skin),stride,xf)
 var l=movement(horn_left,wind,peak);var r=movement(horn_right,wind,peak)
 print("YANG ACTUAL WEIGHTED HORN SWING left ",l," right ",r)
 check(maxf(l,r)>.080,"actual genuine weighted horn silhouette moves with original native source sweep")
 pose(ap,sk,RECOIL,.18);var recoil=vertices(v,w,j,spans(sk,mi.skin),stride,xf)
 check(movement(heads,ground,recoil)>.08,"actual original weighted head recoil visible beyond idle")
 pose(ap,sk,YIELD,1.8);var yielded=vertices(v,w,j,spans(sk,mi.skin),stride,xf)
 check(movement(heads,ground,yielded)>.09,"actual source terminal kneel weighted head silhouette differs from grounded idle")
 var origin_edge=edge_audit(bind,yielded,indices);var visible=0.;var drift=0.;var okay=true
 var times:Array=[0.,.31,.66,1.03,1.45]
 for i in range(1,14):times.append(1.45*float(i)/14.)
 times.sort()
 for t in times:
  pose(ap,sk,STABILIZE,t);var out=vertices(v,w,j,spans(sk,mi.skin),stride,xf);var edge=edge_audit(bind,out,indices)
  visible=maxf(visible,maxf(movement(horn_left,yielded,out),movement(horn_right,yielded,out)))
  for sole in soles:
   for id in sole:drift=maxf(drift,out[id].distance_to(yielded[id]))
  okay=okay and edge.physical==0 and edge.peak<=maxf(1.60,origin_edge.peak+.025)
  print("YANG ACTUAL SOURCE STABILIZE ",t," edges ",edge)
 print("YANG ACTUAL SOURCE STABILIZE horn motion ",visible," grounded sole drift ",drift," original terminal baseline ",origin_edge)
 check(okay and visible>.012 and drift<.006,"actual distinct visible native horn breathing without moving authentic yielded supports or additional physically severe edges")
 var endpoints=true
 for t in [0.,1.45]:
  pose(ap,sk,STABILIZE,t);var out=vertices(v,w,j,spans(sk,mi.skin),stride,xf)
  for i in out.size():endpoints=endpoints and out[i].distance_to(yielded[i])<.003
 check(endpoints,"actual original terminal yield to source device-vigil start/end continuity")
 print("YANG YANGUAI NATIVE MOTION SUMMARY ",good,"/",good+bad)
 ap.stop();ap.remove_animation_library("YangReview");lib=null;model.queue_free();model=null;sk=null;ap=null;mi=null
 _finish_exit.call_deferred(int(bad>0))
func _finish_exit(status:int):
 var fx=root.get_node_or_null("Sfx")
 if is_instance_valid(fx):
  for child in fx.get_children():
   if child is AudioStreamPlayer or child is AudioStreamPlayer3D:child.stop();child.stream=null
 for i in 20:await process_frame
 quit(status)
