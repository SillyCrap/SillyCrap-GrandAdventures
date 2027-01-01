extends SceneTree
class StubPet extends Node3D:
	var char_name := "Stiffles"
	var power := ""
class Seat extends RefCounted:
	var slot := 1
	var device := 0
	var pet: StubPet
	var remote := false
	var leaving := false
	var view: Control
	var cam: Node
class Net extends Node:
	var mode := 0
class Fixture extends Node3D:
	var players: Array[Seat] = []
	var guest := false
	var net := Net.new()
	var narrator: Node
	var story: Node
	var quests: Node
	var exploration_map: Node
	var pause
	var menus := {}
	var menu_start_guard := {}
	func player(slot: int) -> Seat:
		for seat in players:
			if seat.slot == slot:return seat
		return null
	func local_split_menu_mode() -> bool:return players.size()>1
	# No real gameplay actor/campaign in this UI-only fixture. The dedicated
	# authored-city integration test exercises the real actors and world.
	func is_playing() -> bool:return false
	func _refresh_menu_pause() -> void:pass
	func consume_menu_back(_slot: int) -> void:pass
	func menu_for(slot: int):
		var m=menus.get(slot)
		return m if is_instance_valid(m) and m.is_open() else null
	func free_slot() -> int:return -1
	func open_menu(slot: int) -> void:
		var m=menus.get(slot)
		if m:m.open(slot)
	func title_menu_accepts_pad(_e: InputEvent) -> bool:return false
var DEV: Script
func _initialize() -> void:run.call_deferred()
func expect(ok: bool, msg: String) -> bool:
	print("CHEAT MENU ","PASS " if ok else "FAIL ",msg)
	if not ok:quit(1)
	return ok
func pad(device: int, button: JoyButton) -> void:
	for down in [true,false]:
		var e:=InputEventJoypadButton.new()
		e.device=device;e.button_index=button;e.pressed=down;e.pressure=float(down)
		root.push_input(e,true)
func key(code: Key) -> void:
	for down in [true,false]:
		var e:=InputEventKey.new()
		e.keycode=code;e.physical_keycode=code;e.pressed=down
		root.push_input(e,true)
func run() -> void:
	DEV=load("res://scripts/dev_cheats.gd")
	var menu_type=load("res://scripts/pause_menu.gd")
	var g:=Fixture.new()
	root.add_child(g);current_scene=g
	g.add_child(g.net)
	var state=root.get_node("Game")
	for i in 2:
		var seat:=Seat.new()
		seat.slot=i+1;seat.device=i
		seat.pet=StubPet.new()
		seat.pet.char_name="Stiffles" if i==0 else "Larry"
		g.add_child(seat.pet);g.players.append(seat)
		state.bind_pad(i+1,i)
		var m=menu_type.new().setup(g)
		m.name="Seat%dMenu"%(i+1)
		g.add_child(m);g.menus[i+1]=m
	g.pause=g.menus[1]
	var m1=g.menus[1]
	var m2=g.menus[2]
	m1.open(1,true)
	if not expect(not m1._dev_settings_button.is_visible_in_tree(),"title settings cannot enable cheats"):return
	m1.close();m1.open(1);m2.open(2)
	m1._show("extras");m2._show("extras")
	await create_timer(.7,true).timeout
	if not expect(m1._dev_settings_button.is_visible_in_tree() and m2._dev_settings_button.is_visible_in_tree() and not DEV.available(g,1),"discoverable settings row on ordinary offline launch"):return
	# Reach P1 setting by real D-pad focus navigation, not by emitting pressed.
	for i in 24:
		if m1.remembered_focus == m1._dev_settings_button:break
		pad(0,JOY_BUTTON_DPAD_DOWN)
	if not expect(m1.remembered_focus == m1._dev_settings_button,"controller can navigate to Cheat Codes"):return
	pad(0,JOY_BUTTON_A)
	await create_timer(.7,true).timeout
	if not expect(m1.page=="dev_enable" and m1.dev_enable_button.visible and m1.remembered_focus.name=="CheatOptInBack" and not DEV.available(g,1),"primary gets explicit opt-in with safe focus"):return
	pad(0,JOY_BUTTON_A)
	await create_timer(.7,true).timeout
	if not expect(m1.page=="extras" and not DEV.available(g,1),"cancelling opt-in is inert"):return
	m2.remembered_focus=m2._dev_settings_button
	pad(1,JOY_BUTTON_A)
	await create_timer(.7,true).timeout
	if not expect(m2.page=="dev_enable" and not m2.dev_enable_button.visible and m2.dev_enable_info.text.contains("primary player"),"secondary sees useful instructions but cannot enable"):return
	m2.dev_enable_button.pressed.emit()
	if not expect(not DEV.available(g,2),"secondary cannot bypass opt-in callback"):return
	m2._back();await create_timer(.7,true).timeout
	g.net.mode=1
	m1._dev_settings_button.pressed.emit()
	await create_timer(.7,true).timeout
	if not expect(m1.page=="dev_enable" and not m1.dev_enable_button.visible and m1.dev_enable_info.text.contains("online play"),"LAN visibly refuses cheats"):return
	m1.dev_enable_button.pressed.emit()
	if not expect(not DEV.available(g,1),"LAN cannot bypass opt-in callback"):return
	m1._back();await create_timer(.7,true).timeout;g.net.mode=0
	m1.remembered_focus=m1._dev_settings_button
	pad(0,JOY_BUTTON_A)
	await create_timer(.7,true).timeout
	pad(0,JOY_BUTTON_DPAD_DOWN);pad(0,JOY_BUTTON_A)
	await create_timer(.7,true).timeout
	if not expect(m1.page=="dev_cheats" and DEV.available(g,1) and DEV.available(g,2) and not g.has_node(DEV.SESSION_NAME),"controller explicitly enables session without instantiating a test world"):return
	var roster: Button=m1.pages.dev_cheats.find_child("RosterCode",true,false)
	var gate: Button=m1.pages.dev_cheats.find_child("GateCode",true,false)
	if not expect(roster.is_visible_in_tree() and gate.is_visible_in_tree() and m1.remembered_focus==roster,"both known codes directly available without text or on-screen keyboard"):return
	pad(0,JOY_BUTTON_A)
	await create_timer(.7,true).timeout
	if not expect(g.get_node(DEV.SESSION_NAME).force_roster,"actual ROSTERALL controller action takes effect"):return
	m1._back()
	await create_timer(.7,true).timeout
	if not expect(m1.page=="extras" and m1._dev_settings_button.visible and m1.remembered_focus==m1._dev_settings_button,"Back returns to Extras and restores Cheat Codes focus"):return
	key(KEY_ENTER)
	await create_timer(.7,true).timeout
	if not expect(m1.page=="dev_cheats","keyboard Enter opens accessible cheat code page"):return
	m1._back()
	m2.remembered_focus=m2._dev_settings_button
	pad(1,JOY_BUTTON_A)
	await create_timer(.7,true).timeout
	if not expect(m2.page=="dev_cheats" and m2.remembered_focus.name=="RosterCode","P2 can access cheats once primary opted in"):return
	g.net.mode=1
	if not expect(DEV.run_code(g,2,DEV.GATE_CODE).contains("offline") and not DEV.available(g,2),"existing gate execution remains blocked on LAN"):return
	g.net.mode=0
	m2.remembered_focus=m2.pages.dev_cheats.find_child("GateCode",true,false)
	pad(1,JOY_BUTTON_A)
	var dev=g.get_node(DEV.SESSION_NAME)
	if not expect(is_instance_valid(dev) and m2.dev_status.text.contains("local player") and not dev.has_visitors(),"actual BEELANTIS controller action refuses the UI stub with no real Pet; native city travel is tested separately"):return
	print("CHEAT MENU ALL PASS")
	g.queue_free();await process_frame;quit()
