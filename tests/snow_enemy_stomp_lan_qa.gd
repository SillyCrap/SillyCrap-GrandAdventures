extends "res://tests/snow_enemy_lan_wire_qa.gd"
## Actual ENet host admission/ACK plus native host-side remote Pet collision.
## Reuse existing lean wire fixture bodies; full native playable rigs are
## covered separately by snow_enemy_top_contact_qa.gd.
func run():
 role=OS.get_environment("SNOW_LAN_ROLE");sync_dir=OS.get_environment("SNOW_LAN_SYNC")
 root.get_node("Game").reset()
 make_board();await physics_frame
 if role=="host":
  check(net.host(),"real ENet host binds");mark("server")
  check(await wait_for(func():return board.player(2)!=null),"remote guest joins authoritative seat")
  if board.player(2)==null:quit(1);return
  var p=board.player(2).pet
  board.player(1).pet.global_position=Vector3(94.,.025,-279.)
  check(await wait_for(func():return net.snow_remote_ready(2)),"fresh control packets from real remote peer")
  var pack=create_pack()
  var eye=pack[0];var cmd=pack[1]
  eye.set_physics_process(false);cmd.set_physics_process(false)
  mark("spawned")
  check(await wait_for(func():return net.snow_actor_ready(2,eye)),"remote client ACKs native enemy actor")
  for e in pack:
   e.emerge_left=0.
   e.mesh_root.position.y=0.
   e.collision_layer=1
   e.ready_at=e.clock+1000.
   e.pace=0.
   e._play("idle")
  var hp:int=eye.life
  var before:Vector3=eye.global_position+Vector3.UP*((eye.crown_collision.shape as CapsuleShape3D).height+.40)
  p.global_position=before;p.velocity=Vector3.DOWN*3.5
  p.set_physics_process(true)
  check(await wait_for(func():return eye.stomp_count==1),"host-controlled remote avatar's native downward collision stuns exactly once")
  check(p.velocity.y>0. and p.velocity.slide(Vector3.UP).length()>2.,"host applies actual upward and outward velocity")
  for i in 6:await physics_frame
  p.set_physics_process(false)
  check(p.global_position.distance_to(before)>.1 and eye.life==hp and director.remaining_hits(EAST,2)==3,"physical remote trajectory and unchanged enemy/seat health")
  check(eye.is_stomp_stunned() and not director.accept_enemy_strike(eye,p,Vector3.LEFT,.7),"stun suppresses outgoing strike")
  check(not eye.take_stomp() and eye.stomp_count==1,"no repeat stun")
  mark("stomped")
  check(await wait_for(func():return exists("stompseen")),"guest receives authoritative stun visual")
  p.global_position=Vector3(100.,.03,-278.)
  eye.set_physics_process(true)
  check(await wait_for(func():return not eye.is_stomp_stunned()),"native host stun clock recovers")
  eye.set_physics_process(false);mark("recovered")
  check(await wait_for(func():return exists("recoverseen")),"guest receives recovered phase")
  mark("done")
 else:
  check(await wait_for(func():return exists("server")),"real host ready")
  check(net.join("127.0.0.1"),"connect over real loopback")
  check(await wait_for(func():return net.is_guest()),"welcome completes")
  check(await wait_for(func():return net._snow_replicas.size()==2),"guest receives real enemy actors")
  var actors:Array=net._snow_replicas.values()
  if actors.is_empty():quit(1);return
  var eye
  for a in actors:
   if not a.commander:eye=a
  if not is_instance_valid(eye):quit(1);return
  check(await wait_for(func():return exists("stomped") and eye._stomp_visual_on and eye.anim.assigned_animation=="hit"),"guest sees synchronized dizzy stars and source hit pose")
  check(eye.network_replica and eye.collision_layer==0 and eye.collision_mask==0 and not eye.accept_player_stomp(board.player(1).pet,0,0,Vector3.ZERO,-2.),"guest replica cannot produce or spoof a gameplay stomp")
  check(eye.life==eye.maximum_life and eye.stomp_count==0,"no guest/local damage or stun authority")
  mark("stompseen")
  check(await wait_for(func():return exists("recovered") and not eye._stomp_visual_on),"guest stars clear with authoritative recovery")
  mark("recoverseen")
  check(await wait_for(func():return exists("done")),"host and guest completed actual network test")
 print("SNOW STOMP LAN ",role," checks=",checks," failures=",failed)
 net.stop()
 quit(1 if failed else 0)
