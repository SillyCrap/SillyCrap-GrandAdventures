extends SceneTree
var good:=0
var bad:=0
var host
var game
func _initialize():run.call_deferred()
func check(ok:bool,what:String)->void:
 if ok:good+=1
 else:bad+=1
 print("MODAL ","PASS " if ok else "FAIL ",what)
func ticks(n:int):
 for i in n:
  await process_frame
  await physics_frame
func key(code:int,down:bool)->void:
 var e:=InputEventKey.new();e.physical_keycode=code;e.pressed=down;Input.parse_input_event(e)
func run():
 host=load("res://tests/ferry_modal_main_fixture.gd").new();root.add_child(host)
 game=root.get_node("Game")
 var a=host.add_test_seat(1);var b=host.add_test_seat(2)
 var stops:=PackedVector3Array([Vector3.ZERO,Vector3(35,0,0),Vector3(35,0,35),Vector3(0,0,35)])
 var land:=PackedVector3Array()
 for stop in stops:land.append(stop+Vector3(0,0,-6))
 var ferry=load("res://scripts/props/dolphin_ferry.gd").new().build_circuit(host,stops,land,{"arc_heights":[10.,10.,10.,10.],"berth_yaws":[0.,0.,0.,0.],"dwell":4.})
 host.add_child(ferry);ferry.set_physics_process(false)
 await ticks(4)
 game.restore_wallets({"1":{"gold":8,"honey":0},"2":{"gold":7,"honey":0}})
 ferry.at_stop=0;ferry.flying=-1.;ferry.cooldown=0.;ferry.position=ferry.dock_saddle(0);ferry.rotation=Vector3(0,ferry._dock_face(0),0)
 a.global_position=ferry.global_transform*Vector3(-.65,.38,0)
 key(KEY_SPACE,true); await ticks(1)
 ferry._wait_at_dock(.02)
 await ticks(4)
 var gate=host._ferry_fare_gate
 var panel=gate.offers[1].panel
 check(panel.visible and not panel.selection and panel.balance.text=="Your gold: 8","actual ferry opens centered default-decline card and wallet")
 check((panel.panel.position+panel.panel.size*panel.panel.scale*.5).distance_to(panel.size*.5)<1.1,"card centered inside its own split rectangle")
 check(host.ferry_input_blocked(1) and not host.ferry_input_blocked(2) and not a.frozen and not paused,"only boarding seat blocks; world & transport continue")
 check(gate.offers.has(1) and game.gold_for(1)==8,"Space held at opening cannot accept or debit")
 a.forced={"move":Vector3.ONE,"jump":true,"action":true,"signature":true,"interact":true}
 var read=a._read_input()
 check(read.move==Vector3.ZERO and not read.jump and not read.action and not read.signature and not read.interact and not a.forced.has("jump"),"all actual Pet local/forced actions swallowed")
 b.global_position=ferry.global_transform*Vector3(.65,.38,0);ferry._wait_at_dock(.02)
 await ticks(2)
 check(gate.offers.size()==2 and gate.offers[2].panel.get_parent()==host.player(2).view,"second seat gets independent card")
 key(KEY_SPACE,false);await ticks(3);key(KEY_A,true);await ticks(3)
 check(panel.selection and not gate.offers[2].panel.selection,"actual keyboard changes only P1 logical focus")
 key(KEY_A,false);await ticks(2);key(KEY_SPACE,true);await ticks(4)
 check(not gate.offers.has(1) and host.ferry_input_blocked(1) and game.gold_for(1)==8,"confirm closes only P1; held confirm still fenced, no early charge")
 key(KEY_SPACE,false);await ticks(6)
 check(not host.ferry_input_blocked(1) and host.ferry_input_blocked(2),"P1 guard eventually clears; P2 still waiting")
 key(KEY_COMMA,true);await ticks(3)
 check(not gate.offers.has(2) and host.ferry_input_blocked(2) and game.gold_for(2)==7,"P2 actual decline no debit, guard stays until release")
 key(KEY_COMMA,false);await ticks(6)
 b.global_position=ferry.dock_landing(0);ferry._wait_at_dock(.02)
 check(ferry.flying>=0. and ferry.riders.size()==1 and ferry.riders[0][0]==a and game.gold_for(1)==2 and game.gold_for(2)==7,"actual ferry boards accepted payer only and charges exact 6 once")
 print("MODAL SUMMARY ",good,"/",good+bad)
 quit(0 if bad==0 else 1)
