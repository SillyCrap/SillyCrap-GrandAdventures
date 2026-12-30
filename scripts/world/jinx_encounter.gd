extends CharacterBody3D
## Authentic Jinx path actor. No model or placeholder is admitted until the
## owner-provided Meshy art has a verified, enabled import manifest.
const MODEL_PATH:="res://assets/models/folk/jinx/jinx.glb"
const MANIFEST_PATH:="res://assets/models/folk/jinx/jinx_manifest.json"
const PLAN=preload("res://scripts/world/jinx_path_plan.gd")
const VISUAL_HZ:=8.0
const EMERGE_TIME:=.35
const BURROW_TIME:=.28
var driver:Node3D
var curse:Node3D
var incident:=0
var points:=PackedVector3Array()
var ground:Callable
var permitted:Callable
var bounds:Rect2
var art:Node3D
var clip:AnimationPlayer
var run_clip:=""
var emerge_clip:=""
var visual_base:=0.
var body_height:=0.
var body_radius:=0.
var phase:="inactive"
var _phase_age:=0.
var _emerge_seconds:=EMERGE_TIME
var _step_age:=0.
var _pose_index:=-1
var _leg:=1
var _last_at:=Vector3.ZERO
var _stuck:=0.
var _shape:CollisionShape3D
var _receipt:WeakRef
var _spent:=false
var _rate:=PLAN.SPEED

static func verified_asset()->Dictionary:
 if not FileAccess.file_exists(MANIFEST_PATH) or not ResourceLoader.exists(MODEL_PATH,"PackedScene"):return {}
 var parsed:Variant=JSON.parse_string(FileAccess.get_file_as_string(MANIFEST_PATH))
 if not parsed is Dictionary or parsed.get("enabled",false)!=true or parsed.get("model","")!=MODEL_PATH:return {}
 var digest:String=str(parsed.get("source_sha256",""))
 if digest.length()!=64 or not digest.is_valid_hex_number():return {}
 if FileAccess.file_exists(MODEL_PATH) and FileAccess.get_sha256(MODEL_PATH).to_lower()!=digest.to_lower():return {}
 if not parsed.get("cel_shading_verified",false) or str(parsed.get("run","")).is_empty() or str(parsed.get("emerge","")).is_empty():return {}
 for k in ["scale","radius","height","foot_offset","yaw_degrees"]:
  if not (parsed.get(k) is float or parsed.get(k) is int) or not is_finite(float(parsed[k])):return {}
 var rad:=float(parsed.radius);var h:=float(parsed.height)
 if rad<.12 or rad>.55 or h<rad*2. or h>1.35 or parsed.scale<.01 or parsed.scale>10. or absf(parsed.foot_offset)>1.5:return {}
 return parsed

func _find_anim(n:Node,run:String,emerge:String)->AnimationPlayer:
 if n is AnimationPlayer and n.has_animation(run) and n.has_animation(emerge):return n
 for child in n.get_children():
  var found:=_find_anim(child,run,emerge)
  if found!=null:return found
 return null

func _has_skeleton(n:Node)->bool:
 if n is Skeleton3D and n.get_bone_count()>1:return true
 for child in n.get_children():
  if _has_skeleton(child):return true
 return false

func configure(owner:Node3D,target_director:Node3D,route:Dictionary,id:int,floor_query:Callable,allow:Callable)->bool:
 if is_inside_tree() or not is_instance_valid(owner) or owner.get_script()==null or owner.get_script().resource_path!="res://scripts/world/jinx_encounter_service.gd":return false
 var m:=verified_asset()
 if m.is_empty() or not is_instance_valid(target_director) or id<=0 or not route.get("points") is PackedVector3Array or route.points.size()<10:return false
 var packed=load(MODEL_PATH)
 if not packed is PackedScene:return false
 var scene=packed.instantiate()
 if not scene is Node3D:
  if is_instance_valid(scene):scene.free()
  return false
 var ap:=_find_anim(scene,str(m.run),str(m.emerge))
 if ap==null or not _has_skeleton(scene) or ap.get_animation(str(m.run)).length<.20 or ap.get_animation(str(m.emerge)).length<.12:
  scene.free();return false
 driver=owner;curse=target_director;incident=id;points=route.points.duplicate();bounds=route.bounds
 ground=floor_query;permitted=allow
 body_height=float(m.height);body_radius=float(m.radius)
 art=scene;clip=ap;run_clip=str(m.run);emerge_clip=str(m.emerge);visual_base=float(m.foot_offset)
 _emerge_seconds=clampf(ap.get_animation(emerge_clip).length,.25,.85)
 art.scale=Vector3.ONE*float(m.scale);art.rotation.y=deg_to_rad(float(m.yaw_degrees));art.position.y=visual_base-body_height
 add_child(art)
 var capsule:=CapsuleShape3D.new();capsule.radius=body_radius;capsule.height=body_height
 _shape=CollisionShape3D.new();_shape.shape=capsule;_shape.position.y=body_height*.5;_shape.disabled=true;add_child(_shape)
 collision_layer=0;collision_mask=1|8;floor_snap_length=.3
 clip.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 _select_pose(emerge_clip)
 phase="emerge";name="Jinx_%d"%id
 return true

func _select_pose(which:String)->void:
 clip.play(which,0.);clip.pause();_pose_index=-1;_step_age=0.
 _sample_pose(0.,which==run_clip)

## Fixed poses sampled at 8Hz. Body translation/intersection stays continuous.
func _sample_pose(dt:float,loop:bool)->void:
 if not is_instance_valid(clip):return
 _step_age+=dt
 var index:=floori(_step_age*VISUAL_HZ+.00001)
 if index==_pose_index:return
 _pose_index=index
 var length:=clip.current_animation_length
 if length<=.0:length=clip.get_animation(run_clip if loop else emerge_clip).length
 var time:=float(index)/VISUAL_HZ
 clip.seek(fposmod(time,maxf(length,.01)) if loop else minf(time*length/maxf(_emerge_seconds,.01),maxf(length-.001,0.)),true,true)

func _burrow()->void:
 if phase=="burrow" or phase=="inactive":return
 phase="burrow";_phase_age=0.
 velocity=Vector3.ZERO;set_deferred("collision_layer",0)
 if is_instance_valid(_shape):_shape.set_deferred("disabled",true)

func consume_jinx_hit(source:Node3D,id:int)->bool:
 if _spent or phase!="run" or id!=incident or _receipt==null or _receipt.get_ref()!=source:return false
 _spent=true
 _burrow()
 return true

func _line_clear(source:Node3D)->bool:
 if not is_instance_valid(source) or not source is CollisionObject3D or not is_inside_tree():return false
 var omit:Array[RID]=[get_rid(),source.get_rid()]
 var ray:=PhysicsRayQueryParameters3D.create(source.global_position+Vector3.UP*.48,global_position+Vector3.UP*body_height*.55,1,omit)
 return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

## Existing player slide contacts and actual swept attack hits call this
## conventional get_hit receiver. The source seat is resolved, not guessed.
func get_hit(_direction:Vector3,force:float,source:Node3D=null)->void:
 if phase!="run" or _spent or not is_finite(force) or force<.20 or not is_instance_valid(source) or not is_instance_valid(curse):return
 var slot:int=curse.slot_for(source)
 if slot<1 or source.global_position.distance_to(global_position)>3.5 or not _line_clear(source):return
 _receipt=weakref(source)
 curse.claim_actual_hit(self,slot,incident)
 _receipt=null

## Called only by the verified native powered-townsperson slide adapter.
func accept_powered_town_contact(source:CharacterBody3D,slide_index:int,approach_motion:Vector3)->bool:
 if phase!="run" or _spent or not is_instance_valid(source) or not is_instance_valid(curse):return false
 if not source.has_method("jinx_has_motion_receipt") or not source.jinx_has_motion_receipt(self,slide_index,approach_motion):return false
 if not approach_motion.is_finite() or slide_index<0 or slide_index>=source.get_slide_collision_count():return false
 if source.get_slide_collision(slide_index).get_collider()!=self:return false
 _receipt=weakref(source)
 var ok:bool=curse.claim_actual_npc_hit(self,source,incident)
 _receipt=null
 return ok

func _ready()->void:
 if phase=="inactive":queue_free();return
 global_position=points[0]+Vector3.UP*.025
 _last_at=global_position
 var d:Vector3=(points[1]-points[0]).slide(Vector3.UP)
 if d.length()>.01:rotation.y=atan2(d.x,d.z)

func _physics_process(dt:float)->void:
 if phase=="inactive":return
 if not is_instance_valid(driver) or not is_instance_valid(curse) or not curse._ordinary_world():
  queue_free();return
 if not driver.actor_allowed(self):_burrow()
 _phase_age+=dt
 if phase=="emerge":
  _sample_pose(dt,false)
  art.position.y=visual_base-body_height*(1.-smoothstep(0.,1.,_phase_age/_emerge_seconds))
  if _phase_age>=_emerge_seconds:
   phase="run";_phase_age=0.;art.position.y=visual_base
   set_deferred("collision_layer",1);_shape.set_deferred("disabled",false);_select_pose(run_clip)
  return
 if phase=="burrow":
  art.position.y=visual_base-body_height*smoothstep(0.,1.,_phase_age/BURROW_TIME)
  if _phase_age>=BURROW_TIME:queue_free()
  return
 if _leg>=points.size() or _phase_age>4.5:_burrow();return
 var to:=points[_leg]-global_position;to.y=0.
 while to.length()<.21 and _leg<points.size()-1:
  _leg+=1;to=points[_leg]-global_position;to.y=0.
 if _leg==points.size()-1 and to.length()<.20:_burrow();return
 var step_dir:=to.normalized()
 var ahead:=global_position+step_dir*minf(.42,to.length())
 var support:=PLAN.sample(ahead,bounds,ground,permitted,step_dir.cross(Vector3.UP),body_radius)
 if not support.is_finite() or absf(support.y-global_position.y)>.48:_burrow();return
 var before:=global_position
 rotation.y=atan2(step_dir.x,step_dir.z)
 velocity.x=step_dir.x*_rate;velocity.z=step_dir.z*_rate
 velocity.y-=28.*dt
 move_and_slide()
 _sample_pose(dt,true)
 if global_position.distance_to(_last_at)<.035:_stuck+=dt
 else:_stuck=0.
 _last_at=global_position
 if _stuck>.32:_burrow();return
 for pl in curse.main.players:
  if pl.remote or pl.leaving or not is_instance_valid(pl.pet) or not _line_clear(pl.pet):continue
  curse.warn_actual_crossing(self,pl.slot,incident,before,global_position)
