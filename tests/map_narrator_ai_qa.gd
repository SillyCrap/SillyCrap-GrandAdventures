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
	var ctx=load("res://scripts/story/map_narrator_context.gd")
	var help=load("res://scripts/map_narrator_help.gd")
	var asked:="How do I use these map fragments, narrator?"
	var fallback:Dictionary=help.answer(h,1,atlas,asked)
	var with_examples:Dictionary=ctx.build(h,1,atlas,asked,fallback,true)
	var without_examples:Dictionary=ctx.build(h,1,atlas,asked,fallback,false)
	check(with_examples.system.contains("Gravity, as ever, won.") and not without_examples.system.contains("Gravity, as ever, won."),"authentic generic dialogue samples included as style examples only")
	check(with_examples.system.contains("Larry") and not with_examples.system.to_lower().contains("wonderland") and with_examples.system.length()<=2400,"bounded public character context contains no hidden locations")
	check(ctx.accept('{"id":"F1","quip":"Larry, perhaps read the instructions."}',with_examples).is_empty(),"reject prompt/instruction leakage")
	check(ctx.accept('{"id":"F1","quip":"Find the hidden portal."}',with_examples).is_empty(),"reject model-invented secret route")
	check(ctx.accept('{"id":"F99","quip":"Oh dear."}',with_examples).is_empty(),"reject fabricated fact ID")
	check(ctx.accept('{"id":"F1","quip":"Larry might need a larger pair of spectacles."}',with_examples).fact==with_examples.facts.F1,"canonical factual content stays exact, original safe joke allowed")
	var before=h.quest_compass.to_save();var discovered=h.exploration_map.to_save()
	m.map_narrator_button.pressed.emit();await process_frame;paused=true
	var paths:=PackedStringArray([OS.get_environment("NARRATOR_PYTHON"),OS.get_environment("NARRATOR_WORKER"),OS.get_environment("NARRATOR_MODEL"),OS.get_environment("NARRATOR_VOICES")])
	panel.local_ai.configure_test_voice(paths)
	var side=load("res://scripts/story/map_narrator_runtime.gd").new();root.add_child(side)
	var compare:Dictionary={}
	side.generated.connect(func(_serial:int,row:Dictionary):compare.assign(row))
	side.failed.connect(func(_serial:int,why:String):compare.assign({"error":why}))
	var id:int=side.begin(without_examples,"llama_cpp",18779,"narrator-local",false)
	check(id>=0,"actual local model request without dialogue examples starts")
	if is_instance_valid(side._text):side._text.result.connect(func(_s:int,raw:String,err:String):print("FIXTURE_MODEL_RAW_NO_EXAMPLES ",JSON.stringify(raw)," problem=",err))
	for i in range(400):
		if not compare.is_empty():break
		await create_timer(.25).timeout
	check(compare.has("text"),"actual local model produced a validated comparison reply")
	if compare.has("text"):print("NO_EXAMPLES_SAMPLE ",compare.text)
	else:print("NO_EXAMPLES_FAILURE ",compare)
	side.cancel(true);side.queue_free()
	save.set_setting("child_ai_provider","llama_cpp");save.set_setting("child_ai_port",18779);save.set_setting("child_ai_model","narrator-local");save.set_setting("child_ai_experimental",true)
	panel.ask(asked)
	check(panel.status.text.contains("Thinking") and panel._ai_serial>=0,"actual map panel requests genuine local inference")
	if is_instance_valid(panel.local_ai._text):panel.local_ai._text.result.connect(func(_s:int,raw:String,err:String):print("FIXTURE_MODEL_RAW_EXAMPLES ",JSON.stringify(raw)," problem=",err))
	for i in range(440):
		if panel.status.text.contains("original narrator voice") and panel.voice.playing:break
		if panel.status.text.contains("unavailable") or panel.status.text.contains("Text answer"):break
		await create_timer(.25).timeout
	check(panel.last_reply.has("fact_id") and panel.last_reply.has("quip"),"actual model authored new grounded aside rather than static fallback")
	if panel.last_reply.has("quip"):print("WITH_EXAMPLES_SAMPLE ",panel.last_reply.text)
	check(panel.local_ai._history.size()==2,"one genuine completed turn is retained only during this panel session")
	print("FIXTURE_VOICE_STATUS ",panel.status.text," worker ",panel.local_ai._voice.check_status() if is_instance_valid(panel.local_ai._voice) else "none")
	check(panel.voice.playing and panel.voice.stream is AudioStreamWAV and panel.voice.stream.mix_rate==44100,"original narrator am_fenrir live synthesis starts in actual paused map")
	if panel.voice.stream is AudioStreamWAV:
		var sample:=OS.get_environment("NARRATOR_SAMPLE")
		if not sample.is_empty():panel.voice.stream.save_to_wav(sample)
	check(h.quest_compass.to_save()==before and h.exploration_map.to_save()==discovered and m.map_plate.cards.is_empty(),"genuine AI cannot change facts, wallet, chart or photos")
	# One varied follow-up, with live local model and no voice replay to keep
	# the genuine first sample separate. This must use public Alf facts.
	h.narrator.speak=false
	panel.ask("What is Alf like?")
	for i in range(240):
		if panel.last_reply.has("fact_id") or panel.status.text.begins_with("Local AI unavailable"):break
		await create_timer(.25).timeout
	check(panel.last_reply.get("fact_id","")=="F8" and String(panel.last_reply.get("quip","")).contains("Alf"),"varied actual model question references public Alf rather than repeating Larry")
	if panel.last_reply.has("quip"):print("VARIED_QUESTION_SAMPLE ",panel.last_reply.text)
	h.narrator.speak=true

	m.map_narrator_button.pressed.emit()
	check(not panel.voice.playing and not panel.visible and panel._ai_serial==-1 and panel.local_ai._history.is_empty(),"closing cancels own local narrator voice and clears answer")
	m.map_narrator_button.pressed.emit();panel.ask("Where is my map?")
	var cancelled:int=panel._ai_serial;m.map_narrator_button.pressed.emit()
	await create_timer(.6).timeout
	check(cancelled>=0 and not panel.visible and panel.last_reply.is_empty() and not panel.voice.playing,"closing in-flight model request rejects stale callback")
	m.by_slot=2;m._refresh_map();m.map_narrator_button.pressed.emit()
	var p2ctx:Dictionary=ctx.build(h,2,atlas,asked,help.answer(h,2,atlas,asked))
	check(p2ctx.facts.F1.contains("2 usable fragments") and not p2ctx.facts.F1.contains("1 usable"),"second seat facts rebuilt from its own purchased stock")
	g.opening_chapter._stage=g.opening_chapter.AMBUSH
	var early=ctx.build(h,2,atlas,"What should I do next?",help.answer(h,2,atlas,"What should I do next?"))
	check(not early.system.contains("scrap of map") and not early.system.contains("Bear") and not early.system.contains("Doc"),"pre-Queen local model never sees later story hints")
	g.opening_chapter._stage=g.opening_chapter.LEGACY
	check(ctx.build(h,2,atlas,"Where is Wonderland entrance?",help.answer(h,2,atlas,"Where is Wonderland entrance?")).is_empty(),"secret portal question never sent to model")
	save.set_setting("child_ai_provider","invalid");panel.ask("How do map fragments work?")
	check(panel.status.text.begins_with("Local AI unavailable") and panel.answer_label.text.contains("2 usable") and panel.setup_button.visible,"unconfigured backend preserves transparent actual recorded fallback")
	m._close_map_narrator();save.set_setting("child_ai_experimental",false);paused=false
	print("LOCAL NARRATOR AI ",checks-failed,"/",checks)
	m.queue_free();h.queue_free();await process_frame;await process_frame;quit(1 if failed else 0)
