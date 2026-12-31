extends Node
## Real imported Stiffles/Larry, actual death physics and two separate
## native surveyed return pads. No full world build or saved adventure.
const PET=preload("res://scripts/pet.gd")
const PADS=preload("res://scripts/upper_route_checkpoints.gd")
var checks:=0
var bad:=0
var stage:Node3D
func _ready()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
 checks+=1;bad+=int(not ok)
 print("CHECKPOINT DEATH ","PASS " if ok else "FAIL ",label)
func ticks(n:int)->void:
 for i in n:await get_tree().physics_frame
func make_pet(label:String,slot:int,at:Vector3)->Pet:
 var p:=PET.new()
 p.setup(Characters.named(label),"p%d_"%slot)
 p.position=at;p.controlled=true;p.forced={"move":Vector3.ZERO,"action":false,"action_held":false}
 stage.add_child(p);return p
func run()->void:
 var game=get_tree().root.get_node("Game")
 game.reset()
 stage=Node3D.new();get_tree().root.add_child(stage)
 var ground:=StaticBody3D.new()
 var shape:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(120,2,120)
 shape.shape=box;ground.position=Vector3(0,-1,0);ground.add_child(shape);stage.add_child(ground)
 await ticks(2)
 var centers:=[Vector3(-20,.15,-16),Vector3(22,.15,18)]
 for i in 2:
  var pads:PackedVector3Array=PADS._seat_pads(stage.get_world_3d().direct_space_state,centers[i],{})
  check(pads.size()==5,"production floor, edge and complete body survey seat %d"%(i+1))
  if pads.size()!=5:get_tree().quit(1);return
  game.register_checkpoint_pads(centers[i],pads)
  game.set_checkpoint(centers[i],i+1)
 var p1:=make_pet("Stiffles",1,Vector3(-7,.1,0))
 var p2:=make_pet("Larry",2,Vector3(7,.1,0))
 await ticks(30)
 check(p1.is_on_floor() and p2.is_on_floor(),"both genuine imported bodies grounded")
 var counts:=[0,0]
 var rebases:=[0,0]
 p1.respawned.connect(func():counts[0]+=1)
 p2.respawned.connect(func():counts[1]+=1)
 p1.camera_rebase.connect(func():rebases[0]+=1)
 p2.camera_rebase.connect(func():rebases[1]+=1)
 for i in 2:
  var victim:=p1 if i==0 else p2
  var friend:=p2 if i==0 else p1
  var friend_at:=friend.global_position
  var count_before:Array=counts.duplicate()
  check(victim.die(Vector3.RIGHT if i==0 else Vector3.LEFT),"seat %d accepts native lethal hit"%(i+1))
  check(victim.death_active and is_instance_valid(victim.death_rig) and victim.death_rig.bodies.size()>=15,"seat %d authentic articulated death"%(i+1))
  await ticks(3)
  check(counts==count_before and not friend.death_active and victim.col.disabled,"no premature return or second-seat death")
  for frame_i in 160:
   await get_tree().physics_frame
   if counts[i]>count_before[i]:break
  check(counts[i]==count_before[i]+1 and counts[1-i]==count_before[1-i] and not victim.death_active and not is_instance_valid(victim.death_rig),"seat %d exactly one completed death and no foreign return"%(i+1))
  check(victim.global_position.distance_to(game.checkpoint_spawn_for(i+1))<.12,"seat %d returns to its own exact native registered pad"%(i+1))
  await ticks(40)
  check(victim.is_on_floor() and not victim.col.disabled and friend.global_position.distance_to(friend_at)<.12,"seat %d settles on floor without disturbing other player"%(i+1))
 check(counts==[1,1] and rebases==[1,1] and game.checkpoint_for(1)==centers[0] and game.checkpoint_for(2)==centers[1],"distinct checkpoints and camera rebase events preserved")
 stage.queue_free();await get_tree().process_frame
 print("INDEPENDENT CHECKPOINT DEATH ",checks-bad,"/",checks)
 get_tree().quit(int(bad>0))
