extends SceneTree
## Native real Pet/Npc setup, imports and live animation tracks. Run isolated.
var passed:=0
var failed:=0
func _initialize()->void:
 run.call_deferred()
func check(ok:bool,desc:String)->void:
 if ok:
  print("HONEY_PASS ",desc)
  passed+=1
 else:
  printerr("HONEY_FAIL ",desc)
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
 var npc=(load("res://scripts/npc.gd") as GDScript).new().setup({"role":"cat","name":"Honey thief","model":"cat_frantic","height":1.0,"at":Vector3.ZERO,"vary":false},null)
 npc.process_mode=Node.PROCESS_MODE_DISABLED
 scene.add_child(npc)
 npc.alt_model("cat_honey")
 check(npc.alt!=null and not npc.alt.visible and npc.model.visible,"actual thief starts empty-pawed")
 npc._swap(true)
 check(npc.alt.visible and not npc.model.visible and npc.anim==npc.alt_anim,"actual thief swaps to carrying rig")
 var proxy={"model":npc.alt,"anim":npc.alt_anim,"char_name":"Honey thief carrying"}
 mesh_valid(proxy,27)
 check_motion(proxy,"act","jaw")
 check_motion(proxy,"act","tongue")
 check_motion(proxy,"fidget","ear.R")
 check_motion(proxy,"special","grip.R")
 check_motion(proxy,"idle","tail.tip")
 var sk:=rig(proxy)
 var mesh:MeshInstance3D=npc.alt.find_children("*","MeshInstance3D",true,false)[0]
 var a:=mesh.mesh.surface_get_arrays(0)
 var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
 var j:PackedInt32Array=a[Mesh.ARRAY_BONES]
 var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
 var pot_index:=sk.find_bone("honey_hold")
 check(sk.get_bone_name(sk.get_bone_parent(pot_index))==&"chest","one chest-following rigid hold, not free swinging wrist")
 var rigid:=0
 var bad:=0
 for i in v.size():
  var pos:=v[i]
  if pos.x<-.012 or pos.x>.202 or pos.y<.24 or pos.y>.52 or pos.z<.29:continue
  var own:=0.
  for c in 8:
   var b:=sk.find_bone(mesh.skin.get_bind_name(j[i*8+c]))
   if b==pot_index:own+=w[i*8+c]
  if own>.995:rigid+=1
  else:bad+=1
 check(rigid>800 and bad<5,"all measured label-and-pot core rigid: %d, exceptions %d"%[rigid,bad])
 var ap:AnimationPlayer=npc.alt_anim
 for clip in ["walk","run","act","special"]:
  check(ap.has_animation(clip),"carrying clip retained "+clip)
  ap.play(clip,0.0)
  ap.seek(ap.get_animation(clip).length*.48,true)
  ap.advance(0)
  sk.force_update_all_bone_transforms()
  var transform:=sk.get_bone_global_pose(pot_index)*sk.get_bone_global_rest(pot_index).affine_inverse()
  check(absf(transform.basis.determinant()-1.)<.003,"rigid carried pot matrix "+clip)
 npc.extra["carrying"]=true
 npc.extra["den"]=Vector3(4,0,0)
 var route:Vector3=npc._cat()
 check(route.x>0 and npc.state=="walk","actual carrying thief returns toward den")
 npc._swap(false)
 check(npc.model.visible and not npc.alt.visible and npc.anim==npc.main_anim,"returns to genuine empty-pawed cat after drop")
 npc.queue_free()
 await process_frame
 print("HONEY_FINISH ",passed," failures=",failed)
 quit(0 if failed==0 else 1)
