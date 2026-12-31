extends SceneTree
## Local smoke only. Actual Main title → named fresh selection → mobile main-thread
## mountain construction → real gameplay + five local seats → coupled Canyon wake.
## No source/export feature spoof. Runs only disposable profile.
var main:Node
var checks:=0
var fails:=0
var t0:=0
func _initialize():call_deferred("_run")
func check(ok:bool,label:String)->bool:
	checks+=1;fails+=int(not ok);print("PASS " if ok else "FAIL ",label);return ok
func wait_for(cb:Callable,seconds:float)->bool:
	var until:=Time.get_ticks_msec()+int(seconds*1000.)
	while Time.get_ticks_msec()<until:
		if cb.call():return true
		await process_frame
	return false
func pad(device:int,button:JoyButton)->void:
	for down in [true,false]:
		var e:=InputEventJoypadButton.new();e.device=device;e.button_index=button;e.pressed=down;root.push_input(e,true)
func finish()->void:
	print("WHOLE MAIN MOBILE SMOKE ",checks-fails,"/",checks," elapsed_ms=",Time.get_ticks_msec()-t0," static=",OS.get_static_memory_usage()," peak=",Performance.get_monitor(Performance.MEMORY_STATIC_MAX)," nodes=",Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	quit(int(fails>0))
func _run()->void:
	t0=Time.get_ticks_msec()
	var data:=OS.get_environment("XDG_DATA_HOME")
	if not data.begins_with("/tmp/main-opt-smoke-") or not ProjectSettings.globalize_path("user://").begins_with(data+"/") or FileAccess.file_exists("user://save.json"):
		printerr("Dedicated disposable profile required");quit(2);return
	var fine=load("res://scripts/visual/how_fine.gd");fine.lite=true
	var save=load("res://scripts/save_game.gd");save.load_settings();save.set_setting("material_quality",1);save.set_setting("intro_film",false);save.set_setting("child_voice_conversation",false)
	load("res://scripts/game_graphics.gd").material_settings(1)
	seed(42)
	main=load("res://scenes/main.tscn").instantiate();main.force_mobile_budget=true;root.add_child(main);current_scene=main
	if not check(await wait_for(func():return is_instance_valid(main._title_front) and main._title_front.visible and not main._title_loading,60.),"actual selected title interactive"):
		finish();return
	main._title_front.skip_intro();pad(1,JOY_BUTTON_A)
	main._title_front.play_button.pressed.emit();await process_frame
	var entry:LineEdit=main._title_picker.find_child("AdventureName",true,false)
	if not check(is_instance_valid(entry),"actual fresh named adventure picker"):
		finish();return
	entry.text="Optimization cold smoke";entry.text_submitted.emit(entry.text)
	if not check(await wait_for(func():return main.is_playing() and main.players.size()==1,220.),"actual cold mobile-budget Main reached gameplay"):
		finish();return
	check(main._spawn_region_interest.get("fresh_local",false) and not main.world_stream_decision.get("stream",false),"ordinary selected fresh-local startup, no unsigned streaming")
	check(main._startup_gate.worker_count==1,"exact one world build")
	var level=main.level;var canyon=level.canyon;var network=level.passenger_network
	check(not canyon.is_resident() and canyon.cold_checkpoint_sites().size()==3 and is_instance_valid(canyon._vista),"actual Canyon coupled settlement stays cold with authentic vista")
	check(network._deferred_ports and [0,1,2,3].all(func(i):return not network.is_port_ready(i)),"all unrelated passenger regions remain cold")
	check(fine.lite and fine.plain_materials() and fine.handheld==1,"real mobile-lite/plain profile retained")
	var high=level.high.rock;var low=load("res://scripts/world/lower_slopes.gd").baked()
	var hroot:Node3D=level.high.get_node("Land");var lroot:Node3D=level.terrain.get_node("LowerSlopes")
	check(is_instance_valid(hroot.get_node_or_null("Things")) and is_instance_valid(lroot.get_node_or_null("Things")),"real full slope terrain/Things present")
	# Export-only source compaction stays inactive in ordinary native Main.
	check(not high.compact_scatter_stats().compacted and not low.compact_scatter_stats().compacted,"native source launch retains inspection rows as designed")
	for i in range(2,6):
		var p=main.join(i,100+i)
		check(is_instance_valid(p) and is_instance_valid(p.pet) and is_instance_valid(p.view) and p.view.is_inside_tree(),"actual local seat %d created with view"%i)
	for i in 4:await physics_frame
	check(main.players.size()==5 and not canyon.is_resident(),"five actual home seats leave distant Canyon cold")
	var ice_id:int=level.ice.get_instance_id();var boulder_id:int=level.boulder.get_instance_id();var nugget_id:int=level.pillar_treat.get_instance_id()
	var p5=main.player(5).pet;var home:Vector3=p5.global_position
	p5.frozen=true;p5.global_position=Vector3(0,20,-123);p5.velocity=Vector3.ZERO
	check(await wait_for(func():return canyon.is_resident() and not canyon._building,45.),"actual fifth seat wakes complete Canyon region")
	check(level.bridge==canyon.made.get("YurtBridge") and not is_instance_valid(canyon._vista),"Canyon bridge and original coupled supports restore")
	check(level.ice.get_instance_id()==ice_id and level.boulder.get_instance_id()==boulder_id and level.pillar_treat.get_instance_id()==nugget_id,"original saved gameplay objects unchanged after wake")
	for site in ["SouthBankSurveyFire","NorthBankSurveyFire","ChasmBellTowerFire"]:
		var fire=level.get_node_or_null(site);check(is_instance_valid(fire) and fire.seat_pads.size()==5,"actual five surveyed restore pads "+site)
	p5.global_position=home;p5.velocity=Vector3.ZERO;p5.frozen=false
	check((await wait_for(func():return FileAccess.get_file_as_string("user://android_adventure_startup.txt").strip_edges()=="Ready",10.)),"real startup guard reports Ready after gameplay frames")
	finish()
