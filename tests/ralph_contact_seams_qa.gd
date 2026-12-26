extends SceneTree
## Native real Pet/Npc setup, imports and live animation tracks. Run isolated.
var passed:=0
var failed:=0
func _initialize()->void:
 run.call_deferred()
func check(ok:bool,desc:String)->void:
 if ok:
  print("BIPED_PASS ",desc)
  passed+=1
 else:
  printerr("BIPED_FAIL ",desc)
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
 var width:=int(j.size()/v.size())
 check(width==(8 if owner.char_name=="Ralph" else 4),owner.char_name+" native influence width")
 var max_err:=0.
 var bad:=0
 sk.reset_bone_poses()
 sk.force_update_all_bone_transforms()
 for i in v.size():
  var sum:=0.
  var result:=Vector3.ZERO
  for c in width:
   var k:=j[i*width+c]
   var weight:=w[i*width+c]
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
func check_ralph_contact(owner)->void:
 var sk:=rig(owner)
 var mesh:MeshInstance3D=owner.model.find_children("*","MeshInstance3D",true,false)[0]
 var arrays:=mesh.mesh.surface_get_arrays(0)
 var v:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
 var j:PackedInt32Array=arrays[Mesh.ARRAY_BONES]
 var w:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
 var width:=int(j.size()/v.size())
 var tip:=sk.find_bone("gesture_tip.L")
 var tip_count:=0
 var tip_sum:=0.
 for i in v.size():
  var p:=v[i]
  if not (p.x<-.26 and p.x>-.37 and p.y>.793 and p.z>.15):continue
  tip_count+=1
  for c in width:
   if sk.find_bone(mesh.skin.get_bind_name(j[i*width+c]))==tip:tip_sum+=w[i*width+c]
 check(tip_count>=30 and tip_sum/maxf(1.,float(tip_count))>.85,"articulated raised finger tip %d vertices, mean %.3f"%[tip_count,tip_sum/maxf(1.,float(tip_count))])
 # These are now real independent head attachments, no longer part of surface 0.
 for pair in [["RalphRolledHoneyWeed","rolled_honey_weed"],["Ralph_CompleteSpectacles","spectacles.prop"]]:
  var part:=owner.model.find_child(pair[0],true,false) as MeshInstance3D
  var bone:=sk.find_bone(pair[1])
  check(part!=null and bone>=0 and sk.get_bone_parent(bone)==sk.find_bone("head"),pair[0]+" head mount")
  if part==null:continue
  var total:=0
  var rigid:=0
  for surface in part.mesh.get_surface_count():
   var a:=part.mesh.surface_get_arrays(surface)
   var binds:PackedInt32Array=a[Mesh.ARRAY_BONES]
   var influences:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
   var count:int=a[Mesh.ARRAY_VERTEX].size()
   var stride:=int(binds.size()/count)
   for k in count:
    var amount:=0.
    for index in range(k*stride,(k+1)*stride):
     if sk.find_bone(part.skin.get_bind_name(binds[index]))==bone:amount+=influences[index]
    total+=1
    if amount>.995:rigid+=1
  check(total>=80 and rigid==total,pair[0]+" rigid %d/%d"%[rigid,total])

func run()->void:
 var scene:=Node3D.new()
 root.add_child(scene)
 for spec in [["Ralph","ralph",25,"special","gesture_finger.L"]]:
  var pet=load("res://scripts/pet.gd").new()
  pet.setup(Characters.named(spec[0]),"p1_")
  pet.process_mode=Node.PROCESS_MODE_DISABLED
  scene.add_child(pet)
  mesh_valid(pet,int(spec[2]))
  check_motion(pet,spec[3],spec[4])
  if spec[1]=="belton":
   check_motion(pet,"act","jaw")
   check_motion(pet,"fidget","ear.R")
  else:
   check_motion(pet,"laugh","jaw")
   check_motion(pet,"run","webbed_toes.R")
   check_motion(pet,"special","gesture_tip.L")
   check_ralph_contact(pet)
  # The same GLB serves the genuine named NPC, not just the character picker.
  var npc=(load("res://scripts/npc.gd") as GDScript).new().setup({"role":spec[1],"name":spec[0],"model":spec[1],"height":1.0,"at":Vector3.ZERO,"vary":false},null)
  npc.process_mode=Node.PROCESS_MODE_DISABLED
  scene.add_child(npc)
  mesh_valid(npc,int(spec[2]))
  check_motion(npc,"act","jaw")
  check_motion(npc,spec[3],spec[4])
  if spec[1]=="ralph":
   check_motion(npc,"special","gesture_tip.L")
   check_ralph_contact(npc)
   var poses=load("res://scripts/visual/ralph_poses.gd")
   poses.apply(npc.anim,rig(npc))
   for clip in poses.CLIPS:
    check(npc.anim.has_animation(clip),"Ralph role clip "+clip)
    check_motion(npc,clip,"upperarm.R" if clip in ["fish","strum","float","sling","topple","swim","climb"] else "thigh.L")
  npc.queue_free()
  pet.queue_free()
  await process_frame
 print("BIPED_FINISH ",passed," failures=",failed)
 quit(1 if failed else 0)
