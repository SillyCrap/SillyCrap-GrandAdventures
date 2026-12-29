extends SceneTree
## Owner-confirmed Huli Jing / Phantom Blizzard Fox independent original
## source motion studies. Five genuine visible plume chains in the source
## sculpt, not nine rebuilt tails, no fake grounded gait or capture.
const SOURCE="res://assets/models/dimension_capture/beasts/phantom_blizzard_fox/rig/phantom_blizzard_fox_rig.gltf"
const OUTPUT="res://assets/models/dimension_capture/beasts/phantom_blizzard_fox/motion_review/huli_jing_phantom_combat_motion_review.tres"
const READY="Phantom Blizzard Fox — Idle Plume Drift"
const BITE="Huli Jing — Phantom Jaw Lunge Study"
const SWEEP="Huli Jing — Right Phantom Plume Sweep Study"
const RECOIL="Huli Jing — Phantom Recoil Study"
const YIELD="Huli Jing — Yielding Fox Bow Study"
const STABILIZE="Huli Jing — Talisman Plume Breath Study"
var sk:Skeleton3D
var ap:AnimationPlayer
var source:Animation
var forward:Vector3
var pitch:Vector3
func _initialize()->void:call_deferred("run")
func curve(at:float,keys:Array)->float:
 for i:int in range(1,keys.size()):
  if at<=float(keys[i][0]):
   var q:float=clampf((at-float(keys[i-1][0]))/(float(keys[i][0])-float(keys[i-1][0])),0.,1.)
   q=q*q*(3.-2.*q)
   return lerpf(float(keys[i-1][1]),float(keys[i][1]),q)
 return float(keys[-1][1])
# The original fox's actual local neck and plume axes are asymmetric.
# Express intended native world-axis choreography in the actual posed
# bone frame. No replacement skeletal controls or generic walk clip.
func bend_world(name:String,axis:Vector3,amount:float)->void:
 if absf(amount)<.000001:return
 var bone=sk.find_bone(name)
 if bone<0:return
 var posed=sk.get_bone_global_pose(bone).basis.orthonormalized().get_rotation_quaternion()
 var local:Vector3=posed.inverse()*axis.normalized()
 sk.set_bone_pose_rotation(bone,(sk.get_bone_pose_rotation(bone)*Quaternion(local,amount)).normalized())
 sk.force_update_all_bone_transforms()
func body_shift(height:float,reach:=0.)->void:
 var bone=sk.find_bone("root")
 sk.set_bone_pose_position(bone,sk.get_bone_pose_position(bone)+Vector3.UP*height+forward*reach)
 sk.force_update_all_bone_transforms()
func neck(b:float,h:float,jaw:float)->void:
 bend_world("neck",pitch,b);bend_world("head",pitch,h);bend_world("jaw",pitch,jaw)
func tail_chain(stem:String,a:float,heave:float)->void:
 # Explicit actual four-joint independent sculpted plume source.
 for i in 4:
  var n=stem+"_%02d"%(i+1)
  bend_world(n,Vector3.UP,a*[1.,.70,.43,.26][i])
  bend_world(n,pitch,heave*[.45,.60,.72,.43][i])
func counter_tails(a:float,height:float)->void:
 tail_chain("tail_outer_high",-a*.24,height*.38)
 tail_chain("tail_inner_high",-a*.19,height*.27)
 tail_chain("tail_right_low",-a*.23,height*.22)
 tail_chain("tail_sweeping_low",-a*.16,height*.12)
func sweep_plume(stem:String,primary:float,swing:float,lift:float)->void:
 # Native reconstructed rejected extreme tiny source edges share the
 # tail_right_high_01 / tail_right_low_01 weights across the other
 # attached plumes. Synchronize these actual shared root channels;
 # individual distal articulation creates the distinct visible sweep.
 bend_world(stem+"_01",Vector3.UP,swing*.06)
 bend_world(stem+"_01",pitch,lift*.06)
 for i in range(1,4):
  var n=stem+"_%02d"%(i+1)
  bend_world(n,Vector3.UP,primary*swing*[.0,.65,.60,.40][i])
  bend_world(n,pitch,primary*lift*[.0,.45,.50,.35][i])
func pose(role:String,t:float)->void:
 ap.stop();sk.reset_bone_poses();ap.play(READY);ap.seek(0.,true);ap.pause();sk.force_update_all_bone_transforms()
 match role:
  "bite":
   var neck_a=curve(t,[[0.,0.],[.16,-.018],[.44,-.045],[.54,-.045],[.70,.085],[.84,.043],[1.10,.012],[1.42,0.]])
   var jaw_a=curve(t,[[0.,0.],[.16,.012],[.44,.065],[.54,.083],[.70,-.030],[.84,-.013],[1.42,0.]])
   neck(neck_a,neck_a*.50,jaw_a)
   var weight=curve(t,[[0.,0.],[.44,-.012],[.70,.018],[.84,.008],[1.42,0.]])
   body_shift(-absf(weight)*.32,weight)
   tail_chain("tail_right_high",-neck_a*.22,neck_a*.16);counter_tails(neck_a*.35,neck_a*.18)
  "sweep":
   # The right high plume coils and whips; the remaining four native
   # visible plume chains counterbalance, not four extra damage arcs.
   # Actual imported edge audit rejected the first over-broad sweep
   # (2.329x extension / .218 compression). Preserve source shape
   # with measured restrained same-curve movement; the true original
   # weighted plume silhouette must still pass its separate threshold.
   var swing=.40*curve(t,[[0.,0.],[.18,-.023],[.46,-.082],[.57,-.082],[.76,.100],[.94,.128],[1.15,.05],[1.62,0.]])
   var lift=.40*curve(t,[[0.,0.],[.46,.026],[.57,.041],[.94,-.032],[1.15,.012],[1.62,0.]])
   sweep_plume("tail_right_high",1.,swing,lift)
   sweep_plume("tail_right_low",.22,swing,lift)
   sweep_plume("tail_outer_high",-.15,swing,lift)
   sweep_plume("tail_inner_high",-.12,swing,lift)
   sweep_plume("tail_sweeping_low",-.10,swing,lift)
   bend_world("pelvis",Vector3.UP,swing*.08)
   neck(-swing*.06,-swing*.12,0.)
   body_shift(curve(t,[[0.,0.],[.46,.009],[.80,-.007],[1.62,0.]]))
  "recoil":
   var a=curve(t,[[0.,0.],[.14,-.045],[.32,-.026],[.58,-.009],[.96,0.]])
   var y=curve(t,[[0.,0.],[.14,.055],[.32,.031],[.58,.008],[.96,0.]])
   neck(a,a*.75,a*.30);bend_world("head",Vector3.UP,y)
   tail_chain("tail_right_high",a*.28,-a*.15);counter_tails(a*.32,a*.09)
   body_shift(-absf(a)*.18,a*.28)
  "yield":
   var a=curve(t,[[0.,0.],[.20,.016],[.72,.054],[1.35,.080],[1.56,.080]])
   neck(a,a*.63,-a*.13)
   tail_chain("tail_right_high",-a*.28,-a*.29);counter_tails(a*.45,-a*.31)
   body_shift(-a*.13)
  "stabilize":
   var a=curve(t,[[0.,.080],[.31,.067],[.68,.055],[1.05,.071],[1.45,.080]])
   neck(a,a*.63,-a*.13)
   tail_chain("tail_right_high",-a*.28,-a*.29);counter_tails(a*.45,-a*.31)
   body_shift(-a*.13)
func value(type:int,bone:int)->Variant:
 match type:
  Animation.TYPE_POSITION_3D:return sk.get_bone_pose_position(bone)
  Animation.TYPE_ROTATION_3D:return sk.get_bone_pose_rotation(bone)
  Animation.TYPE_SCALE_3D:return sk.get_bone_pose_scale(bone)
 return null
func equal(a:Variant,b:Variant)->bool:
 if a is Vector3 and b is Vector3:return a.distance_to(b)<.000001
 if a is Quaternion and b is Quaternion:return absf(a.dot(b))>.99999999
 return false
func create(role:String,length:float,beats:Array)->Animation:
 var result=Animation.new();result.length=length;result.loop_mode=Animation.LOOP_NONE
 var times:Array[float]=[]
 for i:int in range(ceili(length*30.)+1):times.append(minf(i/30.,length))
 for t:float in beats:
  var seen=false
  for at:float in times:
   if absf(at-t)<.000001:seen=true;break
  if not seen:times.append(t)
 times.sort()
 # Resolve exact native source target paths and bone identities once.
 var tracks:Array=[]
 var prefix=String(source.track_get_path(0).get_concatenated_names())
 for bone:int in sk.get_bone_count():
  var path=NodePath(prefix+":"+String(sk.get_bone_name(bone)))
  for type:int in [Animation.TYPE_POSITION_3D,Animation.TYPE_ROTATION_3D,Animation.TYPE_SCALE_3D]:
   var n:int=result.add_track(type);result.track_set_path(n,path)
   tracks.append({"track":n,"type":type,"bone":bone,"values":[]})
 for at:float in times:
  pose(role,at)
  for row:Dictionary in tracks:row.values.append(value(row.type,row.bone))
 for row:Dictionary in tracks:
  var values:Array=row.values;var moving:bool=false
  for val:Variant in values:
   if not equal(values[0],val):moving=true;break
  if moving:
   for n:int in times.size():result.track_insert_key(row.track,times[n],values[n])
  else:result.track_insert_key(row.track,0.,values[0])
 return result
func run()->void:
 var model=(load(SOURCE) as PackedScene).instantiate() as Node3D;root.add_child(model)
 sk=model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
 ap=model.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
 if sk==null or ap==null or not ap.has_animation(READY) or sk.get_bone_count()!=45 or ap.get_animation_list().size()!=2:
  print("HULI JING AUTHENTIC SOURCE IDENTITY NOT READY");quit(1);return
 source=ap.get_animation(READY)
 ap.stop();sk.reset_bone_poses();ap.play(READY);ap.seek(0.,true);ap.pause();sk.force_update_all_bone_transforms()
 forward=(sk.get_bone_global_pose(sk.find_bone("head")).origin-sk.get_bone_global_pose(sk.find_bone("pelvis")).origin).slide(Vector3.UP).normalized()
 pitch=Vector3.UP.cross(forward).normalized()
 var lib=AnimationLibrary.new()
 lib.add_animation(BITE,create("bite",1.42,[.16,.44,.54,.70,.84,1.10]))
 lib.add_animation(SWEEP,create("sweep",1.62,[.18,.46,.57,.76,.94,1.15]))
 lib.add_animation(RECOIL,create("recoil",.96,[.14,.32,.58]))
 lib.add_animation(YIELD,create("yield",1.56,[.20,.72,1.35]))
 lib.add_animation(STABILIZE,create("stabilize",1.45,[.31,.68,1.05]))
 var err=ResourceSaver.save(lib,OUTPUT)
 print("HULI JING NEW AUTHORED SOURCE MOTION ",err," native forward ",forward," clips ",lib.get_animation_list())
 for name in lib.get_animation_list():
  var a=lib.get_animation(name);print("HULI JING AUTHORED ROLE ",name," tracks ",a.get_track_count()," duration ",a.length)
 ap.stop();source=null;lib=null;model.queue_free();model=null;ap=null;sk=null
 _finish_exit.call_deferred(int(err!=OK))
func _finish_exit(status:int):
 var fx=root.get_node_or_null("Sfx")
 if is_instance_valid(fx):
  for child in fx.get_children():
   if child is AudioStreamPlayer or child is AudioStreamPlayer3D:child.stop();child.stream=null
 for i in 20:await process_frame
 quit(status)
