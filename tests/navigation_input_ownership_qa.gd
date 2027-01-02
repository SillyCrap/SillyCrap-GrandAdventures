extends SceneTree
## Actual project action mappings, production Pet reader and TouchControls;
## synthetic hardware events follow the live map; no authored world build.
class Host extends Node:
	var guest:=false
	var net
	var force_touch:=true
	var menu_open:=false
	var row:Dictionary={}
	func player(slot):return row if slot==1 else null
	func is_playing():return true
	func menu_for(slot):return self if slot==1 and menu_open else null
	func open_menu(_slot):menu_open=true
var passed:=0
var failed:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
	passed+=int(ok);failed+=int(not ok);print("NAV INPUT ","PASS " if ok else "FAIL ",label)
func key(code:Key,on:bool):
	var e:=InputEventKey.new();e.physical_keycode=code;e.keycode=code;e.pressed=on
	Input.parse_input_event(e);Input.flush_buffered_events()
func axis(device:int,index:JoyAxis,value:float):
	var e:=InputEventJoypadMotion.new();e.device=device;e.axis=index;e.axis_value=value
	Input.parse_input_event(e);Input.flush_buffered_events()
func touch(t,i:int,at:Vector2,on:bool):
	var e:=InputEventScreenTouch.new();e.index=i;e.position=at;e.pressed=on
	t._input(e)
func drag(t,i:int,at:Vector2,delta:Vector2):
	var e:=InputEventScreenDrag.new();e.index=i;e.position=at;e.relative=delta
	t._input(e)
func run():
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(1280,720)
	var game=root.get_node("Game");game.bind_pad(1,-1);game.bind_pad(2,-1)
	var pet_script:Script=load("res://scripts/pet.gd")
	var p1=pet_script.new();p1.setup("stiffles","p1_");p1.controlled=true;p1.dozing=false
	var p2=pet_script.new();p2.setup("larry","p2_");p2.controlled=true;p2.dozing=false
	key(KEY_E,true)
	check(Input.is_action_pressed("p1_look_right") and not p1._read_input().action_held,"E turns camera without winding headbutt/scoot")
	key(KEY_E,false)
	key(KEY_F,true)
	check(p1._read_input().action_held and not Input.is_action_pressed("p1_look_right"),"F retains ordinary action without camera turn")
	key(KEY_F,false)
	var host:=Host.new();root.add_child(host)
	var v:=Control.new();host.add_child(v);v.size=Vector2(1280,720)
	var camera=load("res://scripts/pet_camera.gd").new()
	host.row={"pet":p1,"slot":1,"view":v,"cam":camera}
	var t=load("res://scripts/touch_controls.gd").new().setup(host);host.add_child(t)
	await process_frame
	t._process(.016)
	check(t.shown and t.active,"touch overlay active")
	key(KEY_D,true);t._process(.016)
	check(absf(p1._read_input().move.x-p1.WALK)<.01 and not p1._read_input().sprint,"neutral touch stick does not erase or accelerate keyboard D")
	key(KEY_D,false)
	key(KEY_RIGHT,true)
	check(absf(p2._read_input().move.length()-p2.WALK)<.01 and not p2._read_input().sprint,"P2 independently walks while P1 has touch enabled")
	key(KEY_SEMICOLON,true)
	check(absf(p2._read_input().move.length()-1.)<.01 and p2._read_input().sprint,"P2 retains explicit sprint modifier")
	key(KEY_SEMICOLON,false);key(KEY_RIGHT,false)
	game.bind_pad(2,7)
	axis(7,JOY_AXIS_LEFT_X,1.)
	check(absf(p2._read_input().move.length()-p2.WALK)<.01 and not p2._read_input().sprint,"second pad walks independently")
	axis(7,JOY_AXIS_TRIGGER_RIGHT,1.)
	check(absf(p2._read_input().move.length()-1.)<.01 and p2._read_input().sprint,"second pad RT still sprints")
	axis(7,JOY_AXIS_LEFT_X,0.);axis(7,JOY_AXIS_TRIGGER_RIGHT,0.)
	game.bind_pad(2,-1)
	var origin:=Vector2(160,530)
	touch(t,1,origin,true)
	drag(t,1,origin+Vector2(130,0),Vector2(130,0))
	t._process(.016)
	check(p1._read_input().move.x>.95 and p1._read_input().sprint,"P1 full touch throw runs")
	touch(t,2,t.buttons.action[0],true)
	var look:=Vector2(900,180)
	touch(t,3,look,true);drag(t,3,look+Vector2(90,0),Vector2(90,0))
	check(p1._read_input().action_held and camera.touch_look_held and camera.pending_drag.length()>0.,"actual touch action and look held")
	t.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	t._process(.016)
	check(not p1._read_input().action_held and p1._read_input().move.length()<.01 and t.stick_id<0 and t.held.is_empty() and not camera.touch_look_held and camera.pending_drag==Vector2.ZERO,"focus loss releases every owned touch action, stick, camera and drag")
	# Release physical events that belonged to the previous view; open pause
	# with new active fingers, and intentionally withhold their lift events.
	touch(t,1,origin,false);touch(t,2,t.buttons.action[0],false);touch(t,3,look,false);t._process(.016)
	touch(t,4,origin,true);drag(t,4,origin+Vector2(130,0),Vector2(130,0))
	touch(t,5,t.buttons.jump[0],true);t._process(.016)
	touch(t,6,t.buttons.pause[0],true);t._process(.016)
	check(host.menu_open and not t.shown and not Input.is_action_pressed("p1_jump") and not Input.is_action_pressed("p1_right") and t.held.is_empty(),"pause cancels all owned input when touch release is intercepted by menu")
	host.menu_open=false;t._process(.016)
	check(t.shown and p1._read_input().move.length()<.01 and not p1._read_input().hold,"resuming starts neutral even without old lift events")
	touch(t,4,origin,false);touch(t,5,t.buttons.jump[0],false)
	touch(t,7,origin,true);drag(t,7,origin+Vector2(130,0),Vector2(130,0));t._process(.016)
	touch(t,7,origin,false);t._process(.016)
	check(p1._read_input().move.length()<.01,"new touch movement still releases normally")
	# Releasing a touch action may not cancel the same physical action.
	key(KEY_D,true);touch(t,8,origin,true);drag(t,8,origin+Vector2(130,0),Vector2(130,0));t._process(.016)
	touch(t,8,origin,false);t._process(.016)
	check(absf(p1._read_input().move.x-p1.WALK)<.01,"releasing touch stick preserves overlapping physical key and normal walk")
	key(KEY_D,false)
	key(KEY_F,true);touch(t,9,t.buttons.action[0],true);touch(t,9,t.buttons.action[0],false)
	check(p1._read_input().action_held,"releasing touch action preserves physically held F")
	key(KEY_F,false)
	check(not p1._read_input().action_held,"physical F release ends the action")
	# Disabling overlay must not destroy a held keyboard input.
	key(KEY_A,true);host.force_touch=false;t._process(.016)
	check(p1._read_input().move.x<-.25,"overlay removal does not erase physical keyboard action")
	key(KEY_A,false)
	host.force_touch=true;t._process(.016)
	touch(t,10,origin,true);drag(t,10,origin+Vector2(130,0),Vector2(130,0));t._process(.016)
	t.queue_free();await process_frame
	check(not load("res://scripts/touch_controls.gd").active and p1._read_input().move.length()<.01,"deleting an active overlay releases input and resets static flags")
	host.queue_free();await process_frame
	camera.free();p1.free();p2.free()
	print("NAV INPUT OWNERSHIP ",passed,"/",passed+failed)
	quit(0 if failed==0 else 1)
