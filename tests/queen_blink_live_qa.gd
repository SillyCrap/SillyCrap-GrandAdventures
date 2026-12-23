extends SceneTree
func _initialize()->void: run.call_deferred()
var fail:=0
func check(c:bool,msg:String)->void:
 if c:print("PASS ",msg)
 else:push_error(msg);fail+=1
func run()->void:
 var a=load("res://scripts/npc.gd").new().setup({"model":"queenbee","name":"Queen Blink QA","role":"queenbee","height":1.,"at":Vector3.ZERO,"speed":0.,"roam":0.,"gait":"hover"},null)
 root.add_child(a)
 a.set_process(false);a.set_physics_process(false)
 await process_frame
 var sk:Skeleton3D=a.model.find_children("*","Skeleton3D",true,false)[0]
 var motion=a._queen_body_motion
 var m:MeshInstance3D=motion.blink_mesh
 check(a.queen_honey_fx!=null and a.queen_wing_lines!=null,"actual named Queen NPC honey and flight controllers retained")
 check(sk.get_bone_count()==43,"original 43-joint weighted rig retained")
 check(motion.blink_mesh==m and motion.blink_index>=0,"actual actor's blink mesh discovered")
 var ids=[]
 for n in ["SoftSag","SeatedSpread","SpoonAndGrip","JarAndGrip"]:
  ids.append(m.find_blend_shape_by_name(n))
 check(ids==[0,1,2,3],"four original morph names and original indices")
 for i in 4:m.set_blend_shape_value(ids[i],.17*(i+1))
 var wing:=sk.find_bone("WingOuter.L")
 var old:=sk.get_bone_pose_rotation(wing)
 motion.phase=0.
 motion.tick(.09,false)
 check(m.get_blend_shape_value(motion.blink_index)>.98,"live face reaches closed blink")
 var intact:=true
 for i in 4:intact=intact and absf(m.get_blend_shape_value(ids[i])-.17*(i+1))<.0001
 check(intact,"blink does not overwrite honey/seat/spoon/jar morphs")
 check(sk.get_bone_pose_rotation(wing).angle_to(old)<.001,"blink not driving wing rig")
 motion.tick(.14,true)
 check(m.get_blend_shape_value(motion.blink_index)<.001,"blink reopens")
 motion.tick(3.62,true)
 check(m.get_blend_shape_value(motion.blink_index)>.98,"next independent natural blink")
 print("QUEEN BLINK ", "PASS" if fail==0 else "FAIL")
 quit(fail)
