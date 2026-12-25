extends SceneTree
# Native authoring tool. Explicit output argument writes only a new ResourceSaver AnimationLibrary.
# Never changes source GLB, skin, importer, or existing animations.
const GAIT=preload("res://scripts/visual/larry_gait.gd")
const WALK=preload("res://scripts/character_walk.gd")
const MAPPING={"root":"source_root","hips":"pelvis","chest":"spine","neck":"neck","head":"head","tail":"tail","FL_upper":"front_leg_l","FL_lower":"front_knee_l","FL_hoof":"front_hoof_l","FR_upper":"front_leg_r","FR_lower":"front_knee_r","FR_hoof":"front_hoof_r","BL_upper":"back_leg_l","BL_lower":"back_knee_l","BL_hoof":"back_hoof_l","BR_upper":"back_leg_r","BR_lower":"back_knee_r","BR_hoof":"back_hoof_r"}
const FEET=["BL_hoof","FL_hoof","BR_hoof","FR_hoof"]
var checks=0
var failures=0
func check(ok:bool, label:String)->void:
 checks+=1
 if not ok: failures+=1; print("FAIL ",label)
func _initialize()->void: call_deferred("run")
func sk(node:Node)->Skeleton3D: return node.find_children("*","Skeleton3D",true,false)[0]
func ap(node:Node)->AnimationPlayer: return node.find_children("*","AnimationPlayer",true,false)[0]
func local_pose(s:Skeleton3D,i:int)->Transform3D:
 return Transform3D(Basis(s.get_bone_pose_rotation(i)).scaled_local(s.get_bone_pose_scale(i)),s.get_bone_pose_position(i))
func local_rest(s:Skeleton3D,i:int)->Transform3D: return s.get_bone_rest(i)
func transform_error(a:Transform3D,b:Transform3D)->float:
 return maxf(a.origin.distance_to(b.origin),maxf(a.basis.x.distance_to(b.basis.x),maxf(a.basis.y.distance_to(b.basis.y),a.basis.z.distance_to(b.basis.z))))
func source_chain(s:Skeleton3D,i:int, rest:bool)->Transform3D:
 var local=local_rest(s,i) if rest else local_pose(s,i)
 if s.get_bone_name(i)==&"source_root":
  var w=s.get_bone_parent(i)
  return (local_rest(s,w) if rest else local_pose(s,w))*local
 return local
func run()->void:
 var args=OS.get_cmdline_user_args()
 var doc=GLTFDocument.new(); var state=GLTFState.new()
 check(args.size()>=1 and doc.append_from_file(args[0],state)==OK,"native candidate GLTFDocument import")
 if failures: quit(1); return
 var candidate=doc.generate_scene(state); root.add_child(candidate)
 var pet=load("res://scripts/pet.gd").new(); pet.setup("larry","p1_")
 var pristine:AnimationLibrary=pet.anim.get_animation_library(&"")
 root.add_child(pet);pet.set_physics_process(false)
 # Reauthor against the original role-specific gait even after this delta is hooked up.
 if pet.anim.get_animation_library(&"")!=pristine:
  pet.anim.remove_animation_library(&"");pet.anim.add_animation_library(&"",pristine)
 var original=pet.model
 var s=sk(candidate); var t=sk(original); var src=ap(candidate); var dst=ap(original)
 print("actual skeleton candidate=",s.get_bone_count()," target=",t.get_bone_count()," legacy actions=",dst.get_animation_list())
 check(s.get_bone_count()==33 and t.get_bone_count()==32,"exact original/candidate anatomy counts")
 var maxrest=0.0
 var model_scale=local_rest(t,t.find_bone("root")).origin.length()/source_chain(s,s.find_bone("source_root"),true).origin.length()
 print("actual uniform imported scale ",model_scale)
 for dst_name in MAPPING:
  var i=t.find_bone(dst_name); var j=s.find_bone(MAPPING[dst_name]); check(i>=0 and j>=0,"mapped "+dst_name)
  if i<0 or j<0: continue
  var sr=source_chain(s,j,true);sr.origin*=model_scale
  var e=transform_error(local_rest(t,i),sr)
  if e>0.0001:print("REST DIFFERENCE ",dst_name," error=",e," stock=",local_rest(t,i)," source=",source_chain(s,j,true))
  maxrest=maxf(maxrest,e)
  var oldp=t.get_bone_parent(i); var newp=s.get_bone_parent(j)
  if oldp>=0: check(MAPPING.has(String(t.get_bone_name(oldp))) and MAPPING[String(t.get_bone_name(oldp))]==String(s.get_bone_name(newp)),"same ancestry "+dst_name)
  else: check(s.get_bone_name(newp)==&"root" and s.get_bone_parent(newp)<0,"collapsed wrapper root")
 print("max mapped effective local rest difference ",maxrest)
 check(maxrest<.0001,"exact semantic rest bind")
 if failures: pet.queue_free();candidate.queue_free();await process_frame;quit(1); return
 # Actual playable factory does these before the role-specific override.
 # The shipped Pet._fit_model computes a union; unshifted GLB floor native pads establish a conservative reference here.
 var floor_y=INF
 var feet:Array[Array]=[[],[],[],[]]
 for mesh:MeshInstance3D in original.find_children("*","MeshInstance3D",true,false):
  if not mesh.skin or mesh.name==&"LarryDetachedScarf":continue
  for surf in mesh.mesh.get_surface_count():
   var a=mesh.mesh.surface_get_arrays(surf); var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
   if a[Mesh.ARRAY_BONES]==null:continue
   var joins:PackedInt32Array=a[Mesh.ARRAY_BONES]; var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
   @warning_ignore("integer_division")
   var width=joins.size()/v.size()
   for n in v.size():
    for k in width:
     var bind=joins[n*width+k]; var b=t.find_bone(mesh.skin.get_bind_name(bind)); b=b if b>=0 else mesh.skin.get_bind_bone(bind)
     if b<0 or w[n*width+k]<.52:continue
     var f=FEET.find(String(t.get_bone_name(b)))
     if f<0:continue
     var local=mesh.skin.get_bind_pose(bind)*v[n]
     var rest_y=(t.get_bone_global_rest(b)*local).y
     if rest_y>t.get_bone_global_rest(b).origin.y-.018:continue
     feet[f].append([local,b]); floor_y=minf(floor_y,rest_y)
 check(is_finite(floor_y) and feet.all(func(f):return f.size()>20),"original actual weighted pads")
 floor_y=t.to_local(pet.global_position).y
 print("actual Pet floor ",floor_y," fit position ",original.position)
 var stock=dst.get_animation_library(&"")
 var replacement=AnimationLibrary.new()
 var authored=AnimationLibrary.new()
 var census=[]
 for i in t.get_bone_count():census.append([String(t.get_bone_name(i)),t.get_bone_parent(i),t.get_bone_rest(i)])
 authored.set_meta("basic_motion_schema",1);authored.set_meta("model_key","larry");authored.set_meta("role","playable");authored.set_meta("rig_census",census);authored.set_meta("candidate_sha256",FileAccess.get_sha256(args[0]))
 for key in stock.get_animation_list(): replacement.add_animation(key,stock.get_animation(key))
 for key in [&"idle",&"walk"]:
  var base=stock.get_animation(key); var clip=base.duplicate() as Animation
  var source=src.get_animation(key); var length=base.length
  var prefix=""
  for tr in base.get_track_count():
   var p=base.track_get_path(tr)
   if p.get_subname_count()==1 and p.get_subname(0)==&"root":prefix=String(p).get_slice(":",0);break
  check(not prefix.is_empty(),"target actual animation bone path "+String(key))
  var selected=MAPPING.duplicate()
  if key==&"idle":
   # Idle only retarget torso/head/tail; retain stock facial/feet and stance.
   for bone in selected.keys():
    if bone not in ["hips","chest","neck","head","tail"]: selected.erase(bone)
  var slots={}
  for bone in selected:
   var target=t.find_bone(bone); var mapped=s.find_bone(selected[bone]); var at=NodePath(prefix+":"+bone)
   var pos=clip.find_track(at,Animation.TYPE_POSITION_3D); var rot=clip.find_track(at,Animation.TYPE_ROTATION_3D)
   if pos<0:pos=clip.add_track(Animation.TYPE_POSITION_3D);clip.track_set_path(pos,at)
   if rot<0:rot=clip.add_track(Animation.TYPE_ROTATION_3D);clip.track_set_path(rot,at)
   for index in [pos,rot]:
    while clip.track_get_key_count(index)>0:clip.track_remove_key(index,clip.track_get_key_count(index)-1)
    clip.track_set_interpolation_type(index,Animation.INTERPOLATION_LINEAR)
   slots[bone]=[target,mapped,pos,rot]
  src.play(key); s.reset_bone_poses()
  var count=60 if key==&"idle" else 30
  var scale_drift=0.0
  for frame in count+1:
   var phi=float(frame%count)/count
   for group in (3 if key==&"walk" else 1):
    # Preserve Larry's established lateral four-beat walking order; the
    # Blender demonstration's diagonal walk is not the production gait.
    var shift=[0.0,0.5,-0.10][group]
    src.seek(fposmod(phi+shift,1.0)*source.length,true);src.advance(0.0);s.force_update_all_bone_transforms()
    for bone in slots:
     var limbgroup=1 if bone.begins_with("BL_") or bone.begins_with("BR_") else (2 if bone.begins_with("FL_") or bone.begins_with("FR_") else 0)
     if limbgroup!=group:continue
     var row=slots[bone]; var i=row[0]; var j=row[1]
     var delta=source_chain(s,j,true).affine_inverse()*source_chain(s,j,false)
     delta.origin*=model_scale
     var pose=local_rest(t,i)*delta
     scale_drift=maxf(scale_drift,pose.basis.get_scale().distance_to(local_rest(t,i).basis.get_scale()))
     clip.position_track_insert_key(row[2],float(frame)/count*length,pose.origin)
     clip.rotation_track_insert_key(row[3],float(frame)/count*length,pose.basis.get_rotation_quaternion())
  check(scale_drift<0.0001,"candidate introduces no scale "+String(key))
  clip.loop_mode=Animation.LOOP_LINEAR
  var delta_clip=Animation.new();delta_clip.length=length;delta_clip.loop_mode=Animation.LOOP_LINEAR
  for bone in slots:
   var row=slots[bone];clip.copy_track(row[2],delta_clip);clip.copy_track(row[3],delta_clip)
  authored.add_animation(key,delta_clip)
  replacement.remove_animation(key);replacement.add_animation(key,clip)
  print("candidate clip ",key," length=",length," slots=",selected.size()," scale_drift=",scale_drift)
 # Measure actual original weighted pads for the stock and mapped walk, not candidate's changed skin weights.
 var legacy_metrics=measure(dst,t,feet,floor_y,"walk")
 var legacy_idle=measure(dst,t,feet,floor_y,"idle")
 dst.remove_animation_library(&"");dst.add_animation_library(&"",replacement)
 var mapped_metrics=measure(dst,t,feet,floor_y,"walk")
 var mapped_idle=measure(dst,t,feet,floor_y,"idle")
 print("legacy ",legacy_metrics);print("mapped ",mapped_metrics);print("legacy idle ",legacy_idle);print("mapped idle ",mapped_idle)
 check(mapped_metrics.contact<=.025 and mapped_metrics.lift>.041,"original rig actual mapped walk floor/swing threshold")
 check(mapped_metrics.contact<=legacy_metrics.contact+.005,"no ground quality regression relative to production")
 check(mapped_metrics.lag.x>=.05 and mapped_metrics.lag.x<=.15 and mapped_metrics.lag.y>=.05 and mapped_metrics.lag.y<=.15,"original lateral footfall timing")
 check(mapped_idle.contact<=legacy_idle.contact+.005 and mapped_idle.lift<=maxf(legacy_idle.lift+.005,.025),"idle stance not degraded")
 for key in stock.get_animation_list():
  if key not in [&"idle",&"walk"]:check(stock.get_animation(key)==replacement.get_animation(key),"legacy action same resource "+String(key))
 if failures==0 and args.size()>1:
  check(ResourceSaver.save(authored,args[1],ResourceSaver.FLAG_COMPRESS)==OK,"native ResourceSaver animation delta output")
  print("native author resource SHA256 ",FileAccess.get_sha256(args[1]))
 print("LARRY RETARGET PROBE ",checks-failures,"/",checks)
 pet.queue_free();candidate.queue_free();WALK._libraries.clear();GAIT._cache.clear();await process_frame;quit.call_deferred(0 if failures==0 else 1)
func measure(player:AnimationPlayer,s:Skeleton3D,feet:Array[Array],floor_y:float,key:String)->Dictionary:
 var lows=[INF,INF,INF,INF];var highs=[-INF,-INF,-INF,-INF];var samples=[[],[],[],[]]
 player.stop();s.reset_bone_poses(); player.play(key)
 for tick in 160:
  player.seek(float(tick)/160*player.get_animation(key).length,true);player.advance(0);s.force_update_all_bone_transforms()
  for id in 4:
   var y=INF
   for item in feet[id]:y=minf(y,(s.get_bone_global_pose(item[1])*item[0]).y)
   lows[id]=minf(lows[id],y); highs[id]=maxf(highs[id],y);samples[id].append(y)
 var contact=0.0;var lift=INF
 for id in 4:contact=maxf(contact,absf(lows[id]-floor_y));lift=minf(lift,highs[id]-lows[id])
 var land=[0.0,0.0,0.0,0.0]
 for i in 4:
  var peak=samples[i].find(highs[i]); var cut=lows[i]+.022
  for d in range(1,160):
   var step=posmod(peak+d,160)
   if samples[i][step]<=cut and samples[i][posmod(step-1,160)]>cut:land[i]=float(step)/160;break
 return {"contact":contact,"lift":lift,"lows":lows,"highs":highs,"floor_y":floor_y,"land":land,"lag":Vector2(fposmod(land[1]-land[0],1),fposmod(land[3]-land[2],1))}
