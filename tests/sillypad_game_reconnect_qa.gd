extends SceneTree
## Real title/playing Main and native InputMap; mock only controller enumeration
## and connection events. A DS4-mode device has no authenticated XInput index.
const FIRST:=3
const SECOND:=7
const THIRD:=11
const FOURTH:=13
const FIFTH:=17
const NEW_PRIMARY:=5
const NEW_DS4:=29
const NEW_KNOWN:=31
const NEW_FOURTH:=32
const KNOWN_MAP='{"schema":1,"platform":"windows","pads":[{"slot":2,"kind":"x360","xinput_index":3,"connected":true}]}'
var failures:=0
var count:=0
func _initialize()->void:run.call_deferred()
func expect(ok:bool,label:String)->void:
 count+=1
 print("PAD HOTPLUG ","PASS " if ok else "FAIL ",label)
 if not ok:failures+=1
func button(id:int,index:JoyButton,down:bool,title:=false)->void:
 var e:=InputEventJoypadButton.new();e.device=id;e.button_index=index;e.pressed=down;e.pressure=float(down)
 if title:root.push_input(e,true)
 else:Input.parse_input_event(e);Input.flush_buffered_events()
func tap(id:int,index:JoyButton,title:=false)->void:
 button(id,index,true,title);button(id,index,false,title)
func axis(id:int,index:JoyAxis,value:float)->void:
 var e:=InputEventJoypadMotion.new();e.device=id;e.axis=index;e.axis_value=value
 Input.parse_input_event(e);Input.flush_buffered_events()
func key(code:Key,down:bool)->void:
 var e:=InputEventKey.new();e.keycode=code;e.physical_keycode=code;e.pressed=down
 Input.parse_input_event(e);Input.flush_buffered_events()
func check_map(slot:int,id:int)->bool:
 return InputMap.action_get_events("p%d_jump"%slot).any(func(e):return e is InputEventJoypadButton and e.device==id)
func ready_map(slot:int,expected:int)->bool:
 var events=InputMap.action_get_events("p%d_jump"%slot).filter(func(e):return e is InputEventJoypadButton)
 return events.size()==int(expected>=0) and (expected<0 or events[0].device==expected)
func same_player(g,old,pet,view,at:Vector3,injury:Dictionary)->bool:
 return g.player(old.slot)==old and old.pet==pet and old.view==view and old.pet.global_position.is_equal_approx(at) and old.pet._injury_sources==injury
func run()->void:
 var g=load("res://scenes/main.tscn").instantiate();g.force_mobile_budget=true
 root.add_child(g);current_scene=g
 while not is_instance_valid(g.pause) or not g.is_processing():await process_frame
 tap(FIRST,JOY_BUTTON_DPAD_UP,true)
 expect(g._title_devices==[FIRST],"ordinary first physical controller owns P1 at title")
 g._title_front.play_button.pressed.emit();await process_frame;tap(FIRST,JOY_BUTTON_A,true)
 for i in 6000:
  if g.is_playing():break
  await process_frame
 expect(g.is_playing() and g.players.size()==1 and g.player(1).device==FIRST,"actual named game starts with one physical controller")
 if not g.is_playing():quit(2);return
 tap(SECOND,JOY_BUTTON_A)
 expect(g.players.size()==2 and g.player(2).device==SECOND and ready_map(2,SECOND),"ordinary second physical controller joins P2")
 var primary=g.player(1);var first_pet=primary.pet;var first_view=primary.view
 axis(FIRST,JOY_AXIS_LEFT_X,.91);axis(SECOND,JOY_AXIS_LEFT_X,.93);key(KEY_W,true)
 expect(Input.is_action_pressed("p1_right") and Input.is_action_pressed("p1_up") and Input.is_action_pressed("p2_right"),"native joy and actual keyboard actions are held independently before unplug")
 var first_at:Vector3=first_pet.global_position;var first_injury:Dictionary=first_pet._injury_sources.duplicate()
 g._title_device_changed(FIRST,false)
 expect(primary.pad_disconnected and primary.device==-1 and ready_map(1,-1) and not Input.is_action_pressed("p1_right"),"P1 disconnect releases its stale native joy bindings and held stick")
 expect(Input.is_action_pressed("p1_up") and Input.is_action_pressed("p2_right"),"P1 unplug preserves actual same-seat held keyboard and the connected P2 stick")
 expect(same_player(g,primary,first_pet,first_view,first_at,first_injury),"P1 unplug preserves actual pet, view, position and injury state")
 g._title_device_changed(NEW_PRIMARY,true)
 expect(primary.device==NEW_PRIMARY and not primary.pad_disconnected and ready_map(1,NEW_PRIMARY) and g.players.size()==2,"existing lone-host reconnect behavior preserved for re-enumerated P1")
 expect(Input.is_action_pressed("p1_up") and Input.is_action_pressed("p2_right"),"P1 rebind still leaves held keyboard and connected P2 active")
 key(KEY_W,false);axis(SECOND,JOY_AXIS_LEFT_X,0.)
 expect(not Input.is_action_pressed("p1_up") and not Input.is_action_pressed("p2_right"),"actual keyboard key-up and connected stick neutral release normally")
 # A genuine Main remote seat has reserved transport ID; disconnect notifications
 # for native pads must never change its ownership or permit local theft.
 var remote=g.join(5,305)
 expect(remote!=null and remote.remote and remote.device==305,"real Main creates reserved remote P5")
 g._title_device_changed(305,false)
 tap(THIRD,JOY_BUTTON_A)
 expect(g.player(3)!=null and g.player(3).device==THIRD and g.player(5)==remote and remote.device==305 and not remote.pad_disconnected,"unmapped local join fills vacant P3; remote P5 not stolen/marked disconnected")
 g.leave(remote)
 expect(g.player(5)==null,"ordinary network teardown frees only remote seat")
 tap(FOURTH,JOY_BUTTON_A);tap(FIFTH,JOY_BUTTON_A)
 expect(g.players.size()==5 and g.player(4).device==FOURTH and g.player(5).device==FIFTH and ready_map(5,FIFTH),"full five real local game seats and independent native device bindings")
 if g.players.size()!=5:quit(3);return
 var p3=g.player(3);var pet3=p3.pet;var view3=p3.view
 axis(THIRD,JOY_AXIS_LEFT_X,.92);expect(Input.is_action_pressed("p3_right"),"P3 native action held before disconnect")
 var at3:Vector3=pet3.global_position;var injury3:Dictionary=pet3._injury_sources.duplicate()
 g._title_device_changed(THIRD,false)
 expect(p3.pad_disconnected and ready_map(3,-1) and not Input.is_action_pressed("p3_right") and same_player(g,p3,pet3,view3,at3,injury3),"secondary disconnect clears stale input and preserves exact P3 player/pet/view/position/injury")
 g._title_device_changed(THIRD,true) # native engine can recycle same integer ID for a different physical/virtual pad
 expect(p3.device==-1 and p3.pad_disconnected,"unknown native ID reuse never silently inherits P3")
 tap(THIRD,JOY_BUTTON_X)
 expect(p3.device==-1 and g.players.size()==5,"arbitrary button cannot reclaim a disconnected secondary")
 tap(THIRD,JOY_BUTTON_A)
 expect(p3.device==THIRD and not p3.pad_disconnected and ready_map(3,THIRD) and g.players.size()==5,"explicit A reclaims unique secondary correctly even when native ID is reused")
 var p5=g.player(5);var pet5=p5.pet;var view5=p5.view;var at5:Vector3=pet5.global_position;var injury5:Dictionary=pet5._injury_sources.duplicate()
 # Unknown DirectInput/DS4-like gamepad representation: no XInput index in the protocol.
 g.sillypad_seats.test_infos[NEW_DS4]={}
 g._title_device_changed(FIFTH,false);g._title_device_changed(NEW_DS4,true)
 expect(g._bridge_slot(NEW_DS4)==0 and p5.device==-1 and p5.pad_disconnected,"unknown DS4-mode pad enumerates without impersonating numbered PADMAP seat")
 tap(NEW_DS4,JOY_BUTTON_START)
 expect(p5.device==NEW_DS4 and ready_map(5,NEW_DS4) and same_player(g,p5,pet5,view5,at5,injury5) and g.players.size()==5,"explicit Start migrates unknown DS4 to its unique waiting P5 without duplicate/respawn")
 axis(NEW_DS4,JOY_AXIS_LEFT_X,.95)
 expect(Input.is_action_pressed("p5_right") and not Input.is_action_pressed("p3_right"),"migrated DS4 input maps only to preserved P5")
 axis(NEW_DS4,JOY_AXIS_LEFT_X,0.)
 var p2=g.player(2);var p4=g.player(4);key(KEY_LEFT,true);axis(SECOND,JOY_AXIS_LEFT_X,.9)
 g._title_device_changed(SECOND,false);g._title_device_changed(FOURTH,false)
 expect(p2.pad_disconnected and p4.pad_disconnected and p2.device==-1 and p4.device==-1 and ready_map(2,-1) and ready_map(4,-1),"two disconnected secondary owners remain reserved, no stale pad mapping")
 expect(Input.is_action_pressed("p2_left") and not Input.is_action_pressed("p2_right"),"secondary held physical keyboard preserved, disconnected stick released")
 g._title_device_changed(NEW_FOURTH,true);tap(NEW_FOURTH,JOY_BUTTON_A)
 expect(p2.device==-1 and p4.device==-1 and g.players.size()==5 and "Several controllers" in g.banner.text,"ambiguous unknown A does not guess among waiting seats; ordinary guidance shown")
 g.sillypad_seats.test_infos[NEW_KNOWN]={"xinput_index":3}
 expect(g.sillypad_seats.accept_response(KNOWN_MAP) and g._bridge_slot(NEW_KNOWN)==2,"fresh authenticated XInput PADMAP identity is preserved")
 tap(NEW_KNOWN,JOY_BUTTON_X)
 expect(p2.device==NEW_KNOWN and not p2.pad_disconnected and p4.pad_disconnected and ready_map(2,NEW_KNOWN) and Input.is_action_pressed("p2_left"),"known identity resolves exact waiting P2; keyboard still held; other waiting seat untouched")
 key(KEY_LEFT,false)
 expect(not Input.is_action_pressed("p2_left"),"secondary physical key-up clears restored action")
 tap(NEW_FOURTH,JOY_BUTTON_A)
 expect(p4.device==NEW_FOURTH and ready_map(4,NEW_FOURTH) and not p4.pad_disconnected and g.players.size()==5,"once unambiguous, unknown A reconnects only remaining P4")
 var ownership=g.players.map(func(pl):return pl.device)
 tap(40,JOY_BUTTON_A)
 expect(g.players.map(func(pl):return pl.device)==ownership and g.players.size()==5,"additional unknown pad at full roster cannot steal any connected seat")
 expect(g._disconnected_local_seats().is_empty(),"all five preserved local characters now have independent controllers")
 print("PAD GAME RECONNECT ",count-failures,"/",count)
 g.queue_free();await process_frame;quit(int(failures>0))
