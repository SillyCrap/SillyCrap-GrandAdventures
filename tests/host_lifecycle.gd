extends SceneTree
var sync_dir := ""
var checks := 0
func _initialize():
	run.call_deferred()
func check(value:bool,msg:String)->bool:
	if not value:
		push_error("FAIL REAL HOST "+msg)
		quit(1)
	else:
		checks+=1
		print("PASS REAL HOST "+msg)
	return value
func mark(name:String):
	var f=FileAccess.open(sync_dir.path_join(name),FileAccess.WRITE)
	f.store_string(name)
func seen(name:String)->bool:
	return FileAccess.file_exists(sync_dir.path_join(name))
func until(c:Callable,seconds:=20.0)->bool:
	var start=Time.get_ticks_msec()
	while not c.call() and Time.get_ticks_msec()-start<int(seconds*1000):
		await process_frame
	return bool(c.call())
func run():
	sync_dir=OS.get_environment("LAN_REAL_SYNC")
	if not check(not sync_dir.is_empty(),"disposable test data"):return
	change_scene_to_file("res://scenes/main.tscn")
	if not check(await until(func():return is_instance_valid(current_scene) and is_instance_valid(current_scene.get("pause")) and current_scene.is_processing(),100.),"actual title initialized"):return
	var g=current_scene
	g._title_front.skip_intro()
	g._title_front.online_button.pressed.emit()
	await process_frame
	if not check(g.pause.is_open() and g.pause.page=="net" and not paused,"actual title Online co-op menu"):return
	g.pause.find_child("HostNewAdventure",true,false).pressed.emit()
	await process_frame
	var name_box:LineEdit=g._title_picker.find_child("AdventureName",true,false)
	if not check(is_instance_valid(name_box),"actual new-save picker"):return
	name_box.text="LAN isolated lifecycle"
	name_box.text_submitted.emit(name_box.text)
	if not check(await until(func(): return g.is_playing() and g.players.size()==1 and g.net.mode==1 and multiplayer_poll,30.),"new game hosted with actual campaign and one local seat"):return
	var game = root.get_node("Game")
	game.add_gold(3,1)
	game.add_gold(11,2)
	var f=FileAccess.open(sync_dir.path_join("npc-count"),FileAccess.WRITE)
	f.store_string(str(g.folk.all.size()))
	f.close()
	mark("ready")
	if not check(await until(func():return g.net.guests.size()==1 and g.player(2)!=null,30.),"remote actor joins actual Main"):return
	var p=g.player(2)
	if not check(p.remote and p.device==302 and p.pet.controlled and p.pet.prefix=="p2_" and p.pet!=g.player(1).pet,"dedicated authoritative remote seat and actor"):return
	if not check(not p.view.visible and p.vp.render_target_update_mode==SubViewport.UPDATE_DISABLED,"remote viewport is not drawn or split onto host screen"):return
	g.open_menu(2)
	if not check(g.menu_for(2)==null,"local UI cannot open remote seat menu"):return
	Input.action_press("p2_start")
	await process_frame
	await process_frame
	Input.action_release("p2_start")
	if not check(g.menu_for(2)==null,"host local P2 key cannot pause remote player"):return
	g.pause.open(1)
	g.pause._show("net")
	if not check(g.pause.is_open() and not paused and not p.pet.menu_input_blocked,"host pause menu does not halt remote world"):return
	mark("joined")
	if not check(await until(func():return p.pet.forced.get("move",Vector3.ZERO).length()>.3,20.),"actual remote actor receives guest movement"):return
	mark("input")
	if not check(await until(func():return p.pet.forced.get("move",Vector3.ZERO)==Vector3.ZERO and seen("guest-paused"),10.),"guest pause returns actual actor input to neutral"):return
	mark("paused")
	if not check(await until(func():return p.pet.forced.get("move",Vector3.ZERO).length()>.3,10.),"actual remote actor receives resumed action input"):return
	mark("resumed")
	if not check(await until(func():return seen("guest-stopped") and g.net.guests.is_empty() and g.player(2)==null,10.),"actual remote disconnect immediately frees seat"):return
	if not check(g.player(1)!=null and g.player(1).pet.controlled and game.gold_for(1)==3 and game.gold_for(2)==11,"host and seat wallet progress retained"):return
	mark("left")
	if not check(await until(func(): return g.net.guests.size()==1 and g.player(2)!=null,20.),"rejoin immediately reuses P2 rather than another seat"):return
	if not check(g.player(2).remote and g.player(3)==null and g.player(2).pet.controlled and game.gold_for(2)==11,"correct remote identity and wallet after reconnect"):return
	mark("rejoined")
	if not check(await until(func():return seen("done"),15.),"wire guest received host wallet for correct seat and snapshots on reconnect"):return
	g.net.stop()
	if not check(g.net.guests.is_empty() and g.player(2)==null and g.player(1)!=null and g.net.mode==0,"stop hosting clears remotes without kicking local player"):return
	print("REAL HOST RESULT ",checks,"/",checks)
	quit()
