extends CharacterBody3D
## Authentic Jinx path actor. No model or placeholder is admitted until the
## owner-approved directional sprite or rig has a verified, enabled manifest.
const MODEL_PATH:="res://assets/models/folk/jinx/jinx.glb"
const SPRITE_MANIFEST:="res://assets/models/folk/jinx/jinx_sprite_manifest.json"
const SPRITE_TEXTURE:="res://assets/models/folk/jinx/jinx_run_sprite.webp"
const SPARKLES:=preload("res://scripts/visual/jinx_sparkles.gd")
const SPRITE_AUDIO:=preload("res://scripts/world/jinx_sprite_audio.gd")
const SPRITE_VISUAL:=preload("res://scripts/visual/jinx_sprite_visual.gd")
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
var sprite_visual:Node3D
var sprite_stamp_count:=0
var sprite_audio=SPRITE_AUDIO.new()
var sprite_fx:Node3D
var hit_poof_count:=0
var _lan_paw_contacts:Array=[]
var _lan_paw_front:=false
var _lan_emerge_wait:=0.

static func verified_asset()->Dictionary:
 if FileAccess.file_exists(SPRITE_MANIFEST):
  var sprite:Variant=JSON.parse_string(FileAccess.get_file_as_string(SPRITE_MANIFEST))
  if sprite is Dictionary and sprite.get("enabled",false)==true and sprite.get("texture","")==SPRITE_TEXTURE and sprite.get("visual","")=="directional_sprite" and sprite.get("cel_shading_verified",false)==true and sprite.get("width",0)==1920 and sprite.get("height",0)==2048 and sprite.get("columns",0)==4 and sprite.get("rows",0)==8 and sprite.get("frame_hz",0)==8:
   var digest:=str(sprite.get("source_sha256",""))
   if digest.length()==64 and digest.is_valid_hex_number() and (ResourceLoader.exists(SPRITE_TEXTURE,"Texture2D") or FileAccess.file_exists(SPRITE_TEXTURE)) and (not FileAccess.file_exists(SPRITE_TEXTURE) or FileAccess.get_sha256(SPRITE_TEXTURE).to_lower()==digest.to_lower()):
    var radius:Variant=sprite.get("radius",0)
    var height:Variant=sprite.get("height_m",0)
    if (radius is float or radius is int) and (height is float or height is int) and is_finite(float(radius)) and is_finite(float(height)) and float(radius)>=.12 and float(radius)<=.30 and float(height)>=float(radius)*2. and float(height)<=.90:
     return {"visual":"directional_sprite","radius":float(sprite.radius),"height":float(sprite.height_m),"foot_offset":0.}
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
 var scene:Node3D
 var ap:AnimationPlayer
 var is_sprite:bool=m.get("visual","")=="directional_sprite"
 if is_sprite:
  var texture:Texture2D
  if ResourceLoader.exists(SPRITE_TEXTURE,"Texture2D"):texture=load(SPRITE_TEXTURE) as Texture2D
  elif FileAccess.file_exists(SPRITE_TEXTURE):
   var img:=Image.load_from_file(SPRITE_TEXTURE)
   if img and img.get_size()==Vector2i(1920,2048):texture=ImageTexture.create_from_image(img)
  if not is_instance_valid(texture) or texture.get_size()!=Vector2(1920,2048):return false
  sprite_visual=SPRITE_VISUAL.new().build(texture)
  scene=sprite_visual
 else:
  var packed=load(MODEL_PATH)
  if not packed is PackedScene:return false
  scene=packed.instantiate()
  if not scene is Node3D:
   if is_instance_valid(scene):scene.free()
   return false
  ap=_find_anim(scene,str(m.run),str(m.emerge))
  if ap==null or not _has_skeleton(scene) or ap.get_animation(str(m.run)).length<.20 or ap.get_animation(str(m.emerge)).length<.12:
   scene.free();return false
 driver=owner;curse=target_director;incident=id;points=route.points.duplicate();bounds=route.bounds
 ground=floor_query;permitted=allow
 body_height=float(m.height);body_radius=float(m.radius)
 art=scene;clip=ap;run_clip=str(m.get("run","sprite_run"));emerge_clip=str(m.get("emerge","sprite_emerge"));visual_base=float(m.foot_offset)
 if not is_sprite:
  _emerge_seconds=clampf(ap.get_animation(emerge_clip).length,.25,.85)
  art.scale=Vector3.ONE*float(m.scale);art.rotation.y=deg_to_rad(float(m.yaw_degrees))
 art.position.y=visual_base-body_height
 add_child(art)
 var capsule:=CapsuleShape3D.new();capsule.radius=body_radius;capsule.height=body_height
 _shape=CollisionShape3D.new();_shape.shape=capsule;_shape.position.y=body_height*.5;_shape.disabled=true;add_child(_shape)
 collision_layer=0;collision_mask=1|8;floor_snap_length=.3
 if is_instance_valid(clip):clip.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 _select_pose(emerge_clip)
 phase="emerge";name="Jinx_%d"%id
 return true

func _select_pose(which:String)->void:
 if is_instance_valid(sprite_visual):
  _pose_index=-1;_step_age=0.;_sample_pose(0.,which==run_clip);return
 clip.play(which,0.);clip.pause();_pose_index=-1;_step_age=0.
 _sample_pose(0.,which==run_clip)

## Fixed poses sampled at 8Hz. Body translation/intersection stays continuous.
func _sample_pose(dt:float,loop:bool)->void:
 if is_instance_valid(sprite_visual):
  _step_age+=dt
  var frame:=floori(_step_age*VISUAL_HZ+.00001)
  var actual:Dictionary={}
  if loop and is_inside_tree():
   var hit:Dictionary=ground.call(global_position)
   if not hit.is_empty() and is_instance_valid(hit.get("collider")) and hit.collider is StaticBody3D and permitted.call(hit.position):actual=hit
  if frame!=_pose_index:
   _pose_index=frame
   sprite_visual.set_pose(frame,loop)
   if loop and frame%4 in [0,2]:
    sprite_visual.footing.release()
    if is_on_floor() and not actual.is_empty():_sprite_snow_step(frame%4==0,actual)
  if is_inside_tree():
   sprite_visual.update_footing(global_position,global_basis.z,actual,dt,loop and is_on_floor())
   if loop:
    sprite_audio.dash(self,_step_age)
    if is_instance_valid(sprite_fx) and velocity.slide(Vector3.UP).length()>1.2:
     sprite_fx.trail_step(global_position,global_basis.z,dt)
  return
 if not is_instance_valid(clip):return
 _step_age+=dt
 var index:=floori(_step_age*VISUAL_HZ+.00001)
 if index==_pose_index:return
 _pose_index=index
 var length:=clip.current_animation_length
 if length<=.0:length=clip.get_animation(run_clip if loop else emerge_clip).length
 var time:=float(index)/VISUAL_HZ
 clip.seek(fposmod(time,maxf(length,.01)) if loop else minf(time*length/maxf(_emerge_seconds,.01),maxf(length-.001,0.)),true,true)

# The 2D drawing is decorative, but a frame contact is projected onto
# the same authoritative snowy terrain used to admit this live actor.
func _sprite_snow_step(front:bool,center_hit:Dictionary)->void:
 var fx=get_tree().get_first_node_in_group("snowfx")
 var snow=get_tree().get_first_node_in_group("snowground")
 if not is_instance_valid(fx) or not is_instance_valid(snow):return
 var forward:=global_basis.z.normalized()
 var total:=Vector3.ZERO
 var accepted:=0
 _lan_paw_contacts.clear()
 _lan_paw_front=front
 for side:float in [-.09,.09]:
  var at:=global_position+global_basis.x.normalized()*side+forward*(.17 if front else -.16)
  var hit:Dictionary=ground.call(at)
  if hit.is_empty() or hit.get("collider")!=center_hit.get("collider") or not hit.position.is_finite() or hit.normal.y<.86 or absf(hit.position.y-global_position.y)>.22 or not permitted.call(hit.position):continue
  fx._mark(hit.position,forward,false,.45,hit.normal)
  snow.stamp(hit.position,.075,.38,.16)
  fx.puff(hit.position,.28,-forward)
  sprite_stamp_count+=1;total+=hit.position;accepted+=1
  _lan_paw_contacts.append([hit.position,hit.normal])
 if accepted>0:
  var point:=total/float(accepted)
  sprite_visual.register_contact(point,front)
  sprite_audio.step(self,point)

func _burrow()->void:
 if is_instance_valid(sprite_visual):
  sprite_visual.set_pose(1,false)
  sprite_visual.update_footing(global_position,global_basis.z,{},0.,false)
 if phase=="burrow" or phase=="inactive":return
 if is_instance_valid(sprite_fx):sprite_fx.retire()
 phase="burrow";_phase_age=0.
 velocity=Vector3.ZERO;set_deferred("collision_layer",0)
 if is_instance_valid(_shape):_shape.set_deferred("disabled",true)

func consume_jinx_hit(source:Node3D,id:int)->bool:
 if _spent or phase!="run" or id!=incident or _receipt==null or _receipt.get_ref()!=source:return false
 _spent=true
 if is_instance_valid(sprite_visual):
  sprite_audio.hit(self)
  if not is_instance_valid(sprite_fx):_attach_sprite_fx()
  if is_instance_valid(sprite_fx) and sprite_fx.burst(global_position):hit_poof_count+=1
  sprite_visual.hide()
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
 if is_instance_valid(sprite_visual):call_deferred("_attach_sprite_fx")

func _attach_sprite_fx()->void:
 if not is_inside_tree() or not is_instance_valid(sprite_visual) or is_instance_valid(sprite_fx) or phase=="inactive":return
 sprite_fx=SPARKLES.new()
 sprite_fx.configure(incident)
 get_parent().add_child(sprite_fx)
 sprite_fx.global_position=global_position

func _exit_tree()->void:
 if is_instance_valid(sprite_fx) and not sprite_fx.is_queued_for_deletion():sprite_fx.retire()

func _physics_process(dt:float)->void:
 if phase=="inactive":return
 if not is_instance_valid(driver) or not is_instance_valid(curse) or not curse._ordinary_world():
  queue_free();return
 if not driver.actor_allowed(self):_burrow()
 driver.refresh_lan_actor_collision(self)
 _phase_age+=dt
 if phase=="emerge":
  _sample_pose(dt,false)
  art.position.y=visual_base-body_height*(1.-smoothstep(0.,1.,_phase_age/_emerge_seconds))
  if _phase_age>=_emerge_seconds:
   if not driver.lan_actor_start_allowed(self):
    _lan_emerge_wait+=dt
    if _lan_emerge_wait>2.0:_burrow()
    return
   phase="run";_phase_age=0.;art.position.y=visual_base
   driver.refresh_lan_collisions()
   set_deferred("collision_layer",1);_shape.set_deferred("disabled",false);_select_pose(run_clip)
   if is_instance_valid(sprite_visual):sprite_audio.emerge(self)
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
  if pl.leaving or not is_instance_valid(pl.pet) or not _line_clear(pl.pet):continue
  curse.warn_actual_crossing(self,pl.slot,incident,before,global_position)

func network_key()->String:
 return "actor:%d"%incident

## Only actual stamped snowy paw contacts leave the host; the guest does
## not infer contact or claim a hit from visual animation.
func network_row()->Array:
 if not is_instance_valid(sprite_visual) or phase not in ["emerge","run","burrow"]:return []
 var contacts:Array=[]
 for row in _lan_paw_contacts:
  if row[0].distance_to(global_position)<=2.:contacts.append(row)
 return ["actor",global_position,sprite_stamp_count+100*int(_spent),phase,[rotation.y,_pose_index,_step_age,art.position.y,sprite_stamp_count,contacts,_lan_paw_front,_spent]]
