extends SceneTree
## Actual title and game input events with arbitrary controller IDs, mouse
## or keyboard-host entry, reconnect and independent second gamepad.
const FIRST:=3
const SECOND:=7
const RECONNECTED:=5
var failures:=0
func _initialize()->void:run.call_deferred()
func expect(ok:bool,label:String)->void:
 print("P1 PAD ","PASS " if ok else "FAIL ",label)
 if not ok:failures+=1
func tick(n:=1)->void:
 for i in n:await physics_frame
func key(code:Key,down:bool)->void:
 var e:=InputEventKey.new()
 e.keycode=code;e.physical_keycode=code;e.pressed=down
 root.push_input(e,true)
func title_pad(id:int,button:JoyButton)->void:
 for down in [true,false]:
  var e:=InputEventJoypadButton.new()
  e.device=id;e.button_index=button;e.pressed=down;e.pressure=float(down)
  root.push_input(e,true)
func button(id:int,index:JoyButton,down:bool)->void:
 var e:=InputEventJoypadButton.new()
 e.device=id;e.button_index=index;e.pressed=down;e.pressure=float(down)
 Input.parse_input_event(e)
 Input.flush_buffered_events()
func axis(id:int,index:JoyAxis,value:float)->void:
 var e:=InputEventJoypadMotion.new()
 e.device=id;e.axis=index;e.axis_value=value
 Input.parse_input_event(e)
 Input.flush_buffered_events()
func check_map(slot:int,id:int)->bool:
 var events:=InputMap.action_get_events("p%d_jump"%slot)
 return events.any(func(e):return e is InputEventJoypadButton and e.device==id)
func run()->void:
 var g=load("res://scenes/main.tscn").instantiate()
 g.force_mobile_budget=true
 root.add_child(g);current_scene=g
 while not is_instance_valid(g.pause) or not g.is_processing():await process_frame
 # Keyboard reveals menu first; a controller later takes its seat.
 key(KEY_DOWN,true);key(KEY_DOWN,false)
 key(KEY_DOWN,true);key(KEY_DOWN,false)
 expect(g._title_devices==[-1],"keyboard navigation can reserve the first seat")
 title_pad(FIRST,JOY_BUTTON_DPAD_UP)
 expect(g._title_devices==[FIRST],"first nonzero controller takes P1, not P2")
 g._title_front.play_button.pressed.emit()
 await process_frame
 title_pad(FIRST,JOY_BUTTON_A)
 for i in 1000:
  if g.is_playing():break
  await process_frame
 expect(g.is_playing() and g.players.size()==1 and g.player(1).device==FIRST,"real named game starts with one controller-owned P1")
 if not g.is_playing():quit(2);return
 await tick(20)
 expect(check_map(1,FIRST),"P1 jump bound to the correct nonzero controller")
 var p:CharacterBody3D=g.player(1).pet
 var before:=p.global_position
 axis(FIRST,JOY_AXIS_LEFT_Y,-.93)
 # A new adventure starts asleep in the stump house: the stick gets him out of bed, and then he walks.
 var up:=0
 while p.dozing and up<240:await tick(1);up+=1
 expect(not p.dozing and up<120,"the stick gets P1 out of bed (%.1f s)"%(up/60.0))
 before=p.global_position
 await tick(25)
 expect(Input.get_action_strength("p1_up")>.6 and p.global_position.distance_to(before)>.15,"first controller actually moves P1")
 axis(FIRST,JOY_AXIS_LEFT_Y,0.)
 button(FIRST,JOY_BUTTON_A,true)
 expect(Input.is_action_pressed("p1_jump"),"first controller maps jump")
 button(FIRST,JOY_BUTTON_A,false)
 button(FIRST,JOY_BUTTON_START,true)
 await tick(2)
 expect(g.pause.is_open() and g.pause.by_slot==1,"first controller opens P1 pause")
 button(FIRST,JOY_BUTTON_START,false)
 if g.pause.is_open():g.pause.close()
 await tick(2)
 button(SECOND,JOY_BUTTON_A,true)
 await tick(2)
 button(SECOND,JOY_BUTTON_A,false)
 expect(g.players.size()==2 and g.player(2).device==SECOND and check_map(2,SECOND),"second pad joins P2 without taking P1")
 axis(SECOND,JOY_AXIS_LEFT_X,.94)
 expect(Input.get_action_strength("p2_right")>.6 and Input.get_action_strength("p1_right")==0.,"second pad isolated from P1")
 axis(SECOND,JOY_AXIS_LEFT_X,0.)
 g._title_device_changed(FIRST,false)
 expect(g.player(1).device==-1 and not check_map(1,FIRST),"disconnect releases stale P1 binding")
 g._title_device_changed(RECONNECTED,true)
 expect(g.player(1).device==RECONNECTED and g.players.size()==2 and check_map(1,RECONNECTED),"new device ID reclaims original P1; no extra player")
 axis(RECONNECTED,JOY_AXIS_LEFT_X,-.92)
 expect(Input.get_action_strength("p1_left")>.6 and Input.get_action_strength("p2_left")==0.,"reconnected pad controls P1 only")
 axis(RECONNECTED,JOY_AXIS_LEFT_X,0.)
 g._title_device_changed(RECONNECTED,false)
 # Simulate a controller enumerated late with no connection callback.
 button(FIRST,JOY_BUTTON_X,true);await tick(2);button(FIRST,JOY_BUTTON_X,false)
 expect(g.player(1).device==FIRST and g.players.size()==2,"late first input restores P1 rather than adding P3")
 button(FIRST,JOY_BUTTON_X,true)
 expect(Input.is_action_pressed("p1_action"),"late-reclaimed device maps gameplay action")
 button(FIRST,JOY_BUTTON_X,false)
 g.queue_free();await process_frame
 print("P1 CONTROLLER FAILURES=",failures)
 quit(int(failures>0))
