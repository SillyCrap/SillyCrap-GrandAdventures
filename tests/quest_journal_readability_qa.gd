extends "res://tests/context_interaction_prompt_qa.gd"
## Native PauseMenu journal and guide chooser on actual saved quest records.
class JournalBoard extends Board:
	func local_split_menu_mode()->bool:return players.size()>1
func run():
	root.size=Vector2i(1280,720)
	var journal=load("res://scripts/pause_adventure.gd")
	var board:=JournalBoard.new();board.name="Main";root.add_child(board);board.level=Level.new();board.add_child(board.level)
	var game=root.get_node("Game");game.bind_pad(1,-1);game.bind_pad(2,-1)
	var s1:=create_seat(board,1,Vector3.ZERO)
	board.folk=load("res://tests/bear_cheeks_lan_fixture_folk.gd").new().setup(board);board.add_child(board.folk);board.folk.set_process(false)
	var abbot=board.folk._add({"name":"Abbot Gyal","role":"monk","model":"belton","height":1.35,"at":Vector3(20.,0.,0.),"voice":"belton","vary":false});abbot.set_physics_process(false)
	board.story=load("res://scripts/story.gd").new().setup(board);board.add_child(board.story);board.story.set_process(false)
	board.quests=load("res://scripts/quests.gd").new().setup(board);board.add_child(board.quests);board.quests.set_process(false)
	board.quest_compass=load("res://scripts/quest_compass.gd").new().setup(board);board.add_child(board.quest_compass);board.quest_compass.set_process(false)
	await process_frame;await physics_frame
	var history:Dictionary={}
	for id in journal.SIDE_JOB_IDS:history[id]={"stage":"done","seat":1}
	history.delivery={"stage":"on","seat":1};history.hat={"stage":"on","seat":1,"recovered":true}
	board.quests.restore(history);board.quests._sync_carriers()
	var projection:Dictionary=journal.ordinary_jobs_projection(board,1)
	check(projection.jobs.size()==journal.SIDE_JOB_IDS.size() and projection.cargo.has("Bo's honey crate"),"actual saved journal projection contains full history and current cargo")
	var m=load("res://scripts/pause_menu.gd").new();m.main=board;root.add_child(m);m.set_process(false)
	m.root_box=Control.new();m.root_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);m.root_box.theme=load("res://scripts/ui_theme.gd").make();m.add_child(m.root_box)
	var page=m._journal_page();m.root_box.add_child(page);m.pages.journal=page;m.page="journal"
	m._refresh_journal_jobs(projection.jobs,"delivery","delivery")
	for i in 3:await process_frame
	m._fit_to_player();await process_frame
	var active:Control=m._quest_cards.delivery.panel;var end:Control=m._quest_cards[journal.SIDE_JOB_IDS[-1]].panel
	check(active.get_index()<m._quest_cards.cheeks_drill.panel.get_index() and m._quest_cards.delivery.detail.text.contains("Compass active"),"active jobs precede completed receipts and show actual tracked state")
	check(m.root_box.scale.x>=.8 and page.get_v_scroll_bar().max_value>page.get_v_scroll_bar().page,"long journal stays readable and uses native vertical scroll")
	check(active.focus_mode==Control.FOCUS_ALL and end.focus_mode==Control.FOCUS_ALL,"each read-only record is a native focus target")
	end.grab_focus();page.ensure_control_visible(end);await process_frame
	check(page.scroll_vertical>0,"keyboard/controller focused old receipt is scrollable")
	m._refresh_journal_jobs(projection.jobs,"delivery","delivery");await process_frame
	check(end.visible and m.remembered_focus==end,"live refresh keeps unchanged focused record")
	var s2:=create_seat(board,2,Vector3(100,0,0));s1.view.position=Vector2.ZERO;s1.view.size=Vector2(640,360);s2.view.position=Vector2(640,0);s2.view.size=Vector2(640,360)
	m._journal_filter="side";m._fit_to_player();await process_frame
	check(m._journal_compact and m._journal_groups.side.visible and m.root_box.scale.x>=.64,"split journal shows own side-job section without tiny text")
	m.remembered_focus=active;m._split_move(active,Vector2i.DOWN);await process_frame
	check(m.remembered_focus!=active and m._journal_groups.side.is_ancestor_of(m.remembered_focus),"split controller focus moves through readable individual records")
	# A guide chooser with usable stock but no live objective should not
	# suggest buying another fragment or silently deduct the existing one.
	board.quests.restore({});board.story.beaten=true;board.quest_compass.credit_purchase(1)
	var guide=m._track_quest_page();m.pages.track_quest=guide;m.root_box.add_child(guide);page.hide();m.page="track_quest"
	m._refresh_track_chooser();await process_frame
	check(m._track_note.text.contains("No fragment spent") and board.quest_compass.available_fragments(1)==1,"existing fragment is retained and empty chooser explains why no guide can start")
	check(m._guide_title("delivery")=="Honey for the monks","paid guide name is stable across inventory and chooser")
	print("QUEST JOURNAL READABILITY ",passed,"/",passed+failed)
	m.queue_free();board.queue_free();await process_frame;await process_frame;quit(int(failed>0))
