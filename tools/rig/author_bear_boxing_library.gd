extends SceneTree
## Native conversion of Blender-authored candidate to a compact, independent AnimationLibrary.
## Imports exact original normal Bear GLB and candidate in memory. No original file or import cache modification.
const DURATIONS:Dictionary={
 "bear_boxing_guard":.65,"bear_boxing_jab":.60,"bear_boxing_hook":.80,"bear_boxing_block":.48,
 "bear_boxing_dodge":.58,"bear_boxing_stagger":.42,"bear_escape_jump":1.10,"bear_landing":.42,"bear_boxing_shuffle":.80,"bear_gorilla_run":.68}
var checks:=0
var failures:=0
func check(ok:bool,label:String):
 checks+=1
 if not ok:failures+=1;printerr("FAIL ",label)
func _initialize(): call_deferred("run")
func load_model(path:String)->Node3D:
 var doc:=GLTFDocument.new()
 var state:=GLTFState.new()
 if doc.append_from_file(path,state)!=OK:return null
 var n:=doc.generate_scene(state) as Node3D
 root.add_child(n)
 return n
func pose(s:Skeleton3D,i:int)->Transform3D:
 return Transform3D(Basis(s.get_bone_pose_rotation(i)).scaled_local(s.get_bone_pose_scale(i)),s.get_bone_pose_position(i))
func error(a:Transform3D,b:Transform3D)->float:
 return maxf(a.origin.distance_to(b.origin),maxf(a.basis.x.distance_to(b.basis.x),maxf(a.basis.y.distance_to(b.basis.y),a.basis.z.distance_to(b.basis.z))))
func run():
 var args:=OS.get_cmdline_user_args()
 if args.size()<3:quit(1);return
 var original:=load_model(args[0])
 var candidate:=load_model(args[1])
 if original==null or candidate==null:check(false,"native imports");quit(1);return
 var t:=original.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
 var s:=candidate.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
 var dst:=original.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
 var src:=candidate.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
 check(t.get_bone_count()==s.get_bone_count(),"authentic source bone count")
 var map:Array[int]=[]
 var census:Array=[]
 var max_rest:=0.
 for i in t.get_bone_count():
  var n:=String(t.get_bone_name(i))
  var j:=s.find_bone(n);check(j>=0,"bone "+n)
  map.append(j)
  census.append([n,t.get_bone_parent(i),t.get_bone_rest(i)])
  if j<0:continue
  var p:=t.get_bone_parent(i);var q:=s.get_bone_parent(j)
  check((p<0 and q<0) or (p>=0 and q>=0 and t.get_bone_name(p)==s.get_bone_name(q)),"same ancestry "+n)
  max_rest=maxf(max_rest,error(t.get_bone_rest(i),s.get_bone_rest(j)))
 print("Native source rest max error ",max_rest)
 check(max_rest<.0002,"identical native skeletal rest")
 var original_root:=dst.get_node_or_null(dst.root_node)
 check(original_root!=null,"original animation root")
 if failures:quit(1);return
 var target_path:=original_root.get_path_to(t)
 var original_library:=dst.get_animation_library(&"")
 var payload:=AnimationLibrary.new()
 payload.set_meta("bear_boxing_schema",1)
 payload.set_meta("model_key","bear")
 payload.set_meta("rig_census",census)
 payload.set_meta("source_sha256",FileAccess.get_sha256(args[0]))
 var max_scale_error:=0.0
 for key in DURATIONS:
  check(src.has_animation(key),"candidate "+key)
  if not src.has_animation(key):continue
  var ca:=src.get_animation(key)
  var expected:float=DURATIONS[key]
  print(key," candidate length ",ca.length," requested ",expected)
  check(absf(ca.length-expected)<.075,"candidate duration "+key)
  var a:=Animation.new()
  a.length=expected
  a.loop_mode=Animation.LOOP_LINEAR if key in ["bear_boxing_shuffle","bear_gorilla_run"] else Animation.LOOP_NONE
  a.step=1.0/30.0
  var position:Array[int]=[]
  var rotation:Array[int]=[]
  for i in t.get_bone_count():
   var path:=NodePath(String(target_path)+":"+String(t.get_bone_name(i)))
   var p:=a.add_track(Animation.TYPE_POSITION_3D)
   a.track_set_path(p,path)
   a.track_set_interpolation_type(p,Animation.INTERPOLATION_LINEAR)
   position.append(p)
   var r:=a.add_track(Animation.TYPE_ROTATION_3D)
   a.track_set_path(r,path)
   a.track_set_interpolation_type(r,Animation.INTERPOLATION_LINEAR)
   rotation.append(r)
  var times:Array[float]=[]
  for frame in ceili(expected*30)+1:
   var time:=minf(float(frame)/30.0,expected)
   if times.is_empty() or absf(time-times.back())>.00001:times.append(time)
  if key in ["bear_boxing_jab","bear_boxing_hook"]:times.append(.21)
  times.sort()
  src.play(key)
  # Exact Blender candidate time normalized to requested duration, preserving impact frame.
  for tt in times:
   s.reset_bone_poses()
   src.seek(tt/expected*ca.length,true)
   src.advance(0.0)
   s.force_update_all_bone_transforms()
   for i in t.get_bone_count():
    var j:int=map[i]
    var delta:=s.get_bone_rest(j).affine_inverse()*pose(s,j)
    var at:=t.get_bone_rest(i)*delta
    max_scale_error=maxf(max_scale_error,at.basis.get_scale().distance_to(t.get_bone_rest(i).basis.get_scale()))
    a.position_track_insert_key(position[i],tt,at.origin)
    a.rotation_track_insert_key(rotation[i],tt,at.basis.get_rotation_quaternion())
  if key in ["bear_boxing_shuffle","bear_gorilla_run"]:
   var loop_err:=0.0
   for track in a.get_track_count():
    var first:Variant=a.track_get_key_value(track,0)
    # GLTF time quantization truncates the last fractional frame; exact
    # cyclic authored endpoint equals phase zero, so close the native loop.
    a.track_set_key_value(track,a.track_get_key_count(track)-1,first)
    var last:Variant=a.track_get_key_value(track,a.track_get_key_count(track)-1)
    if first is Vector3:loop_err=maxf(loop_err,first.distance_to(last))
    elif first is Quaternion:loop_err=maxf(loop_err,first.angle_to(last))
   check(loop_err<.001,"seamless locomotion endpoints "+key)
   print(key," loop endpoint error ",loop_err)
  if args.size()>3 and ResourceLoader.exists(args[3]):
   var prior:=ResourceLoader.load(args[3]) as AnimationLibrary
   if prior!=null and prior.has_animation(key):
    a=prior.get_animation(key)
  payload.add_animation(key,a)
 print("Max converted scale error ",max_scale_error)
 check(max_scale_error<.0003,"no introduced scale")
 # Only new named clips are appended; existing stock animation objects remain identical.
 var merged:=original_library.duplicate() as AnimationLibrary
 for key in payload.get_animation_list():
  check(not merged.has_animation(key),"no stock clip replaced "+String(key))
  merged.add_animation(key,payload.get_animation(key))
 for key in original_library.get_animation_list():check(merged.get_animation(key)==original_library.get_animation(key),"same original clip "+String(key))
 dst.remove_animation_library(&"")
 dst.add_animation_library(&"",merged)
 # Native actual skeleton movement and glove extension.
 var gl:=t.find_bone("glove.L");var gr:=t.find_bone("glove.R")
 var hip:=t.find_bone("hips");var fl:=t.find_bone("foot.L");var fr:=t.find_bone("foot.R")
 for key in DURATIONS:
  dst.play(key)
  t.reset_bone_poses()
  dst.seek(0.,true);dst.advance(0.);t.force_update_all_bone_transforms()
  var l0:=t.get_bone_global_pose(gl).origin;var r0:=t.get_bone_global_pose(gr).origin
  var hip0:=t.get_bone_global_pose(hip).origin
  var f0:=t.get_bone_global_pose(fl).origin;var f1:=t.get_bone_global_pose(fr).origin
  var tt:=.21 if key in ["bear_boxing_jab","bear_boxing_hook"] else float(DURATIONS[key])*.30 if key in ["bear_boxing_shuffle","bear_gorilla_run"] else float(DURATIONS[key])*.6
  dst.seek(tt,true);dst.advance(0.);t.force_update_all_bone_transforms()
  var l:=t.get_bone_global_pose(gl).origin;var r:=t.get_bone_global_pose(gr).origin
  var hh:=t.get_bone_global_pose(hip).origin
  var f2:=t.get_bone_global_pose(fl).origin;var f3:=t.get_bone_global_pose(fr).origin
  var moved:=maxf(maxf(l.distance_to(l0),r.distance_to(r0)),maxf(hh.distance_to(hip0),maxf(f2.distance_to(f0),f3.distance_to(f1))))
  print(key," movement ",moved," glove deltas ",l-l0," / ",r-r0," foot delta ",f2-f0," / ",f3-f1)
  check(moved>.015,"actual movement "+key)
  if key=="bear_boxing_jab":check(r.z-r0.z>.10,"visible right jab contact extends forward")
  if key=="bear_boxing_hook":check(l.z-l0.z>.10,"visible left hook contact extends forward")
  if key in ["bear_boxing_jab","bear_boxing_hook","bear_boxing_guard","bear_boxing_block","bear_boxing_dodge","bear_boxing_stagger"]:
   check(maxf(f2.distance_to(f0),f3.distance_to(f1))<.012,"planted foot joint contact "+key)
  if key in ["bear_boxing_shuffle","bear_gorilla_run"]:check(maxf(f2.distance_to(f0),f3.distance_to(f1))>.025,"locomotion actual foot stride "+key)
  if key=="bear_escape_jump":check(f2.y-f0.y>.07 and f3.y-f1.y>.07,"airborne tucked legs")
 if failures==0:
  check(ResourceSaver.save(payload,args[2],ResourceSaver.FLAG_COMPRESS)==OK,"native clip library resource saved")
 print("Author native ",checks-failures,"/",checks)
 original.free();candidate.free()
 quit(0 if failures==0 else 1)
