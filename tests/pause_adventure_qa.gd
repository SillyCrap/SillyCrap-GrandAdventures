extends SceneTree
## Actual Main pause entry point, controller events, live shared state and
## independent per-seat pages. Only the disposable QA save is used.
var passed := 0
var failed := 0
var g: Node
var shots := ""
func _initialize() -> void: run.call_deferred()
func expect(ok: bool, label: String) -> void:
	if ok: passed+=1; print("PASS ",label)
	else: failed+=1; push_error(label)
func pad(device: int, index: JoyButton) -> void:
	for down in [true,false]:
		var e:=InputEventJoypadButton.new(); e.device=device; e.button_index=index; e.pressed=down; e.pressure=float(down); root.push_input(e,true)
func frames(n:=3) -> void:
	for i in n: await process_frame
func capture(name_: String) -> void:
	if shots.is_empty() or DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image(); print("CAPTURE ",name_," ",image.save_png(shots.path_join(name_+".png")))
func settle_turn(menu) -> void:
	var deadline := Time.get_ticks_msec()+1500
	while is_instance_valid(menu) and menu.page_flipping and Time.get_ticks_msec()<deadline: await process_frame
	if is_instance_valid(menu): expect(not menu.page_flipping,"card turn settles for seat %d"%menu.by_slot)
	await frames()
func select(menu, owner: int, target: Button) -> void:
	if g.local_split_menu_mode(): menu.remembered_focus=target
	else: target.grab_focus()
	pad(owner,JOY_BUTTON_A)
	await settle_turn(menu)
func layout_ok(m) -> bool:
	var row:=m.pages[m.page] as Control
	var r: Rect2=m.fit_rect
	var list:=row.find_child("List",true,false) as Control
	if list:
		var scale:Vector2=m.root_box.scale
		var dims:=list.get_combined_minimum_size()*scale
		if dims.x>r.size.x+.5 or dims.y>r.size.y+1.: return false
		if m.page in ["main","inventory","journal"]:
			var settled:=minf(1.,minf(r.size.x/(list.get_combined_minimum_size().x+48.),r.size.y/(list.get_combined_minimum_size().y+60.)))
			if scale.x<settled*.9: return false
	return r.grow(2).encloses(m.root_box.get_global_rect()) and m.root_box.clip_contents
func run() -> void:
	shots=OS.get_environment("PAUSE_SHOTS")
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	if not shots.is_empty(): root.size=Vector2i(1280,720); root.disable_3d=true
	g=load("res://scenes/main.tscn").instantiate(); g.force_mobile_budget=true
	root.add_child(g); current_scene=g
	while g.pause==null or not g.is_processing(): await process_frame
	g.start(0,0)
	await frames(8)
	if not shots.is_empty():
		for pl in g.players: pl.vp.disable_3d=true
	var game_state=root.get_node("Game"); game_state.honey=7; game_state.gold=32
	g.story.restore_map(3)
	g.quests.restore({"delivery":{"stage":"on","seat":2},"hat":{"stage":"done","seat":1}})
	g.quests.rocco_job.restore(2,3)
	g.exploration_map.restore(["lantern_town","west_pass","jade_valley"])
	g.exploration_map._markers[1]="lantern_town"
	g.exploration_map._pending_plates[1]="jade_valley"
	g.open_menu(1); await frames()
	await create_timer(.4,true).timeout
	var m=g.menu_for(1)
	expect(paused and m.remembered_focus.name=="ResumeButton" and layout_ok(m),"solo pause starts focused on Resume and fits its seat")
	await capture("01 - Pause - Field Guide")
	pad(0,JOY_BUTTON_DPAD_DOWN); await frames()
	expect(root.gui_get_focus_owner()==m.checkpoint_button,"one down from Resume reaches checkpoint")
	pad(0,JOY_BUTTON_DPAD_DOWN); await frames()
	expect(root.gui_get_focus_owner()==m.menu_buttons.map,"second down reaches the Map")
	pad(0,JOY_BUTTON_DPAD_RIGHT); await frames()
	expect(root.gui_get_focus_owner()==m.menu_buttons.inventory,"right reaches Inventory in the category grid")
	pad(0,JOY_BUTTON_A); await frames(); await create_timer(.4,true).timeout
	expect(m.page=="inventory" and m._inventory.honey.value.text=="7" and m._inventory.gold.value.text=="32" and m._inventory.map.value.text=="2 / 3","inventory shows actual shared pouch, gold and story fragments")
	expect(m._inventory.cargo.detail.text.contains("Bo's honey crate") and layout_ok(m),"inventory reflects the solo host temporarily carrying absent seats' quest cargo")
	await capture("02 - Inventory")
	var fragment_mask:int=g.story.save_map()
	g.quest_compass.restore(null,0); m._refresh_adventure()
	expect(m._fragment_use.disabled and m._inventory.fragments.value.text=="0" and m._inventory.map.value.text=="2 / 3","zero usable fragments cannot open chooser even with permanent clues")
	g.quest_compass.credit_story(0,g.player(1).pet); m._refresh_adventure()
	expect(m._fragment_use.disabled and m._inventory.fragments.value.text=="0","story callbacks do not mint usable fragments")
	g.quest_compass.credit_purchase(1); m._refresh_adventure()
	expect(not m._fragment_use.disabled and m._inventory.fragments.value.text=="1" and m._fragment_slots[0].modulate==Color.WHITE and m._fragment_slots[2].modulate!=Color.WHITE,"permanent clue art and one usable fragment are separate")
	await select(m,0,m._fragment_use)
	expect(m.page=="track_quest" and m._track_buttons.story.visible and m._track_buttons.delivery.visible and not m._track_buttons.hat.visible,"chooser offers real active objectives, not completed quests")
	await capture("02b - Map Compass")
	pad(0,JOY_BUTTON_B); await settle_turn(m)
	expect(m.page=="inventory" and root.gui_get_focus_owner()==m._fragment_use and g.quest_compass.available_fragments(1)==1,"Back returns focus to fragment use and spends nothing")
	await select(m,0,m._fragment_use); await select(m,0,m._track_buttons.story)
	expect(not paused and g.quest_compass.selected_quest(1)=="story" and g.story.save_map()==fragment_mask and g.quest_compass.available_fragments(1)==0,"selecting active quest consumes exactly one stock and preserves permanent clues")
	g.open_menu(1); await frames(); m=g.menu_for(1);await select(m,0,m.menu_buttons.inventory)
	expect(m._fragment_stop.visible and m._fragment_use.disabled,"inventory exposes Put Map Away but zero stock disables Use")
	await select(m,0,m._fragment_stop)
	expect(g.quest_compass.selected_quest(1).is_empty() and not m._fragment_stop.visible and g.quest_compass.available_fragments(1)==0 and g.story.save_map()==fragment_mask,"Put Map Away clears tracking without refunding stock")
	pad(0,JOY_BUTTON_B); await settle_turn(m)
	expect(m.page=="main" and root.gui_get_focus_owner()==m.menu_buttons.inventory,"B returns focus to the Inventory tile")
	await select(m,0,m.menu_buttons.map)
	expect(m.page=="map" and not m._plate_open and m.map_location.text.contains("P1") and m.map_location.text.contains("Lantern Town"),"map opens immediately to the correct player's chart")
	await create_timer(.82,true).timeout
	expect(not m._plate_open and m.live_atlas.entries.size()==3 and m.live_atlas._feature("grand_bee_latis").is_empty(),"new art doesn't take over; chart only has discovered locations")
	expect(m.live_atlas.visible and m.live_atlas.survey!=null and m.live_atlas.entries.size()==3,"continuous chart uses live terrain and discovered pins")
	var original_zoom:float=m.live_atlas.zoom
	await select(m,0,m.map_zoom_in)
	expect(m.live_atlas.zoom>original_zoom,"controller zooms in")
	await select(m,0,m.map_pan); var prior_center:Vector2=m.live_atlas.center
	pad(0,JOY_BUTTON_DPAD_UP); await frames()
	expect(m.live_atlas.center!=prior_center and m.remembered_focus==m.live_atlas,"controller pans while atlas selected")
	m.live_atlas.zoom=3.; m.live_atlas.center=Vector2(.5,.2)
	pad(0,JOY_BUTTON_A); await frames()
	expect(m.remembered_focus==m.map_pan,"accept leaves pan mode when no pin is near reticle")
	await select(m,0,m.map_filter)
	expect(m.live_atlas.filter==1,"controller cycles real map filter")
	m.live_atlas.filter=0; m._atlas_reset()
	print("Atlas survey sample ms ",m.live_atlas.sampled_ms," fog ms ",m.live_atlas.fog_ms)
	var survey_path:=OS.get_environment("ATLAS_SURVEY_EXPORT")
	if not survey_path.is_empty(): m.live_atlas.survey.get_image().save_png(survey_path)
	await capture("03 - Mountain Atlas")
	m._select_illustration("jade_valley"); await frames()
	expect(m._plate_open and m.map_plate.visible,"discovered art remains available on demand")
	pad(0,JOY_BUTTON_B); await settle_turn(m); expect(not m._plate_open and m.page=="map","B closes art to the map")
	pad(0,JOY_BUTTON_B); await settle_turn(m); expect(m.page=="main" and root.gui_get_focus_owner()==m.menu_buttons.map,"B returns to the map tile")
	await select(m,0,m.menu_buttons.journal)
	expect(m.page=="journal" and m._quest_cards.story.value.text=="2 / 3" and m._quest_cards.delivery.value.text=="Active" and m._quest_cards.hat.value.text=="Completed" and m._quest_cards.rocco.detail.text.contains("Player 3"),"quest tracker displays actual accepted carrier, completion, and main progress")
	await capture("04 - Quest Tracker")
	await select(m,0,m.menu_buttons.posters)
	expect(m.page=="posters","Wanted Posters still accessible through Quest Tracker")
	pad(0,JOY_BUTTON_B); await settle_turn(m); expect(m.page=="journal","B returns from Wanted to quest tracker")
	pad(0,JOY_BUTTON_B); await settle_turn(m)
	await select(m,0,m.menu_buttons.settings); expect(m.page=="settings","Settings still opens from grouped session menu")
	pad(0,JOY_BUTTON_B); await settle_turn(m); m.close(); await frames()
	expect(not paused and g.menu_for(1)==null,"solo Resume unfreezes campaign")
	var second=g.join(2,1); g._layout(true); await frames()
	if not shots.is_empty(): second.vp.disable_3d=true
	# Controlled test grant on the real Pet; the ledger reads this seat only.
	second.pet.power="gloves"; second.pet.power_until=second.pet.power_t+11.0
	game_state.add_gold(11,2);game_state.add_honey(2,3)
	g.exploration_map._markers[1]="lantern_town"; g.exploration_map._markers[2]="jade_valley"
	g.open_menu(1); pad(1,JOY_BUTTON_START); await frames()
	var m1: Node=g.menu_for(1); var m2: Node=g.menu_for(2)
	expect(m1!=null and m2!=null and not paused,"two menus opened independently; world keeps moving")
	g.quest_compass.credit_purchase(2)
	await select(m1,0,m1.menu_buttons.inventory); await select(m2,1,m2.menu_buttons.inventory)
	expect(not m1._inventory.cargo.detail.text.contains("Bo's honey crate") and m2._inventory.cargo.detail.text.contains("Bo's honey crate") and m2._inventory.power.detail.text.contains("Boxing Gloves") and not m1._inventory.power.detail.text.contains("Boxing Gloves"),"seat-local cargo and power")
	expect(m1._inventory.gold.value.text=="32" and m1._inventory.honey.value.text=="7" and m2._inventory.gold.value.text=="11" and m2._inventory.honey.value.text=="3","P1/P2 personal gold and honey show only the owning seat")
	expect(m1._fragment_use.disabled and not m2._fragment_use.disabled and m1._inventory.fragments.value.text=="0" and m2._inventory.fragments.value.text=="1","P2's fragment stock cannot be used by P1")
	await select(m2,1,m2._fragment_use); await select(m2,1,m2._track_buttons.story)
	expect(g.quest_compass.available_fragments(1)==0 and g.quest_compass.available_fragments(2)==0 and g.quest_compass.selected_quest(1).is_empty() and g.quest_compass.selected_quest(2)=="story" and m1.page=="inventory","P2 spends only own stock and resumes only P2")
	g.open_menu(2); await frames();m2=g.menu_for(2)
	g.exploration_map._markers[2]="jade_valley"
	await select(m2,1,m2.menu_buttons.map)
	print("P2 chart state: ",m1.page," / ",m2.page," / ",m2.map_location.text)
	expect(m1.page=="inventory" and m2.page=="map" and m2.map_location.text.contains("P2") and m2.map_location.text.contains("Jade Valley"),"P2 map and back do not change P1 inventory")
	var first_atlas_zoom:float=m1.live_atlas.zoom
	await select(m2,1,m2.map_zoom_in)
	expect(m1.live_atlas.zoom==first_atlas_zoom,"seat 2 zoom never affects seat 1")
	await capture("05 - Two independent menus")
	m1.close(); m2.close()
	for slot in range(3,6):
		var pl=g.join(slot,slot-1)
		if not shots.is_empty(): pl.vp.disable_3d=true
	g._layout(true); await frames()
	for slot in range(1,6): g.open_menu(slot)
	await frames(4); await create_timer(.4,true).timeout
	for slot in range(1,6):
		var own: Node=g.menu_for(slot)
		expect(own!=null and own.by_slot==slot and layout_ok(own),"five-seat main field guide fits slot %d"%slot)
	var fifth:Node=g.menu_for(5); var first:Node=g.menu_for(1)
	await select(fifth,4,fifth.menu_buttons.inventory); await create_timer(.4,true).timeout
	expect(fifth.page=="inventory" and first.page=="main" and layout_ok(fifth),"P5 inventory fits the special bubble and does not alter P1")
	await capture("06 - Five independent menus")
	pad(4,JOY_BUTTON_B); await settle_turn(fifth); await select(fifth,4,fifth.menu_buttons.journal); await create_timer(.4,true).timeout
	expect(fifth.page=="journal" and layout_ok(fifth) and first.page=="main","P5 quest tracker fits and stays isolated")
	# All read-only panels leave saved values unchanged.
	expect(game_state.honey_for(1)==7 and game_state.gold_for(1)==32 and game_state.honey_for(2)==3 and game_state.gold_for(2)==11 and g.story.found==2 and g.quests.state.delivery=="on","reading menus never mutates personal wallets or campaign progress")
	for slot in range(1,6):
		var own=g.menu_for(slot)
		if own: own.close()
	g.queue_free(); await frames(2)
	print("PAUSE ADVENTURE ",passed," passed / ",failed," failed")
	quit(1 if failed else 0)
