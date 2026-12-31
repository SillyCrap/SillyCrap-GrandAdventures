extends SceneTree
## Disposable native actual Main title -> named New/Continue selected home.
var main:Node
var save
var g
var started:=0
var selected:=0
var mode:=""
const NAME:="Optimization benchmark home"
func _initialize():call_deferred("_run")
func elapsed(from:int)->int:return Time.get_ticks_msec()-from
func wait_for(cb:Callable,seconds:float)->bool:
	var until:=Time.get_ticks_msec()+int(seconds*1000)
	while Time.get_ticks_msec()<until:
		if cb.call():return true
		await process_frame
	return false
func metrics()->Dictionary:
	return {"static_bytes":OS.get_static_memory_usage(),"static_peak_bytes":int(Performance.get_monitor(Performance.MEMORY_STATIC_MAX)),"objects":int(Performance.get_monitor(Performance.OBJECT_COUNT)),"nodes":int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),"resources":int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))}
func pad(device:int,button:JoyButton)->void:
	for down in [true,false]:
		var e:=InputEventJoypadButton.new();e.device=device;e.button_index=button;e.pressed=down;root.push_input(e,true)
func fail(label:String)->void:
	printerr("BENCH FAIL "+label);quit(3)
func owner_resident(n:Node)->Variant:
	return n.is_resident() if is_instance_valid(n) and n.has_method("is_resident") else ("present" if is_instance_valid(n) else "absent")
func rendered(vp:SubViewport)->bool:
	# Native Compatibility backbuffer, not just a scene-tree timer. The
	# desktop window is minimized; actual seat SubViewport is drawn on demand.
	RenderingServer.force_draw(false,0.0)
	var img:Image=vp.get_texture().get_image()
	if img==null or img.is_empty():return false
	var values:Array[Color]=[]
	for y in [0.2,0.5,0.8]:
		for x in [0.2,0.5,0.8]:values.append(img.get_pixel(int((img.get_width()-1)*x),int((img.get_height()-1)*y)))
	return values.any(func(c):return Vector3(c.r-values[0].r,c.g-values[0].g,c.b-values[0].b).length()>.025)
func _run()->void:
	await process_frame
	started=Time.get_ticks_msec()
	var dir:=OS.get_user_data_dir().get_file()
	if dir not in ["GA-Dot-Benchmark-Base-ed9754-HL","GA-Dot-Benchmark-Final-352e894-HL"]:fail("isolated benchmark profile required");return
	var args:=OS.get_cmdline_user_args()
	mode="fresh" if "--bench-fresh" in args else "continue" if "--bench-continue" in args else ""
	if mode.is_empty() or FileAccess.file_exists("user://save.json"):fail("explicit mode and no legacy save required");return
	var headless:=DisplayServer.get_name()=="headless"
	if not headless:root.mode=Window.MODE_MINIMIZED
	var fine=load("res://scripts/visual/how_fine.gd");fine.lite=true
	save=load("res://scripts/save_game.gd");save.load_settings();save.set_setting("material_quality",1);save.set_setting("intro_film",false);save.set_setting("child_voice_conversation",false)
	load("res://scripts/game_graphics.gd").material_settings(1)
	g=root.get_node("Game")
	seed(42)
	main=load("res://scenes/main.tscn").instantiate();main.force_mobile_budget=true;root.add_child(main);current_scene=main
	if not await wait_for(func():return is_instance_valid(main._title_front) and main._title_front.visible and not main._title_loading,240):fail("title unavailable");return
	print("BENCH_TITLE ",JSON.stringify({"mode":mode,"elapsed_ms":elapsed(started),"metrics":metrics()}))
	main._title_front.skip_intro();pad(1,JOY_BUTTON_A)
	if mode=="fresh":
		main._title_front.play_button.pressed.emit();await process_frame
		var entry:LineEdit=main._title_picker.find_child("AdventureName",true,false)
		if not is_instance_valid(entry):fail("new named row unavailable");return
		entry.text=NAME;selected=Time.get_ticks_msec();entry.text_submitted.emit(entry.text)
	else:
		main._title_front.load_button.pressed.emit();await process_frame
		var chosen:Button
		for b in main._title_picker.find_children("*","Button",true,false):
			if b.text==NAME:chosen=b;break
		if not is_instance_valid(chosen):fail("selected home save unavailable");return
		selected=Time.get_ticks_msec();chosen.pressed.emit()
	if not await wait_for(func():return main.is_playing() and main.players.size()==1,700):fail("actual selected gameplay timed out");return
	var game_ms:=elapsed(selected)
	var p=main.player(1)
	print("BENCH_GAMEPLAY ",JSON.stringify({"mode":mode,"elapsed_ms":game_ms,"metrics":metrics(),"player":str(p.pet.global_position),"lite":fine.lite,"plain":fine.plain_materials(),"handheld":fine.handheld,"stream":main.world_stream_decision.get("stream",false),"interest":main._spawn_region_interest.get("fresh_local",false) or main._spawn_region_interest.get("ordinary_continue",false),"world_count":main._startup_gate.worker_count}))
	var first_render:=-1
	if not headless:
		p.vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		for i in 12:
			await process_frame
			if rendered(p.vp) and first_render<0:first_render=elapsed(selected)
	print("BENCH_FIRST_RENDER ",JSON.stringify({"elapsed_ms":first_render,"viewport":str(p.vp.size)}))
	var ready:bool=await wait_for(func():return FileAccess.get_file_as_string("user://android_adventure_startup.txt").strip_edges()=="Ready",60)
	var ready_ms:=elapsed(selected) if ready else -1
	var opening_done:bool=await wait_for(func():return not p.pet.dozing and not main.in_cutscene and not main.has_node("StumpMorning"),75)
	var opening_ms:=elapsed(selected) if opening_done else -1
	var level=main.level
	var residents:Dictionary={}
	for name_ in ["MonkForest","Saddle","Three Lantern City","FarmTerraces","ScaryMansion","JadeMine"]:
		residents[name_]=owner_resident(level.find_child(name_,true,false))
	residents["Canyon"]=owner_resident(level.canyon)
	var network=level.passenger_network
	residents["ports"]=[0,1,2,3].map(func(i):return network.is_port_ready(i))
	var extra:Dictionary={}
	if "--bench-final" in args:
		extra["shared_mesh_hits"]=load("res://scripts/land/dress.gd")._shared_geometry_hits
		extra["jade_bog_far"]=load("res://scripts/world/jade_bog_house_far_bake.gd").stats();extra["jade_bog_remaining_rows"]=load("res://scripts/world/jade_bog_house_far_bake.gd")._rows.keys()
	var samples:Array[float]=[]
	var previous:=Time.get_ticks_usec()
	for i in 60:
		await process_frame
		if not headless:RenderingServer.force_draw(false,0.0)
		var now:=Time.get_ticks_usec();samples.append((now-previous)/1000.0);previous=now
	samples.sort()
	print("BENCH_READY ",JSON.stringify({"ready_ms":ready_ms,"opening_done_ms":opening_ms,"native_update_frame_ms_p50":samples[29],"native_update_frame_ms_p95":samples[56],"native_update_frame_ms_max":samples[-1],"metrics":metrics(),"residents":residents,"extra":extra}))
	var home=level.find_child("StumpHomeFire",true,false)
	if not is_instance_valid(home) or home.seat_pads.size()!=5:fail("actual home five seat pads missing");return
	if mode=="fresh":
		g.set_checkpoint(home.checkpoint_position(),1)
		if not save.save(main):fail("actual selected home save not written");return
	else:
		if not main.loaded or not g.checkpoint_for(1).is_equal_approx(home.checkpoint_position()):fail("actual selected saved home checkpoint mismatch");return
	print("BENCH_HOME ",JSON.stringify({"mode":mode,"center":str(home.checkpoint_position()),"seat1":str(home.seat_pads[0]),"pad_count":home.seat_pads.size(),"save_id":save.active_slot(),"metrics":metrics()}))
	print("BENCH_DONE ",mode)
	quit(0 if ready and opening_done else 4)