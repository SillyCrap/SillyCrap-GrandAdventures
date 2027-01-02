extends "res://tests/context_interaction_prompt_qa.gd"
## Original native NPC, Pet controls, actual cabinet and same HUD/touch bridge.
class ArcadeBoard extends Board:
	var pet_arcade
	var menu_start_guard:Dictionary={}
	func _refresh_menu_pause()->void:
		for pl in players:pl.pet.menu_input_blocked=ferry_input_blocked(pl.slot)
	func ferry_input_blocked(slot):return is_instance_valid(pet_arcade) and pet_arcade.blocks(slot)
	func consume_menu_back(_slot):pass
func press_key(code:Key,down:bool)->void:
	var e:=InputEventKey.new();e.keycode=code;e.physical_keycode=code;e.pressed=down
	Input.parse_input_event(e);Input.flush_buffered_events()
func run():
	var board:=ArcadeBoard.new();board.name="Main";root.add_child(board);board.level=Level.new();board.add_child(board.level)
	var game=root.get_node("Game");game.bind_pad(1,-1);game.bind_pad(2,-1)
	var s1:=create_seat(board,1,Vector3(.6,0,0));var s2:=create_seat(board,2,Vector3(1.6,0,0));var p1=s1.pet;var p2=s2.pet
	var ui1=s1.view.get_node("ContextInteraction");var ui2=s2.view.get_node("ContextInteraction")
	board.folk=load("res://tests/bear_cheeks_lan_fixture_folk.gd").new().setup(board);board.add_child(board.folk);board.folk.set_process(false)
	var local_script=load("res://scripts/mountain_locals.gd")
	var resident=local_script.Resident.new().setup({"name":"Scopekeeper Nori","role":"mountain_local","model":"gomez","height":1.13,"at":Vector3.ZERO,"voice":"gomez","vary":false},board.folk)
	resident.lines.assign(["I set the glass on Bear's Peak at dawn. The mountain never blinks first."])
	board.folk.add_child(resident);board.folk.all.append(resident);board.folk.by_name[resident.char_name]=resident;resident.set_physics_process(false)
	await process_frame;await physics_frame
	p1.power_t+=1.;p2.power_t+=1.;resident._local_conversation();ui1._process(0.);ui2._process(0.)
	check(ui1.panel.visible and ui2.panel.visible and ui1.description.text=="Talk to Scopekeeper Nori" and ui2.description.text=="Talk to Scopekeeper Nori","both eligible local seats get actual resident cue")
	press_key(KEY_COMMA,true);await physics_frame
	var controls:Dictionary=p2._read_input();load("res://scripts/powers.gd").steer(p2,controls,.016)
	resident._local_conversation();press_key(KEY_COMMA,false)
	check(controls.interact and resident.spoken==1 and resident._talking_to==p2,"P2 physical talk press wins over closer idle P1")
	ui1._process(0.);ui2._process(0.)
	check(not ui1.panel.visible and not ui2.panel.visible,"talk provider immediately withdraws both stale cues when speaking begins")
	resident._local_conversation();check(resident.spoken==1,"one conversation edge cannot repeat")
	# Actual authored geometry and UI, same local input admission as the club.
	var router=load("res://scripts/arcade/club_arcade_coordinator.gd").new();board.add_child(router)
	var cabinet=load("res://scripts/arcade/pet_world_cabinet.gd").new().build("pet_world",Vector3(40,0,0),router);board.add_child(cabinet);cabinet.main=board;cabinet.set_process(false)
	var pin=load("res://scripts/arcade/pet_world_cabinet.gd").new().build("pinball",Vector3(43,0,0),router);board.add_child(pin);pin.main=board;pin.set_process(false)
	p1.global_position=Vector3(40,0,1.7);p2.global_position=Vector3(43,0,1.7);await process_frame
	cabinet._process(.016);pin._process(.016);ui1._process(0.);ui2._process(0.)
	check(ui1.panel.visible and ui1.description.text=="Play Pet World (free)" and ui2.panel.visible and ui2.description.text=="Play Stiffles & Larry Pinball (free)","private cabinet cues identify each actual cabinet and mapped input")
	check(ui1.chip.text==UI.binding_label(1,-1,"interact") and ui2.chip.text==UI.binding_label(2,-1,"interact"),"seat-specific physical keyboard bindings")
	board.modal_slot=1;cabinet._process(.016);ui1._process(0.);check(not ui1.panel.visible,"existing menu blocks arcade cue")
	board.modal_slot=-1;p1.global_position=Vector3(40,0,-1.5);cabinet._process(.016);ui1._process(0.);check(not ui1.panel.visible,"backside no stale arcade cue")
	p1.global_position=Vector3(40,0,1.7)
	board.force_touch=true;board.touch=load("res://scripts/touch_controls.gd").new().setup(board);board.add_child(board.touch);await process_frame
	board.touch._process(0.);cabinet._process(.016);ui1._process(0.);await process_frame
	check(ui1.panel.visible and ui1.chip.text=="B · Tap","touch player gets actual arcade tap")
	var tap:=InputEventScreenTouch.new();tap.index=55;tap.position=ui1.panel.get_global_rect().get_center();tap.pressed=true
	board.touch._input(tap);cabinet._process(.016);tap.pressed=false;board.touch._input(tap)
	check(cabinet.sessions.has(1) and not pin.sessions.has(1) and p1.menu_input_blocked and not p2.menu_input_blocked,"touch popup opens original Pet World panel for its own seat only")
	if cabinet.sessions.has(1):cabinet._close(1,false)
	game.bind_pad(2,42);s2.device=42;pin._process(.016);ui2._process(0.)
	check(ui2.panel.visible and ui2.chip.text==UI.binding_label(2,42,"interact"),"controller cue reflects actual pad binding")
	var event:=InputEventJoypadButton.new();event.device=42;event.button_index=JOY_BUTTON_B;event.pressed=true;Input.parse_input_event(event);Input.flush_buffered_events()
	pin._process(.016);var release:=event.duplicate() as InputEventJoypadButton;release.pressed=false;Input.parse_input_event(release);Input.flush_buffered_events()
	check(pin.sessions.has(2) and not cabinet.sessions.has(2),"actual mapped pad opens original pinball only for P2")
	if pin.sessions.has(2):pin._close(2,false)
	board.in_cutscene=true;cabinet._process(.016);pin._process(.016);ui1._process(0.);ui2._process(0.)
	check(not ui1.panel.visible and not ui2.panel.visible and not cabinet._prompt.visible and not pin._prompt.visible,"cutscene hides contextual and physical cabinet cues")
	Input.action_press("p2_interact");pin._process(.016);board.in_cutscene=false;pin._process(.016)
	check(not pin.sessions.has(2),"held interact across cutscene release cannot open arcade")
	Input.action_release("p2_interact");pin._process(.016);ui2._process(0.)
	check(ui2.panel.visible,"normal prompt returns after releasing cutscene input")
	print("CONTEXT WALKTHROUGH ",passed,"/",passed+failed)
	board.queue_free();await process_frame;await process_frame
	quit(int(failed>0))
