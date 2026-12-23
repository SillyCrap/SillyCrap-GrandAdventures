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
 var head:=sk.find_bone("head")
 var tip_count:=0
 var tip_sum:=0.
 var cigar_count:=0
 var cigar_good:=0
 for i in v.size():
  var p:=v[i]
  var tip_region:=p.x<-.26 and p.x>-.37 and p.y>.793 and p.z>.15
  var cigar_region:=p.z>.24 and p.y>.735 and p.y<.795 and p.x>-.18 and p.x<.25
  if not tip_region and not cigar_region:continue
  var tip_weight:=0.
  var head_weight:=0.
  for c in width:
   var bind:=j[i*width+c]
   var b:=sk.find_bone(mesh.skin.get_bind_name(bind))
   if b<0:b=mesh.skin.get_bind_bone(bind)
   if b==tip:tip_weight+=w[i*width+c]
   if b==head:head_weight+=w[i*width+c]
  if tip_region:tip_count+=1;tip_sum+=tip_weight
  if cigar_region:
   cigar_count+=1
   if head_weight>.995:cigar_good+=1
 check(tip_count>=30 and tip_sum/maxf(1.,float(tip_count))>.85,"articulated raised finger tip %d vertices, mean %.3f"%[tip_count,tip_sum/maxf(1.,float(tip_count))])
 var roll:=owner.model.find_child("RalphRolledHoneyWeed",true,false) as MeshInstance3D
 var prop:=sk.find_bone("rolled_honey_weed")
 check(roll!=null and prop>=0 and sk.get_bone_parent(prop)==head,"separate genuine rolled honey weed on fitted head-child joint")
 if roll:
  check(roll.skin.get_bind_count()==23 and roll.mesh.get_surface_count()==2,"complete separate 23-joint skin and sealed cap")
  var rr=roll.mesh.surface_get_arrays(0)
  var ids:PackedInt32Array=rr[Mesh.ARRAY_INDEX]
  check(ids.size()==312,"104 original prop faces retained")
  var rigid:=true
  for si in roll.mesh.get_surface_count():
   var ar=roll.mesh.surface_get_arrays(si)
   var jj:PackedInt32Array=ar[Mesh.ARRAY_BONES]
   var ww:PackedFloat32Array=ar[Mesh.ARRAY_WEIGHTS]
   for ix in jj.size():
    if ww[ix]>.00001:
     var b=sk.find_bone(roll.skin.get_bind_name(jj[ix]))
     if b<0:b=roll.skin.get_bind_bone(jj[ix])
     rigid=rigid and b==prop and absf(ww[ix]-1.)<.0001
  check(rigid,"all genuine rolled prop vertices rigid to independent joint") 
  sk.reset_bone_poses()
  sk.force_update_all_bone_transforms()
  var body0=skin_positions(mesh,sk)
  var prop0=skin_positions(roll,sk)
  sk.set_bone_pose_rotation(prop,Quaternion(Vector3.UP,.35))
  sk.force_update_all_bone_transforms()
  var body1=skin_positions(mesh,sk)
  var prop1=skin_positions(roll,sk)
  var maxbody:=0.
  for i in body0.size():maxbody=maxf(maxbody,body0[i].distance_to(body1[i]))
  var maxprop:=0.
  for i in prop0.size():maxprop=maxf(maxprop,prop0[i].distance_to(prop1[i]))
  check(maxbody<.000001 and maxprop>.025,"independent actual prop moves %.6f, zero body leakage %.8f"%[maxprop,maxbody])
  roll.hide()
  check(not roll.visible and mesh.visible,"prop hides independently from reconstructed body")
  roll.show()
  sk.reset_bone_poses()

func skin_positions(m:MeshInstance3D,sk:Skeleton3D)->PackedVector3Array:
 var out:=PackedVector3Array()
 for si in m.mesh.get_surface_count():
  var a=m.mesh.surface_get_arrays(si)
  var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
  var js:PackedInt32Array=a[Mesh.ARRAY_BONES]
  var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
  var width:=int(js.size()/v.size())
  for i in v.size():
   var p:=Vector3.ZERO
   for j in width:
    var k:=i*width+j
    var b=sk.find_bone(m.skin.get_bind_name(js[k]))
    if b<0:b=m.skin.get_bind_bone(js[k])
    p+=(sk.get_bone_global_pose(b)*m.skin.get_bind_pose(js[k])*v[i])*w[k]
   out.append(p)
 return out
func raw(path:String)->PackedScene:
 var doc:=GLTFDocument.new();var state:=GLTFState.new()
 if doc.append_from_file(path,state)!=OK:return null
 var node=doc.generate_scene(state);var scene:=PackedScene.new()
 if node==null or scene.pack(node)!=OK:return null
 node.free();return scene
func mesh_faces(scene:PackedScene,skip_caps:bool)->Dictionary:
 var n=scene.instantiate();var result:Dictionary={}
 for m:MeshInstance3D in n.find_children("*","MeshInstance3D",true,false):
  for si in m.mesh.get_surface_count():
   if skip_caps and si>0:continue
   var a=m.mesh.surface_get_arrays(si);var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var nrm:PackedVector3Array=a[Mesh.ARRAY_NORMAL];var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV];var ix:PackedInt32Array=a[Mesh.ARRAY_INDEX]
   for i in range(0,ix.size(),3):
    var k=""
    for j in 3:
     var id=ix[i+j];k+=str(v[id],nrm[id],uv[id])+"|"
    result[k]=result.get(k,0)+1
 n.free();return result
func run()->void:
 var args=OS.get_cmdline_user_args()
 var prior=raw(args[0]);var candidate=raw(args[1])
 check(prior!=null and candidate!=null,"native exact raw source and candidate import")
 if prior==null or candidate==null:quit(2);return
 var old_tri=mesh_faces(prior,false);var new_tri=mesh_faces(candidate,true)
 check(old_tri==new_tri and old_tri.size()==7922,"native all 7922 original exterior positions/normals/UV/winding preserved")
 candidate.take_over_path("res://assets/models/folk/ralph.glb")
 var scene:=Node3D.new()
 root.add_child(scene)
 for spec in [["Ralph","ralph",23,"special","gesture_finger.L"]]:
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
