extends SkeletonModifier3D
## Actual owner skin weighted tail, ears and whiskers. Physics response uses
## the proven repository Belton damped follower and Casey delayed chain
## templates, not per-frame random wobble or a visual root transform.
## No gameplay, no face/lid/arm/foot writes, no deformation while defeated.
var actor:CharacterBody3D
var limbs:PackedInt32Array=[]
var angles:Array[Vector3]=[]
var speeds:Array[Vector3]=[]
var previous_velocity:=Vector3.ZERO
var previous_position:=Vector3.ZERO
var previous_body:=Vector3.ZERO
var primed:=false
var ground_before:=false
var impact_energy:=0.0
var measured_peak:=0.0
var last_input:=Vector3.ZERO
const NAMES=["tail_base","tail_middle","tail_curl","tail_tip","ear.L","ear.R","whisker.L","whisker.R"]
# Individual angular limits from actual weighted source axis audit. Chain
# tip lag produces a larger combined visible silhouette than one whole-tail swing.
const LIMITS=[.135,.17,.19,.205,.10,.095,.070,.066]
const STIFFNESS=[128.,95.,73.,58.,166.,153.,182.,170.]
const DRAG=[13.5,11.0,9.4,8.7,16.0,15.2,17.5,16.7]
static func attach(model:Node3D,driver:CharacterBody3D)->Node:
 var rigs:=model.find_children("*","Skeleton3D",true,false)
 if rigs.is_empty():return null
 var sk:=rigs[0] as Skeleton3D
 for n in NAMES:
  if sk.find_bone(n)<0:return null
 var mod:SkeletonModifier3D=load("res://scripts/pom_eye_secondary_motion.gd").new()
 mod.name="PomEyeWeightedInertialFollowThrough";mod.actor=driver;sk.add_child(mod)
 return mod
func _ready()->void:
 var sk:=get_skeleton()
 for n in NAMES:
  limbs.append(sk.find_bone(n));angles.append(Vector3.ZERO);speeds.append(Vector3.ZERO)
func _reset(v:Vector3,pos:Vector3,body:Vector3,ground:bool)->void:
 primed=true;previous_velocity=v;previous_position=pos;previous_body=body;ground_before=ground;impact_energy=0.
 for i in angles.size():angles[i]=Vector3.ZERO;speeds[i]=Vector3.ZERO
func _process_modification_with_delta(delta:float)->void:
 if not is_instance_valid(actor) or delta<=0.:return
 var sk:=get_skeleton()
 if limbs.size()!=NAMES.size():return
 var body_idx:=sk.find_bone("body");var center:=sk.get_bone_global_pose(body_idx).origin
 var v:=actor.velocity;var pos:=actor.global_position;var grounded:=actor.is_on_floor()
 # Prevent stale momentum on spawn/teleport/retreat. Never override defeat.
 if not primed or previous_position.distance_to(pos)>2.25 or actor.life<=0 or not actor.is_visible_in_tree():
  _reset(v,pos,center,grounded);return
 var safe_dt:=maxf(.008,delta);var dt:=minf(.033,delta)
 var inv:=sk.global_basis.orthonormalized().inverse()
 var local_v:=inv*v
 var accel:=inv*((v-previous_velocity)/safe_dt)
 # Actual source pelvis motion drives secondary lag while claws emerge,
 # before the capsule is enabled. It also reads the authentic pose load.
 var torso_velocity:=(center-previous_body)/safe_dt
 if grounded and not ground_before and previous_velocity.y<-1.5:impact_energy=clampf(-previous_velocity.y*.075,0.,.55)
 impact_energy=move_toward(impact_energy,0.,dt*1.4)
 previous_velocity=v;previous_position=pos;previous_body=center;ground_before=grounded
 # Belton velocity/acceleration follower drives mass; delayed tail links
 # follow Casey's successively softer chain instead of rotating together.
 var pull:=Vector3(clampf(-local_v.z*.028-accel.y*.0031-torso_velocity.y*.07+impact_energy*.31,-.21,.21),
  clampf(-local_v.x*.045-accel.x*.006,-.20,.20),clampf(-accel.x*.0019,-.075,.075))
 last_input=pull
 var count:=maxi(1,ceili(dt/.00835));var step:=dt/float(count)
 for s in count:
  for i in angles.size():
   var target:=pull
   if i in [1,2,3]:target=angles[i-1]*1.22
   elif i in [4,5]:
    var side:=1. if i==4 else -1.
    target=Vector3(-pull.x*.65,side*pull.y*.42,side*pull.x*.28+pull.z*.45)
   elif i in [6,7]:
    var side:=1. if i==6 else -1.
    target=Vector3(pull.x*.42,side*pull.y*.30,-side*pull.x*.13+pull.z*.22)
   target=target.limit_length(float(LIMITS[i]))
   speeds[i]+=(float(STIFFNESS[i])*(target-angles[i])-float(DRAG[i])*speeds[i])*step
   angles[i]=(angles[i]+speeds[i]*step).limit_length(float(LIMITS[i]))
 for i in limbs.size():
  var b:=limbs[i];var vec:=angles[i];measured_peak=maxf(measured_peak,vec.length())
  if vec.length()<.00001:continue
  var local:=sk.get_bone_global_pose(b).basis.orthonormalized().inverse()*vec.normalized()
  sk.set_bone_pose_rotation(b,(sk.get_bone_pose_rotation(b)*Quaternion(local,vec.length())).normalized())
