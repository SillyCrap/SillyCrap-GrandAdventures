extends SceneTree
## Reload saved gait resources, validate all old keys and evaluate exactly the
## fourteen accessory tracks on the native raw skeleton. The eight runtime-only
## limb pivots of playable clips are intentionally outside this sub-test.
var passed:=0
var failed:=0
func _initialize()->void:run.call_deferred()
func test(ok:bool,s:String)->void:
 if ok:passed+=1;print("PASS ",s)
 else:failed+=1;printerr("FAIL ",s)
func run()->void:
 var srcdir:=""
 var outdir:=""
 var glb:=""
 for a in OS.get_cmdline_user_args():
  if a.begins_with("--source="):srcdir=a.trim_prefix("--source=")
  if a.begins_with("--candidate="):outdir=a.trim_prefix("--candidate=")
  if a.begins_with("--glb="):glb=a.trim_prefix("--glb=")
 var doc:=GLTFDocument.new();var st:=GLTFState.new()
 if doc.append_from_file(glb,st)!=OK:quit(1);return
 var actor:=doc.generate_scene(st);root.add_child(actor)
 var rig:Skeleton3D=actor.find_children("*","Skeleton3D",true,false)[0]
 var anim:AnimationPlayer=actor.find_children("*","AnimationPlayer",true,false)[0]
 var names:Array[StringName]=[&"carl_ribbon_flutter",&"carl_ear_tag_swing",&"carl_bouquet_head_sway",&"carl_bouquet_jaw_sway",&"carl_bell_chest_swing",&"carl_bell_neck_swing",&"carl_bell_left_swing",&"carl_bell_right_swing",&"carl_bell_clapper_swing",&"carl_bird_chest_bob",&"carl_bird_neck_bob",&"carl_bird_head_bob",&"carl_bird_look",&"carl_bird_tail_flick"]
 var ids:Array[int]=[]
 for n in names:ids.append(rig.find_bone(n))
 test(not ids.has(-1),"all fourteen actual accessory controls present")
 for name:String in ["carl.res","carl_playable_walk.res","carl_playable_run.res"]:
  var src:=ResourceLoader.load(srcdir.path_join(name),"Animation",ResourceLoader.CACHE_MODE_IGNORE) as Animation
  var after:=ResourceLoader.load(outdir.path_join(name),"Animation",ResourceLoader.CACHE_MODE_IGNORE) as Animation
  if src==null or after==null:failed+=1;continue
  var equal:=after.get_track_count()==src.get_track_count()+5 and after.length==src.length and after.loop_mode==src.loop_mode
  for i in src.get_track_count():
   equal=equal and after.track_get_type(i)==src.track_get_type(i) and after.track_get_path(i)==src.track_get_path(i) and after.track_get_interpolation_type(i)==src.track_get_interpolation_type(i) and after.track_get_key_count(i)==src.track_get_key_count(i)
   for k in src.track_get_key_count(i):
    equal=equal and after.track_get_key_time(i,k)==src.track_get_key_time(i,k) and after.track_get_key_value(i,k)==src.track_get_key_value(i,k) and after.track_get_key_transition(i,k)==src.track_get_key_transition(i,k)
  test(equal,"reloaded "+name+" preserves all previous keys, paths, transitions, duration and types")
  var probe:=Animation.new();probe.length=after.length;probe.loop_mode=after.loop_mode
  for j in after.get_track_count():
   var path:=after.track_get_path(j)
   if path.get_subname_count()!=1 or not path.get_subname(0) in names:continue
   var t:=probe.add_track(Animation.TYPE_ROTATION_3D);probe.track_set_path(t,path);probe.track_set_interpolation_type(t,after.track_get_interpolation_type(j))
   for k in after.track_get_key_count(j):probe.rotation_track_insert_key(t,after.track_get_key_time(j,k),after.track_get_key_value(j,k))
  var library:=AnimationLibrary.new();library.add_animation("probe",probe)
  if anim.has_animation_library("BirdQA"):anim.remove_animation_library("BirdQA")
  anim.add_animation_library("BirdQA",library)
  rig.reset_bone_poses();anim.play("BirdQA/probe",0.)
  var maxima:Array[float]=[0.,0.,0.,0.,0.,0.,0.,0.,0.,0.,0.,0.,0.,0.]
  for i in 17:
   anim.seek(probe.length*float(i)/16.,true);anim.advance(0.)
   for j in 14:maxima[j]=maxf(maxima[j],rig.get_bone_pose_rotation(ids[j]).angle_to(Quaternion.IDENTITY))
  test(probe.get_track_count()==14 and maxima.min()>.055 and absf(maxima[2]-maxima[3])<.00001 and absf(maxima[4]-maxima[7])<.00001,name+" all prior accessory tracks and five new bird controls genuinely animate")
  print(name," peaks ",maxima)
 print("BIRD GAIT QA ",passed,"/",passed+failed);quit(int(failed>0))
