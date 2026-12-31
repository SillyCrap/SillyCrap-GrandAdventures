extends SceneTree
const MARTY = preload("res://scripts/story/marty_disturbance_state.gd")
var passed := 0
var failed := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	passed += int(ok)
	failed += int(not ok)
	print(("PASS " if ok else "FAIL ") + label)

func run() -> void:
	var PROOF = load("res://scripts/story/wonderland_door_proof.gd")
	var MAIN = load("res://scripts/main.gd")
	var NET = load("res://scripts/net_coop.gd")
	var DEV = load("res://scripts/dev_cheats.gd")
	var game = root.get_node("Game")
	game.reset()
	# Real Main script and Player records on an already-ready node, no world
	# construction. Real Pet script/current controller identity, no model build.
	var main := Node3D.new()
	main.name = "Main"
	root.add_child(main)
	main.set_script(MAIN)
	main.set_process(false)
	main.set_physics_process(false)
	main.state = MAIN.State.PLAYING
	var actors: Array = []
	for slot in [1,2,3,4,5]:
		var pet := CharacterBody3D.new()
		root.add_child(pet)
		pet.set_script(load("res://scripts/pet.gd"))
		pet.set_process(false)
		pet.set_physics_process(false)
		pet.prefix = "p%d_" % slot
		var player = MAIN.Player.new()
		player.slot = slot
		player.pet = pet
		main.players.append(player)
		actors.append(pet)
	var ids := [MARTY.TRACE_ID, MARTY.FENGXI_ID, MARTY.XIANHE_ID]
	game.restore_wallets(JSON.parse_string(JSON.stringify({
		"1": {"marty_disturbance":{"stage":3,"has_talisman":true,"stabilized_ids":ids}},
		"2": {"marty_disturbance":{"stage":2,"has_talisman":true,"stabilized_ids":[MARTY.FENGXI_ID]}},
		"3": {"marty_disturbance":{"stage":3}},
		"4": {"marty_disturbance":{"stage":2,"has_talisman":true,"stabilized_ids":[MARTY.TRACE_ID,MARTY.TRACE_ID]}},
		"5": {"marty_disturbance":{"stage":2,"has_talisman":true,"stabilized_ids":[MARTY.XIANHE_ID]}}
	})))
	var before := JSON.stringify(game.wallet_save())
	check(PROOF.owner_receipts(main,actors[0]) == ids,"actual Game restored three owner receipts")
	check(PROOF.owner_receipts(main,actors[1]) == [MARTY.FENGXI_ID],"split seat two sees only own receipt")
	check(PROOF.owner_receipts(main,actors[2]).is_empty(),"legacy pre-device progress yields no proof")
	check(PROOF.owner_receipts(main,actors[3]).is_empty(),"malformed duplicate receipt yields no proof")
	check(PROOF.owner_receipts(main,actors[4]) == [MARTY.XIANHE_ID],"fifth seat separate receipt")
	var detached: Array = PROOF.owner_receipts(main,actors[0])
	detached.clear()
	check(PROOF.owner_receipts(main,actors[0]) == ids,"caller cannot mutate player ledger")
	check(PROOF.BEAST_FOR_DOOR == {"red":"phantom_blizzard_fox","chess":MARTY.FENGXI_ID,"gate":MARTY.TRACE_ID,"cage":MARTY.XIANHE_ID,"mouth":"thunderhorn_bellwraith"},"exact owner delegated mapping")
	check(PROOF.has_door_proof(main,actors[0],"gate") and PROOF.has_door_proof(main,actors[0],"chess") and PROOF.has_door_proof(main,actors[0],"cage"),"canonical three personal receipts admit mapped doors")
	check(not PROOF.has_door_proof(main,actors[0],"red") and not PROOF.has_door_proof(main,actors[0],"mouth"),"unsupported Huli/Yang remain fail closed")
	check(PROOF.has_door_proof(main,actors[1],"chess") and not PROOF.has_door_proof(main,actors[1],"gate"),"split seat owns only its key")
	check(not PROOF.has_door_proof(main,actors[0],"forged") and not PROOF.has_door_proof(main,actors[0],MARTY.TRACE_ID),"unknown door and beast-as-door denied")
	var rows:Array = PROOF.inventory_rows(game.marty_disturbance.row(1))
	check(rows.size()==5 and rows.filter(func(r):return r.earned).size()==3,"five key slots from three saved receipts")
	var panel = load("res://scripts/ui/wonderland_key_inventory.gd").new()
	root.add_child(panel);panel.setup(PROOF);panel.display_rows(rows)
	check(panel.cards.size()==5 and panel.heading.text.contains("3 / 5"),"actual visible inventory cards and count")
	check(panel.cards.values().all(func(c):return c.icon.texture != null and c.icon.texture.get_width()==128),"five actual vector key textures")
	check(panel.cards.red.detail.text=="Not found" and panel.cards.chess.detail.text.contains("Collected"),"absent and owned labels distinguish state")
	var pause_script = load("res://scripts/pause_menu.gd")
	check(pause_script!=null and pause_script.can_instantiate(),"actual PauseMenu compiles with key UI and named code")
	check(not DEV.available(main,2) and DEV.run_code(main,2,DEV.WONDERLAND_KEYS_CODE).contains("opt-in"),"code unavailable without opt-in")
	check(DEV.opt_in(main,1),"existing primary seat offline opt-in")
	check(DEV.run_code(main,2," wonderkeys ").contains("All five"),"typed code activates exact seat")
	check(DEV.wonderland_keys(main,2) and not DEV.wonderland_keys(main,1) and not DEV.wonderland_keys(main,3),"test code is personal")
	check(PROOF.DOOR_IDS.all(func(d):return PROOF.has_door_proof(main,actors[1],d)),"all five test door proofs available")
	check(not PROOF.earned_door_proof(main,actors[1],"red") and not PROOF.earned_door_proof(main,actors[1],"gate"),"test code never creates reward proof")
	rows=PROOF.inventory_rows(game.marty_disturbance.row(2),DEV.wonderland_keys(main,2))
	panel.display_rows(rows)
	check(panel.heading.text.contains("1 / 5") and panel.heading.text.contains("+4 TEST") and panel.cards.red.detail.text.contains("not saved"),"test keys and permanent keys visible separately")
	var session=main.get_node(DEV.SESSION_NAME)
	check(session.has_visitors(),"active test keys block existing save and LAN admission path")
	# Real named button, not a fake entry; use actual PauseMenu builder without
	# building the rest of Main's world or opening a player view.
	var menu = pause_script.new();menu.main=main;menu.by_slot=2
	var cheat_page=menu._dev_cheats_page()
	var code_button=cheat_page.find_child("WonderlandKeysCode",true,false)
	check(code_button is Button and code_button.text.contains("WONDERKEYS"),"actual touch/controller cheat menu button")
	code_button.pressed.emit()
	check(not DEV.wonderland_keys(main,2),"actual named button toggles off")
	code_button.pressed.emit()
	check(DEV.wonderland_keys(main,2),"actual named button toggles on")
	cheat_page.free();menu.free()
	# Actual Claude GateDoor class and Wonderland Door controller, scoped
	# lifecycle (no world build, no fabricated cage/mouth rooms).
	var DD=load("res://scripts/world/wonder_doors.gd")
	var RR=load("res://scripts/world/wonder_room.gd")
	var host:=Node3D.new();root.add_child(host)
	var doors=DD.new();host.add_child(doors);doors.place=host
	doors.set_process(false);doors._next=100.0
	var gate=DD.GateDoor.new()
	gate.id="gate";gate.stays=true;gate.of=doors
	doors.add_child(gate);gate.set_process(false);doors.doors.gate=gate
	check(doors.has_room("gate") and not doors.has_room("cage") and not doors.has_room("mouth"),"actual available gate room admitted; missing rooms not invented")
	actors[1].global_position=Vector3.ZERO
	for actor in actors:
		actor.add_to_group("pet")
		if actor!=actors[1]:actor.global_position=Vector3(100,0,100)
	doors._answered(gate,actors[1])
	check(gate.unlocked and gate.test_open and not gate.free,"actual knock opens test-only gate without permanent latch")
	gate.open=1.0
	var room=RR.new();room.place=host;room.box=AABB(Vector3(-3,-3,-3),Vector3(6,6,6));host.add_child(room)
	doors.rooms.gate=room
	check(DEV.run_code(main,2,DEV.WONDERLAND_KEYS_CODE).contains("off") and not PROOF.has_door_proof(main,actors[1],"red"),"second code toggles temporary proof off")
	doors._process(.01)
	check(gate.wide and gate.test_open and session.has_visitors(),"occupant retains safe exit; save/LAN blocked during unreleased preview")
	actors[1].global_position=Vector3(100,0,100)
	doors._process(.01)
	check(not gate.wide and not gate.unlocked and gate.test_open,"stays-open test gate closes after occupant leaves")
	gate.open=0.;doors._process(.01)
	check(not gate.test_open and not session.has_visitors(),"closed preview removes lease and allows normal save")
	check(PROOF.earned_door_proof(main,actors[1],"chess"),"toggle keeps real receipt")
	actors[0].global_position=Vector3.ZERO
	doors._answered(gate,actors[0])
	check(gate.unlocked and not gate.test_open and not session.has_visitors(),"genuine owner can normally unlock gate after preview")
	host.free()
	for actor in actors:actor.remove_from_group("pet")
	DEV.run_code(main,1,DEV.WONDERLAND_KEYS_CODE)
	DEV.run_code(main,2,DEV.WONDERLAND_KEYS_CODE)
	check(DEV.disable_all(main,1).contains("disabled") and not DEV.wonderland_keys(main,1) and not DEV.wonderland_keys(main,2),"disable all clears every test seat")
	check(not PROOF.has_door_proof(main,actors[1],"red") and PROOF.has_door_proof(main,actors[0],"gate"),"disable all does not strip earned keys")
	main.guest = true
	check(PROOF.owner_receipts(main,actors[0]).is_empty(),"guest local saved wallet cannot authorize host opening")
	main.guest = false
	main.in_cutscene = true
	check(PROOF.owner_receipts(main,actors[0]).is_empty(),"cutscene cannot admit doors")
	main.in_cutscene = false
	actors[0].prefix = "wrong"
	check(PROOF.owner_receipts(main,actors[0]).is_empty(),"invalid prefix cannot rely on wallet slot clamp")
	actors[0].prefix = "p1_"
	main.player(5).remote = true
	check(PROOF.owner_receipts(main,actors[4]).is_empty(),"unregistered guest seat denied")
	var net = NET.new()
	net.main = main
	net.mode = NET.Mode.HOST
	main.net = net
	check(PROOF.owner_receipts(main,actors[4]).is_empty(),"host without guest registration denied")
	# Existing authenticated roster boundary; not a physical ENet connection.
	net.guests[55] = {"slot":5}
	check(PROOF.owner_receipts(main,actors[4]) == [MARTY.XIANHE_ID],"registered remote seat reads only own authoritative receipt")
	check(not PROOF.has_door_proof(main,actors[4],"gate") and PROOF.has_door_proof(main,actors[4],"cage"),"remote registered receipt opens only mapped cage")
	net.guests.clear()
	check(PROOF.owner_receipts(main,actors[4]).is_empty(),"revoked guest cannot read retained wallet")
	main.player(2).leaving = true
	check(PROOF.owner_receipts(main,actors[1]).is_empty(),"leaving seat denied")
	main.player(2).leaving = false
	actors[1].prefix = "p1_"
	check(PROOF.owner_receipts(main,actors[1]).is_empty(),"forged controller prefix cannot borrow another seat")
	actors[1].prefix = "p2_"
	actors[1].puppet = true
	check(PROOF.owner_receipts(main,actors[1]).is_empty(),"puppet denied")
	actors[1].puppet = false
	var fake := Node3D.new()
	root.add_child(fake)
	check(PROOF.owner_receipts(fake,actors[0]).is_empty() and PROOF.owner_receipts(main,fake).is_empty(),"fake authority/actor denied")
	check(JSON.stringify(game.wallet_save()) == before,"all proof queries leave full wallets unchanged")
	print("WONDERLAND KEYS ",passed,"/",passed+failed)
	panel.free()
	main.net = null
	net.free()
	main.players.clear()
	for actor in actors:
		actor.free()
	fake.free()
	main.free()
	for child in root.get_node("Sfx").get_children():
		if child is AudioStreamPlayer or child is AudioStreamPlayer3D:
			child.stop(); child.stream = null
	for i in 20: await process_frame
	quit(1 if failed else 0)
