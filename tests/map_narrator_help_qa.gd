extends SceneTree
## Scoped actual map UI with live production discovery, quest, wallet, narrator
## and compass implementations. No full-world build or NPC model loading.
class Seat:
	var pet;var slot:int;var leaving:=false;var remote:=false;var view=null
class Host extends Node3D:
	var players:Array=[];var guest:=false;var net=null;var story;var quests;var folk=null;var exploration_map;var quest_compass;var level=null;var narrator;var in_cutscene:=false
	func player(slot:int):
		for row in players:
			if row.slot==slot:return row
		return null
	func is_playing():return true
	func local_split_menu_mode():return false
var checks:=0;var failed:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
	checks+=1
	if ok:print("PASS ",label)
	else:failed+=1;printerr("FAIL ",label)
func capture(name_:String):
	var path:=OS.get_environment("ATLAS_SHOTS")
	if path.is_empty():return
	for i in 2:await process_frame;await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path.path_join(name_+".png"))
func run():
	var h:=Host.new();root.add_child(h)
	var g=root.get_node("Game");g.restore_wallets({});g.add_gold(10,1);g.add_gold(3,2)
	g.opening_chapter._stage=g.opening_chapter.LEGACY
	var save=load("res://scripts/save_game.gd");save.set_setting("narrator",true)
	var actor:=GDScript.new();actor.source_code='extends "res://scripts/pet.gd"\nfunc _ready():set_process(false);set_physics_process(false)\n';assert(actor.reload()==OK)
	for i in [1,2]:
		var p=actor.new();p.prefix="p%d_"%i;p.controlled=true;p.puppet=false;p.body_h=1.;p.visible=true;h.add_child(p);p.position=Vector3(-176,-31,-90)+Vector3(i,0,0)
		var row:=Seat.new();row.pet=p;row.slot=i;h.players.append(row)
	h.exploration_map=load("res://scripts/exploration_map.gd").new();h.exploration_map.restore(["lantern_town","honey_bog","bee_cave","cloud_dock","west_pass"]);h.exploration_map.observe(1,h.player(1).pet.position,true)
	h.story=load("res://scripts/story.gd").new();h.story.main=h;h.add_child(h.story);h.story.set_process(false);h.story.set_physics_process(false)
	var scrap:=Node3D.new();h.add_child(scrap);scrap.position=Vector3(15,-1,10);scrap.set_meta("hint","hint_map0");h.story.pieces.append(scrap)
	h.quests=load("res://scripts/quests.gd").new();h.quests.main=h;h.add_child(h.quests);h.quests.set_process(false);h.quests.set_physics_process(false)
	h.quest_compass=load("res://scripts/quest_compass.gd").new().setup(h);h.add_child(h.quest_compass);h.quest_compass.set_process(false)
	h.quest_compass.credit_purchase(1);h.quest_compass.credit_purchase(2);h.quest_compass.credit_purchase(2)
	h.narrator=load("res://scripts/narrator.gd").new();h.narrator.main=h;h.add_child(h.narrator);h.narrator.set_process(false)
	var m=load("res://scripts/pause_menu.gd").new();m.main=h;root.add_child(m);m.process_mode=Node.PROCESS_MODE_ALWAYS;m.set_process(false);m.root_box=Control.new();m.root_box.clip_contents=true;m.root_box.theme=load("res://scripts/ui_theme.gd").make();load("res://scripts/pause_fieldbook.gd").game_theme(m.root_box.theme);m.add_child(m.root_box);m.root_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim:=ColorRect.new();dim.color=Color(.04,.05,.07,.92);dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);m.root_box.add_child(dim);m.root_box.add_child(load("res://scripts/pause_fieldbook.gd").backdrop())
	m.page="map";var page:Control=m._map_page();m.pages.map=page;m.root_box.add_child(page);await process_frame;m._refresh_map();await process_frame
	var panel=m.map_narrator_panel;var atlas=m.live_atlas
	check(not panel.visible and m.map_narrator_button.text=="Narrator" and m.map_plate.cards.is_empty(),"map opens with optional narrator closed and no pictures")
	check(atlas.survey!=null and atlas.features.size()==5 and atlas.has_position,"ordinary actual Pet with nullable bubble realm refreshes real survey and marker")
	var bubble:=Node.new();h.add_child(bubble);h.player(1).pet.bubble_visit=bubble;m._refresh_map()
	check(not atlas.has_position,"actual occupied bubble realm withholds overworld marker")
	h.player(1).pet.bubble_visit=null;bubble.queue_free();m._refresh_map()
	check(atlas.has_position,"return from actual bubble realm restores normal marker")
	var n:int=atlas.features.size();var initial:Dictionary=h.quest_compass.to_save();var discoveries:Array=h.exploration_map.to_save()
	m.map_narrator_button.pressed.emit();await process_frame
	check(panel.visible and atlas.visible and atlas.size.x>panel.size.x and panel.quick_buttons.size()==4,"top-right toggle exposes readable side panel without replacing atlas")
	check(panel.quick_buttons[0].has_focus(),"controller quick question gets focus")
	panel.quick_buttons[0].pressed.emit()
	check(panel.last_reply.beat=="hint_map0" and panel.answer_label.text.contains("scrap of map") and panel.status.text=="Text answer.","actual story goal gives authored hint, no overlapping voice during live play")
	check(h.quest_compass.to_save()==initial and h.exploration_map.to_save()==discoveries and atlas.features.size()==n and m.map_plate.cards.is_empty(),"questions don't spend, discover, or auto-open photos")
	paused=true
	panel.quick_buttons[0].pressed.emit()
	check(panel.voice.playing and panel.last_reply.quote==h.narrator.LINES.hint_map0[0] and panel.voice.stream==h.narrator._clip("hint_map0"),"paused menu plays only exact real narrator recording")
	panel.ask("How do map fragments work?")
	check(panel.voice.playing and panel.last_reply.beat=="atlas_help_fragments" and panel.last_reply.quote.contains("Must be Larry asking") and panel.voice.stream==h.narrator._clip("atlas_help_fragments"),"new exact original narrator snarky recorded map answer")
	await capture("narrator-voiced-hint")
	check(h.has_meta(panel.VOICE_KEY) and h.narrator.queue.is_empty() and h.narrator.said.is_empty(),"separate voice lane leaves story queue and completion flags untouched")
	h.narrator.speak=false;panel._process(.016)
	check(not panel.voice.playing and not h.has_meta(panel.VOICE_KEY),"muting during recording stops the active menu voice")
	h.narrator.speak=true;panel.quick_buttons[0].pressed.emit()
	m.map_narrator_button.pressed.emit()
	check(not panel.visible and not panel.voice.playing and not h.has_meta(panel.VOICE_KEY),"closing toggle stops audio and releases voice lane")
	m.map_narrator_button.pressed.emit();h.narrator.speak=false;panel.quick_buttons[0].pressed.emit()
	check(not panel.voice.playing and panel.status.text=="Text answer.","narrator mute respected")
	h.narrator.speak=true;h.in_cutscene=true;panel.quick_buttons[0].pressed.emit()
	check(not panel.voice.playing,"cinematic vetoes menu voice")
	h.in_cutscene=false;h.narrator.queue.append(["busy"]);panel.quick_buttons[0].pressed.emit()
	check(not panel.voice.playing and h.narrator.queue.size()==1,"pending narration not interrupted")
	h.narrator.queue.clear();paused=false
	panel.question.text="How do map fragments work?";panel.question.text_submitted.emit(panel.question.text)
	check(panel.answer_label.text.contains("1 usable map fragment") and panel.answer_label.text.contains("two gold"),"typed question reads P1 personal paid map stock")
	atlas.zoom_by(2.4);atlas.focus_pin("honey_bog");await capture("narrator-map-fragments")
	panel.ask("Where is Cloud Dock?")
	check(panel.answer_label.text.contains("Cloud Dock is already charted") and not panel.answer_label.text.contains("coordinates"),"typed discovered public place uses accurate map context")
	panel.ask("Where is Wonderland entrance?")
	check(not panel.answer_label.text.to_lower().contains("wonderland") and panel.last_reply.beat=="atlas_help_hidden","secret portal request fails closed")
	panel.ask("Where is Grand Bee-lantis?")
	check(not panel.answer_label.text.contains("Grand Bee-lantis") and panel.last_reply.beat=="atlas_help_unknown","undiscovered name not spoiled")
	var hat:=Node3D.new();h.add_child(hat);hat.position=Vector3(-150,-30,-82);h.quests.props.hat=hat;h.quests.state.hat="on";h.quests.carrier_seat.hat=1
	check(h.quest_compass.select_quest(1,"hat"),"fixture accepts actual personal quest compass")
	var paid:Dictionary=h.quest_compass.to_save()
	panel.quick_buttons[1].pressed.emit()
	check(panel.answer_label.text.contains("Old Wen") and panel.answer_label.text.to_lower().contains("paid compass"),"active personal side quest from real Journal/Compass")
	await capture("narrator-active-quest")
	check(h.quest_compass.to_save()==paid,"asking about a paid quest doesn't consume another map")
	m.by_slot=2;m._refresh_map();m.map_narrator_button.pressed.emit();panel.ask("How do map fragments work?")
	check(panel.answer_label.text.contains("2 usable map fragments") and not panel.answer_label.text.contains("Old Wen"),"reused menu uses P2 stock and clears P1 answer")
	panel.ask("What should I do next?")
	check(not panel.answer_label.text.contains("Old Wen"),"another seat never sees P1 side job")
	g.opening_chapter._stage=g.opening_chapter.AMBUSH
	panel.ask("What should I do next?")
	check(panel.last_reply.beat=="" and not panel.answer_label.text.contains("scrap of map"),"pre-Queen gate prevents story hint leaking")
	panel.ask("Where is Honey Bog?")
	check(panel.last_reply.beat=="","pre-Queen gate prevents honey narration replay")
	g.opening_chapter._stage=g.opening_chapter.LEGACY;h.guest=true
	panel.ask("How do map fragments work?")
	check(panel.answer_label.text.contains("waiting for the host") and not panel.answer_label.text.contains("2 usable"),"unreceived guest inventory fails closed")
	h.guest=false
	m._close_map_narrator()
	check(not panel.visible and panel.last_reply.is_empty() and panel.question.text.is_empty(),"leaving clears private prompt and local speech")
	check(h.exploration_map.to_save()==discoveries and m.map_plate.cards.is_empty(),"all help requests preserve discovery and photo state")
	print("MAP NARRATOR ",checks-failed,"/",checks)
	m.queue_free();h.queue_free();await process_frame;await process_frame;quit(1 if failed else 0)
