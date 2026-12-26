extends SceneTree
## Genuine actual playable Pet source rigs, native RigidBody3D joints,
## real floor, continuous pose and ordinary checkpoint return. Not a
## full assembled mountain or rendered hardware performance test.
var failures:=0
var checks:=0
const FLOOR_Y:=50.
const START:=Vector3(100.,FLOOR_Y+.03,-250.)
const CHECKPOINT:=Vector3(115.,FLOOR_Y+.15,-250.)
var PET:Script
var main:Node3D

func _initialize():run.call_deferred()
func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:failures+=1
 print("PASS " if ok else "FAIL ",label)
func tick(n:int)->void:
 for i in n:await physics_frame
func floor_at()->void:
 var ground:=StaticBody3D.new()
 var shape:=CollisionShape3D.new();var box:=BoxShape3D.new()
 box.size=Vector3(90,2,90);shape.shape=box
 ground.position=START-Vector3.UP*1.03
 ground.add_child(shape);main.add_child(ground)
func make_pet(def,slot:int,at:Vector3)->Node3D:
 var p:Node3D=PET.new();p.setup(def,"p%d_"%slot);p.position=at
 p.forced={"move":Vector3.ZERO,"action":false,"action_held":false}
 main.add_child(p)
 return p
func _body_finite(stage:Node3D)->bool:
 for body in stage.bodies.values():
  if not is_instance_valid(body) or not body.global_transform.is_finite():return false
 return true
func trial(def,game,other:Node3D)->void:
 var p:=make_pet(def,1,START)
 var other_pos:=other.global_position
 var counts:=[0,0]
 var camera:Node3D
 var camera_ok:=[false]
 if p.who=="stiffles":
  camera=load("res://scripts/pet_camera.gd").new().setup(p,"p1_")
  main.add_child(camera);camera.active=false
  p.camera_rebase.connect(func():camera_ok[0]=camera.global_position.distance_to(p.global_position+Vector3.UP*camera.pivot_h)<.02)
 p.respawned.connect(func():counts[0]+=1)
 p.camera_rebase.connect(func():counts[1]+=1)
 game.set_checkpoint(CHECKPOINT,1)
 await tick(8)
 var sk:Skeleton3D=p._find_skeleton(p.model)
 check(is_instance_valid(sk),p.who+" authentic skeleton")
 var success:bool=p.die(Vector3(1.,0.,.28))
 var stage:Node3D=p.death_rig
 if not success or not is_instance_valid(stage):
  check(false,p.who+" full death stage");p.queue_free();return
 var count:int=stage.bodies.size()
 var bone_names:Array=stage.bones.map(func(i):return String(sk.get_bone_name(i)))
 var limb_count:=0
 for n in bone_names:
  if n.contains("upper") or n.contains("thigh") or n.contains("arm"):limb_count+=1
 check(count>=15 and stage.joints.size()==count-1 and limb_count>=4 and "head" in bone_names,p.who+" complete head/body/limb rigid joints="+str(count))
 var start_positions:Dictionary={}
 var initial_frames:Dictionary={}
 var parent_offsets:Dictionary={}
 for ix in stage.bones:
  var body:RigidBody3D=stage.bodies[ix]
  start_positions[ix]=body.global_position
  initial_frames[ix]=body.global_basis
  var parent:int=stage._ancestor(ix)
  if parent>=0:parent_offsets[ix]=stage.bodies[parent].to_local(body.global_position)
 var pose_measure:=[0,0.]
 stage.modifier.modification_processed.connect(func():
  if not is_instance_valid(stage) or stage.bodies.is_empty():return
  pose_measure[0]+=1
  for i in stage.bones:
   var actual:Vector3=(sk.global_transform*sk.get_bone_global_pose(i)).origin
   var expected:Vector3=stage.bodies[i].global_position
   pose_measure[1]=maxf(pose_measure[1],actual.distance_to(expected)))
 await tick(2)
 check(p.death_active and not p.can_return_to_checkpoint() and p.col.disabled and not p.die(Vector3.LEFT),p.who+" only one death + blocked live control/collider")
 p.forced={"move":Vector3.FORWARD,"action":true,"action_held":true}
 p.knocked(Vector3.RIGHT*9.)
 var max_joint:=0.
 var minimum_y:=INF
 var all_finite:=true
 var peak_motion:=0.
 var rotation_changes:=0
 for f in 62:
  await tick(1)
  if not is_instance_valid(stage) or stage.bodies.is_empty():break
  all_finite=all_finite and _body_finite(stage)
  for ix in stage.bones:
   var b:RigidBody3D=stage.bodies[ix]
   minimum_y=minf(minimum_y,b.global_position.y)
   peak_motion=maxf(peak_motion,b.global_position.distance_to(start_positions[ix]))
   var parent:int=stage._ancestor(ix)
   if parent>=0:max_joint=maxf(max_joint,b.global_position.distance_to(stage.bodies[parent].to_global(parent_offsets[ix])))
  if f==40:
   for ix in stage.bones:
    var b:RigidBody3D=stage.bodies[ix]
    var parent:int=stage._ancestor(ix)
    if parent<0:continue
    var initial:Basis=initial_frames[parent].inverse()*initial_frames[ix]
    var now:Basis=stage.bodies[parent].global_basis.inverse()*b.global_basis
    if initial.get_rotation_quaternion().angle_to(now.get_rotation_quaternion())>.05:rotation_changes+=1
 print("RAGDOLL ",p.who," bodies=",count," relative_joints=",rotation_changes," motion=",peak_motion," max_anchor_error=",max_joint," lowest=",minimum_y," pose_samples=",pose_measure[0]," pose_error=",pose_measure[1])
 check(all_finite and peak_motion>.15 and rotation_changes>=4 and max_joint<.18 and minimum_y>FLOOR_Y-.30,p.who+" actual dynamic articulated collapse stays connected/on floor")
 check(pose_measure[0]>10 and pose_measure[1]<.03,p.who+" final source skeleton modifier tracks actual physical bodies")
 check(other.global_position.distance_to(other_pos)<.001 and not other.death_active,p.who+" unrelated seat remains unaffected")
 p.forced={"move":Vector3.ZERO}
 for i in 160:
  await tick(1)
  if counts[0]>0:break
 await tick(4)
 var checkpoint:Vector3=game.checkpoint_spawn_for(1)
 check(counts==[1,1] and not p.death_active and not is_instance_valid(p.death_rig) and not p.col.disabled and p.global_position.distance_to(checkpoint)<1.5,p.who+" singly returns to checkpoint and frees every body")
 if is_instance_valid(camera):
  check(camera_ok[0],"actual PetCamera snaps only requesting seat at checkpoint rebase")
  camera.queue_free()
 p.queue_free();await process_frame;await tick(2)

func run()->void:
 PET=load("res://scripts/pet.gd")
 var game=root.get_node("Game");game.reset()
 main=Node3D.new();root.add_child(main);floor_at()
 var roster=load("res://scripts/characters.gd")
 var defs:Array=roster.STARTERS.duplicate(true);defs.append(roster.SLUG)
 var other:=make_pet(defs[1],2,START+Vector3(5.,0.,5.))
 other.set_physics_process(false)
 await tick(6)
 for def in defs:
  await trial(def,game,other)
 # Ordinary knockdown remains distinct from lethal death; actual fall
 # starts above the real floor, not a direct call to the death function.
 var p:=make_pet(defs[0],1,START)
 game.set_checkpoint(CHECKPOINT,1)
 var count:=[0]
 p.respawned.connect(func():count[0]+=1)
 await tick(8)
 p.knocked(Vector3.RIGHT*.7)
 check(p.rig.ragdolling and not p.death_active,"ordinary nonlethal knockdown is still normal PetRig")
 p.rig.stop_now();await tick(2)
 p.global_position=START+Vector3.UP*18.
 p.velocity=Vector3.ZERO
 var lethal:=false
 for i in 360:
  await tick(1)
  lethal=lethal or p.death_active
  if count[0]>0:break
 check(lethal and count[0]==1,"actual fatal fall triggers full collapse before one checkpoint return")
 p.respawn()
 check(not p.death_active and count[0]==2,"manual checkpoint return does not fake a death")
 main.queue_free();await process_frame
 print("DEATH_RAGDOLL_QA ",checks-failures,"/",checks)
 quit(1 if failures else 0)
