extends Node
## Native Main admission and actual SillyPad identification, no world boot.
class Scope extends "res://scripts/main.gd":
 func _ready()->void:
  state=State.PLAYING
  starting=false
  banner=Label.new();add_child(banner)
  sillypad_seats=load("res://scripts/sillypad_seat_map.gd").new();add_child(sillypad_seats)
  sillypad_seats.set_process(false)
 func _process(_dt:float)->void:pass
 func _exit_tree()->void:pass
 func add_test_seat(slot:int,device:int):
  var p:=Player.new();p.slot=slot;p.device=device
  players.append(p)
  get_tree().root.get_node("Game").bind_pad(slot,device)
  return p
var passed:=0
var failed:=0
func _ready():run.call_deferred()
func check(ok:bool,label:String):
 print("BRIDGE LATE ID ", "PASS " if ok else "FAIL ",label)
 passed+=int(ok);failed+=int(not ok)
func mapped(slot:int,id:int)->bool:
 return InputMap.action_get_events("p%d_jump"%slot).any(func(e):return e is InputEventJoypadButton and e.device==id)
func mapped_count(id:int)->int:
 var count:=0
 for i in range(1,6):
  if mapped(i,id):count+=1
 return count
func press(id:int):
 var e:=InputEventJoypadButton.new();e.device=id;e.button_index=JOY_BUTTON_A;e.pressed=true;e.pressure=1.
 get_tree().root.push_input(e,true)
 e=InputEventJoypadButton.new();e.device=id;e.button_index=JOY_BUTTON_A;e.pressed=false;e.pressure=0.
 get_tree().root.push_input(e,true)
func identity(game,slot:int)->void:
 game.sillypad_seats.test_infos={17:{"xinput_index":0}}
 var payload=JSON.stringify({"schema":1,"platform":"windows","pads":[{"slot":slot,"kind":"x360","xinput_index":0,"connected":true}]})
 check(game.sillypad_seats.accept_response(payload) and game._bridge_slot(17)==slot,"real protocol resolves the delayed numbered seat %d"%slot)
func run():
 var game:=Scope.new();get_tree().root.add_child(game)
 var p1=game.add_test_seat(1,17);var p2=game.add_test_seat(2,18)
 await get_tree().process_frame
 check(mapped(1,17) and mapped(2,18) and mapped_count(17)==1,"native fallback device belongs only to P1")
 game.world_stream_decision={"stream":true,"mode":"offline","seats":[1,2]}
 identity(game,3);press(17)
 check(game.player(3)==null and game.players.size()==2,"unavailable streamed seat is not admitted")
 check(p1.device==17 and mapped(1,17) and mapped_count(17)==1 and not p1.pad_disconnected,"failed late transfer retains valid fallback ownership and input")
 check(p2.device==18 and mapped(2,18) and game.last_flash.contains("return to the title"),"independent seat and actionable denial preserved")
 # Restore solely if the baseline incorrectly detached it, so subsequent
 # normal existing-target transfer is tested independently on both versions.
 if p1.device!=17:
  p1.device=17;get_tree().root.get_node("Game").bind_pad(1,17)
 identity(game,2)
 p2.remote=true;press(17)
 check(p1.device==17 and mapped_count(17)==1 and p2.device==18,"remote occupied destination cannot unbind an unrelated fallback")
 p2.remote=false;press(17)
 check(p1.device==-1 and p2.device==17 and not p1.pad_disconnected,"available enrolled identity transfers to the original numbered seat")
 check(not mapped(1,17) and mapped(2,17) and mapped_count(17)==1 and not mapped(2,18),"old bindings disappear and device has exactly one owner")
 press(17)
 check(mapped_count(17)==1 and p2.device==17 and game.players.size()==2,"repeat native input cannot duplicate assignment or spawn an additional seat")
 # Reset only fixture input ownership; the ordinary nonstreamed path
 # must continue through the original transfer, not a special workaround.
 game.world_stream_decision={}
 p1.device=17;p2.device=18
 get_tree().root.get_node("Game").bind_pad(1,17)
 get_tree().root.get_node("Game").bind_pad(2,18)
 press(17)
 check(p1.device==-1 and p2.device==17 and mapped_count(17)==1 and not mapped(2,18),"ordinary resident transfer still has exactly one binding")
 for i in range(1,6):get_tree().root.get_node("Game").bind_pad(i,-1)
 game.queue_free();await get_tree().process_frame
 print("BRIDGE LATE ID QA ",passed,"/",passed+failed)
 get_tree().quit(int(failed>0))
