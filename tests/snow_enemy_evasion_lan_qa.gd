extends "res://tests/snow_enemy_lan_wire_qa.gd"
## Two real ENet peers; guest emits normal action input, host Pet executes
## visible windup and host enemy reacts with actual native physical motion.
func run():
 role=OS.get_environment("SNOW_LAN_ROLE");sync_dir=OS.get_environment("SNOW_LAN_SYNC")
 root.get_node("Game").reset()
 make_board();await physics_frame
 if role=="host":
  check(net.host(),"real ENet host binds");mark("server")
  check(await wait_for(func():return board.player(2)!=null),"guest joins authoritative seat")
  if board.player(2)==null:quit(1);return
  var p=board.player(2).pet
  board.player(1).pet.global_position=Vector3(94.,.025,-279.)
  check(await wait_for(func():return net.snow_remote_ready(2)),"fresh remote inputs recognized")
  var pack=create_pack();var eye=pack[0];var cmd=pack[1]
  for a in pack:a.set_physics_process(false)
  eye.global_position=p.global_position+Vector3(3.4,.03,0.)
  cmd.global_position=Vector3(94.,.025,-279.);cmd.collision_layer=0
  mark("spawned")
  check(await wait_for(func():return net.snow_actor_ready(2,eye)),"guest ACKs real actor")
  eye.emerge_left=0.;eye.mesh_root.position.y=0.;eye.collision_layer=1
  eye.ready_at=eye.clock+1000.;eye.pace=0.;eye._play("idle")
  p.facing=Vector3.RIGHT;p.set_physics_process(true);eye.set_physics_process(true)
  for f in 10:await physics_frame
  var before:Vector3=eye.global_position
  var hp:int=eye.life
  mark("charge")
  check(await wait_for(func():return eye.evade_count==1),"host AI observes actual remote Pet windup and reacts")
  check(await wait_for(func():return not eye.is_evading()),"host actual finite evasive motion completes")
  check(absf((eye.global_position-before).z)>.5 and eye.life==hp,"host physical lateral movement, no fake damage")
  check(await wait_for(func():return exists("saw_evasion")),"guest sees replicated motion and native run")
  check(eye.evade_count==1,"same remote attack gesture does not repeat evasion")
  mark("done")
 else:
  check(await wait_for(func():return exists("server")),"host ready")
  check(net.join("127.0.0.1"),"real loopback join")
  check(await wait_for(func():return net.is_guest()),"welcome complete")
  check(await wait_for(func():return net._snow_replicas.size()==2),"guest actual enemy visuals admitted")
  var actors:Array=net._snow_replicas.values()
  var eye
  for a in actors:
   if not a.commander:eye=a
  if not is_instance_valid(eye):quit(1);return
  check(await wait_for(func():return exists("charge")),"host prepared actual ready enemy")
  var before:Vector3=eye.global_position
  Input.action_press("p1_action")
  var saw_run:=false
  var saw_motion:=false
  var deadline:=Time.get_ticks_msec()+12000
  while Time.get_ticks_msec()<deadline and not (saw_run and saw_motion):
   await process_frame
   saw_run=saw_run or eye.anim.assigned_animation=="run"
   saw_motion=saw_motion or absf((eye.global_position-before).z)>.45
  Input.action_release("p1_action")
  check(saw_run and saw_motion,"guest sees host native running animation and physical lateral dodge")
  check(eye.network_replica and eye.collision_layer==0 and eye.evade_count==0 and not eye._try_evasion(),"guest replica cannot independently dodge or collide")
  mark("saw_evasion")
  check(await wait_for(func():return exists("done")),"host completes authoritative test")
 print("SNOW EVASION LAN ",role," ",checks-failed,"/",checks)
 net.stop()
 quit(1 if failed else 0)
