extends SceneTree
## Actual named title New, native staged startup, original opening chapter and
## real hidden track/explicit destination publication. Disposable profile only.
var main:Node
var passed:=0
var failed:=0
func _initialize():run.call_deferred()
func check(ok:bool,what:String)->bool:
	passed+=int(ok);failed+=int(not ok);print("HOME_LOWLAND_MAIN ",("PASS " if ok else "FAIL ")+what);return ok
func wait_for(cb:Callable,seconds:float)->bool:
	var deadline:=Time.get_ticks_msec()+int(seconds*1000.)
	while Time.get_ticks_msec()<deadline:
		if cb.call():return true
		await process_frame
	return false
func pad(device:int,button:JoyButton)->void:
	for down in [true,false]:
		var e:=InputEventJoypadButton.new();e.device=device;e.button_index=button;e.pressed=down;root.push_input(e,true)
func run()->void:
	await process_frame
	var xdg:=OS.get_environment("XDG_DATA_HOME")
	if xdg.is_empty() or not OS.get_user_data_dir().begins_with(xdg):quit(3);return
	var fine=load("res://scripts/visual/how_fine.gd");fine.lite=true
	var save=load("res://scripts/save_game.gd");save.load_settings();save.set_setting("material_quality",1);save.set_setting("intro_film",false);save.set_setting("child_voice_conversation",false)
	load("res://scripts/game_graphics.gd").material_settings(1)
	seed(42)
	main=load("res://scenes/main.tscn").instantiate();main.force_mobile_budget=true;root.add_child(main);current_scene=main
	if not check(await wait_for(func():return is_instance_valid(main._title_front) and main._title_front.visible and not main._title_loading,240),"real title available"):quit(1);return
	main._title_front.skip_intro();pad(1,JOY_BUTTON_A)
	main._title_front.play_button.pressed.emit();await process_frame
	var entry:LineEdit=main._title_picker.find_child("AdventureName",true,false)
	if not check(is_instance_valid(entry),"real named New selection"):quit(1);return
	entry.text="Hidden home native lowland QA";var selected:=Time.get_ticks_msec();entry.text_submitted.emit(entry.text)
	if not check(await wait_for(func():return main.is_playing() and main.players.size()==1,700),"actual named Fresh playing"):quit(1);return
	var p=main.player(1);var v=main.level.valley
	print("HOME_LOWLAND_PLAY ",JSON.stringify({"ms":Time.get_ticks_msec()-selected,"bytes":OS.get_static_memory_usage(),"peak":Performance.get_monitor(Performance.MEMORY_STATIC_MAX),"player":str(p.pet.global_position),"jade_pending":v.jade._home_pending.size(),"bog_pending":v.bog._home_pending.size()}))
	var game=root.get_node("Game")
	var home=main.level.find_child("StumpHomeFire",true,false)
	check(v.home_detail_pending() and v.jade._home_pending.size()==v.jade.TOWN.HOME_DEFER_HOUSES.size() and v.bog._home_pending.size()==v.bog.TOWN.HOUSES.size()+v.bog.TOWN.HUTS.size(),"actual home startup did not construct distant original detailed owners")
	check(is_instance_valid(home) and home.seat_pads.size()==5,"actual original five checkpoint pads")
	check(game.opening_chapter.enrolled() and game.opening_chapter.world_certified(main),"actual original opening ambush and cast certified before Fresh play")
	var native_street_id:int=v.jade.made.Streets.get_instance_id()
	var native_dock_id:int=v.bog.made.PagodaDock.get_instance_id()
	var cold_nodes:=Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	var opening_done:bool=await wait_for(func():return not p.pet.dozing and not main.in_cutscene and not main.has_node("StumpMorning"),100)
	check(opening_done,"original opening Stiffles and Larry wake")
	check(v.home_detail_pending(),"hidden home after actual opening still cold")
	# Move only the disposable test hero on the exact actual hidden track: the
	# real startup owner should begin native staged construction before the crack.
	var wood=load("res://scripts/world/stump_wood.gd")
	var q:Vector2=wood.TRACK[1]
	p.pet.frozen=true;p.pet.global_position=Vector3(q.x,wood.ground_y(q.x,q.y)+.3,q.y);p.pet.velocity=Vector3.ZERO
	var old_count:int=v.jade._home_pending.size()+v.bog._home_pending.size()
	for i in 6:
		await process_frame
		if v.jade._home_pending.size()+v.bog._home_pending.size()<old_count:break
	check(v.jade._home_pending.size()+v.bog._home_pending.size()<old_count,"real home track activates early native detail prefetch before cliff exit")
	# The central explicit arrival path builds all remaining authentic detail
	# before the original destination assignment, without moving the actor.
	var bog_land=load("res://scripts/world/bog_land.gd")
	var arrival:Vector3=bog_land.FIRE
	var at_before:Vector3=p.pet.global_position
	main.level.ensure_home_lowland_arrival(arrival)
	check(not v.home_detail_pending() and p.pet.global_position.is_equal_approx(at_before),"explicit actual Bog arrival completes native details before relocation")
	check(v.jade.made.Streets.get_instance_id()==native_street_id and v.bog.made.PagodaDock.get_instance_id()==native_dock_id,"original native street and dock support identity preserved")
	check(v.jade.houses().size()==v.jade.TOWN.HOUSES.size() and v.bog.made.has_all(v.bog.TOWN.HOUSES.map(func(h):return h[0])+v.bog.TOWN.HUTS.map(func(h):return h[0])),"all original houses/huts now present")
	for i in 3:await physics_frame
	var fire=main.level.find_child("HoneyBogDryJunctionFire",true,false)
	check(is_instance_valid(fire) and fire.seat_pads.size()==5,"actual original Bog checkpoint and five pads remain")
	var retail=load("res://scripts/bog_retail_sites.gd")
	check(retail.owner_ready(main,retail.EXCHANGE),"actual original retail house available")
	var frog_cast=v.bog.get_node_or_null("BogFrogs")
	check(is_instance_valid(frog_cast) and await wait_for(func():return retail.find_active_actor(main)!=null,20),"actual original bog counter actor activates from real house socket")
	check(game.opening_chapter.world_certified(main) and game.opening_chapter.enrolled(),"opening authority unchanged after later native publication")
	print("HOME_LOWLAND_FULL ",JSON.stringify({"bytes":OS.get_static_memory_usage(),"peak":Performance.get_monitor(Performance.MEMORY_STATIC_MAX),"cold_nodes":cold_nodes,"full_nodes":Performance.get_monitor(Performance.OBJECT_NODE_COUNT)}))
	print("HOME_LOWLAND_MAIN_RESULT ",passed,"/",passed+failed)
	quit(1 if failed else 0)
