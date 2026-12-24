extends SceneTree
## Exact DevCheats session, real Pet, authentic boss/creature scenes and
## actual inventory page. Small independent physical practice chamber.
class TestCam extends RefCounted:
	func follow(_pet):pass
	func snap():pass
class TestSeat extends RefCounted:
	var slot:int
	var pet:Node3D
	var cam=TestCam.new()
	var remote:=false
	var leaving:=false
class TestMain extends Node3D:
	var players:Array=[]
	var guest:=false
	var net:Variant=null
	var state:=1
	var in_cutscene:=false
	func player(slot:int):
		for p in players:
			if p.slot==slot:return p
		return null
	func menu_for(_slot:int):return null
	func local_split_menu_mode()->bool:return false
	func impact(_at:Vector3,_force:float):pass
	func is_playing()->bool:return true
var passed:=0
var failed:=0
func check(ok:bool,message:String):
	if ok:passed+=1;print("PASS ",message)
	else:failed+=1;push_error("FAIL "+message)
func _initialize():run.call_deferred()
func create_pet(main:Node3D,slot:int,who:String,at:Vector3):
	var p=load("res://scripts/pet.gd").new();p.setup(who,"p%d_"%slot);p.disable_mode=CollisionObject3D.DISABLE_MODE_KEEP_ACTIVE;p.process_mode=Node.PROCESS_MODE_DISABLED
	main.add_child(p);p.global_position=at
	var seat=TestSeat.new();seat.slot=slot;seat.pet=p;main.players.append(seat);return p
func run():
	var dev=load("res://scripts/dev_cheats.gd")
	var menu_script=load("res://scripts/pause_menu.gd")
	if not dev or not menu_script:quit(2);return
	var main=TestMain.new();main.name="Main";root.add_child(main)
	var p1=create_pet(main,1,"stiffles",Vector3(3,5,7));var p2=create_pet(main,2,"larry",Vector3(6,5,7))
	var game=root.get_node("Game");game.award_tarot(1,1);game.add_gold(5,1);game.add_honey(1,2)
	var original_cards=game.tarot_save();var original_gold=game.gold_for(1);var original_honey=game.honey_for(1)
	var original_at:Vector3=p1.global_position;var original_second_at:Vector3=p2.global_position
	var menu=menu_script.new();menu.process_mode=Node.PROCESS_MODE_DISABLED;menu.main=main;menu.by_slot=1;root.add_child(menu)
	var page=menu._inventory_page();menu.add_child(page);menu._refresh_tarot()
	check(not menu.dev_tarot_activate.visible and not menu.dev_beast_activate.visible and not menu.dev_test_return.visible and not menu.dev_test_restart.visible,"Normal inventory has no developer buttons")
	check(not dev.test_enabled(main,1,"tarot") and not dev.can_activate(main,1,"tarot",1),"default locked test actions")
	check(not dev.opt_in(main,2) and dev.opt_in(main,1),"P1 owns developer opt-in")
	dev.run_code(main,1,dev.TAROT_CODE);menu._refresh_tarot()
	check(dev.tarot_preview(main,1) and not menu.dev_tarot_activate.visible,"TAROTALL is art preview, never boss activation")
	dev.run_code(main,1,dev.TAROT_TEST_CODE);menu._refresh_tarot()
	check(dev.test_enabled(main,1,"tarot") and not dev.test_enabled(main,2,"tarot") and menu.dev_tarot_activate.visible,"Tarot test button only for the opted-in seat")
	# Carousel contains negative/final reward IDs too. Select actual first boss.
	for i in menu.tarot_album.cards.size():
		if int(menu.tarot_album.cards[i].id)==1:menu.tarot_album._select(i);break
	check(not menu.dev_tarot_activate.disabled and menu.dev_tarot_activate.text.contains("#1"),"Actual #1 is selectable for developer combat")
	check(not dev.can_activate(main,1,"tarot",0) and not dev.can_activate(main,1,"tarot",16),"Reward-only/missing assets cannot spawn")
	check(not dev.activate_test(main,2,"tarot",1).is_empty(),"Other seat cannot launch P1 test")
	main.in_cutscene=true
	check(not dev.activate_test(main,1,"tarot",1).is_empty(),"Cannot interrupt a story scene")
	main.in_cutscene=false
	check(dev.activate_test(main,1,"tarot",1).is_empty(),"Actual #1 test spawns through authorized developer session")
	var session=main.get_node(dev.SESSION_NAME);var arena=session.practice_visits[1].arena;var boss=arena.actor
	check(dev.practice_active(main,1) and session.has_visitors() and p1.global_position.distance_to(arena.global_position)<12.0,"Physical test arena position and SaveGame guard")
	check(p1.has_meta("dev_encounter_practice") and not p2.has_meta("dev_encounter_practice"),"Practice isolation is per seat")
	check(not load("res://scripts/save_game.gd").save(main,"user://dev-encounter-proof.json"),"Actual SaveGame refuses to save a practice visit")
	check(p2.global_position==original_second_at and boss.model!=null and boss.anim!=null,"No other player moved; actual native boss model/animation")
	menu._refresh_tarot();check(menu.dev_test_return.visible and menu.dev_test_restart.visible and not menu.dev_tarot_activate.visible,"Only restart and return actions remain in active Tarot test")
	# Real Pet _hit_folk deliberate ram interface, near real collider. Passive and duplicate rejected.
	p1.global_position=boss.global_position+Vector3(0,0,1.6);p1.facing=Vector3.FORWARD;p1.charging=1.0
	await physics_frame
	# Actual animation source timing follows the authoritative combat clock.
	await physics_frame;await physics_frame
	check(boss.motion_clip==&"Toxic_Brew_Preview" and boss.anim.speed_scale<1.,"Brew animation retimed to telegraphed impact")
	p1.menu_input_blocked=true
	await physics_frame;await physics_frame
	var paused_time:float=boss.anim.current_animation_position
	var paused_phase:String=boss.battle.snapshot().phase
	for i in 15:await physics_frame
	check(boss.clip_paused and absf(boss.anim.current_animation_position-paused_time)<.003 and boss.battle.snapshot().phase==paused_phase,"Local pause freezes native animation and combat together")
	p1.menu_input_blocked=false
	for i in 80:
		await physics_frame
		if boss.motion_resolved:break
	check(boss.motion_resolved and absf(boss.anim.current_animation_position-boss.impact_pose)<.065,"Source key pose coincides with actual battle resolve after resume")
	var before:float=boss.battle.snapshot().health
	check(not boss.accept_player_ram(p1,p1.facing,1.4,p1.snow_ram_epoch),"Passive attack rejected")
	p1._snow_ram_begin("charge");p1.charging=1.0
	check(not boss.accept_player_ram(p2,p1.facing,1.4,p1.snow_ram_epoch),"Wrong seat collision rejected")
	p1._hit_folk(boss,7.0)
	check(boss.battle.snapshot().health<before,"Real Pet deliberate ram reduces test boss health")
	check(boss.hit_popup.visible and boss.hit_time>0. and not boss.flashed.is_empty(),"Verified ram shows actual damage feedback on native mesh")
	for i in 22:await physics_frame
	check(not boss.hit_popup.visible and boss.flashed.is_empty(),"Hit accent clears without altering the original surface")
	var once:float=boss.battle.snapshot().health; p1._hit_folk(boss,7.0)
	check(boss.battle.snapshot().health==once,"One hit per physical gesture")
	check(not dev.restart_test(main,2).is_empty(),"Other seat cannot restart P1 practice")
	var old_arena=arena
	check(dev.restart_test(main,1).is_empty(),"Same practice encounter restarts without leaving the adventure session")
	check(session.practice_visits[1].arena!=old_arena and not old_arena.is_inside_tree() and session.practice_visits[1].arena.actor.battle.snapshot().health==100.,"Restart removes old chamber and restores full test boss health")
	check(session.practice_visits[1].position==original_at and p2.global_position==original_second_at,"Restart retains original return anchor and other seat")
	check(dev.disable_all(main,2).contains("Only"),"P2 cannot master-reset P1 session")
	check(dev.disable_all(main,1).contains("disabled") and p1.global_position==original_at,"Master reset returns actual tester safely")
	check(not p1.has_meta("dev_encounter_practice"),"Practice isolation cleared on return")
	menu._refresh_tarot();check(not menu.dev_tarot_activate.visible and not menu.dev_test_return.visible and not dev.tarot_preview(main,1) and not session.has_visitors(),"Master reset clears preview/test flags and hides buttons")
	check(game.tarot_save()==original_cards and game.gold_for(1)==original_gold and game.honey_for(1)==original_honey,"Campaign cards and wallet unchanged")
	dev.opt_in(main,1);dev.run_code(main,1,dev.TAROT_TEST_CODE);dev.run_code(main,2,dev.TAROT_TEST_CODE)
	check(dev.activate_test(main,1,"tarot",1).is_empty() and dev.activate_test(main,2,"tarot",2).is_empty(),"Two seats activate independent actual #1 and #2 practice encounters")
	var boss2:Node3D=session.practice_visits[2].arena.actor
	check(boss2.model!=null and boss2.anim!=null and p1.global_position.distance_to(p2.global_position)>35.,"Independent arena bounds and authentic #2 source")
	p2.global_position=boss2.global_position+Vector3(0,0,2.4);p2.facing=Vector3.FORWARD
	await physics_frame
	p2._snow_ram_begin("charge");p2.charging=1.0
	var collision=p2.move_and_collide(Vector3.FORWARD*2.0)
	check(collision!=null and collision.get_collider()==boss2,"Actual player body collides with fitted #2 test collider")
	if collision and collision.get_collider()==boss2:p2._hit_folk(boss2,7.0)
	check(boss2.battle.snapshot().health<100.0,"Real physical collider dispatch hits #2 test health")
	dev.disable_all(main,1)
	check(p1.global_position==original_at and p2.global_position==original_second_at and not session.has_visitors(),"One-click reset returns both independently and clears save guard")
	await process_frame
	dev.opt_in(main,1);dev.run_code(main,1,dev.TAROT_TEST_CODE);dev.run_code(main,1,dev.ROSTER_CODE)
	check(session.force_roster and dev.can_activate(main,1,"tarot",3),"New authentic Wasp Queen #3 is available only in practice")
	check(dev.activate_test(main,1,"tarot",3).is_empty(),"Actual Swarm Blight Queen developer encounter")
	var wasp=session.practice_visits[1].arena.actor
	check(wasp.model!=null and wasp.anim.has_animation("Six_Wing_Razor_Surge_Preview") and wasp.anim.has_animation("Venom_Stinger_Dive_Preview"),"Six-wing razor and stinger native source motions present")
	var initial_wasp:Vector3=wasp.global_position
	for i in 32:await physics_frame
	check(wasp.anim.has_animation("Flight_Advance_Preview") and wasp.approaching and wasp.global_position.distance_to(initial_wasp)>.6 and wasp.markers.is_empty(),"Real Wasp flight advances its physical body before a fixed telegraph")
	p1.global_position=wasp.global_position+Vector3(0,0,3.8)
	await physics_frame;await physics_frame
	check(wasp.battle.snapshot().attack=="six_wing_razor_surge" and wasp.markers.size()>0 and not wasp.approaching,"Actual battle clock starts Wasp's fixed-direction telegraph after flight")
	var fixed_at:Vector3=wasp.global_position
	for i in 7:await physics_frame
	check(wasp.global_position==fixed_at,"Attack origin stays fixed during telegraph")
	p1.global_position=wasp.global_position+Vector3(0,0,1.8);p1.facing=Vector3.FORWARD;p1._snow_ram_begin("charge");p1.charging=1.0
	p1._hit_folk(wasp,8.0);check(wasp.battle.snapshot().health<100.,"Wasp actual Pet ram accepted in test")
	for i in range(4):
		p1._snow_ram_begin("charge");p1.charging=1.0;p1._hit_folk(wasp,8.0)
	check(wasp.defeated and wasp.anim.current_animation=="Defeat_Preview","Actual Wasp native defeat clip plays after verified rams")
	for i in 122:await physics_frame
	check(wasp.defeated and not wasp.anim.is_playing(),"Wasp defeat stays settled instead of reverting to idle")

	dev.disable_all(main,1)
	check(not session.force_roster and not dev.test_enabled(main,1,"tarot") and not dev.practice_active(main,1),"Master reset also clears roster and Wasp practice")
	dev.opt_in(main,1);dev.run_code(main,1,dev.TAROT_CODE);dev.run_code(main,2,dev.TAROT_CODE)
	var cheat_page=menu._dev_cheats_page();menu.add_child(cheat_page);menu._dev_refresh()
	var disable_button=cheat_page.find_child("DisableAllCheats",true,false)
	check(disable_button!=null and disable_button.visible and disable_button.focus_mode==Control.FOCUS_ALL,"Actual one-click master reset is a focusable cheat-menu button")
	disable_button.pressed.emit()
	check(not dev.tarot_preview(main,1) and not dev.tarot_preview(main,2) and not dev.available(main,1),"Actual Disable All Cheats button clears all active seat previews and opt-in")
	dev.opt_in(main,1);dev.run_code(main,1,dev.BEAST_TEST_CODE);menu._refresh_tarot()
	check(menu.dev_beast_choice.visible and menu.dev_beast_activate.visible and not menu.dev_tarot_activate.visible,"Dimension beast controls independent from Tarot")
	var beasts:Array=dev.beast_catalog();check(beasts.size()==5,"Five authentic beast choices")
	menu.page="inventory"
	check(menu.dev_beast_choice is Button and not menu.dev_beast_choice is OptionButton,"Creature selector does not open a global popup")
	menu._fragment_use.disabled=true;menu._fragment_stop.hide();menu._link_inventory_practice_controls()
	check(menu.tarot_album.flip_button.get_node_or_null(menu.tarot_album.flip_button.focus_neighbor_bottom)==menu.dev_beast_choice,"Refresh preserves active cheat focus instead of jumping past it")
	check(menu.dev_beast_activate.get_node_or_null(menu.dev_beast_activate.focus_neighbor_bottom)==menu._inventory_back,"Disabled map stock does not trap controller focus")
	menu._split_move(menu.dev_beast_choice,Vector2i.RIGHT)
	check(menu.dev_beast_index==1 and menu.dev_beast_choice.text.contains(str(beasts[1].name)),"Seat-local controller right cycles real creature")
	menu._split_move(menu.dev_beast_choice,Vector2i.LEFT)
	check(menu.dev_beast_index==0,"Controller left cycles back")
	menu._split_move(menu.dev_beast_choice,Vector2i.LEFT)
	check(menu.dev_beast_index==4,"Controller left wraps to final creature")
	menu.dev_beast_choice.pressed.emit()
	check(menu.dev_beast_index==0,"Button press/touch cycles without a global popup")
	if not beasts.is_empty():
		var id:String=beasts[0].id
		check(dev.activate_test(main,1,"beast",id).is_empty(),"Selected actual capture beast in physical practice chamber")
		check(dev.practice_active(main,1) and session.practice_visits[1].arena.actor.model!=null,"Actual beast model in dev arena only")
		check(dev.demo_capture(main,1).contains("after"),"Cannot demonstrate capture before private defeat")
		check(dev.restart_test(main,1).is_empty() and session.practice_visits[1].arena.actor.row.id==id,"Same beast restarts instead of losing selection")
		check(session.practice_visits[1].position==original_at,"Beast restart preserves adventure return anchor")
		dev.disable_all(main,1)
		check(not dev.practice_active(main,1) and p1.global_position==original_at,"Master reset safely exits beast test")
	check(game.tarot_save()==original_cards and game.gold_for(1)==original_gold and game.honey_for(1)==original_honey,"No dev capture ownership or campaign rewards")
	main.guest=true;check(not dev.opt_in(main,1) and not dev.can_activate(main,1,"tarot",1),"Guest/online denied")
	main.queue_free();menu.queue_free();await process_frame
	print("DEV ENCOUNTERS %d passed / %d failed"%[passed,failed]);quit(1 if failed else 0)
