extends "res://tests/snow_enemy_lan_wire_qa.gd"
func run():
 role=OS.get_environment("SNOW_LAN_ROLE");sync_dir=OS.get_environment("SNOW_LAN_SYNC")
 root.get_node("Game").reset()
 make_board();await physics_frame
 if role=="host":
  check(net.host(),"real ENet host binds");mark("server")
  check(await wait_for(func():return board.player(2)!=null),"guest joins authoritative seat")
  var p=board.player(2).pet
  board.player(1).pet.global_position=Vector3(94.,.025,-279.)
  check(await wait_for(func():return net.snow_remote_ready(2)),"fresh guest inputs")
  var pack=create_pack();var eye=pack[0];var cmd=pack[1]
  for a in pack:a.set_physics_process(false)
  eye.emerge_left=0.;eye.mesh_root.position.y=0.;eye.collision_layer=1;eye._play("idle")
  cmd.global_position=Vector3(94.,.025,-279.);cmd.collision_layer=0
  eye.global_position=Vector3(102.5,.025,-276.)
  eye.offer_power("gloves",Vector3(104.5,.025,-276.))
  mark("spawned")
  check(await wait_for(func():return net.snow_actor_ready(2,eye) and exists("berryseen")),"guest ACKs original berry + gear/icon")
  eye.set_physics_process(true)
  eye.ready_at=eye.clock+100.
  director.set_physics_process(true)
  check(await wait_for(func():return eye.buff_kind=="gloves"),"host real actor movement collects contested berry")
  check(await wait_for(func():return exists("gearseen")),"guest sees same acquired floating gloves")
  eye.set_physics_process(false)
  eye._clear_buff()
  eye.offer_power("gloves",p.global_position)
  check(await wait_for(func():return p.power=="gloves"),"host contact grants authoritative remote Pet exact item")
  check(await wait_for(func():return exists("playergear")),"remote puppet sees same player's equipped gloves")
  check(eye.contest_kind=="" and eye.buff_kind=="" and p.power=="gloves","only one owner, no repeated collect")
  eye.offer_power("honey",Vector3(105.,.025,-276.))
  director._retreat_attempt(EAST)
  check(await wait_for(func():return exists("cleanup")),"guest observes removal or retreat without item")
  mark("done")
 else:
  check(await wait_for(func():return exists("server")),"server ready")
  check(net.join("127.0.0.1"),"real guest joins")
  check(await wait_for(func():return net.is_guest()),"guest welcome")
  check(await wait_for(func():return net._snow_replicas.size()==2),"two visual actors")
  var eye
  for a in net._snow_replicas.values():
   if not a.commander:eye=a
  check(await wait_for(func():return is_instance_valid(eye.contest_visual) and eye.contest_kind=="gloves"),"same real berry and icon visual")
  check(eye.network_replica and eye.collision_layer==0,"visual-only no local claim or collision")
  mark("berryseen")
  check(await wait_for(func():return eye.buff_kind=="gloves" and is_instance_valid(eye.buff_visual) and eye.buff_visual.get_child_count()==2 and not is_instance_valid(eye.contest_visual)),"one power owner actor with two actual gloves")
  mark("gearseen")
  check(await wait_for(func():return board.player(1).pet.power=="gloves"),"actual host Pet power replicated to guest")
  mark("playergear")
  check(await wait_for(func():return not is_instance_valid(eye) or (eye.burrow_left>0. and eye.contest_kind=="")),"retreat drops contested visual")
  mark("cleanup")
  check(await wait_for(func():return exists("done")),"host completed")
 print("SNOW POWER LAN ",role," ",checks-failed,"/",checks)
 net.stop();quit(1 if failed else 0)
