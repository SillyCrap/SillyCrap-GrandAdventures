extends Node
## Native InputEvents through the real Main and PauseMenu input routes,
## scoped roster and visible menu shell (no world construction/saves).
class Scope extends "res://scripts/main.gd":
 func _ready()->void:state=State.PLAYING
 func _process(_dt:float)->void:pass
 func _exit_tree()->void:pass
 func add_seat(slot:int,device:int,remote:=false):
  var p:=Player.new();p.slot=slot;p.device=device;p.remote=remote
  p.note=Label.new();add_child(p.note)
  players.append(p);Game.bind_pad(slot,device)
  return p
var checks:=0
var bad:=0
var g:Scope
var menu:PauseMenu
func _ready()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
 checks+=1
 print("PAUSED HOTPLUG ","PASS " if ok else "FAIL ",label)
 bad+=int(not ok)
func event(id:int,button:JoyButton,down:=true)->void:
 var e:=InputEventJoypadButton.new()
 e.device=id;e.button_index=button;e.pressed=down;e.pressure=float(down)
 get_tree().root.push_input(e,true)
func axis(id:int,value:float)->void:
 var e:=InputEventJoypadMotion.new();e.device=id;e.axis=JOY_AXIS_LEFT_X;e.axis_value=value
 Input.parse_input_event(e);Input.flush_buffered_events()
func mapped(slot:int,id:int)->bool:
 return InputMap.action_get_events("p%d_jump"%slot).any(func(e):return e is InputEventJoypadButton and e.device==id)
func run()->void:
 g=Scope.new();g.name="Main";get_tree().root.add_child(g)
 g.banner=Label.new();g.add_child(g.banner)
 for i in range(1,6):g.add_seat(i,10+i)
 menu=PauseMenu.new();menu.main=g;menu.process_mode=Node.PROCESS_MODE_ALWAYS
 menu.by_slot=1;menu.visible=true;menu.page="main"
 var pane:=VBoxContainer.new();pane.name="MainPane"
 var list:=VBoxContainer.new();list.name="List";pane.add_child(list)
 var b:=Button.new();b.text="Owner button";list.add_child(b)
 menu.add_child(pane);menu.pages["main"]=pane;menu.remembered_focus=b
 g.add_child(menu);menu.set_process(false);menu.set_process_unhandled_input(false);g.pause=menu
 await get_tree().process_frame
 var p3=g.player(3)
 p3.hold=.2;p3.note.text="Leaving..."
 # Native disconnect must not turn the released Back into a new pause/leave.
 axis(13,.9);g._title_device_changed(13,false)
 check(p3.device==-1 and p3.pad_disconnected and not Input.is_action_pressed("p3_right"),"unplug releases only P3 joy mapping")
 check(is_zero_approx(p3.hold) and p3.note.text.is_empty(),"unplug clears incomplete leave gesture")
 event(29,JOY_BUTTON_X)
 check(p3.pad_disconnected and p3.device==-1,"arbitrary action cannot claim disconnected secondary from menu")
 event(29,JOY_BUTTON_A)
 check(p3.device==29 and mapped(3,29) and not p3.pad_disconnected and g.players.size()==5 and menu.is_open(),"full five-seat roster reclaims P3 through another open menu")
 check(g.player(1).device==11 and g.player(2).device==12 and g.player(4).device==14 and g.player(5).device==15,"all other controllers remain independent")
 # A real known numbered bridge identity must still be allowed while
 # another menu is open, even if several seats await reconnect.
 g._title_device_changed(12,false);g._title_device_changed(14,false)
 event(30,JOY_BUTTON_A)
 check(g.player(2).pad_disconnected and g.player(4).pad_disconnected and "Several controllers" in g.last_flash,"ambiguous unknown pad refused with guidance even at capacity")
 g.sillypad_seats=load("res://scripts/sillypad_seat_map.gd").new()
 g.sillypad_seats.test_infos[31]={"xinput_index":3}
 g.sillypad_seats.accept_response('{"schema":1,"platform":"windows","pads":[{"slot":2,"kind":"x360","xinput_index":3,"connected":true}]}')
 event(31,JOY_BUTTON_X)
 check(g.player(2).device==31 and g.player(4).pad_disconnected and mapped(2,31),"known bridge identity recovers exact waiting seat during menu")
 event(32,JOY_BUTTON_START)
 check(g.player(4).device==32 and mapped(4,32) and g.players.size()==5,"unique remaining seat reclaims via Start without opening another player's menu")
 var devices:=g.players.map(func(p):return p.device)
 event(40,JOY_BUTTON_A)
 check(g.players.map(func(p):return p.device)==devices,"unknown pad never steals connected seat at capacity")
 var clicks:=[0]
 b.pressed.connect(func():clicks[0]+=1)
 event(11,JOY_BUTTON_A);event(11,JOY_BUTTON_A,false)
 check(clicks[0]==1 and menu.is_open(),"connected menu owner still accepts exactly once")
 # The owner menu's own stick latch must forget the disconnected pad.
 menu.by_slot=1;menu.split_stick=Vector2i(1,-1)
 g._title_device_changed(11,false)
 check(menu.split_stick==Vector2i.ZERO,"disconnected menu stick latch cleared")
 event(33,JOY_BUTTON_X)
 check(g.player(1).device==33 and mapped(1,33) and menu.is_open(),"primary controller can reclaim with deliberate input")
 # Solo true global pause stops Main's _input; the ALWAYS PauseMenu still
 # must route the unowned reconnect press before GUI handles it.
 for i in range(2,6):g.players.erase(g.player(i))
 g._title_device_changed(33,false)
 get_tree().paused=true
 event(34,JOY_BUTTON_A)
 check(g.player(1).device==34 and mapped(1,34) and menu.is_open() and get_tree().paused,"solo paused Main recovers controller without closing the menu")
 get_tree().paused=false
 menu.visible=false
 g.sillypad_seats.free()
 g.queue_free()
 await get_tree().process_frame
 print("PAUSED CONTROLLER RECOVERY ",checks-bad,"/",checks)
 get_tree().quit(int(bad>0))
