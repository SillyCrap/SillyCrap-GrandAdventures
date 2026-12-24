extends SkeletonModifier3D
## General-only physical cape follower on the authentic existing 67-joint skin.
## Reuses the actual Queen pinned Verlet/contacts and Belton damped spring pattern.
## Attack already contains a stronger physics-baked cape: never simulate on top.
const QueenCloth = preload("res://scripts/queen_cape_cloth.gd")
const FIT = "res://assets/models/folk/snow_enemies/general_pom_kai/general_cape_fit.json"
const LIVE = [&"idle",&"walk",&"run",&"hit"]
var driver: CharacterBody3D
var anim: AnimationPlayer
var source_body: MeshInstance3D
var cloth
var capes: Array[int]=[]
var chest: int = -1
var fit_scale:=.60
var fit_offset:=Vector3(0,.1,0)
var _primed:=false
var _last_pos:=Vector3.ZERO
var _last_velocity:=Vector3.ZERO
var _last_chest:=Vector3.ZERO
var _armor:=Vector3.ZERO
var _armor_speed:=Vector3.ZERO
var _tick:=0
var _source_scale:=1.
var _last_role:=StringName("")
var _last_root:=Vector3.ZERO
var _tail:= -1
var _plume:= -1
var _plates:Array[int]=[]
var max_displacement:=0.
var active_motion:=false
var reset_count:=0

static func attach(model:Node3D,actor:CharacterBody3D,player:AnimationPlayer)->Node:
 if not is_instance_valid(model) or not is_instance_valid(actor) or not is_instance_valid(player):return null
 for sk:Skeleton3D in model.find_children("*","Skeleton3D",true,false):
  if sk.find_bone("cape_hem_panel.L")<0 or sk.find_bone("cape_hem_panel.R")<0:continue
  if sk.has_node("GeneralSecondaryMotion"):return sk.get_node("GeneralSecondaryMotion")
  var helper=(load("res://scripts/general_secondary_motion.gd") as GDScript).new()
  helper.name="GeneralSecondaryMotion";helper.driver=actor;helper.anim=player
  for mesh:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
   if mesh.skin!=null and mesh.mesh!=null and mesh.mesh.get_blend_shape_count()==0:
    helper.source_body=mesh;break
  sk.add_child(helper)
  return helper
 return null

func _ready()->void:
 var sk=get_skeleton()
 if not is_instance_valid(sk) or not is_instance_valid(source_body):active=false;return
 var raw=JSON.parse_string(FileAccess.get_file_as_string(FIT))
 if not raw is Dictionary:active=false;return
 chest=sk.find_bone("chest")
 for nm in raw.cape_bones:
  capes.append(sk.find_bone(nm))
 if chest<0 or capes.size()!=9 or capes.has(-1):active=false;return
 fit_scale=float(raw.scale);fit_offset=Vector3(raw.offset[0],raw.offset[1],raw.offset[2])
 cloth=QueenCloth.new();cloth.BODY_GRID=PackedFloat32Array(raw.body_grid);cloth.CLOTH_SAMPLES=PackedFloat32Array(raw.cloth_samples);cloth._body=source_body
 for nm in ["pauldron.L","pauldron.R","fauld.L","fauld.R","apron_front"]:_plates.append(sk.find_bone(nm))
 _tail=sk.find_bone("tail_tip_flex");_plume=sk.find_bone("plume_tip")
 _source_scale=maxf(.01,sk.global_basis.get_scale().abs().x)

func _base(sk:Skeleton3D,pose:Transform3D)->Array[Vector3]:
 var result:Array[Vector3]=[]
 cloth.rest=PackedVector3Array()
 for b in capes:
  var p=sk.get_bone_global_pose(b).origin;result.append(p)
  cloth.rest.append((pose.affine_inverse()*p)*fit_scale+fit_offset)
 return result

func _reset(sk:Skeleton3D,role:StringName)->void:
 var chest_pose=sk.get_bone_global_pose(chest)
 _base(sk,chest_pose)
 cloth.pos=cloth.rest.duplicate();cloth.old=cloth.rest.duplicate();cloth.links.clear();cloth.lengths.clear()
 for row in 3:
  for col in 3:
   var i=row*3+col
   if col<2:cloth._link(i,i+1)
   if row<2:
    cloth._link(i,i+3)
    if col>0:cloth._link(i,i+2)
    if col<2:cloth._link(i,i+4)
 _last_pos=driver.global_position;_last_velocity=driver.velocity;_last_chest=sk.to_global(chest_pose.origin)
 _armor=Vector3.ZERO;_armor_speed=Vector3.ZERO;_primed=true;_last_role=role;active_motion=false;max_displacement=0.;reset_count+=1

func _rotate(sk:Skeleton3D,b:int,axis:Vector3,angle:float)->void:
 if b<0 or absf(angle)<.00001:return
 var u=sk.get_bone_global_pose(b).basis.orthonormalized().inverse()*axis
 sk.set_bone_pose_rotation(b,(sk.get_bone_pose_rotation(b)*Quaternion(u.normalized(),angle)).normalized())

func _process_modification_with_delta(delta:float)->void:
 if cloth==null or not is_instance_valid(driver) or not is_instance_valid(anim) or delta<=0.0:return
 var sk=get_skeleton();var role=StringName(anim.current_animation)
 if not role in LIVE or not driver.is_visible_in_tree():
  _primed=false;active_motion=false;return
 if not _primed or _last_pos.distance_to(driver.global_position)>1.65:
  _reset(sk,role);return
 var dt=clampf(delta,.001,.0334);var chest_pose=sk.get_bone_global_pose(chest);var base=_base(sk,chest_pose)
 var world_chest=sk.to_global(chest_pose.origin)
 var world_v=driver.velocity
 var chest_v=(world_chest-_last_chest)/maxf(.008,delta)
 var world_force=(world_v-_last_velocity)/maxf(.008,delta)
 var invb=sk.global_basis.orthonormalized().inverse()
 var v=(invb*(world_v.lerp(chest_v,.25)))*fit_scale/_source_scale
 var force=(invb*world_force*fit_scale/_source_scale).limit_length(4.)
 _last_pos=driver.global_position;_last_velocity=world_v;_last_chest=world_chest;_last_role=role
 for i in 3:
  cloth.pos[i]=cloth.rest[i];cloth.old[i]=cloth.rest[i]
 var steps=maxi(1,ceili(dt*120.0));var h=dt/float(steps)
 for i in steps:
  cloth.clock+=h;cloth._integrate(h,v,force,1.0)
 cloth._solve_dorsal_contacts()
 # Physical source skin-safe amplitudes, source fitted collar remains pinned. Never write source vertex positions.
 var gain=lerpf(.48,.80,smoothstep(.12,1.30,world_v.length()))
 max_displacement=0.
 for i in [4,3,5,7,6,8]:
  var offset=((cloth.pos[i]-cloth.rest[i])/fit_scale*gain).limit_length(.108)
  max_displacement=maxf(max_displacement,offset.length())
  var b=capes[i];var par=sk.get_bone_parent(b);var target=base[i]+chest_pose.basis*offset
  sk.set_bone_pose_position(b,sk.get_bone_global_pose(par).affine_inverse()*target);sk.force_update_all_bone_transforms()
 # Actual Belton secondary damped follower: metal plates are heavy, small overshoot from inertia.
 var local_v=invb*world_v;var local_a=invb*world_force
 var pull=Vector3(clampf(local_v.z*.020+local_a.z*.002,-.12,.12),clampf(-local_v.x*.026-local_a.x*.003,-.12,.12),clampf(-local_a.x*.0015,-.08,.08))
 for i in steps:
  _armor_speed+=(92.0*(pull-_armor)-9.0*_armor_speed)*h
  _armor=(_armor+_armor_speed*h).limit_length(.13)
 for i in _plates.size():
  var side=1. if i%2==0 else -1.
  _rotate(sk,_plates[i],Vector3.RIGHT,_armor.x*(.72 if i<2 else .95))
  _rotate(sk,_plates[i],Vector3.BACK,_armor.z*side*.55)
 _rotate(sk,_tail,Vector3.UP,_armor.y*.85)
 _rotate(sk,_tail,Vector3.RIGHT,_armor.x*.55)
 _rotate(sk,_plume,Vector3.RIGHT,_armor.x*.70)
 active_motion=true
