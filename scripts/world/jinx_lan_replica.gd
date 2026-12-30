extends Node3D
## Presentation only. No CharacterBody, RigidBody, action calls or damage API.
const ACTOR_PATH := "res://scripts/world/jinx_encounter.gd"
const SPRITE_PATH := "res://scripts/visual/jinx_sprite_visual.gd"
const SPARK_PATH := "res://scripts/visual/jinx_sparkles.gd"
const AUDIO_PATH := "res://scripts/world/jinx_sprite_audio.gd"
const PROP_PATHS := {"piano":"res://scripts/world/jinx_piano_asset.gd","anchor":"res://scripts/world/jinx_anchor_asset.gd"}
const RAT_PATH := "res://assets/models/folk/rat.glb"
const CREW_PATH := "res://scripts/world/dock_rat_crew.gd"
var key:=""
var kind:=""
var asset:=""
var sprite:Node3D
var spark:Node3D
var audio
var art:Node3D
var shadow:MeshInstance3D
var fragments:Array[Node3D]=[]
var fragment_scales:Array[Vector3]=[]
var anim:AnimationPlayer
var hand
var ropes:Array[MeshInstance3D]=[]
var last_stamp:=0
var last_poof:=false
var prior_phase:=""
var target_position:=Vector3.ZERO
var target_yaw:=0.
var target_art_transform:=Transform3D.IDENTITY
var frame_age:=0.0
var running:=false
var initialized:=false
var _event_seen:=0

static func _finite_number(value)->bool:
 return (value is float or value is int) and is_finite(float(value))

static func _transform(value)->bool:
 return value is Transform3D and value.is_finite() and value.origin.length()<20000. and value.basis.get_scale().abs().length()<20.

static func _normal(value)->bool:
 return value is Vector3 and value.is_finite() and value.y>=.75 and value.length()>.8 and value.length()<1.2

func configure(id:String,row:Array)->bool:
 if is_inside_tree() or row.size()!=5:return false
 key=id;kind=row[0]
 if not _valid(row):return false
 if kind=="actor":
  var script=load(ACTOR_PATH)
  if script==null or script.verified_asset().get("visual","")!="directional_sprite":return false
  var texture=load(script.SPRITE_TEXTURE) as Texture2D
  if not is_instance_valid(texture) or texture.get_size()!=Vector2(1920,2048):return false
  sprite=load(SPRITE_PATH).new().build(texture)
  if not is_instance_valid(sprite):return false
  add_child(sprite)
  audio=load(AUDIO_PATH).new()
 elif kind=="drop":
  asset=row[4][0]
  var data:Dictionary=load(PROP_PATHS[asset]).build()
  if data.is_empty():return false
  art=data.art;add_child(art);art.top_level=true;art.hide()
  for item in data.fragments:
   var part:=MeshInstance3D.new();part.mesh=item.mesh
   add_child(part);part.top_level=true;part.hide()
   fragments.append(part);fragment_scales.append(item.pose.basis.get_scale())
  shadow=MeshInstance3D.new()
  var mesh:=CylinderMesh.new();mesh.height=.012;mesh.top_radius=.5;mesh.bottom_radius=.5;mesh.radial_segments=32
  var mat:=StandardMaterial3D.new();mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;mat.albedo_color=Color(.06,.03,.08,.5)
  mesh.material=mat;shadow.mesh=mesh;shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(shadow);shadow.top_level=true;shadow.hide()
 elif kind=="rat":
  asset=row[3]
  if asset=="tow":
   hand=load(CREW_PATH).DockHand.new()
   hand.job=2
   if not hand.mount():
    hand.free();return false
   add_child(hand)
   if not hand._prepare_grips() or not hand.anim.has_animation("walk"):return false
   anim=hand.anim
   for i in 3:
    var m:=MeshInstance3D.new()
    var tube:=CylinderMesh.new();tube.top_radius=.018;tube.bottom_radius=.018;tube.height=1.0;tube.radial_segments=9;tube.rings=1
    tube.material=load("res://scripts/dock_harbor_art.gd").laid_rope_finish()
    m.mesh=tube;add_child(m);m.top_level=true;m.hide();ropes.append(m)
  else:
   art=(load(RAT_PATH) as PackedScene).instantiate() as Node3D
   if not is_instance_valid(art):return false
   add_child(art)
   for item in art.find_children("*","AnimationPlayer",true,false):
    if item.has_animation("walk") and item.has_animation("crouch"):
     anim=item;break
   if not is_instance_valid(anim):return false
  anim.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 else:return false
 return true

func _valid(row:Array)->bool:
 if row.size()!=5 or row[0]!=kind or not row[1] is Vector3 or not row[1].is_finite() or not row[4] is Array:return false
 var p:Array=row[4]
 match kind:
  "actor":
   if row[3] not in ["emerge","run","burrow"] or p.size()!=8 or not _finite_number(p[0]) or not p[1] is int or p[1]<-1 or p[1]>500 or not _finite_number(p[2]) or float(p[2])<0. or float(p[2])>10. or not _finite_number(p[3]) or absf(float(p[3]))>2.:return false
   if not p[4] is int or p[4]<0 or p[4]>100 or not p[5] is Array or p[5].size()>2 or not p[6] is bool or not p[7] is bool:return false
   for contact in p[5]:
    if not contact is Array or contact.size()!=2 or not contact[0] is Vector3 or not contact[0].is_finite() or contact[0].distance_to(row[1])>2. or not _normal(contact[1]):return false
   return true
  "drop":
   if row[3] not in ["warn","fall","land","fracture"] or p.size()!=8 or not p[0] is String or not PROP_PATHS.has(p[0]) or not _transform(p[1]):return false
   if not p[2] is Vector3 or not p[2].is_finite() or not p[3] is Vector2 or not p[3].is_finite() or p[3].x<=0. or p[3].y<=0. or p[3].x>4. or p[3].y>4. or not _finite_number(p[4]) or float(p[4])<0. or float(p[4])>1.:return false
   if not p[5] is PackedFloat32Array or p[5].size()%8!=0 or p[5].size()>192 or not p[6] is Vector3 or not p[6].is_finite() or not p[7] is bool:return false
   var seen:Dictionary={}
   for i in range(0,p[5].size(),8):
    var a:PackedFloat32Array=p[5]
    for j in range(i,i+8):
     if not is_finite(a[j]):return false
    var index:=int(a[i])
    var q:=Quaternion(a[i+4],a[i+5],a[i+6],a[i+7])
    if float(index)!=a[i] or index<0 or index>=24 or seen.has(index) or absf(q.length()-1.)>.05:return false
    if p[0]=="anchor" or row[3]!="fracture" or (not asset.is_empty() and not fragments.is_empty() and index>=fragments.size()):return false
    if Vector3(a[i+1],a[i+2],a[i+3]).distance_to(row[1])>35.:return false
    seen[index]=true
   return asset.is_empty() or asset==p[0]
  "rat":
   if row[3] not in ["light","tow"] or p.size()!=5 or not _finite_number(p[0]) or p[1] not in ["walk","run","idle","crouch"] or not _finite_number(p[2]) or float(p[2])<0. or float(p[2])>100. or not p[3] is bool or not p[4] is Array or p[4].size()>3:return false
   if row[3]=="light" and not p[4].is_empty():return false
   for r in p[4]:
    if not r is Array or r.size()!=2 or not r[0] is bool or not _transform(r[1]):return false
   return asset.is_empty() or asset==row[3]
 return false

func _ready()->void:
 if kind=="actor":
  spark=load(SPARK_PATH).new()
  spark.configure(int(key.get_slice(":",1)));get_parent().add_child(spark)
 set_process(true)

func _exit_tree()->void:
 if is_instance_valid(spark):spark.retire()

func apply_row(row:Array,initial:bool,event:bool)->bool:
 if not _valid(row) or not is_inside_tree():return false
 var p:Array=row[4]
 target_position=row[1]
 if initial:global_position=target_position
 if kind=="actor":
  target_yaw=float(p[0])
  if initial:rotation.y=target_yaw
  running=row[3]=="run"
  sprite.position.y=float(p[3])
  sprite.set_pose(int(p[1]),running)
  sprite.visible=not p[7]
  if initial:
   last_stamp=p[4];last_poof=p[7]
   if running and not p[7]:audio.emerge(self)
  elif prior_phase!="run" and running:audio.emerge(self)
  frame_age=float(p[2])
  var contact:Dictionary={}
  if not p[5].is_empty():contact={"position":p[5][0][0],"normal":p[5][0][1]}
  sprite.update_footing(global_position,global_basis.z,contact,0.,running)
 elif kind=="drop":
  shadow.visible=row[3]=="warn"
  shadow.global_position=p[2]+Vector3.UP*.035
  shadow.scale=Vector3(p[3].x*p[4],1.,p[3].y*p[4])
  target_art_transform=p[1];art.visible=row[3] in ["fall","land"]
  if initial or not art.visible:art.global_transform=target_art_transform
  for f in fragments:f.hide()
  var a:PackedFloat32Array=p[5]
  for i in range(0,a.size(),8):
   var index:=int(a[i])
   if index>=fragments.size():return false
   var q:=Quaternion(a[i+4],a[i+5],a[i+6],a[i+7]).normalized()
   fragments[index].global_transform=Transform3D(Basis(q).scaled(fragment_scales[index]),Vector3(a[i+1],a[i+2],a[i+3]))
   fragments[index].visible=row[3]=="fracture"
 elif kind=="rat":
  target_yaw=float(p[0])
  if initial:rotation.y=target_yaw
  if not anim.has_animation(p[1]):return false
  if anim.current_animation!=p[1]:
   anim.play(p[1]);anim.pause()
  if asset=="tow":hand.rig.reset_bone_poses()
  anim.seek(float(p[2]),true)
  if asset=="tow":
   hand.rig.force_update_all_bone_transforms()
   if p[3]:
    for side in ["L","R"]:
     var sign_:float=-1. if side=="L" else 1.
     var shoulder:Vector3=hand.rig.get_bone_global_pose(hand._arm_name("upperarm",side)).origin
     hand._solve_arm(side,shoulder+Vector3(sign_*.065,-.135,.13),Vector3(sign_,-.15,.06))
   for i in ropes.size():
    ropes[i].visible=i<p[4].size() and p[4][i][0]
    if ropes[i].visible:ropes[i].global_transform=p[4][i][1]
 if event:apply_event(row)
 prior_phase=row[3];initialized=true
 return true

func apply_event(row:Array)->void:
 if not _valid(row) or int(row[2])<=_event_seen:return
 _event_seen=int(row[2])
 var p:Array=row[4]
 if kind=="actor":
  if p[7] and not last_poof:
   last_poof=true;sprite.hide();audio.hit(self)
   if is_instance_valid(spark):spark.burst(row[1])
  if p[4]>last_stamp and not p[7]:
   last_stamp=p[4]
   var snowfx=get_tree().get_first_node_in_group("snowfx")
   var snow=get_tree().get_first_node_in_group("snowground")
   var sum:=Vector3.ZERO
   for contact in p[5]:
    var at:Vector3=contact[0];var normal:Vector3=contact[1]
    if is_instance_valid(snowfx):
     snowfx._mark(at,global_basis.z,false,.45,normal);snowfx.puff(at,.28,-global_basis.z)
    if is_instance_valid(snow):snow.stamp(at,.075,.38,.16)
    sum+=at
   if not p[5].is_empty():
    var point:=sum/float(p[5].size())
    sprite.register_contact(point,p[6]);audio.step(self,point)
 elif kind=="drop":
  var s=get_node_or_null("/root/Sfx")
  if is_instance_valid(s):
   if int(row[2])==1:s.play("whoosh",p[1].origin,-12.,.85,.1)
   elif int(row[2])==2:
    var cue:="metal" if p[0]=="anchor" else "wood_metal"
    if not s.has_method("play_contact") or not s.play_contact(cue,p[6],-7.,.75 if p[0]=="anchor" else .90):s.play("thud",p[6],-6.,.75,.75)

func _process(dt:float)->void:
 if not initialized:return
 global_position=global_position.lerp(target_position,minf(1.,dt*22.))
 rotation.y=lerp_angle(rotation.y,target_yaw,minf(1.,dt*22.))
 if kind=="actor" and running and not last_poof:
  frame_age+=dt
  audio.dash(self,frame_age)
  if is_instance_valid(spark):spark.trail_step(global_position,global_basis.z,dt)
 elif kind=="drop" and art.visible:
  art.global_transform=art.global_transform.interpolate_with(target_art_transform,minf(1.,dt*22.))
