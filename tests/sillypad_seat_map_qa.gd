extends SceneTree
## Native game inputs + protocol fixture: logical seats use XInput indexes,
## arbitrary Godot device numbers are not seat numbers.
const PADMAP='{"schema":1,"platform":"windows","pads":[{"slot":1,"kind":"x360","xinput_index":2,"connected":true},{"slot":2,"kind":"x360","xinput_index":0,"connected":false},{"slot":4,"kind":"x360","xinput_index":1,"connected":true}]}'
const P1:=7
const IDLE:=4
const P4:=3
const PHYSICAL:=9
var errors:=0
func _initialize()->void:run.call_deferred()
func expect(ok:bool,what:String)->void:
 print("SILLYPAD ", "PASS " if ok else "FAIL ",what)
 if not ok:errors+=1
func pad(id:int,button:JoyButton)->void:
 for down in [true,false]:
  var e:=InputEventJoypadButton.new()
  e.device=id;e.button_index=button;e.pressed=down;e.pressure=float(down)
  root.push_input(e,true)
func run()->void:
 var code=load("res://scripts/sillypad_seat_map.gd")
 var map:Node=code.new()
 map.test_infos={P1:{"xinput_index":2},IDLE:{"xinput_index":0},P4:{"xinput_index":1},PHYSICAL:{"xinput_index":3}}
 map.test_force_poll=true
 var server:=TCPServer.new()
 if server.listen(0,"127.0.0.1")!=OK:quit(2);return
 map.endpoint_port=server.get_local_port()
 root.add_child(map)
 var peer:StreamPeerTCP
 var received:=""
 for i in 300:
  await process_frame
  if peer==null and server.is_connection_available():peer=server.take_connection()
  if peer!=null:
   peer.poll()
   if peer.get_available_bytes()>0:
    received+=peer.get_utf8_string(peer.get_available_bytes())
   if received.contains("\n"):
    peer.put_data((PADMAP+"\n").to_utf8_buffer())
    break
 expect(received=="PADMAP\n","actual local TCP request is read-only PADMAP")
 for i in 90:
  await process_frame
  if map.supported:break
 expect(map.slot_for_device(P1)==1 and map.slot_for_device(P4)==4 and map.slot_for_device(IDLE)==-1 and map.slot_for_device(PHYSICAL)==0,"map matches xinput index, including dormant target and physical controller")
 expect(not map.accept_response("?"),"old bridge stays compatible")
 expect(map.slot_for_device(P1)==0,"old bridge has ordinary controller fallback")
 expect(not map.accept_response('{"schema":1,"platform":"windows","pads":[{"slot":1,"kind":"x360","xinput_index":2,"connected":true},{"slot":4,"kind":"x360","xinput_index":2,"connected":true}]}'),"ambiguous xinput index rejected")
 map.queue_free();server.stop()
 if peer:peer.disconnect_from_host()
 var g=load("res://scenes/main.tscn").instantiate()
 g.force_mobile_budget=true
 root.add_child(g);current_scene=g
 while not is_instance_valid(g.pause) or not g.is_processing():await process_frame
 map=g.sillypad_seats
 map.test_infos={P1:{"xinput_index":2},IDLE:{"xinput_index":0},P4:{"xinput_index":1},PHYSICAL:{"xinput_index":3}}
 expect(map.accept_response(PADMAP),"live Main accepts fresh identity snapshot")
 pad(IDLE,JOY_BUTTON_A)
 expect(g._title_devices.is_empty(),"unowned bridge dummy is not a player")
 pad(P4,JOY_BUTTON_A)
 expect(g._title_devices==[-1,-2,-2,P4],"explicit P4 joins its numbered seat even if used first")
 pad(PHYSICAL,JOY_BUTTON_A)
 expect(g._title_devices==[-1,PHYSICAL,-2,P4],"unmapped physical controller fills first free secondary seat")
 pad(P1,JOY_BUTTON_DPAD_DOWN)
 expect(g._title_devices==[P1,PHYSICAL,-2,P4],"explicit virtual P1 takes host seat independent of arrival order")
 g._title_front.play_button.pressed.emit()
 await process_frame
 pad(P1,JOY_BUTTON_A)
 for i in 1000:
  if g.is_playing():break
  await process_frame
 expect(g.is_playing() and g.players.size()==3 and g.player(1).device==P1 and g.player(2).device==PHYSICAL and g.player(3)==null and g.player(4).device==P4,"real New Game preserves exact numbered seats and vacant P3")
 if not g.is_playing():quit(3);return
 map.accept_response(PADMAP)
 # Existing map: P1 and P4 act independently.
 var e:=InputEventJoypadMotion.new()
 e.device=P1;e.axis=JOY_AXIS_LEFT_X;e.axis_value=.93
 Input.parse_input_event(e);Input.flush_buffered_events()
 expect(Input.get_action_strength("p1_right")>.6 and Input.get_action_strength("p4_right")==0.,"P1 joystick controls P1 only")
 e.device=P4;e.axis_value=-.92
 Input.parse_input_event(e);Input.flush_buffered_events()
 expect(Input.get_action_strength("p4_left")>.6 and Input.get_action_strength("p1_left")==0.,"P4 joystick controls P4 only")
 # Cast must route virtual slot 1 even though Godot device 7 would
 # previously route to nonexistent bridge player 8.
 g.cast.test_sink=[]
 expect(g.cast.start(g.player(1)) and g.cast.cast.get(1)==1 and g.cast.test_sink[0][5]==1,"player-only Cast uses explicit bridge slot not Godot device+1")
 g.cast.stop(g.player(1),true)
 expect(not g.cast.start(g.player(2)),"no active phone for physical P2; keep their screen visible")
 g._title_device_changed(P1,false)
 map.test_infos.erase(P1)
 map.test_infos[12]={"xinput_index":2}
 map.accept_response(PADMAP)
 pad(12,JOY_BUTTON_X)
 expect(g.player(1).device==12 and g.players.size()==3,"new Godot ID with same XInput identity reclaims exact P1")
 g.queue_free();await process_frame
 print("SILLYPAD SEAT FAILURES=",errors)
 quit(int(errors>0))
