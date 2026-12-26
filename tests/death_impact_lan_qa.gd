extends "res://tests/snow_enemy_lan_wire_qa.gd"
## Real two process ENet, original Pet, real ordinary enemy attack and
## checkpoint. Unlike the lean wire fixture, both endpoints load matching
## actual Stiffles/Larry source models and skeletons.
const FIX=preload("res://tests/snow_enemy_lan_wire_qa.gd")
class DeathBoard extends FIX.Board:
 func make_pet(n:String,at:Vector3):
  var PET=load("res://scripts/pet.gd")
  var p:Node3D=PET.new();p.setup("larry" if n=="Larry" else "stiffles","p1_")
  p.position=at;p.controlled=true;p.puppet=guest
  p.forced={"move":Vector3.ZERO,"action":false,"action_held":false}
  add_child(p);p.set_physics_process(guest)
  return p
 func become_guest(n):
  guest=true
  var seat=player(1)
  if not seat:return
  var old:Node3D=seat.pet
  if old.char_name!=n:
   var at:=old.global_position
   old.queue_free()
   seat.pet=make_pet(n,at)
  else:
   old.puppet=true
   old.set_physics_process(true)

func make_board():
 board=DeathBoard.new();board.name="Board";root.add_child(board)
 var high:=FIX.FlatHigh.new();board.add_child(high);board.level.high=high
 var land:=Node3D.new();land.name="Land";high.add_child(land)
 var ground:=StaticBody3D.new();ground.name="Ground";var shape:=CollisionShape3D.new()
 var box:=BoxShape3D.new();box.size=Vector3(80.,2.,110.);shape.shape=box;ground.add_child(shape)
 ground.position=Vector3(100.,-1.,-275.);land.add_child(ground)
 board.join(1)
 net=load("res://scripts/net_coop.gd").new().setup(board);board.net=net;board.add_child(net)
 director=load("res://scripts/snow_enemy_encounters.gd").new().setup(board,317,true);board.add_child(director)
 director.set_physics_process(false)

func run():
 role=OS.get_environment("SNOW_LAN_ROLE");sync_dir=OS.get_environment("SNOW_LAN_SYNC")
 var game=root.get_node("Game");game.reset()
 make_board();await physics_frame
 if role=="host":
  check(net.host(),"real ENet host binds");mark("server")
  check(await wait_for(func():return board.player(2)!=null),"guest joins actual host-controlled Larry seat")
  if board.player(2)==null:quit(1);return
  var p:Node3D=board.player(2).pet
  var p1:Node3D=board.player(1).pet
  p1.global_position=Vector3(94.,.025,-279.)
  var p1_at:=p1.global_position
  var respawns:=[0]
  p.respawned.connect(func():respawns[0]+=1)
  game.set_checkpoint(Vector3(110.,.10,-280.),2)
  check(await wait_for(func():return net.snow_remote_ready(2)),"host receives fresh actual remote input")
  var pack=create_pack()
  var eye:Node3D=pack[0];var cmd:Node3D=pack[1]
  for a in pack:a.set_physics_process(false)
  cmd.global_position=p.global_position+Vector3(1.31,0.,0.)
  eye.global_position=Vector3(94.,.025,-279.);eye.collision_layer=0
  mark("spawned")
  check(await wait_for(func():return net.snow_actor_ready(2,cmd)),"guest ACK real enemy actor")
  cmd.emerge_left=0.;cmd.mesh_root.position.y=0.;cmd.collision_layer=1
  cmd.ready_at=0.;cmd.cooldown_until=0.;cmd._play("idle")
  director.zones[EAST].health[2]=1
  p.set_physics_process(true)
  cmd.set_physics_process(true)
  check(await wait_for(func():return p.death_active),"actual heavy staff hit causes lethal guest-seat death")
  check(is_instance_valid(p.death_rig) and p.death_rig.bodies.size()>=20 and director.remaining_hits(EAST,2)==0 and p.death_impact_kind=="bubbles","host original Larry full physics and authoritative bubble selection at final accepted hit")
  check(not director.accept_enemy_strike(cmd,p,Vector3.LEFT,1.) and not p.die(Vector3.RIGHT),"no duplicate hit or lethal state")
  mark("died")
  check(await wait_for(func():return exists("saw_death")),"guest sees whole host pose")
  check(await wait_for(func():return p.death_impact_shown or respawns[0]>0),"host physical death contact transforms")
  check(await wait_for(func():return exists("saw_splat")),"guest receives authoritative bubble transformation once")
  check(await wait_for(func():return respawns[0]==1),"host completes one checkpoint recovery")
  check(not p.death_active and p.global_position.distance_to(game.checkpoint_spawn_for(2))<1.5 and p1.global_position.distance_to(p1_at)<.001 and not p1.death_active,"only actual remote seat returns")
  mark("returned")
  check(await wait_for(func():return exists("saw_return")),"guest loses corpse and sees recovered checkpoint")
  mark("done")
 else:
  check(await wait_for(func():return exists("server")),"host ready")
  check(net.join("127.0.0.1"),"real ENet join")
  check(await wait_for(func():return net.is_guest()),"guest welcome")
  check(await wait_for(func():return net._snow_replicas.size()==2),"enemy visual admission")
  var p:Node3D=board.player(1).pet
  check(p.who=="larry" and is_instance_valid(p._find_skeleton(p.model)),"guest matching original Larry skeleton")
  check(await wait_for(func():return p.death_active and is_instance_valid(p.death_rig) and p.death_rig.cached_pose.size()>=20),"guest receives host full articulated pose")
  if not is_instance_valid(p.death_rig):quit(1);return
  var stage:Node3D=p.death_rig
  var serial:int=p._net_death_serial
  var stamp:int=p._net_death_stamp
  var first:Dictionary=stage.cached_pose.duplicate(true)
  check(stage.replica and stage.bodies.is_empty() and stage.joints.is_empty() and not p.die(Vector3.RIGHT),"guest corpse is visual only and cannot initiate death")
  check(await wait_for(func():return p._net_death_stamp>stamp and is_instance_valid(p.death_rig) and p.death_rig.cached_pose!=first),"multiple actual host poses move guest limbs")
  mark("saw_death")
  check(await wait_for(func():return p.death_impact_shown and is_instance_valid(p.death_impact_fx)),"guest receives actual host bubble presentation")
  var effect:Node3D=p.death_impact_fx
  var effect_id:=effect.get_instance_id()
  var origin:Vector3=p.death_impact_origin
  check(effect.kind=="bubbles" and not p.model.visible and effect.find_children("*","PhysicsBody3D",true,false).is_empty(),"guest same local visual, no independent physics")
  check(not p.apply_network_death_impact(serial,"smoke",origin,Vector3.RIGHT,1,Vector3.UP) and p.death_impact_fx.get_instance_id()==effect_id,"duplicate/reordered visual event cannot spawn a second gag or choose different type")
  mark("saw_splat")
  check(await wait_for(func():return exists("returned") and not p.death_active and not is_instance_valid(p.death_rig) and p.model.visible),"guest corpse/hidden model clears by authoritative checkpoint return")
  check(not p.apply_network_death_pose(serial,stamp,PackedByteArray([1,2,3])) and not p.apply_network_death_impact(serial,"bubbles",Vector3.ZERO,Vector3.RIGHT,1,Vector3.UP),"stale death pose or gag cannot resurrect corpse")
  mark("saw_return")
  check(await wait_for(func():return exists("done")),"host finished")
 print("DEATH IMPACT LAN ",role," ",checks-failed,"/",checks)
 net.stop()
 quit(1 if failed else 0)
