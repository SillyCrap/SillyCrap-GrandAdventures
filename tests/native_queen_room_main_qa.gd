extends SceneTree
## Actual named title New, native staged startup, original opening chapter and
## real hidden track/explicit destination publication. Disposable profile only.
var main:Node
var passed:=0
var failed:=0
func _initialize():run.call_deferred()
func check(ok:bool,what:String)->bool:
	passed+=int(ok);failed+=int(not ok);print("QUEEN_ROOM_MAIN ",("PASS " if ok else "FAIL ")+what);return ok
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
	entry.text="Hidden home Queen room QA";var selected:=Time.get_ticks_msec();entry.text_submitted.emit(entry.text)
	if not check(await wait_for(func():return main.is_playing() and main.players.size()==1,700),"actual named Fresh playing"):quit(1);return
	var p=main.player(1);var v=main.level.valley
	print("QUEEN_ROOM_PLAY ",JSON.stringify({"ms":Time.get_ticks_msec()-selected,"bytes":OS.get_static_memory_usage(),"peak":Performance.get_monitor(Performance.MEMORY_STATIC_MAX),"player":str(p.pet.global_position),"jade_pending":v.jade._home_pending.size(),"bog_pending":v.bog._home_pending.size()}))
	var game=root.get_node("Game")
	var home=main.level.find_child("StumpHomeFire",true,false)
	check(v.home_detail_pending() and v.jade._home_pending.size()==v.jade.TOWN.HOME_DEFER_HOUSES.size() and v.bog._home_pending.size()==v.bog.TOWN.HOUSES.size()+v.bog.TOWN.HUTS.size(),"actual home startup did not construct distant original detailed owners")
	check(is_instance_valid(home) and home.seat_pads.size()==5,"actual original five checkpoint pads")
	check(game.opening_chapter.enrolled() and game.opening_chapter.world_certified(main),"actual original opening ambush and cast certified before Fresh play")
	check(not v.jade.made.has("TownHall") and not v.jade.made.has("TravellersGuild") and v.jade.made.has_all(["GateHouse","NoodleShop","GoldenHall","Bakery","FixAHoof","Bookstall","BootShop","Streets"]),"actual additional market houses absent but original opening sightline and physical props retained")
	check(v.bog.cave.picture_pending() and is_instance_valid(v.bog.cave.get_node_or_null("Rock")) and is_instance_valid(v.bog.cave.glow),"actual native Bog mouth pictures cold, original Rock and sneeze glow active")
	var bog_rock_id:int=v.bog.cave.get_node("Rock").get_instance_id()
	var bog_glow_id:int=v.bog.cave.glow.get_instance_id()
	var cave:Node3D=v.cave_chamber
	check(cave.room_pending() and not is_instance_valid(cave.turtle) and not is_instance_valid(v.queen_prompt),"actual genuine cave authored room remains cold after New")
	var floor_id:int=cave.get_node("CaveFloor").get_instance_id()
	var shell_id:int=cave.find_child("TurtleStandingSurface",true,false).get_instance_id()
	var gate_id:int=cave.get_node("GrandBeeLatisGate").get_instance_id()
	var fire=main.level.find_child("BeeCaveDryFloorFire",true,false)
	check(is_instance_valid(fire) and fire.seat_pads.size()==5,"actual original cave checkpoint certified before room residents")
	var opening_done:bool=await wait_for(func():return not p.pet.dozing and not main.in_cutscene and not main.has_node("StumpMorning"),100)
	check(opening_done and cave.room_pending(),"actual Stiffles/Larry opening wake leaves distant cave cold")
	var before:=OS.get_static_memory_usage()
	var old_pos:Vector3=p.pet.global_position
	main.level.ensure_home_lowland_arrival(BeeCavePassage.MOUTH)
	check(not cave.room_pending() and p.pet.global_position==old_pos,"real destination hook publishes original cave before moving hero")
	check(not v.bog.cave.picture_pending() and v.bog.cave.get_node("Rock").get_instance_id()==bog_rock_id and v.bog.cave.glow.get_instance_id()==bog_glow_id and v.bog.cave.has_node("CaveRock"),"actual Bog mouth arrival publishes original rock/comb/growth with unchanged Rock and glow identity")
	check(v.jade.made.has_all(["TravellersGuild","TownHall","HoneyShop","HatShop","WeedShop"]) and not v.home_detail_pending(),"actual complete native market and Bog details hydrated")
	check(v.turtle==cave.turtle and v.queen_prompt==cave.prompt and is_instance_valid(cave.hall.get_node_or_null("WaxThrone")),"canonical Queen court, actor prompt and turtle published")
	check(floor_id==cave.get_node("CaveFloor").get_instance_id() and shell_id==cave.find_child("TurtleStandingSurface",true,false).get_instance_id() and gate_id==cave.get_node("GrandBeeLatisGate").get_instance_id(),"actual native support and gate identity persisted")
	for i in 3:await physics_frame
	var pads=load("res://scripts/upper_route_checkpoints.gd")._seat_pads(root.world_3d.direct_space_state,Vector3(-205,-57.98,-199),{})
	check(pads.size()==5,"actual five original cave pads after delayed attachment")
	check(game.opening_chapter.enrolled() and game.opening_chapter.world_certified(main),"actual main opening authority remains certified")
	print("QUEEN_ROOM_MAIN_FULL ",JSON.stringify({"before":before,"after":OS.get_static_memory_usage(),"peak":Performance.get_monitor(Performance.MEMORY_STATIC_MAX)}))
	print("QUEEN_ROOM_MAIN_RESULT ",passed,"/",passed+failed)
	quit(1 if failed else 0)
