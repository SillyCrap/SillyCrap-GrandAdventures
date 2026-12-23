extends SceneTree
func _initialize()->void:run.call_deferred()
var fail:=0
func check(c:bool,msg:String)->void:
 if c:print("PASS ",msg)
 else:push_error(msg);fail+=1
func run()->void:
 var n=load("res://scripts/npc.gd").new().setup({"model":"medusa","name":"Digit QA Medusa","role":"medusa","height":1.,"at":Vector3.ZERO,"speed":0.,"roam":0.,"gait":"walk"},null)
 root.add_child(n)
 n.set_process(false);n.set_physics_process(false)
 await process_frame
 var s:Skeleton3D=n.model.find_children("*","Skeleton3D",true,false)[0]
 var mi:MeshInstance3D=n.model.find_children("*","MeshInstance3D",true,false)[0]
 var a=mi.mesh.surface_get_arrays(0)
 var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
 var js:PackedInt32Array=a[Mesh.ARRAY_BONES]
 var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
 var fingertips={
  "MedusaDigit1.L.Tip":Vector3(-.277772,.677937,.225549),
  "MedusaDigit2.L":Vector3(-.252601,.693476,.216043),
  "MedusaDigit3.L.Tip":Vector3(-.226496,.665402,.224351),
  "MedusaDigit4.L.Tip":Vector3(-.210105,.616157,.213805),
  "MedusaDigit5.L.Tip":Vector3(-.208749,.658827,.156932),
  "MedusaDigit1.R.Tip":Vector3(.264893,.705298,.235324),
  "MedusaDigit2.R.Tip":Vector3(.219193,.685872,.247139),
  "MedusaDigit3.R.Tip":Vector3(.199224,.636232,.241516),
  "MedusaDigit4.R.Tip":Vector3(.211227,.669516,.187196)
 }
 check(s.get_bone_count()==70,"actual Medusa retains old 47, 17 measured digit controls and six snake jaw controls")
 var stride:=w.size()/v.size()
 for digit in fingertips:
  var idx:=s.find_bone(digit)
  var near:=0
  var strength:=0.
  for i in v.size():
   if v[i].distance_to(fingertips[digit])>.000003:continue
   near+=1
   for k in stride:
    var bone:=mi.skin.get_bind_bone(js[i*stride+k])
    if bone<0:bone=s.find_bone(mi.skin.get_bind_name(js[i*stride+k]))
    if bone==idx:strength+=w[i*stride+k]
  check(near>0 and strength/maxi(1,near)>.85,"real "+digit+" owns visible sculpted fingertip")
 var before:Dictionary={}
 for i in s.get_bone_count():
  if s.get_bone_name(i).begins_with("MedusaDigit"):before[i]=s.get_bone_pose_rotation(i)
 var active:=0
 n.anim.play("fidget")
 n.anim.seek(n.anim.get_animation("fidget").length/3.,true);n.anim.pause()
 for i in s.get_bone_count():
  if s.get_bone_name(i).begins_with("MedusaDigit") and s.get_bone_pose_rotation(i).angle_to(before[i])>.02:active+=1
 check(active==17,"all 17 actual digit tracks play independently in real NPC fidget")
 n.play_act();n.anim.advance(.10);n.anim.seek(n.anim.get_animation("act").length/2.,true);n.anim.pause()
 check(s.get_bone_pose_rotation(s.find_bone("jaw")).get_angle()>.025,"legacy Medusa jaw act still plays")
 print("MEDUSA DIGITS ", "PASS" if fail==0 else "FAIL")
 n.queue_free();await process_frame
 quit(fail)

