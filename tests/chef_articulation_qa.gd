extends SceneTree
## Native real Pet/Npc setup, imports and live animation tracks. Run isolated.
var passed:=0
var failed:=0
func _initialize()->void:
 run.call_deferred()
func check(ok:bool,desc:String)->void:
 if ok:
  print("CHEF_PASS ",desc)
  passed+=1
 else:
  printerr("CHEF_FAIL ",desc)
  failed+=1
func rig(owner)->Skeleton3D:
 return owner.model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
func check_motion(owner,clip:String,joint:String)->void:
 var sk:=rig(owner)
 var ap:AnimationPlayer=owner.anim
 var k:=sk.find_bone(joint)
 if k<0 or not ap.has_animation(clip):
  check(false,owner.char_name+" "+clip+" "+joint+" missing")
  return
 ap.stop()
 sk.reset_bone_poses()
 ap.play(clip,0.0)
 ap.seek(ap.get_animation(clip).length*(.69 if joint.begins_with("webbed_toes") else .29),true)
 ap.advance(0)
 var angle:=sk.get_bone_pose_rotation(k).angle_to(sk.get_bone_rest(k).basis.get_rotation_quaternion())
 check(angle>.015,owner.char_name+" "+clip+" changes "+joint+" by %.3f"%angle)
func mesh_valid(owner,expected:int)->void:
 var sk:=rig(owner)
 var mesh:MeshInstance3D=owner.model.find_children("*","MeshInstance3D",true,false)[0]
 check(sk.get_bone_count()==expected and mesh.skin.get_bind_count()==expected,owner.char_name+" native new skeleton+skin")
 var a:=mesh.mesh.surface_get_arrays(0)
 var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
 var j:PackedInt32Array=a[Mesh.ARRAY_BONES]
 var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
 var max_err:=0.
 var bad:=0
 sk.reset_bone_poses()
 sk.force_update_all_bone_transforms()
 for i in v.size():
  var sum:=0.
  var result:=Vector3.ZERO
  for c in 8:
   var k:=j[i*8+c]
   var weight:=w[i*8+c]
   if k>=expected or k<0 or weight<0.:
    bad+=1
    continue
   var b:=sk.find_bone(mesh.skin.get_bind_name(k))
   if b<0: b=mesh.skin.get_bind_bone(k)
   sum+=weight
   result+=(sk.get_bone_global_pose(b)*mesh.skin.get_bind_pose(k)*v[i])*weight
  if absf(sum-1.)>.001:bad+=1
  max_err=maxf(max_err,result.distance_to(v[i]))
 check(bad==0 and max_err<.0001,owner.char_name+" normalized real skin bind error %.8f"%max_err)
func run()->void:
 var scene:=Node3D.new()
 root.add_child(scene)
 var pet=load("res://scripts/pet.gd").new()
 pet.setup(Characters.named("Chef Whiskers"),"p1_")
 pet.process_mode=Node.PROCESS_MODE_DISABLED
 scene.add_child(pet)
 mesh_valid(pet,28)
 check_motion(pet,"special","paw_digits.L")
 check_motion(pet,"act","jaw")
 check_motion(pet,"act","tongue")
 check_motion(pet,"fidget","ear.R")
 check_motion(pet,"idle","tail.tip")
 check_motion(pet,"act","wrist.R")
 var rebase:=load("res://scripts/visual/chef_elbow_rebase.gd")
 var chef:=load("res://scripts/visual/chef_gait.gd")
 check(rebase.deltas(pet.anim).size()==2,"Chef new elbows located")
 check(rebase.matches(pet.anim,pet.anim.get_animation("walk"),chef.WALK),"actual playable walk correctly rebased")
 check(rebase.matches(pet.anim,pet.anim.get_animation("run"),chef.RUN),"actual playable run correctly rebased")
 var npc=(load("res://scripts/npc.gd") as GDScript).new().setup({"role":"cat","name":"Chef Whiskers","model":"cat_frantic","height":1.0,"at":Vector3.ZERO,"vary":false},null)
 npc.process_mode=Node.PROCESS_MODE_DISABLED
 scene.add_child(npc)
 mesh_valid(npc,28)
 check_motion(npc,"act","jaw")
 check_motion(npc,"special","paw_digits.L")
 var shared:=load("res://scripts/character_walk.gd")
 check(rebase.matches(npc.anim,npc.anim.get_animation("walk"),shared.CLIPS["cat_frantic"]),"actual NPC walk correctly rebased")
 npc.queue_free()
 pet.queue_free()
 await process_frame
 print("CHEF_FINISH ",passed," failures=",failed)
 quit(1 if failed else 0)
