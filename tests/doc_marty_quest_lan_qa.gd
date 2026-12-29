extends SceneTree
class Seat extends RefCounted:
	var slot:=1
	var pet:Node3D
	var remote:=false
	var leaving:=false
	var map_notice
	var view:=Control.new()
	var cam:=Cam.new()
	var tag:=Label.new()
class Cam:
	var yaw:=0.
	func follow(_p):pass
class Swap:
	static func swap(_a,_b):pass
	static func stand_in(_p):return null
class World extends Node3D:
	var mine
	var jui
	var snow_ground
class Host extends Node3D:
	const HONEY_SWAP=Swap
	var level:Node3D
	var stiffles
	var players:Array=[]
	var extra_pets:Array=[]
	var folk
	var net
	var hud
	var weather
	var touch
	var story
	var quests
	var powerups:Array=[]
	var narrator
	var popups:=0
	var reactions:=0
	func powered_up(_p,_kind):popups+=1
	func react(_p,_line,_col):reactions+=1
	var exploration_map
	var in_cutscene:=false
	var guest:=false
	var state:=1
	var notices:Array=[]
	func is_playing()->bool:return true
	func has_mirror_assignments():return false
	func player(slot:int):
		for seat in players:
			if seat.slot==slot:return seat
		return null
	func free_slot():
		for i in range(1,6):
			if player(i)==null:return i
		return -1
	func menu_for(_slot:int):return null
	func _flash(t:String):notices.append(t)
	func _layout(_b):pass
	func _refresh_menu_pause():pass
	func all_pets():return players.map(func(s):return s.pet)+extra_pets
	func make_pet(slot:int):
		var p=load("res://scripts/pet.gd").new();p.setup(load("res://scripts/characters.gd").of(slot),"p%d_"%slot);p.controlled=true
		add_child(p);p.set_physics_process(false);p.global_position=Vector3(200,69,-450)
		return p
	func join(slot:int,device:=-1):
		var s:=Seat.new();s.slot=slot;s.remote=device>=300;s.pet=make_pet(slot);players.append(s)
		add_child(s.view);s.view.size=Vector2(640,360);add_child(s.tag)
		if slot==1:stiffles=s.pet
		return s
	func leave(s):
		players.erase(s);s.pet.queue_free();s.view.queue_free()
	func puppet_pet(n:String):
		for p in all_pets():
			if p.char_name==n:return p
		var p=make_pet(1 if n=="Stiffles" else 2);p.puppet=true;p.controlled=false;extra_pets.append(p);return p
	func become_guest(n):
		guest=true
		var s=player(1)
		var original=s.pet
		var p=puppet_pet(n)
		if p!=original:
			extra_pets.erase(p);original.controlled=false;original.puppet=true;extra_pets.append(original);s.pet=p
		p.puppet=true;p.set_physics_process(true)
	func stop_being_guest():guest=false

## Actual production NetCoop projection and authenticated RPC; scoped
## main fixture and source-authentic guide actors, not full campaign LAN.
var host:Host
var net
var role:String
var sync_dir:String
var passed:=0
var failed:=0
func _initialize():run.call_deferred()
func check(ok:bool,desc:String)->void:
	passed+=int(ok);failed+=int(not ok);print(("PASS " if ok else "FAIL ")+desc)
func mark(s:String)->void:
	var file:=FileAccess.open(sync_dir.path_join(s),FileAccess.WRITE);file.store_string(s)
func exists(s:String)->bool:return FileAccess.file_exists(sync_dir.path_join(s))
func wait_for(c:Callable,seconds:=45.)->bool:
	var start:=Time.get_ticks_msec()
	while not c.call() and Time.get_ticks_msec()-start<seconds*1000:await process_frame
	return c.call()
func setup()->void:
	host=Host.new();host.name="Main";root.add_child(host)
	host.level=World.new();host.add_child(host.level)
	var manor:=Node3D.new();manor.name="ScaryMansion";manor.position=Vector3(200,69,-450);host.level.add_child(manor)
	host.folk=load("res://scripts/folk.gd").new();host.folk.main=host
	var plan=load("res://scripts/rider_waite_guide_plan.gd")
	var guide=load("res://scripts/rider_waite_guides_actor.gd")
	var installed:Array=guide.install(host.folk)
	for g in installed:
		host.folk.remove_child(g);host.add_child(g);g.set_physics_process(false);g.set_process(false)
	check(installed.size()==2 and installed[0].get_meta("stable_character_id")=="professor_chan_temporal_molter","scoped exact original Guide source and stable identity")
	host.join(1)
	net=load("res://tests/old9_talisman_net_fixture.gd" if role=="old9" else "res://scripts/net_coop.gd").new().setup(host);host.net=net;host.add_child(net)
	var marty_runtime=load("res://scripts/story/marty_disturbance_runtime.gd").new().setup(host);host.add_child(marty_runtime);marty_runtime.set_physics_process(false)
func run()->void:
	role=OS.get_environment("JUI_LAN_ROLE");sync_dir=OS.get_environment("JUI_LAN_SYNC")
	var game=root.get_node("Game")
	game.reset();setup();await physics_frame;await physics_frame
	var runtime=load("res://scripts/jui_conversion_runtime.gd")
	if role=="host":
		game.jui_conversions.accept_doc_quest(1);game.marty_disturbance.accept(1)
		check(net.host(),"real protocol10 ENet host")
		mark("ready")
		check(await wait_for(func():return exists("old9_done")) and net.guests.is_empty() and host.player(2)==null,"actual prior protocol9 client rejected before seat admission")
		var joined:bool=await wait_for(func():return host.player(2)!=null and net.snow_remote_ready(2))
		check(joined,"authenticated current-build remote admitted")
		if not joined:quit(2);return
		var p=host.player(2).pet
		var doc=host.folk.by_name.get("Professor Chan the Temporal Molter")
		p.global_position=doc.global_position+Vector3(2,0,0);p.velocity=Vector3.ZERO
		await physics_frame;await physics_frame
		check(runtime.at_doc(host,p),"host sees genuine Doc in reach")
		mark("near")
		check(await wait_for(func():return exists("unowned_rejected")) and not game.marty_disturbance.row(2).has_talisman,"authenticated guest no-device use never grants ownership")
		check(await wait_for(func():return game.jui_conversions.row(2).doc_quest),"authenticated guest accepted Doc's quest through real private request")
		check(game.jui_conversions.row(2).tools.is_empty() and game.jui_conversions.row(2).parts.is_empty(),"no reward or recipe from quest acceptance")
		check(game.marty_disturbance.row(2).stage==0 and not game.marty_disturbance.row(2).has_talisman,"guest does not inherit host personal Marty progress or device")
		# Native state projection from an authoritative fixture action; actual
		# physical Marty interaction separately tested by its native test.
		game.marty_disturbance.accept(2)
		mark("accepted")
		check(await wait_for(func():return exists("guest_done")),"guest received and verified updated private state")
		check(game.jui_conversions.row(1).doc_quest and game.marty_disturbance.row(1).stage==1 and game.marty_disturbance.row(1).has_talisman and game.marty_disturbance.row(2).has_talisman,"host and guest own separate devices")
		mark("done")
	elif role=="old9":
		check(await wait_for(func():return exists("ready")),"new host ready before prior protocol test")
		check(net.join("127.0.0.1"),"prior protocol9 real ENet connection attempted")
		check(await wait_for(func():return net.mode==0 and net.my_slot<=0),"old protocol never assigned a seat")
		mark("old9_done")
	else:
		check(await wait_for(func():return exists("ready") and exists("old9_done")),"host ready and older client rejected")
		check(net.join("127.0.0.1"),"real protocol10 ENet connect")
		check(await wait_for(func():return net.is_guest() and exists("near")),"current-build guest welcomed")
		var projected=await wait_for(func():return runtime.valid_view(net.guest_jui) and net.guest_jui[1])
		check(projected,"bounded exact private projection")
		if not projected:net.stop();quit(2);return
		check(not net.guest_jui[0].doc_quest and net.guest_jui[2].stage==0 and not net.guest_jui[2].has_talisman,"no other-seat Doc/Marty private state or device")
		check(not net.request_jui("fake_kind","accept_doc"),"malformed quest request rejected")
		check(not net.request_jui("other_seat","use_talisman"),"client cannot send target or owner with use request")
		check(net.request_jui("","use_talisman"),"actual guest requests use without device")
		check(await wait_for(func():return net.guest_jui_result=="no_talisman" and not net.guest_jui[2].has_talisman),"authoritative response denies unowned talisman")
		mark("unowned_rejected")
		check(net.request_jui("","accept_doc"),"real guest requests Doc acceptance")
		check(not net.request_jui("","accept_doc"),"duplicate pending guest action rejected")
		check(await wait_for(func():return exists("accepted") and runtime.valid_view(net.guest_jui) and net.guest_jui[0].doc_quest and net.guest_jui[2].stage==1 and net.guest_jui[2].has_talisman),"combined host-private quest state and authenticated device delivered at guest")
		check(net.request_jui("","use_talisman"),"owner guest can submit actual device action")
		check(await wait_for(func():return net.guest_jui_result in ["busy","not_near_tear"] and net.guest_jui[2].has_talisman),"owned but no physically valid tear: refused, ownership retained")
		mark("guest_done")
		check(await wait_for(func():return exists("done")),"host finished")
	net.stop();host.folk.free();host.queue_free();await process_frame
	print("DOC MARTY LAN ",role," ",passed,"/",passed+failed)
	quit(0 if failed==0 else 1)
