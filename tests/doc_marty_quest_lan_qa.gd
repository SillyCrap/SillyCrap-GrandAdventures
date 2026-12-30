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
func wait_for(c:Callable,seconds:=90.)->bool:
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
	var net_path="res://tests/old9_talisman_net_fixture.gd" if role=="old9" else "res://tests/old10_stabilization_net_fixture.gd" if role=="old10" else "res://tests/old11_fengxi_receipt_net_fixture.gd" if role=="old11" else "res://tests/old12_xianhe_receipt_net_fixture.gd" if role=="old12" else "res://tests/old13_xianhe_receipt_net_fixture.gd" if role=="old13" else "res://scripts/net_coop.gd"
	net=load(net_path).new().setup(host);host.net=net;host.add_child(net)
	var marty_runtime=load("res://scripts/story/marty_disturbance_runtime.gd").new().setup(host);host.add_child(marty_runtime);marty_runtime.set_physics_process(false)
func run()->void:
	role=OS.get_environment("JUI_LAN_ROLE");sync_dir=OS.get_environment("JUI_LAN_SYNC")
	var game=root.get_node("Game")
	game.reset();setup();await physics_frame;await physics_frame
	var runtime=load("res://scripts/jui_conversion_runtime.gd")
	if role=="host":
		game.jui_conversions.accept_doc_quest(1)
		# Explicit saved-row fixture, not a capture grant from this LAN
		# harness. Real actor receipt tested separately in native scope.
		game.marty_disturbance.restore_row(1,{"stage":1,"has_talisman":true,"stabilized_ids":["niu_hu_crushing_chasm"]})
		check(game.marty_disturbance.has_stabilized_niu(1) and not game.marty_disturbance.has_stabilized_fengxi(1),"existing host saved personal Niu Hu-only receipt fixture")
		check(net.host(),"real protocol14 ENet host")
		mark("ready")
		check(await wait_for(func():return exists("old9_done")) and net.guests.is_empty() and host.player(2)==null,"actual historical protocol9 client rejected before seat admission")
		check(await wait_for(func():return exists("old10_done")) and net.guests.is_empty() and host.player(2)==null,"actual historical protocol10 client rejected before seat admission")
		check(await wait_for(func():return exists("old11_done")) and net.guests.is_empty() and host.player(2)==null,"actual historical protocol11 client rejected before seat admission")
		check(await wait_for(func():return exists("old12_done")) and net.guests.is_empty() and host.player(2)==null,"actual prior protocol12 client rejected before seat admission")
		check(await wait_for(func():return exists("old13_done")) and net.guests.is_empty() and host.player(2)==null,"actual prior protocol13 client rejected before seat admission")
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
		check(game.marty_disturbance.row(2).stage==0 and not game.marty_disturbance.row(2).has_talisman and not game.marty_disturbance.has_stabilized_niu(2) and not game.marty_disturbance.has_stabilized_fengxi(2),"guest does not inherit host personal Marty progress, device or receipt")
		# Native state projection from an authoritative fixture action; actual
		# physical Marty interaction separately tested by its native test.
		game.marty_disturbance.accept(2)
		mark("accepted")
		check(await wait_for(func():return exists("guest_device_checked")) and not game.marty_disturbance.has_stabilized_niu(2),"guest personal device receipt remains empty after normal acceptance/use")
		game.marty_disturbance.restore_row(2,{"stage":1,"has_talisman":true,"stabilized_ids":["tusker_boar_demon_fengxi"]})
		mark("guest_fengxi_saved")
		check(await wait_for(func():return exists("guest_fengxi_checked")) and game.marty_disturbance.has_stabilized_fengxi(2) and not game.marty_disturbance.has_stabilized_niu(2) and not game.marty_disturbance.has_stabilized_fengxi(1),"guest independently owns saved Fengxi-only receipt, no host change")
		game.marty_disturbance.restore_row(2,{"stage":1,"has_talisman":true,"stabilized_ids":["niu_hu_crushing_chasm","tusker_boar_demon_fengxi"]})
		mark("guest_saved_receipt")
		check(await wait_for(func():return exists("guest_both_checked")) and game.marty_disturbance.row(2).stabilized_ids==["niu_hu_crushing_chasm","tusker_boar_demon_fengxi"],"host authoritative previous canonical both retain old IDs")
		game.marty_disturbance.restore_row(2,{"stage":1,"has_talisman":true,"stabilized_ids":["shadow_wing_crane_xianhe"]})
		mark("guest_xianhe_saved")
		check(await wait_for(func():return exists("guest_xianhe_checked")) and game.marty_disturbance.has_stabilized_xianhe(2) and not game.marty_disturbance.has_stabilized_niu(2) and not game.marty_disturbance.has_stabilized_fengxi(2) and not game.marty_disturbance.has_stabilized_xianhe(1),"guest independent saved Xianhe-only row, no host or old ID inheritance")
		game.marty_disturbance.restore_row(2,{"stage":1,"has_talisman":true,"stabilized_ids":["niu_hu_crushing_chasm","tusker_boar_demon_fengxi","shadow_wing_crane_xianhe"]})
		mark("guest_all_saved")
		check(await wait_for(func():return exists("guest_done")),"guest received and verified own updated private state")
		check(game.jui_conversions.row(1).doc_quest and game.marty_disturbance.row(1).stage==1 and game.marty_disturbance.row(1).has_talisman and game.marty_disturbance.row(2).has_talisman and game.marty_disturbance.has_stabilized_niu(1) and not game.marty_disturbance.has_stabilized_fengxi(1) and game.marty_disturbance.has_stabilized_niu(2) and game.marty_disturbance.has_stabilized_fengxi(2) and game.marty_disturbance.has_stabilized_xianhe(2) and not game.marty_disturbance.has_stabilized_xianhe(1),"host own Niu Hu-only row and guest own canonical all three saved personal receipts")
		mark("done")
	elif role in ["old9","old10","old11","old12","old13"]:
		check(await wait_for(func():return exists("ready")),"new host ready before prior protocol test")
		check(net.join("127.0.0.1"),"prior "+role+" real ENet connection attempted")
		check(await wait_for(func():return net.mode==0 and net.my_slot<=0),"old protocol never assigned a seat")
		mark(role+"_done")
	else:
		check(await wait_for(func():return exists("ready") and exists("old9_done") and exists("old10_done") and exists("old11_done") and exists("old12_done") and exists("old13_done")),"host ready and older client rejected")
		check(net.join("127.0.0.1"),"real protocol14 ENet connect")
		var welcomed=await wait_for(func():return net.is_guest() and exists("near"))
		check(welcomed,"current-build guest welcomed")
		if not welcomed:net.stop();quit(2);return
		var projected=await wait_for(func():return runtime.valid_view(net.guest_jui) and net.guest_jui[1])
		check(projected,"bounded exact private projection")
		if not projected:net.stop();quit(2);return
		check(not net.guest_jui[0].doc_quest and net.guest_jui[2].stage==0 and not net.guest_jui[2].has_talisman and net.guest_jui[2].stabilized_ids.is_empty(),"no other-seat Doc/Marty private state, device or stabilized receipt")
		check(not net.request_jui("fake_kind","accept_doc"),"malformed quest request rejected")
		check(not net.request_jui("other_seat","use_talisman"),"client cannot send target or owner with use request")
		check(net.request_jui("","use_talisman"),"actual guest requests use without device")
		check(await wait_for(func():return net.guest_jui_result=="no_talisman" and not net.guest_jui[2].has_talisman),"authoritative response denies unowned talisman")
		mark("unowned_rejected")
		check(net.request_jui("","accept_doc"),"real guest requests Doc acceptance")
		check(not net.request_jui("","accept_doc"),"duplicate pending guest action rejected")
		check(await wait_for(func():return exists("accepted") and runtime.valid_view(net.guest_jui) and net.guest_jui[0].doc_quest and net.guest_jui[2].stage==1 and net.guest_jui[2].has_talisman and net.guest_jui[2].stabilized_ids.is_empty()),"combined host-private quest state and authenticated device delivered, no unearned receipt")
		check(net.request_jui("","use_talisman"),"owner guest can submit actual device action")
		check(await wait_for(func():return net.guest_jui_result in ["busy","not_near_tear"] and net.guest_jui[2].has_talisman),"owned but no physically valid tear: refused, ownership retained")
		mark("guest_device_checked")
		check(await wait_for(func():return exists("guest_fengxi_saved") and runtime.valid_view(net.guest_jui) and net.guest_jui[2].stabilized_ids==["tusker_boar_demon_fengxi"]),"actual guest private existing own Fengxi-only projection; no inherited Niu Hu")
		check(not net.request_jui("tusker_boar_demon_fengxi","capture"),"client cannot submit arbitrary Fengxi receipt/capture grant")
		mark("guest_fengxi_checked")
		check(await wait_for(func():return exists("guest_saved_receipt") and runtime.valid_view(net.guest_jui) and net.guest_jui[2].stabilized_ids==["niu_hu_crushing_chasm","tusker_boar_demon_fengxi"]),"existing authenticated own both canonical saved receipts project privately")
		check(not net.request_jui("niu_hu_crushing_chasm","capture"),"client cannot submit arbitrary beast receipt or capture grant")
		check(net.request_jui("","use_talisman"),"actual same-build guest submits deliberate replay request")
		check(await wait_for(func():return net.guest_jui_result=="locked" and net.guest_jui[2].stabilized_ids==["niu_hu_crushing_chasm","tusker_boar_demon_fengxi"] and net.guest_jui[2].has_talisman),"actual host refuses already stabilized replay, retains permanent own device")
		mark("guest_both_checked")
		check(await wait_for(func():return exists("guest_xianhe_saved") and runtime.valid_view(net.guest_jui) and net.guest_jui[2].stabilized_ids==["shadow_wing_crane_xianhe"]),"actual own Xianhe-only private projection, no inherited other receipt")
		check(not net.request_jui("shadow_wing_crane_xianhe","capture"),"client cannot submit arbitrary Xianhe receipt or capture grant")
		mark("guest_xianhe_checked")
		check(await wait_for(func():return exists("guest_all_saved") and runtime.valid_view(net.guest_jui) and net.guest_jui[2].stabilized_ids==["niu_hu_crushing_chasm","tusker_boar_demon_fengxi","shadow_wing_crane_xianhe"]),"actual own all three canonical saved receipt projection")
		check(net.request_jui("","use_talisman"),"same-build guest submits actual deliberate replay request")
		check(await wait_for(func():return net.guest_jui_result=="locked" and net.guest_jui[2].stabilized_ids==["niu_hu_crushing_chasm","tusker_boar_demon_fengxi","shadow_wing_crane_xianhe"] and net.guest_jui[2].has_talisman),"host refuses actual replay and keeps own all three canonical IDs")
		mark("guest_done")
		check(await wait_for(func():return exists("done")),"host finished")
	net.stop();host.folk.free();host.queue_free();await process_frame
	print("DOC MARTY LAN ",role," ",passed,"/",passed+failed)
	quit(0 if failed==0 else 1)
