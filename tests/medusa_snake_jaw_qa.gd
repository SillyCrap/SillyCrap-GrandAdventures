extends SceneTree
func _initialize()->void:run.call_deferred()
var failure:=0
func check(v:bool,label:String)->void:
 if v:print("PASS ",label)
 else:push_error(label);failure+=1
func run()->void:
 var n=load("res://scripts/npc.gd").new().setup({"model":"medusa","name":"Snake jaw QA Medusa","role":"medusa","height":1.,"at":Vector3.ZERO,"speed":0.,"roam":0.,"gait":"walk"},null)
 root.add_child(n)
 n.set_process(false);n.set_physics_process(false)
 await process_frame
 var m=n.model
 var s:Skeleton3D=m.find_children("*","Skeleton3D",true,false)[0]
 var ap:AnimationPlayer=m.find_children("*","AnimationPlayer",true,false)[0]
 var mi:MeshInstance3D=m.find_children("*","MeshInstance3D",true,false)[0]
 var a=mi.mesh.surface_get_arrays(0)
 var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
 var js:PackedInt32Array=a[Mesh.ARRAY_BONES]
 var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
 var tags=["crown.R","high.L","middle.L","outer.R","lower.L","lower.R"]
 check(s.get_bone_count()==70,"70 real bones; 64 original plus six open snake jaws")
 var stride:=w.size()/v.size()
 for tag in tags:
  var idx:=s.find_bone("SerpentJaw."+tag)
  var parent:=s.find_bone("serpent_tip."+tag)
  check(idx>=0 and s.get_bone_parent(idx)==parent,"real jaw child of its own snake head "+tag)
  var strong:=0
  for i in v.size():
   for k in stride:
    var b:=mi.skin.get_bind_bone(js[i*stride+k])
    if b<0:b=s.find_bone(mi.skin.get_bind_name(js[i*stride+k]))
    if b==idx and w[i*stride+k]>.85:strong+=1
  check(strong>=10,"actual weighted distal jaw vertices "+tag+" "+str(strong))
 ap.play("fidget")
 ap.seek(ap.get_animation("fidget").length/3.,true);ap.pause()
 var animated:=0
 for tag in tags:
  var idx:=s.find_bone("SerpentJaw."+tag)
  if s.get_bone_pose_rotation(idx).angle_to(s.get_bone_rest(idx).basis.get_rotation_quaternion())>.02:animated+=1
 check(animated==6,"all six jaws move under real authored fidget")
 var digits:=0
 for i in s.get_bone_count():
  if s.get_bone_name(i).begins_with("MedusaDigit") and s.get_bone_pose_rotation(i).angle_to(s.get_bone_rest(i).basis.get_rotation_quaternion())>.02:digits+=1
 check(digits==17,"all 17 digits still animate")
 ap.play("act");ap.seek(ap.get_animation("act").length/2.,true);ap.pause()
 check(s.get_bone_pose_rotation(s.find_bone("jaw")).get_angle()>.025,"main jaw act remains live")
 n.queue_free();await process_frame
 quit(failure)
