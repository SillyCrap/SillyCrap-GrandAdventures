extends SceneTree
## Scoped native UI + actual authored seller identity/stock and real Pet
## input bridge. No fake purchase or direct reward calls in the tap checks.
const UI=preload("res://scripts/ui/context_interaction_prompt.gd")
const OFFERS=preload("res://scripts/ui/context_interaction_offers.gd")
class Seat:
	var slot:=1
	var device:=-1
	var pet
	var view:Control
	var cam
	var remote:=false
	var leaving:=false
class Level extends Node3D:
	var high
	var valley
	var town
	var campfires:Array=[]
	var mine
	var snow_ground
class Board extends Node3D:
	var folk
	var level:Level
	var players:Array=[]
	var quests
	var story
	var quest_compass
	var touch
	var force_touch:=false
	var guest:=false
	var net
	var weather
	var narrator
	var in_cutscene:=false
	var modal_slot:=-1
	var is_gameplay:=true
	func is_playing():return is_gameplay
	func player(slot):
		for s in players:
			if s.slot==slot:return s
		return null
	func all_pets():return players.map(func(s):return s.pet)
	func menu_for(slot):return self if slot==modal_slot else null
	func ferry_input_blocked(_slot):return false
	func has_mirror_assignments():return false
	func feel(_a,_b,_c):pass
	func react(_a,_b,_c,_d:=false):pass
	func _flash(_s):pass
var passed:=0
var failed:=0
func _initialize():run.call_deferred()
func check(ok:bool,msg:String):
	passed+=int(ok);failed+=int(not ok);print("INTERACTION PROMPT ","PASS " if ok else "FAIL ",msg)
func frames(n):
	for i in n:await physics_frame
func create_seat(board:Board,slot:int,at:Vector3)->Seat:
	var s:=Seat.new();s.slot=slot
	s.pet=load("res://scripts/pet.gd").new();s.pet.setup(load("res://scripts/characters.gd").named("Stiffles" if slot==1 else "Larry"),"p%d_"%slot)
	s.pet.controlled=true;s.pet.frozen=false;s.pet.dozing=false;board.add_child(s.pet);s.pet.global_position=at;s.pet.set_physics_process(false)
	s.view=Control.new();board.add_child(s.view);s.view.size=Vector2(800,450);board.players.append(s)
	s.view.add_child(UI.new().setup(board,s))
	return s
func run():
	var MainScript:Script=load("res://scripts/main.gd")
	check(MainScript.can_instantiate(),"actual complete Main script and interaction publishers compile")
	var board:=Board.new();board.name="Main";root.add_child(board);board.level=Level.new();board.add_child(board.level)
	var game=root.get_node("Game")
	game.bind_pad(1,-1);game.bind_pad(2,-1)
	var s1:=create_seat(board,1,Vector3(0,0,0));var s2:=create_seat(board,2,Vector3(100,0,0))
	var p1=s1.pet;var p2=s2.pet
	var ui1=s1.view.get_node("ContextInteraction");var ui2=s2.view.get_node("ContextInteraction")
	board.folk=load("res://tests/bear_cheeks_lan_fixture_folk.gd").new().setup(board);board.add_child(board.folk);board.folk.set_process(false)
	var vendor=board.folk._add({"name":"Copper Nose","role":"keeper","model":"rat","height":1.46,"at":Vector3(100,0,1),"voice":"rat","calls":"market_bells","vary":false})
	vendor.set_physics_process(false);vendor.ensure_visual()
	await process_frame;await physics_frame
	game.restore_wallets({});game.add_gold(10,1);game.add_gold(10,2)
	var key:="Copper Nose::market_bells"
	var qty:int=board.folk.shop_stock.status(key).quantity
	check(qty>1 and board.folk.is_active_counter(vendor,"market_bells"),"actual canonical seller and original stock")
	vendor._serve("market_bells");ui1._process(0.);ui2._process(0.)
	check(not ui1.panel.visible and ui2.panel.visible and "Trail bell" in ui2.description.text,"only nearby P2 gets actual purchase cue")
	check(ui2.chip.text==UI.binding_label(2,-1,"interact") and UI.binding_label(1,-1,"interact")!=ui2.chip.text,"actual per-seat keyboard mapping (not generic B)")
	game.bind_pad(2,42)
	check(UI.binding_label(2,42,"interact",false,"Xbox Controller")=="B" and UI.binding_label(2,42,"interact",false,"DualSense Wireless Controller")=="Circle","actual pad B mapping uses appropriate physical label")
	for e in InputMap.action_get_events("p2_interact"):
		if e is InputEventJoypadButton:InputMap.action_erase_event("p2_interact",e)
	var remapped:=InputEventJoypadButton.new();remapped.device=42;remapped.button_index=JOY_BUTTON_Y;InputMap.action_add_event("p2_interact",remapped)
	check(UI.binding_label(2,42,"interact",false,"Xbox Controller")=="Y","remapped action is reflected, not hard-coded B")
	game.bind_pad(2,-1)
	# Physical key is registered for actual p2_interact, then the exact Pet
	# input and Powers.steer dispatch records a fresh edge consumed by _serve.
	var event:=InputEventKey.new();event.physical_keycode=KEY_COMMA;event.keycode=KEY_COMMA;event.pressed=true
	check(InputMap.event_is_action(event,"p2_interact"),"real P2 keyboard key maps to the shown action")
	Input.parse_input_event(event);Input.flush_buffered_events()
	await physics_frame # next actual native physics input frame
	p2.power_t+=.25
	print("KEY INPUT raw=",Input.is_action_pressed("p2_interact")," just=",Input.is_action_just_pressed("p2_interact")," prefix=",p2.prefix," forced=",p2.forced," pancake=",p2.pancake," dozing=",p2.dozing)
	var pressed:Dictionary=p2._read_input()
	load("res://scripts/powers.gd").steer(p2,pressed,.016)
	vendor._serve("market_bells")
	var release:=event.duplicate() as InputEventKey;release.pressed=false;Input.parse_input_event(release);Input.flush_buffered_events()
	print("KEY RESULT pressed=",pressed," wallet=",game.gold_for(2)," P1=",game.gold_for(1)," stock=",board.folk.shop_stock.status(key)," last=",p2.last_interact_t," sales=",board.folk.sales)
	check(pressed.interact and game.gold_for(2)==8 and game.gold_for(1)==10 and board.folk.shop_stock.status(key).quantity==qty-1,"actual mapped keyboard input purchased once for P2 only")
	vendor._serve("market_bells")
	check(game.gold_for(2)==8 and board.folk.shop_stock.status(key).quantity==qty-1,"same edge cannot purchase twice")
	p2.global_position=Vector3(0,0,0);p1.global_position=vendor.global_position+Vector3(.6,0,0)
	board.force_touch=true;board.touch=load("res://scripts/touch_controls.gd").new().setup(board);board.add_child(board.touch)
	await process_frame
	board.touch._process(0.);vendor._serve("market_bells");ui1._process(0.);ui2._process(0.);await process_frame
	check(ui1.panel.visible and ui1.chip.text=="B · Tap" and not ui2.panel.visible,"mobile shows one tappable owned prompt near real vendor")
	var pt:Vector2=ui1.panel.get_global_rect().get_center()
	var tap:=InputEventScreenTouch.new();tap.index=12;tap.position=pt;tap.pressed=true
	board.touch._input(tap)
	var second:=InputEventScreenTouch.new();second.index=99;second.position=board.touch.buttons.interact[0];second.pressed=true
	board.touch._input(second);second.pressed=false;board.touch._input(second)
	check(Input.is_action_pressed("p1_interact") and board.touch.held.has(12) and not board.touch.held.has(99),"popup and original B circle cannot duplicate or prematurely release one touch action")
	p1.power_t+=1.
	print("TOUCH INPUT pos=",pt," rect=",ui1.panel.get_global_rect()," actionat=",ui1.touch_action_at(pt)," held=",board.touch.held," raw=",Input.is_action_pressed("p1_interact")," just=",Input.is_action_just_pressed("p1_interact"))
	var touch_input:Dictionary=p1._read_input()
	load("res://scripts/powers.gd").steer(p1,touch_input,.016);vendor._serve("market_bells")
	tap.pressed=false;board.touch._input(tap)
	print("TOUCH RESULT ",touch_input," wallet=",game.gold_for(1)," P2=",game.gold_for(2)," stock=",board.folk.shop_stock.status(key)," look=",board.touch.look_id," stick=",board.touch.stick_id)
	check(touch_input.interact and game.gold_for(1)==8 and game.gold_for(2)==8 and board.folk.shop_stock.status(key).quantity==qty-2 and board.touch.look_id==-1 and board.touch.stick_id==-1,"actual touch popup exercised same Pet interact and actual shop transaction, no camera drag")
	# Modal/cutscene/local ownership all suppress the cue and popup hit-test.
	board.modal_slot=1;ui1._process(0.)
	check(not ui1.panel.visible and ui1.touch_action_at(pt).is_empty(),"seat menu hides and disables popup")
	board.modal_slot=-1;board.in_cutscene=true;ui1._process(0.)
	check(not ui1.panel.visible and ui1.touch_action_at(pt).is_empty(),"cutscene hides and disables popup")
	board.in_cutscene=false;s1.remote=true;ui1._process(0.)
	check(not ui1.panel.visible,"remote seat cannot see another seat's cue")
	s1.remote=false;s1.leaving=true;ui1._process(0.)
	check(not ui1.panel.visible,"leaving seat cannot use popup")
	s1.leaving=false;p1.frozen=true;ui1._process(0.)
	check(not ui1.panel.visible,"frozen player cannot use popup")
	p1.frozen=false;vendor._serve("market_bells")
	p2.global_position=p1.global_position+Vector3(1.5,0,0)
	p1.note_combat_aggressor(p2);ui1._process(0.)
	check(p1.combat_aggressor()==p2 and ui1.panel.visible and ui1.chip.text=="COMBAT" and ui1.touch_action_at(ui1.panel.get_global_rect().get_center())!="interact","actual authoritative combat context automatically replaces purchase cue; no accidental B action")
	p2.global_position=Vector3(0,0,0);await frames(7);vendor._serve("market_bells");ui1._process(0.)
	check(ui1.panel.visible,"move away from combat restores genuine interaction cue")
	s1.view.size=Vector2(320,180);await process_frame;ui1._place();await process_frame
	check(ui1.panel.get_global_rect().end.x<=320.1 and ui1.panel.get_global_rect().end.y<=180.1 and ui1.panel.position.x>=0. and ui1.panel.position.y>=0.,"split-screen cue wraps and remains inside small seat rect")
	s1.view.size=Vector2(800,450);await process_frame
	var another:=Node3D.new();board.add_child(another);another.global_position=p1.global_position
	OFFERS.publish(p1,another,"Talk nearby","interact",2.0)
	ui1._process(0.)
	check(ui1.description.text=="Interact nearby","overlapping unrelated B actions do not promise a false target")
	another.queue_free();await process_frame
	p1.global_position=Vector3(0,0,0);ui1._process(0.)
	check(not ui1.panel.visible,"leaving actual interaction reach hides stale cue immediately")
	p1.global_position=vendor.global_position+Vector3(.6,0,0);game.add_gold(20,1)
	while board.folk.shop_stock.status(key).quantity>0:
		if not board.folk.buy_counter_item(1,"Copper Nose","market_bells"):break
	vendor._serve("market_bells");await frames(OFFERS.LIFETIME_FRAMES+1);ui1._process(0.)
	check(board.folk.shop_stock.status(key).quantity==0 and not ui1.panel.visible,"actual sold-out stock never advertises a purchase")
	check(UI.binding_label(1,-1,"")=="AUTO","automatic story guidance never advertises a press")
	# Real authored resident conversation provider, not a generic made-up B
	# on every visible animal. Use its original text and actual logic.
	var local_script=load("res://scripts/mountain_locals.gd")
	var local=local_script.Resident.new().setup({"name":"Scopekeeper Nori","role":"mountain_local","model":"gomez","height":1.13,"at":Vector3(80.,0.,0.),"voice":"gomez","vary":false},board.folk)
	local.lines.assign(["I set the glass on Bear's Peak at dawn. The mountain never blinks first."])
	board.folk.add_child(local);board.folk.all.append(local);board.folk.by_name[local.char_name]=local;local.set_physics_process(false)
	p1.power_t+=1.0 # compact fixture has disabled Pet physics; expire earlier shop edge
	p1.global_position=local.global_position+Vector3(.6,0,0);local._local_conversation();ui1._process(0.)
	check(ui1.panel.visible and ui1.description.text=="Talk to Scopekeeper Nori" and local.spoken==0,"actual nearest eligible resident publishes specific talk cue")
	await process_frame;await physics_frame
	local._local_conversation();ui1._process(0.)
	var talk_pt:Vector2=ui1.panel.get_global_rect().get_center()
	var talk_tap:=InputEventScreenTouch.new();talk_tap.index=13;talk_tap.position=talk_pt;talk_tap.pressed=true
	print("TALK OFFER rect=",ui1.panel.get_global_rect()," pos=",talk_pt," actionat=",ui1.touch_action_at(talk_pt)," offered=",OFFERS.choose(p1))
	board.touch._input(talk_tap);p1.power_t+=1.
	print("TALK TAP held=",board.touch.held," raw=",Input.is_action_pressed("p1_interact")," just=",Input.is_action_just_pressed("p1_interact"))
	var talk_input:Dictionary=p1._read_input()
	if not talk_input.interact:
		await physics_frame
		talk_input=p1._read_input()
	load("res://scripts/powers.gd").steer(p1,talk_input,.016);local._local_conversation()
	talk_tap.pressed=false;board.touch._input(talk_tap)
	print("TALK RESULT ",talk_input," spoken=",local.spoken," line=",local.last_local_line," latest stamp=",p1.last_interact_t," raw=",Input.is_action_pressed("p1_interact"))
	check(talk_input.interact and local.spoken==1 and "Bear's Peak" in local.last_local_line,"actual popup tap reaches original authored resident conversation")
	# Actual ordinary side-job ledger and offer marker, with genuine
	# registered author NPCs on compact fixture positions.
	var inn=board.folk._add({"name":"Innkeeper Bo","role":"pass","model":"ram","height":1.1,"at":Vector3(70.,0.,0.),"voice":"ram","vary":false});inn.set_physics_process(false)
	var abbot=board.folk._add({"name":"Abbot Gyal","role":"monk","model":"belton","height":1.35,"at":Vector3(55.,0.,0.),"voice":"belton","vary":false});abbot.set_physics_process(false)
	board.quests=load("res://scripts/quests.gd").new().setup(board);board.add_child(board.quests);board.quests.set_process(false)
	p1.global_position=inn.global_position+Vector3(.6,0,0);await process_frame
	board.quests._update_offer_art();ui1._process(0.)
	check(ui1.panel.visible and ui1.description.text=="Ask about a quest: Innkeeper Bo","actual authoritative ordinary quest offer publishes contextual talk cue")
	var quest_tap:=InputEventScreenTouch.new();quest_tap.index=14;quest_tap.position=ui1.panel.get_global_rect().get_center();quest_tap.pressed=true
	board.touch._input(quest_tap);p1.power_t+=1.
	var quest_input:Dictionary=p1._read_input();load("res://scripts/powers.gd").steer(p1,quest_input,.016);board.quests._local_press(p1)
	quest_tap.pressed=false;board.touch._input(quest_tap)
	check(quest_input.interact and board.quests.state.delivery=="on" and board.quests.carrier_seat.delivery==1,"actual popup tap accepts original delivery job for its own seat")
	p1.global_position=abbot.global_position+Vector3(.6,0,0);board.quests._update_offer_art();ui1._process(0.)
	check(ui1.panel.visible and ui1.description.text=="Finish quest: Abbot Gyal","actual owned generic delivery completion publishes the return cue")
	var before:int=game.gold_for(1)
	var finish_tap:=InputEventScreenTouch.new();finish_tap.index=15;finish_tap.position=ui1.panel.get_global_rect().get_center();finish_tap.pressed=true
	board.touch._input(finish_tap);p1.power_t+=1.
	var finish_input:Dictionary=p1._read_input();load("res://scripts/powers.gd").steer(p1,finish_input,.016);board.quests._local_press(p1)
	finish_tap.pressed=false;board.touch._input(finish_tap)
	check(finish_input.interact and board.quests.state.delivery=="done" and game.gold_for(1)==before+4,"actual popup completes original delivery once, preserving real quest reward")
	board.queue_free();await process_frame
	print("INTERACTION PROMPT QA ",passed,"/",passed+failed)
	quit(int(failed>0))
