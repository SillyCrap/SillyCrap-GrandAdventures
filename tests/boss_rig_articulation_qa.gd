extends SceneTree
var failed:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,why:String)->void:
 if not ok: push_error(why);failed+=1
 else:print("PASS ",why)
func _actor(model:String,label:String,role:String,gait:String):
 var n=load("res://scripts/npc.gd").new().setup({"model":model,"name":label,"role":role,"height":1.,"at":Vector3.ZERO,"speed":0.,"roam":0.,"gait":gait},null)
 root.add_child(n);n.set_physics_process(false);n.set_process(false)
 return n
func run()->void:
 var med=_actor("medusa","Rig Test Medusa","medusa","walk")
 var queen=_actor("queenbee","Rig Test Queen","queenbee","hover")
 await process_frame
 var m=med.model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
 var q=queen.model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
 check(m.get_bone_count()>=47 and q.get_bone_count()>=43,"actual named role rigs imported with new controls")
 var serpent_count:=0
 for i in m.get_bone_count():
  if m.get_bone_name(i).begins_with("serpent"):serpent_count+=1
 check(serpent_count==24,"12 distinct actual snake branches with two controls each")
 for anim in ["idle","walk","run","act","fidget"]:
  check(med.anim.has_animation(anim),"Medusa original "+anim+" clip retained")
 med.anim.play("fidget");med.anim.seek(med.anim.get_animation("fidget").length*.25,true);med.anim.pause()
 var active:=0
 for i in m.get_bone_count():
  if m.get_bone_name(i).begins_with("serpent.") and m.get_bone_pose_rotation(i).get_angle()>.015:active+=1
 check(active>=10,"separate snake hair controls actually animate in the NPC fidget")
 med.play_act();med.anim.seek(med.anim.get_animation("act").length*.5,true);med.anim.pause()
 check(m.get_bone_pose_rotation(m.find_bone("jaw")).get_angle()>.025,"Medusa actual act animates the new jaw")
 check(queen._queen_body_motion!=null and queen.queen_honey_fx!=null and queen.queen_wing_lines!=null,"Queen existing honey/wing controllers plus separate ambient skeleton")
 var wing=q.find_bone("WingOuter.L");var an=q.find_bone("QueenAntenna.L")
 var wing_old=q.get_bone_pose_rotation(wing);var an_old=q.get_bone_pose_rotation(an)
 queen._queen_body_motion.tick(.5,false)
 check(q.get_bone_pose_rotation(an).angle_to(an_old)>.01,"real independent antenna motion")
 check(q.get_bone_pose_rotation(wing).angle_to(wing_old)<.001,"ambient motion does not drive the existing wing system")
 check(queen.queen_honey_fx._sag_index>=0 and queen.queen_honey_fx._spread_index>=0 and queen.queen_honey_fx._spoon_index>=0 and queen.queen_honey_fx._jar_index>=0,"original morphs and honey props intact")
 check(q.find_bone("LooseLeg.L")>=0 and q.find_bone("CapeCloth.8")>=0 and q.find_bone("QueenFoot.L")>=0,"leg, cape and new distal foot bones coexist")
 queen.anim.play("idle");queen._queen_wing_state(false,.1)
 check(queen.anim.current_animation=="idle" and queen.queen_wing_lines!=null,"existing live Queen wing cadence remains operational")
 med.queue_free();queen.queue_free();await process_frame
 print("BOSS RIG ARTICULATION ", "PASS" if failed==0 else "FAIL")
 quit(failed)
