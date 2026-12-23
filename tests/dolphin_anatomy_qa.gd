extends SceneTree
func _initialize()->void:run.call_deferred()
var checks:=0
func need(ok:bool,label:String)->bool:
 if ok:checks+=1;print("DOLPHIN_RIG_PASS ",label);return true
 printerr("DOLPHIN_RIG_FAIL ",label);quit(1);return false
func run()->void:
 var code=load("res://scripts/props/dolphin_ferry.gd")
 var a:=Vector3(0,40,0);var b:=Vector3(80,70,50)
 var boat=code.new().build(null,a,b,a+Vector3.FORWARD*6,b+Vector3.FORWARD*6)
 root.add_child(boat);boat.set_physics_process(false)
 var s:Skeleton3D=boat.body.find_children("*","Skeleton3D",true,false)[0]
 if not need(s.get_bone_count()==15 and s.find_bone("pectoral.L")>=0,"real passenger ferry uses augmented Seraphic source"):return
 if not need(boat.face!=null and boat.face.lids!=null,"existing facial blink patch survives new skin"):return
 var saddle:AnimatableBody3D=boat.get_node("Saddle")
 if not need(saddle.get_child(0).shape.size.is_equal_approx(Vector3(6,.3,5)),"original collision deck dimensions unchanged"):return
 var fin:=s.find_bone("pectoral.L")
 boat.anim.play("fly");boat.anim.seek(boat.anim.get_animation("fly").length*.25,true)
 if not need(s.get_bone_pose_rotation(fin).angle_to(s.get_bone_rest(fin).basis.get_rotation_quaternion())>.03,"actual passenger ferry fly clip animates pectoral joint"):return
 var sky=load("res://scripts/sky_dolphins.gd").new().build()
 root.add_child(sky);sky.set_process(false)
 if not need(sky.whales.size()==2,"both production sky dolphins remain loaded"):return
 for i in 2:
  var w:Node3D=sky.whales[i].node
  var rig:Skeleton3D=w.find_children("*","Skeleton3D",true,false)[0]
  if not need(rig.get_bone_count()==(15 if i==0 else 17) and rig.find_bone("fluke_tip.L")>=0,"sky variant %d has actual fluke control"%i):return
 if not need(sky.whales[0].face!=null and sky.whales[1].face!=null,"both sky facial modifiers retained"):return
 print("DOLPHIN_ANATOMY_QA_PASS ",checks);quit(0)
