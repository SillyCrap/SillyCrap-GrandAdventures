extends SceneTree
## Ordinary native Stiffles/Larry and Main's real hotplug handler.
var passed:=0
var failed:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
 print("HOTPLUG ", "PASS " if ok else "FAIL ",label)
 passed+=int(ok);failed+=int(not ok)
func frames(n:int):
 for i in n:await physics_frame
func joy(id:int,button:JoyButton,down:=true):
 var e:=InputEventJoypadButton.new()
 e.device=id;e.button_index=button;e.pressed=down;e.pressure=float(down)
 Input.parse_input_event(e);Input.flush_buffered_events()
func run():
 var game=load("res://tests/rosterall_actual_fixture_main.gd").new()
 root.add_child(game);current_scene=game
 var a=game.player(1);var b=game.player(2)
 a.device=10;b.device=11
 root.get_node("Game").bind_pad(1,10);root.get_node("Game").bind_pad(2,11)
 for seat in [a,b]:
  seat.view=load("res://scripts/player_view_panel.gd").new()
  seat.view.size=Vector2(640,360);game.add_child(seat.view)
 game.hint_label=Label.new();game.add_child(game.hint_label);game._initial_hint_left=3.
 game._hint()
 check(game.hint_label.text.contains("press A") and game.hint_label.text.contains("Hold Back"),"ordinary resident roster offers actual live join and leave")
 game.world_stream_decision={"stream":true,"mode":"offline"}
 game._hint()
 check(game.hint_label.text.contains("return to the title") and not game.hint_label.text.contains("press A"),"streamed roster hint reflects actual blocked joins")
 game.world_stream_decision={}
 a.pet.forced={};b.pet.forced={}
 await frames(30)
 check(a.pet.is_on_floor() and b.pet.is_on_floor(),"two actual Pet actors are supported")
 joy(10,JOY_BUTTON_X);await frames(26)
 check(a.pet.winding and a.pet.wind_t>.22 and Input.is_action_pressed("p1_action"),"actual X holds original goat charge")
 var epoch:int=a.pet.snow_ram_epoch
 game._title_device_changed(10,false)
 await frames(5)
 check(a.pad_disconnected and a.device==-1 and not Input.is_action_pressed("p1_action"),"native pad callback clears only seat one's input")
 check(not a.pet.winding and a.pet.charging<=0. and a.pet.butt<=0. and a.pet.snow_ram_epoch==epoch,"unplug is not a deliberate goat charge or headbutt")
 check(b.device==11 and b.pet.controlled,"other seat stays in control")
 var banner:Label=a.view.get_node_or_null("PadRecoveryNotice")
 check(is_instance_valid(banner) and banner.visible and banner.text.contains("P1") and banner.text.contains("reconnect"),"persistent seat-one HUD explains disconnected controller")
 check(b.view.get_node_or_null("PadRecoveryNotice")==null,"connected P2 has no disconnected prompt")
 joy(12,JOY_BUTTON_START);await frames(2)
 check(a.device==12 and not a.pad_disconnected,"new controller explicitly recovers reserved goat seat")
 check(not banner.visible,"recovery clears only affected seat prompt")
 joy(12,JOY_BUTTON_START,false)
 joy(11,JOY_BUTTON_X);await frames(3)
 check(b.pet.scooting and b.pet.scoot_t<.18,"actual X begins original Larry scoot")
 game._title_device_changed(11,false);await frames(5)
 check(b.pad_disconnected and not b.pet.scooting and b.pet.glide<=0.,"unplug ends a brief Larry scoot without flying")
 var b_banner:Label=b.view.get_node_or_null("PadRecoveryNotice")
 check(b_banner.visible and b_banner.text.contains("P2") and b_banner.text.contains("A or Start"),"secondary prompt describes exact reconnect action")
 joy(13,JOY_BUTTON_A);await frames(2)
 check(b.device==13 and not b.pad_disconnected,"new controller explicitly recovers reserved Larry seat")
 check(not b_banner.visible and not banner.visible,"recovered prompts remain hidden")
 game.queue_free();await process_frame
 print("HOTPLUG GESTURE QA ",passed,"/",passed+failed)
 quit(int(failed>0))
