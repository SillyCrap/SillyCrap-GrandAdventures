extends SceneTree
const ACTOR=preload("res://scripts/snow_enemy.gd")
const HELPER=preload("res://scripts/general_secondary_motion.gd")
class Controller extends Node3D:
 var playing:=true
 var player: Node3D
 var strikes:=0
 func _playing()->bool:return playing
 func _ground(at:Vector3,_rise:float,_walk:bool)->Dictionary:return {"position":Vector3(at.x,0.,at.z)}
 func closest_target(_zone:String,_at:Vector3)->Node3D:return player
 func safe_movement(_actor:Node3D,_aim:Vector3)->bool:return true
 func accept_enemy_strike(_actor:Node3D,_target:Node3D,_dir:Vector3,_force:float)->bool:
  strikes+=1;return true
var ok:=0
var bad:=0
func check(v:bool,n:String):
 if v:ok+=1;print("PASS "+n)
 else:bad+=1;push_error(n)
func _initialize():run.call_deferred()
func run():
 var c:=Controller.new();root.add_child(c)
 var floor:=StaticBody3D.new();var co:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(100,1,100);co.shape=box;floor.add_child(co);floor.position.y=-.5;c.add_child(floor)
 c.player=Node3D.new();c.add_child(c.player);c.player.global_position=Vector3(0,0,12)
 var a=ACTOR.new().build(c,"snow_east_approach",Vector3.ZERO,true,1)
 var eye=ACTOR.new().build(c,"snow_east_approach",Vector3(-3,0,0),false,1)
 c.add_child(a);c.add_child(eye);a.set_physics_process(false);eye.set_physics_process(false)
 var helpers=a.mesh_root.find_children("GeneralSecondaryMotion","SkeletonModifier3D",true,false)
 check(helpers.size()==1,"General actual actor build installs one source secondary modifier")
 if helpers.size()!=1:quit(1);return
 var h=helpers[0]
 check(h.cloth!=null and h.capes.size()==9 and h.get_skeleton().get_bone_count()==67,"actual actor authentic 67-joint source, 9 fitted controls")
 check(eye.mesh_root.find_children("GeneralSecondaryMotion","SkeletonModifier3D",true,false).is_empty(),"Pom-Eye unchanged, no wrong species modifier")
 check(HELPER.attach(a.mesh_root,a,a.anim)==h,"actor hook idempotent")
 check(a.collision_layer==0 and a.life==3 and not h.active_motion,"no simulation while embedded source is buried")
 var emerge:float=a.emerge_duration
 while a.emerge_left>0.:
  a._physics_process(.05)
  await process_frame
 check(absf(emerge-1.5)<.001 and a.collision_layer==1,"authored 1.5-second claws-first rise and collision unchanged")
 # Actual native mover advances using actor's own physics/process policy.
 c.player.global_position=a.global_position+Vector3(0,0,11.)
 a.clock=a.ready_at+.1
 var peak:=0.
 for i in range(90):
  a._physics_process(1./60.);await process_frame
  if h.active_motion:peak=maxf(peak,h.max_displacement)
 check(h.active_motion and peak>.02 and peak<=.109,"native actual pursuit starts live source cloth, max "+str(peak))
 check(a.dimensional_fx!=null and a.commander_lids!=null,"existing blink and dimensional FX retained")
 c.player.global_position=a.global_position+Vector3(0,0,.70)
 a.clock=maxf(a.clock,a.ready_at)+2.
 a._physics_process(.016)
 await process_frame
 check(a.windup_until>a.clock and not h.active_motion,"actual source attack no duplicate runtime cloth")
 var before:int=c.strikes
 a.clock=a.windup_until-.016;a._physics_process(.017)
 check(c.strikes==before+1,"one existing strike marker exactly one accepted gameplay strike")
 a._play("idle");await process_frame
 var health:int=a.life
 check(a.take_ram(c.player,Vector3.FORWARD,1) and a.life==health-1,"existing hit and enemy life authority unchanged")
 for hit in range(2,health+1):a.take_ram(c.player,Vector3.FORWARD,hit)
 await process_frame
 check(a.life==0 and not h.active_motion,"defeat remains authored, secondary idle off")
 a.queue_free();await process_frame;await process_frame
 check(not is_instance_valid(h) and is_instance_valid(eye),"per actor cleanup leaves other enemy intact")
 print("GENERAL_SECONDARY_ACTOR QA ",ok,"/",ok+bad);quit(0 if bad==0 else 1)
