extends "res://tests/snow_enemy_lan_wire_qa.gd"
func run():
 role=OS.get_environment("SNOW_LAN_ROLE");sync_dir=OS.get_environment("SNOW_LAN_SYNC")
 var game=root.get_node("Game");game.reset()
 make_board();await physics_frame
 var gold=load("res://scripts/rare_gold_director.gd").new().setup(board);board.add_child(gold)
 var key:="snow_east_approach"
 if role=="host":
  check(net.host(),"real ENet host binds");mark("server")
  check(await wait_for(func():return board.player(2)!=null),"guest authoritative seat")
  var p=board.player(2).pet
  board.player(1).pet.global_position=Vector3(94.,.025,-279.)
  check(await wait_for(func():return net.snow_remote_ready(2)),"fresh remote input")
  p.global_position=Vector3(100.,.025,-276.)
  var at:=Vector3(103.,.025,-276.)
  game.rare_gold.counters[key]={"time":0.,"roll":1,"offered":0}
  check(game.rare_gold.offer(key,at,at),"host offers one durable gold")
  check(await wait_for(func():return gold.visuals.has(key) and exists("visible")),"guest receives same nearby pickup, real host Area mounted")
  # Native physics overlap on authoritative remote seat, no RPC claim.
  p.global_position=at
  check(await wait_for(func():return game.gold_for(2)==1 and not game.rare_gold.pending.has(key)),"physical host remote seat overlap credits only seat 2")
  check(game.gold_for(1)==0 and not game.rare_gold.claim(key,1),"no second award, host seat unchanged")
  check(await wait_for(func():return exists("collected")),"guest wallet snapshot and disappearance agree")
  mark("done")
 else:
  check(await wait_for(func():return exists("server")),"server ready")
  check(net.join("127.0.0.1"),"guest joins")
  check(await wait_for(func():return net.is_guest()),"guest welcome")
  check(await wait_for(func():return gold.visuals.has(key)),"guest receives native nugget art")
  var n=gold.visuals[key]
  check(n.lump.mesh!=null and not n.monitoring and n.collision_layer==0 and n.get_meta("replica"),"guest replica is non-colliding, cannot locally award")
  mark("visible")
  check(await wait_for(func():return not gold.visuals.has(key) and game.gold_for(2)==1),"host one gold appears in correct wallet and visual disappears")
  mark("collected")
  check(await wait_for(func():return exists("done")),"host completed")
 print("RARE GOLD LAN ",role," ",checks-failed,"/",checks)
 net.stop();quit(1 if failed else 0)
