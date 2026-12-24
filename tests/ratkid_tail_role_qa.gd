extends SceneTree
## Actual Rusty and Pip NPC roles with native source skins; fixture floor.
var passed:=0
var failed:=0
func _initialize()->void:
 run.call_deferred()
func check(ok:bool,desc:String)->void:
 if ok:
  print("RODENT_PASS ",desc)
  passed+=1
 else:
  printerr("RODENT_FAIL ",desc)
  failed+=1
func rig(n)->Skeleton3D:
 return n.model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
func sample(n,clip:String,bone:String)->void:
 var sk:=rig(n)
 var i:=sk.find_bone(bone)
 var ap:AnimationPlayer=n.anim
 if i<0 or not ap.has_animation(clip):
  check(false,n.char_name+" no "+clip+" "+bone)
  return
 ap.stop()
 sk.reset_bone_poses()
 ap.play(clip,0.0)
 ap.seek(ap.get_animation(clip).length*.29,true)
 ap.advance(0.0)
 check(sk.get_bone_pose_rotation(i).angle_to(sk.get_bone_rest(i).basis.get_rotation_quaternion())>.015,n.char_name+" "+clip+" animates "+bone)
func validate(n)->void:
 var sk:=rig(n)
 var mesh:MeshInstance3D=n.model.find_children("*","MeshInstance3D",true,false)[0]
 check(sk.get_bone_count()==27 and mesh.skin.get_bind_count()==27,n.char_name+" imported weighted rig")
 var a:=mesh.mesh.surface_get_arrays(0)
 var verts:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
 var joints:PackedInt32Array=a[Mesh.ARRAY_BONES]
 var weights:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
 var tail_count:=0
 var tail_total:=0.
 var root_total:=0.
 var error:=0.
 sk.reset_bone_poses()
 sk.force_update_all_bone_transforms()
 for i in verts.size():
  var v:=verts[i]
  var final:=Vector3.ZERO
  var w:=0.
  var tail:=0.
  var root_w:=0.
  for j in 4:
   var bind:=joints[i*4+j]
   var weight:=weights[i*4+j]
   var key:=mesh.skin.get_bind_name(bind)
   var id:=sk.find_bone(key)
   if id<0: id=mesh.skin.get_bind_bone(bind)
   final+=(sk.get_bone_global_pose(id)*mesh.skin.get_bind_pose(bind)*v)*weight
   w+=weight
   if str(key).begins_with("tail"):tail+=weight
   if key==&"root":root_w+=weight
  error=maxf(error,final.distance_to(v))
  if absf(w-1.)>.001: failed+=1
  if v.y<.085 and v.x<-.25:
   tail_count+=1;tail_total+=tail;root_total+=root_w
 check(error<.0001,n.char_name+" native bind error %.7f"%error)
 check(tail_count>40 and tail_total/tail_count>.96 and root_total/tail_count<.02,n.char_name+" distal tail now follows tail, not world root")
 sample(n,"act","jaw")
 sample(n,"fidget","ear.R")
 sample(n,"act","wrist.R")
 sample(n,"special","paw_digits.L")
 sample(n,"idle","tail.tip")
func run()->void:
 var scene:=Node3D.new();root.add_child(scene);current_scene=scene
 var floor_body:=StaticBody3D.new();var collision:=CollisionShape3D.new();var box:=BoxShape3D.new()
 box.size=Vector3(50,1,50);collision.shape=box;collision.position.y=-.5;floor_body.add_child(collision);scene.add_child(floor_body)
 var script: GDScript=load("res://scripts/npc.gd")
 var child=script.new().setup({"role":"ratkid","name":"Pip","model":"ratkid","height":.55,"at":Vector3(3,0,0),"vary":false,"voice":"rat","gait":"hop"},null)
 for n in [child]:
  n.process_mode=Node.PROCESS_MODE_DISABLED;scene.add_child(n)
  validate(n)
  n.process_mode=Node.PROCESS_MODE_INHERIT
  n.clock=0.0
 child.home+=Vector3(0,0,3)
 child.extra["job"]="turn"
 var old_child:Vector3=child.global_position
 for i in 80: await physics_frame
 check(child.global_position.distance_to(old_child)>.3 and child.is_on_floor() and child.cur_anim in ["walk","run","idle"],"Pip actual rope-turn role approaches home with native gait")
 check(is_equal_approx(child.anim.get_animation("walk").length,(load("res://animations/walk/ratkid.res") as Animation).length),"Pip exact baked gait applied")
 print("RODENT_FINISH ",passed," failures=",failed)
 quit(1 if failed else 0)
