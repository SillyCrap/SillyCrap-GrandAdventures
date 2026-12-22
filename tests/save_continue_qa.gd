extends SceneTree
## Run twice with the SAME isolated XDG_DATA_HOME and explicit -- write / -- read.
## Refuses to touch an existing player save, and never uses the default profile.
const SAVE := "user://save.json"
const TRACE := "user://save-continue-qa-trace.json"
const FIRES := ["LanternPassFire","GlacierOverlookSpurFire","BeeCaveDryFloorFire","HoneyveinLowerWorksFire","WatchTerraceFire"]

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, reason: String) -> bool:
	if not ok:
		printerr("COLD SAVE QA FAIL: ",reason)
		quit(1)
	return ok

func run() -> void:
	var action := OS.get_cmdline_user_args()
	var profile := OS.get_environment("SAVE_QA_PROFILE")
	var physical_save := ProjectSettings.globalize_path(SAVE)
	if not check(action.size()==1 and action[0] in ["write","read"] and profile.begins_with("/tmp/") and
		physical_save.begins_with(profile+"/"),"must use a dedicated temporary profile"):return
	if action[0]=="write" and not check(not FileAccess.file_exists(SAVE),"write profile already has a save"):return
	var main = load("res://scenes/main.tscn").instantiate()
	main.force_mobile_budget = true
	root.add_child(main)
	current_scene=main
	for t in 420:
		if main.pause!=null and main.is_processing() and main.level.has_node(FIRES[4]):
			break
		await process_frame
	if not check(main.pause!=null and main.level.has_node(FIRES[4]),"live Main init and fire placement"):return
	var state = root.get_node("Game")
	if action[0]=="write":
		await _write(main,state)
	else:
		await _read(main,state)

func _write(main, state) -> void:
	main.start(4,0)
	await physics_frame
	var pot: Node3D = get_nodes_in_group("honey")[0]
	var pot_spot := pot.global_position
	var nugget: Area3D = get_nodes_in_group("gold")[0]
	nugget._on_body(main.player(1).pet)
	pot._on_body(main.player(2).pet)
	if not check(state.gold==1 and state.honey==1 and not nugget.visible,
		"real collectible handlers did not grant gold and honey"):return
	main.story.restore_map(3)
	main.exploration_map.restore(["lantern_town","west_pass","ice_canyon"])
	await process_frame
	var pads := []
	for i in 5:
		var fire = main.level.get_node(FIRES[i])
		state.set_checkpoint(fire.checkpoint_position(),i+1)
		var at: Vector3 = state.checkpoint_spawn_for(i+1)
		pads.append([at.x,at.y,at.z])
	main.open_menu(3)
	var menu = main.menu_for(3)
	menu.call("_show","game")
	var save_button: Button
	for b in menu.find_children("*","Button",true,false):
		if b.text=="Save Game":
			save_button=b
			break
	if not check(save_button!=null,"actual Save Game button missing"):return
	save_button.pressed.emit()
	if not check(FileAccess.file_exists(SAVE) and menu.toast.text.begins_with("Saved"),"actual Save Game button did not write"):return
	var report := FileAccess.open(TRACE,FileAccess.WRITE)
	report.store_string(JSON.stringify({"pads":pads,"gold":nugget.save_position_key(),"pot":[pot_spot.x,pot_spot.y,pot_spot.z]}))
	report.close()
	print("COLD SAVE WRITE PASS: actual menu wrote the adventure file with five seats")
	quit()

func _read(main, state) -> void:
	main.start(0,0)
	var trace := FileAccess.open(TRACE,FileAccess.READ)
	if not check(trace!=null and main.loaded,"separate process did not Continue from a save"):return
	var expected = JSON.parse_string(trace.get_as_text())
	if not check(state.gold==1 and state.honey==1 and main.story.save_map()==3,
		"shared pouch or exact quest map pieces changed after restart"):return
	var spot := Vector3(expected.pot[0],expected.pot[1],expected.pot[2])
	if not check(get_nodes_in_group("honey").all(func(p):return not p.global_position.is_equal_approx(spot)),
		"collected unique pot came back"):return
	var nugget: Area3D
	for p in get_nodes_in_group("gold"):
		if p.save_position_key()==expected.gold:
			nugget=p
			break
	if not check(nugget!=null and not nugget.visible and nugget.cooldown_to_save()>1.0,
		"repeatable nugget came back immediately or is missing"):return
	# Continue is solo at first. Reconnect four controllers through the regular
	# join entry, rather than the synthetic start-with-extras shortcut.
	for slot in range(1,6):
		var seat = main.player(1) if slot==1 else main.join(slot,100+slot)
		var p = expected.pads[slot-1]
		if not check(seat!=null and seat.pet.global_position.is_equal_approx(Vector3(p[0],p[1],p[2])),
			"P%d did not begin at its own saved fire after reconnecting"%slot):return
	nugget._process(46.0)
	if not check(nugget.visible,"repeatable gold stopped respawning after load"):return
	print("COLD SAVE READ PASS: continued in a new process, five reconnect checkpoints, gold cooldown, collected honey and map bits")
	quit()
