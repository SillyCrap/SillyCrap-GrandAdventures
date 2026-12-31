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
	for d in PROOF.DOOR_IDS:
		check(PROOF.required_beast(d).is_empty() and not PROOF.has_door_proof(main,actors[0],d),"unassigned door stays closed: "+d)
	check(not PROOF.has_door_proof(main,actors[0],"forged") and not PROOF.has_door_proof(main,actors[0],MARTY.TRACE_ID),"unknown door and beast-as-door denied")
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
	check(not PROOF.has_door_proof(main,actors[4],"gate"),"remote registered receipt does not open unmapped door")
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
	print("WONDERLAND DOOR PROOF ",passed,"/",passed+failed)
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
