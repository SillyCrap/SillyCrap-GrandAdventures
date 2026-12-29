extends SceneTree
## Owner-confirmed Yang Yanguai / Thunderhorn Bellwraith. Preserve all
## seven original weighted native motions; author only independent
## device-vigil breathing from exact original yielded kneel terminal.
const SOURCE="res://assets/models/dimension_capture/beasts/thunderhorn_bellwraith/rig/thunderhorn_bellwraith_motion.gltf"
const OUTPUT="res://assets/models/dimension_capture/beasts/thunderhorn_bellwraith/motion_review/yang_yanguai_talisman_motion_review.tres"
const YIELD="Thunderhorn — Yielding Kneel"
const STABILIZE="Yang Yanguai — Bell-Bound Talisman Vigil Study"
var sk:Skeleton3D
var ap:AnimationPlayer
var source:Animation
var forward:Vector3
var pitch:Vector3
func _initialize():call_deferred("run")
func curve(at:float,keys:Array)->float:
 for i:int in range(1,keys.size()):
  if at<=float(keys[i][0]):
   var q:float=clampf((at-float(keys[i-1][0]))/(float(keys[i][0])-float(keys[i-1][0])),0.,1.)
   q=q*q*(3.-2.*q)
   return lerpf(float(keys[i-1][1]),float(keys[i][1]),q)
 return float(keys[-1][1])
# The original ram's actual source neck axes are asymmetric.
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
func pose(_role:String,t:float)->void:
 ap.stop();sk.reset_bone_poses();ap.play(YIELD);ap.seek(1.8,true);ap.pause();sk.force_update_all_bone_transforms()
 var breath=curve(t,[[0.,0.],[.31,.014],[.66,.026],[1.03,.012],[1.45,0.]])
 var listen=curve(t,[[0.,0.],[.31,.014],[.66,-.032],[1.03,-.014],[1.45,0.]])
 bend_world("neck",pitch,breath*.7)
 bend_world("head",pitch,-breath*.24)
 bend_world("head",Vector3.UP,listen)
 bend_world("tail_base",Vector3.UP,listen*.18)
 bend_world("tail_tip",pitch,breath*.28)
 # The original welded bells and harness remain part of their actual
 # native source skin. Never fabricate independently articulated bells.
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
func run():
 var model=(load(SOURCE) as PackedScene).instantiate() as Node3D;root.add_child(model)
 sk=model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D;ap=model.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
 if sk==null or ap==null or not ap.has_animation(YIELD) or sk.get_bone_count()!=24 or ap.get_animation_list().size()!=7:
  print("YANG AUTHENTIC SOURCE IDENTITY NOT READY");quit(1);return
 source=ap.get_animation(YIELD);ap.play(YIELD);ap.seek(1.8,true);ap.pause();sk.force_update_all_bone_transforms()
 forward=(sk.get_bone_global_pose(sk.find_bone("head")).origin-sk.get_bone_global_pose(sk.find_bone("pelvis")).origin).slide(Vector3.UP).normalized()
 pitch=Vector3.UP.cross(forward).normalized()
 var lib=AnimationLibrary.new();lib.add_animation(STABILIZE,create("stabilize",1.45,[.31,.66,1.03]))
 var err=ResourceSaver.save(lib,OUTPUT)
 print("YANG YANGUAI NEW AUTHORED DEVICE VIGIL ",err," actual native source forward ",forward," clips ",lib.get_animation_list())
 ap.stop();source=null;lib=null;model.queue_free();model=null;ap=null;sk=null
 _finish_exit.call_deferred(int(err!=OK))
func _finish_exit(status:int):
 var fx=root.get_node_or_null("Sfx")
 if is_instance_valid(fx):
  for child in fx.get_children():
   if child is AudioStreamPlayer or child is AudioStreamPlayer3D:child.stop();child.stream=null
 for i in 20:await process_frame
 quit(status)
