extends "res://tests/context_interaction_prompt_qa.gd"
## Real native inventory page, actual seats and Jui ledger/request gate.
class InventoryBoard extends Board:
	var notices:Array=[]
	func _show_local_notice(pl,msg):notices.append([pl.slot,msg])
	func local_split_menu_mode()->bool:return players.size()>1
func run():
	var g=root.get_node("Game");g.reset();g.bind_pad(1,-1);g.bind_pad(2,-1)
	var state=load("res://scripts/jui_conversion_state.gd")
	var runtime=load("res://scripts/jui_conversion_runtime.gd")
	var board:=InventoryBoard.new();board.name="Main";root.add_child(board);board.level=Level.new();board.add_child(board.level)
	var s1:=create_seat(board,1,Vector3.ZERO);var s2:=create_seat(board,2,Vector3(30,0,0));var p1=s1.pet;var p2=s2.pet
	await process_frame;await physics_frame
	for i in 10:g.jui_conversions.store_berry(1)
	var original=g.jui_conversions.row(1)
	var no_charge:String=runtime.request(board,g,1,"","use")
	check(no_charge=="no_charge" and board.notices.size()==1 and board.notices[0][0]==1 and board.notices[0][1].contains("equipped"),"actual missing-charge press informs own seat, no silent failure")
	check(g.jui_conversions.row(1)==original,"ordinary berries not consumed by failed activation")
	board.notices.clear()
	var m=load("res://scripts/pause_menu.gd").new();m.main=board;root.add_child(m);m.set_process(false);m.root_box=Control.new();m.root_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);m.root_box.theme=load("res://scripts/ui_theme.gd").make();m.add_child(m.root_box)
	var page=m._inventory_page();m.pages.inventory=page;m.root_box.add_child(page);m.page="inventory";m.by_slot=1
	m._jui_refresh()
	check(m._jui_note.text.contains("recipes have not been assigned") and m._inventory.jui.value.text=="10","production inventory honestly describes unassigned recipes and retained stored berries")
	# Legacy fixture source only: the production tool catalog stays untouched.
	# A valid restored legacy charge passes production's strict wire verifier.
	var production=g.jui_conversions
	g.jui_conversions=state.new()
	for i in 10:g.jui_conversions.store_berry(2)
	check(g.jui_conversions.award_part(2,"fixture_legacy_recipe","honey") and g.jui_conversions.convert(2,"honey") and g.jui_conversions.equip(2,"honey") and state.valid_wire(g.jui_conversions.row(2)),"fixture legacy source and exact ten-berry charge, valid current wire")
	m.by_slot=2;m._jui_refresh()
	check(m._jui_note.text.contains(UI.binding_label(2,-1,"jui")) and not m._jui_note.text.contains("H (P1)"),"equipped note shows actual owning P2 keyboard input only")
	g.bind_pad(2,42);s2.device=42;m._jui_refresh()
	check(m._jui_note.text.contains(UI.binding_label(2,42,"jui")) and not m._jui_note.text.contains("KP9 (P2)"),"equipped note reflects actual pad binding without other seats")
	p2.power="honey";p2.power_until=p2.power_t+5.
	var before:Dictionary=g.jui_conversions.row(2)
	var busy:String=runtime.request(board,g,2,"","use")
	check(busy=="busy" and g.jui_conversions.row(2)==before and board.notices.size()==1 and board.notices[0][0]==2 and board.notices[0][1].contains("current power"),"busy physical use gives P2 reason and retains equipped charge")
	runtime.request(board,g,2,"","use");check(board.notices.size()==1,"repeated blocked activation does not spam HUD")
	# Native spicy aim prompt reports the same action for the actual owner.
	var spicy=load("res://scripts/spicy_jui.gd")
	var cross=spicy.make_sight(s2.view,board,s2)
	check(cross.action_hint==UI.binding_label(2,42,"action")+" · SPIT","spicy aim uses actual mapped controller action")
	cross.queue_free();g.bind_pad(2,-1);s2.device=-1
	var keys=spicy.make_sight(s2.view,board,s2)
	check(keys.action_hint==UI.binding_label(2,-1,"action")+" · SPIT" and not keys.action_hint.begins_with("X"),"spicy aim uses native P2 keyboard action instead of hardcoded X")
	keys.queue_free()
	board.force_touch=true;board.touch=load("res://scripts/touch_controls.gd").new().setup(board);board.add_child(board.touch);await process_frame
	board.touch._process(0.);var finger=spicy.make_sight(s1.view,board,s1)
	check(finger.action_hint=="Tap X · SPIT","touch spicy prompt uses actual displayed X button")
	finger.queue_free()
	# Actual permanent device inventory status is separate from Jui crafting.
	g.marty_disturbance.accept(2);m._jui_last_action="use_talisman";m._jui_local_result="locked";m._jui_refresh()
	check(m._talisman_note.text.contains("already stabilized") and not m._jui_note.text.contains("required recipe is locked"),"talisman result stays in its own section, not misleading dungeon recipe error")
	g.jui_conversions=production
	print("INVENTORY GUIDANCE ",passed,"/",passed+failed)
	m.queue_free();board.queue_free();await process_frame;await process_frame;quit(int(failed>0))
