extends SceneTree
## Run through tests/title_online_coop_qa.sh (two separate real scene processes).
var sync_dir := ""
var saves: GDScript

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, reason: String) -> bool:
	if not ok:
		push_error(reason)
		quit(1)
	return ok

func note(name: String) -> void:
	var f := FileAccess.open(sync_dir.path_join(name),FileAccess.WRITE)
	f.store_string(name)
	f.close()

func awaits(condition: Callable, timeout := 35000) -> bool:
	var end := Time.get_ticks_msec()+timeout
	while not condition.call() and Time.get_ticks_msec()<end:
		await process_frame
	return bool(condition.call())

func game_after(old: int = 0) -> Node:
	if not await awaits(func(): return is_instance_valid(current_scene) and current_scene.get_instance_id()!=old and is_instance_valid(current_scene.pause) and current_scene.is_processing()):
		return null
	return current_scene

func run() -> void:
	sync_dir=OS.get_environment("COOP_TEST_SYNC")
	var role := OS.get_environment("COOP_TEST_ROLE")
	if not check(not sync_dir.is_empty() and role in ["host","guest"] and not OS.get_environment("XDG_DATA_HOME").is_empty(),
			"Use the provided test driver with disposable saves."):
		return
	saves=load("res://scripts/save_game.gd")
	var original := '{"gold":17,"honey":0,"checkpoint":[4,0,2]}'.to_utf8_buffer()
	var f := FileAccess.open("user://save.json",FileAccess.WRITE)
	f.store_buffer(original)
	f.close()
	change_scene_to_file("res://scenes/main.tscn")
	var g = await game_after()
	if not check(is_instance_valid(g) and not g.is_playing() and g.players.is_empty(),"Did not land on title."): return
	g._title_front.skip_intro()
	g._title_front.online_button.pressed.emit()
	await process_frame
	if not check(g.pause.is_open() and g.pause.page=="net" and g.pause.title_settings and not paused,
			"Online modal did not open at title or halted networking."): return
	if role=="host":
		g.pause.find_child("HostSavedAdventure",true,false).pressed.emit()
		await process_frame
		if not check(g._title_picker.visible and g._title_host_picker and g.net.mode==0,
				"Host should choose a save before opening a listener."): return
		g._title_picker.dismiss()
		await process_frame
		if not check(g.pause.is_open() and g.pause.page=="net" and not g._title_host_picker,
				"Cancel save selection did not return to the online panel."): return
		g.pause.find_child("HostNewAdventure",true,false).pressed.emit()
		await process_frame
		var name_box: LineEdit = g._title_picker.find_child("AdventureName",true,false)
		if not check(name_box!=null,"Hosting a new game did not ask for an adventure name."): return
		var old: int=g.get_instance_id()
		name_box.text="Co-op Ridge"
		name_box.text_submitted.emit(name_box.text)
		if not check(await awaits(func(): return is_instance_valid(g) and g.is_playing()),"Host did not start the new adventure."): return
		if not check(g.get_instance_id()==old,"Host unnecessarily rebuilt the campaign."): return
		if not check(await awaits(func(): return g.is_playing() and g.net.mode==1 and g.players.size()==1 and multiplayer_poll,10000),
				"Host did not start an existing ENet session after picking an adventure."): return
		if not check(saves.active_slot()!="legacy" and saves.exists(),"Named host adventure was not saved."): return
		if not check(g.net.finder!=null and g.net.finder.get_local_port()==g.net.FIND_PORT,
				"Host's discovery socket failed to bind."): return
		g.pause.open(1)
		g.pause._show("net")
		if not check(g.pause.is_open() and not paused,"The host world stopped on the Network Play page."): return
		if not check(not g.net._presence.visible,"The badge should not appear before a guest joins."): return
		note("host-ready")
		if not check(await awaits(func(): return g.net.guests.size()==1 and g.player(2)!=null and g.player(2).remote and g.net.snapshots>2,50000),
				"No remote seat joined the actual host scene."): return
		if not check(g.net._presence.visible and g.net._presence._title.text.contains("ONLINE") and g.net._presence.seat_text.contains("P2"),
				"Host did not show the corner badge after the guest joined."): return
		note("host-synced")
		if not check(await awaits(func(): return FileAccess.file_exists(sync_dir.path_join("guest-passed")),20000),
				"Guest did not finish its save isolation checks."): return
		print("TITLE ONLINE HOST PASS: hosted a new named save from title and served the remote seat while its network menu stayed open")
	else:
		if not check(await awaits(func(): return FileAccess.file_exists(sync_dir.path_join("host-ready")),55000),
				"Host never started."): return
		g.pause._join_network_address("127.0.0.1")
		g.pause._back()
		if not check(not g.pause.is_open() and not g.is_playing() and g.net.mode==0,
				"Back did not cancel pending title connection."): return
		g._title_front.online_button.pressed.emit()
		if not check(g.net.finder!=null and g.net.finder.get_local_port()!=g.net.FIND_PORT,
				"Guest used the host's fixed discovery port."): return
		if not check(await awaits(func(): return g.pause.net_games.get_child_count()==1,12000),
				"Host was not discovered and listed by the actual Nearby Games menu."): return
		var row := g.pause.net_games.get_child(0) as Button
		if not check(row.text.contains("1 playing") and not row.disabled,"The discovered lobby was not joinable."): return
		row.pressed.emit()
		if not check(await awaits(func(): return g.is_playing() and g.guest and g.net.my_slot==2 and g.net.snapshots>0,16000),
				"Selecting a discovered host did not enter the host world from title."): return
		if not check(g.net._presence.visible and g.net._presence.seat_text.contains("P2") and g.net._presence.seat_text.contains("(you)"),
				"Guest did not see their own slot in the online badge."): return
		if not check(g.players.size()==1 and g.player(1).pet.char_name==g.net.my_pet_name and not g.pause.is_open(),
				"Guest title root or seat was left in a bad state."): return
		if not check(not saves.save(g) and FileAccess.get_file_as_bytes("user://save.json")==original,
				"Guest overwrote its own save or could write the host's adventure."): return
		note("guest-passed")
		print("TITLE ONLINE GUEST PASS: canceled a manual join, discovered and joined the listed host from title, received the host seat and preserved local save")
	quit()
