extends SceneTree
func _initialize()->void: run.call_deferred()
var checks:=0
func need(ok:bool,label:String)->bool:
 if ok: checks+=1;print("MINE_BEE_PASS ",label);return true
 printerr("MINE_BEE_FAIL ",label);quit(1);return false
func run()->void:
 var world:=Node3D.new();root.add_child(world);current_scene=world
 var bee = load("res://scripts/props/mine_bee.gd").new().build(Vector3.ZERO,"QA",0)
 world.add_child(bee)
 if not need(bee.rig!=null and bee.rig.get_bone_count()==30,"actual MineBee loads authored skinned model"):return
 var s: Skeleton3D = bee.rig
 var l:=s.find_bone("Wing_L");var r:=s.find_bone("Wing_R");var pick:=s.find_bone("PickShoulder")
 var before:=s.get_bone_pose_rotation(l)
 bee.clock=.03;bee._animate_rig()
 if not need(before.angle_to(s.get_bone_pose_rotation(l))>.10 and s.get_bone_pose_rotation(l).angle_to(s.get_bone_pose_rotation(r))>.15,"independently flapping paired wing hinges"):return
 bee.chip_t=.175;bee._animate_rig()
 if not need(s.get_bone_pose_rotation(pick).angle_to(Quaternion.IDENTITY)>.4,"chipping swings anatomical shoulder"):return
 bee.next_line=10000;bee.next_fart=10000
 bee.set_work_route(PackedVector3Array([Vector3(0,1.6,0),Vector3(2,1.6,0),Vector3(2,1.6,2)]),PackedVector3Array([Vector3(0,1.6,1.8),Vector3.INF,Vector3(2,1.6,3.7)]))
 var min_y:=INF
 for i in 1600:
  bee._process(1.0/60.0)
  min_y=minf(min_y,bee.global_position.y)
 if not need(bee.work_stops>2 and bee.loops_completed>1 and min_y>1.35,"worker still loops authored flying work route and stops to chip"):return
 var f: int = bee.farts;bee.fart()
 if not need(bee.farts==f+1,"original silly fart effect retained"):return
 print("MINE_BEE_ARTICULATION_QA_PASS ",checks)
 quit(0)
