extends SceneTree
## Actual Godot Pet rig and physical input map; real original encounter
## director selects/rolls/spawns through a native walked floor window.
## Fixture flat High/Land/Ground, not a full authored world or device test.
const EAST="snow_east_approach"
var CONTEXT:Script
class Level extends Node3D:
	var high:Node3D
	var campfires:Array=[]
	var mine
	var falls
	func drawn_ground_y(_x:float,_z:float)->float:return 0.
class High extends Node3D:
	func land_face_y(_x:float,_z:float)->float:return 0.
class Board extends Node3D:
	var players:Array=[]
	var guest:=false
	var net
	var folk
	var level:=Level.new()
	var exploration_map
	var in_cutscene:=false
	var state:=1
	var menu_slot:=0
	var touch
	var force_touch:=false
	var story
	func is_playing():return state==1
	func local_split_menu_mode():return players.size()>1
	func all_pets():return players.map(func(s):return s.pet)
	func player(slot):
		for s in players:
			if s.slot==slot:return s
		return null
	func menu_for(slot):return self if slot==menu_slot else null
var board:Board
var director:Node3D
var p
var n:=0
var errors:=0
func _initialize():run.call_deferred()
func ck(ok:bool,label:String):
	n+=1;errors+=int(not ok);print("PHYSICAL COMBAT ","PASS " if ok else "FAIL ",label)
func frames(count:int):
	for i in count:await physics_frame
func key(code:Key,on:bool):
	var event:=InputEventKey.new();event.physical_keycode=code;event.keycode=code;event.pressed=on
	Input.parse_input_event(event);Input.flush_buffered_events()
func joy(code:JoyButton,on:bool,device:=42):
	var event:=InputEventJoypadButton.new();event.button_index=code;event.pressed=on;event.device=device
	Input.parse_input_event(event);Input.flush_buffered_events()
func trigger(on:bool,device:=42):
	var event:=InputEventJoypadMotion.new();event.axis=JOY_AXIS_TRIGGER_LEFT;event.axis_value=1.0 if on else 0.0;event.device=device
	Input.parse_input_event(event);Input.flush_buffered_events()
func hero(who:String,slot:int,at:Vector3):
	var h=load("res://scripts/pet.gd").new();h.setup(load("res://scripts/characters.gd").named(who),"p%d_"%slot);h.position=at
	h.controlled=true;h.dozing=false;board.add_child(h)
	var view:=Control.new();board.add_child(view);view.size=Vector2(800,450)
	var row={"slot":slot,"pet":h,"remote":false,"leaving":false,"view":view,"device":-1}
	board.players.append(row)
	view.add_child(load("res://scripts/ui/context_interaction_prompt.gd").new().setup(board,row))
	return h
func run():
	CONTEXT=load("res://scripts/combat/strike_context.gd")
	var game=root.get_node("Game");game.reset();game.bind_pad(1,-1);game.bind_pad(2,-1)
	board=Board.new();board.name="Main";root.add_child(board);board.add_child(board.level);board.add_to_group(load("res://scripts/game_graphics.gd").HOST_GROUP)
	var high:=High.new();board.add_child(high);board.level.high=high
	var land:=Node3D.new();land.name="Land";high.add_child(land)
	var floor:=StaticBody3D.new();floor.name="Ground";floor.position=Vector3(100,-.5,-275)
	var c:=CollisionShape3D.new();var sh:=BoxShape3D.new();sh.size=Vector3(80,1,110);c.shape=sh;floor.add_child(c);land.add_child(floor)
	p=hero("Stiffles",1,Vector3(81,.02,-276.));p.facing=Vector3.RIGHT
	var seed:=0;var rng:=RandomNumberGenerator.new()
	while true:
		rng.seed=seed+1000003
		if rng.randf()<.35:break
		seed+=1
	director=load("res://scripts/snow_enemy_encounters.gd").new().setup(board,seed,false);board.add_child(director)
	var spec={"key":"native_input_a","bounds":Rect2(83.,-285.,18.,18.),"center":Vector2(92.,-276.),"axis":Vector2.RIGHT,"jitter":Vector2.ZERO,"pack_count":1}
	for id in director.zones.keys():
		if id!=EAST:director.zones.erase(id);director.available_stretches.erase(id)
	director.zones[EAST].stretch=spec;director.available_stretches[EAST]=[spec]
	await frames(22)
	ck(p.is_on_floor() and not CONTEXT.admitted(p),"ordinary controlled Stiffles grounded, no combat away")
	key(KEY_Z,true);await frames(3);key(KEY_Z,false);await frames(3)
	ck(p.moves.clip.is_empty() and not p.winding and p.butt<=0. and p.charging<=0.,"new dedicated key has no ordinary attack or mode-entry side effect outside combat")
	key(KEY_C,true);key(KEY_F,true);await frames(3);key(KEY_F,false);key(KEY_C,false);await frames(70)
	ck(p.moves.clip!="combat/hoof_jab","ordinary dual-button cannot start dedicated attack outside combat")
	# Input-based genuine walked entry: do not set director active/occupants.
	key(KEY_D,true)
	for i in 190:
		await physics_frame
		if director.zones[EAST].active:break
	key(KEY_D,false)
	ck(director.zones[EAST].active and director.zones[EAST].entry_rolls==1 and director.zones[EAST].last_roll<director.zones[EAST].last_chance,"real mapped keyboard walks and rolls actual enemy spawn")
	if not director.zones[EAST].active:
		print(director.encounter_status()," pet=",p.global_position);quit(1);return
	var a:Node3D=director.zones[EAST].pack[0]
	ck(a.get_script().resource_path=="res://scripts/snow_enemy.gd" and a.life>0 and director.zones[EAST].occupants.get(1)==p,"live real native enemy and real enrolled seat")
	for i in 100:
		await physics_frame
		if CONTEXT.admitted(p) and p.moves.allowed(p) and p.is_on_floor():break
	ck(CONTEXT.admitted(p),"real encounter activates combat without switch")
	await frames(10)
	var ui=board.player(1).view.get_node("ContextInteraction")
	ui._process(0.)
	ck(ui.panel.visible and ui.chip.text=="COMBAT" and "Z" in ui.description.text and ui.current.action=="","actual automatic HUD mode appears before combat-button press and maps physical keyboard")
	var vp:=SubViewport.new();vp.size=Vector2i(320,180);vp.world_3d=board.get_world_3d();vp.render_target_update_mode=SubViewport.UPDATE_DISABLED;board.add_child(vp)
	var camera=load("res://scripts/pet_camera.gd").new().setup(p,"p1_");vp.add_child(camera);camera.active=true;camera.cam.current=true;camera.set_process(false);camera.set_physics_process(false);camera.snap()
	var direction:Vector3=a.global_position-p.global_position
	var toward:=atan2(-direction.x,-direction.z)
	camera.yaw=toward+1.1
	var start_yaw:float=camera.yaw
	for i in 30:camera._process(1./60.)
	ck(camera._combat_focus.current()!=null and absf(angle_difference(start_yaw,camera.yaw))>.15 and absf(angle_difference(camera.yaw,toward))<1.1,"actual live combat camera turns toward enemy without pressing attack")
	key(KEY_Q,true)
	camera._process(1./60.)
	ck(not camera._combat_focus.active,"actual manual camera input immediately takes priority")
	key(KEY_Q,false)
	key(KEY_S,true)
	camera._process(1./60.)
	ck(camera._combat_focus.current()==null,"actual retreat input releases automatic focus")
	key(KEY_S,false)
	camera.queue_free()
	# New single key activates the exact rig clip, no chord needed.
	key(KEY_Z,true);await frames(3)
	ck(p.moves.clip=="combat/hoof_jab" and p.cur_anim=="combat/hoof_jab","one mapped Z edge starts authentic new dedicated strike")
	await frames(60);key(KEY_Z,false)
	ck(p.moves.clip!="combat/hoof_jab","held dedicated key never auto-repeats")
	# Exact physical controller assignment maps LT to the same action.
	game.bind_pad(1,42)
	board.player(1).device=42
	var mapping:=InputEventJoypadMotion.new();mapping.axis=JOY_AXIS_TRIGGER_LEFT;mapping.axis_value=1.;mapping.device=42
	var ui_script=load("res://scripts/ui/context_interaction_prompt.gd")
	ck(InputMap.event_is_action(mapping,"p1_combat_strike") and ui_script.binding_label(1,42,"combat_strike",false,"Xbox Controller")=="LT" and ui_script.binding_label(1,42,"combat_strike",false,"DualSense Wireless Controller")=="L2","actual left trigger mapping and controller-specific glyph labels")
	for i in 90:
		await physics_frame
		if p.moves._hero_allowed(p,p.is_on_floor()) and p.moves.clip.is_empty():break
	trigger(true)
	var controller_saw:=false
	for i in 8:
		await physics_frame
		if p.moves.clip=="combat/hoof_jab":controller_saw=true
	trigger(false)
	ck(controller_saw,"mapped controller LT event alone triggers native strike")
	await frames(65);game.bind_pad(1,-1);board.player(1).device=-1
	for i in 100:
		await physics_frame
		if p.moves.allowed(p) and p.is_on_floor() and p.moves.clip.is_empty():break
	# Keep enemy and director fully native; approach/attack through keyboard.
	# Chord tested before the foe commits its crowd-control move.
	key(KEY_C,true);await frames(8)
	ck(p.moves.evading,"holding C first enters native dodge")
	key(KEY_F,true);await frames(2);key(KEY_F,false);key(KEY_C,false)
	var saw:=false
	for i in 60:
		await physics_frame
		if p.moves.clip=="combat/hoof_jab":saw=true;break
	ck(saw,"physical C then F edge buffers and triggers native hoof jab")
	# No repeated attack on held keys; clean separation may use a disposable
	# second flat sample without touching context ledger.
	await frames(55)
	ck(p.moves.clip.is_empty() or p.moves.clip!="combat/hoof_jab","one physical chord resolves, does not become hold-repeat")
	# Actual touch panel routes one mapped edge through existing touch
	# handler; it is not a synthetic two-key combo or direct move call.
	for i in 100:
		await physics_frame
		if p.moves._hero_allowed(p,p.is_on_floor()) and p.moves.clip.is_empty():break
	board.force_touch=true;board.touch=load("res://scripts/touch_controls.gd").new().setup(board);board.add_child(board.touch)
	await process_frame;board.touch._process(0.);ui._process(0.);await process_frame
	var pt:Vector2=ui.panel.get_global_rect().get_center()
	ck(ui.current.action=="combat_strike" and "Tap Strike" in ui.description.text and ui.touch_action_at(pt)=="combat_strike","touch combat panel exposes actual contextual mapped Strike control")
	var tap:=InputEventScreenTouch.new();tap.index=27;tap.position=pt;tap.pressed=true
	board.touch._input(tap)
	var duplicate:=tap.duplicate() as InputEventScreenTouch;duplicate.index=28;board.touch._input(duplicate);duplicate.pressed=false;board.touch._input(duplicate)
	ck(board.touch.held.get(27,"")=="combat_strike" and not board.touch.held.has(28) and Input.is_action_pressed("p1_combat_strike"),"second touch does not duplicate or release mapped Strike")
	await frames(3)
	ck(p.moves.clip=="combat/hoof_jab","actual touch Strike alone reaches original native clip")
	tap.pressed=false;board.touch._input(tap)
	board.force_touch=false;board.touch._process(0.);board.touch.queue_free();board.touch=null
	await frames(60)
	# Real PvP contact outside snow zone: native F quick headbutt collides
	# with another actual controlled Pet; no receipt is inserted by QA.
	p.global_position=Vector3(124,.02,-276.);p.velocity=Vector3.ZERO;p.facing=Vector3.RIGHT;p.model_root.rotation.y=PI*.5
	var other=hero("Larry",2,Vector3(126.1,.02,-276.))
	await frames(60)
	ui._process(0.)
	var ui2=board.player(2).view.get_node("ContextInteraction")
	ui2._process(0.)
	ck(not CONTEXT.admitted(p) and not ui.panel.visible and not CONTEXT.admitted(other),"walking away from active enemies removes combat HUD and leaves ordinary attacks")
	ck(other.combat_contact_serial==0,"no automatic fight merely because a friendly local player stands nearby")
	p.facing=Vector3.RIGHT
	key(KEY_F,true);await frames(3);key(KEY_F,false)
	var hit:=false
	for i in 35:
		await physics_frame
		if other.combat_contact_serial>0:hit=true;break
	ck(hit and other.combat_aggressor()==p,"actual mapped headbutt physically hits second real local Pet and creates receiver receipt")
	await frames(7)
	ui2._process(0.)
	ck(CONTEXT.admitted(other) and ui2.panel.visible and ui2.chip.text=="COMBAT" and not CONTEXT.admitted(p),"receiving authentic player damage automatically shows receiver-only combat mode")
	print("PHYSICAL COMBAT SUMMARY ",n-errors,"/",n)
	quit(1 if errors else 0)
