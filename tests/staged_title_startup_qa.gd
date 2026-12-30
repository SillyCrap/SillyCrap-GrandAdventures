extends SceneTree
## Actual full authored-world acceptance, intentionally not a surrogate.
## XDG_DATA_HOME="$(mktemp -d)" godot --headless --script res://tests/staged_title_startup_qa.gd -- --staged-title-startup
## Run on each supported physical graphical device too, with renderer logs.
var passed:=0
var bad:=0
var start_wall_us:=0
var detached_gaps:=PackedFloat64Array()
func _initialize()->void:run.call_deferred()
func check(ok:bool,what:String)->bool:
	passed+=int(ok);bad+=int(not ok)
	print(("PASS " if ok else "FAIL ")+what)
	return ok
func pad(id:int,button:JoyButton)->void:
	for down in [true,false]:
		var e:=InputEventJoypadButton.new()
		e.device=id;e.button_index=button;e.pressed=down
		root.push_input(e,true)
func wait_for(predicate: Callable, seconds:float)->bool:
	var deadline:=Time.get_ticks_msec()+int(seconds*1000)
	while Time.get_ticks_msec()<deadline:
		if predicate.call():return true
		var frame_start:=Time.get_ticks_usec()
		var scene=current_scene
		var building:bool=is_instance_valid(scene) and scene.has_method("startup_world_pending") and scene._startup_gate.phase==scene._startup_gate.Phase.BUILDING
		await process_frame
		if building and is_instance_valid(scene) and scene._startup_gate.phase==scene._startup_gate.Phase.BUILDING:
			detached_gaps.append(float(Time.get_ticks_usec()-frame_start)/1000.0)
	return false
func run()->void:
	if not check("--staged-title-startup" in OS.get_cmdline_user_args() and not OS.get_environment("XDG_DATA_HOME").is_empty() and not FileAccess.file_exists("user://save.json"),"feature gate and disposable save data"):
		quit(1);return
	start_wall_us=Time.get_ticks_usec()
	change_scene_to_file("res://scenes/boot.tscn")
	var got_shell:=await wait_for(func():
		var main=current_scene
		return is_instance_valid(main) and main.has_method("startup_world_pending") and is_instance_valid(main._title_front) and main._title_front.visible and not main._title_loading,120.0)
	if not check(got_shell,"actual title shell appears before world readiness"):
		quit(1);return
	print("STAGED_TITLE_QA boot_to_interactive_title_ms=",float(Time.get_ticks_usec()-start_wall_us)/1000.0)
	var main=current_scene
	if not check(main.startup_world_pending() and main.level==null and not main.is_playing() and main.players.is_empty(),"actual detached mountain, no prematurely registered actors"):
		quit(1);return
	main._title_front.skip_intro()
	pad(1,JOY_BUTTON_A);pad(2,JOY_BUTTON_A)
	check(main._title_devices.size()==2,"two actual pads can join early title lobby")
	main._title_front.settings_button.pressed.emit()
	check(main.pause.is_open() and main.pause.page=="settings" and not paused,"title Settings usable without pausing builder")
	main.pause._show("graphics")
	check(main.pause.page=="graphics" and main.pause.graphics_buttons.has("texture_detail"),"actual Graphics controls available early")
	var save=load("res://scripts/save_game.gd")
	var detail:=int(save.get_setting("texture_detail"))
	save.set_setting("texture_detail",(detail+1)%3)
	check(int(save.get_setting("texture_detail"))!=detail,"texture preference retained during build")
	main.pause.close()
	main._title_front.online_button.pressed.emit()
	check(main.pause.is_open() and main.pause.page=="net","actual Online panel usable early")
	main.pause._join_network_address("127.0.0.1")
	check(main.has_deferred_startup_join() and main.net.mode==0,"selected join queued; no premature ENet connection")
	main.pause._net_cancel.pressed.emit()
	check(not main.has_deferred_startup_join() and main.net.mode==0,"actual cancel clears queued join")
	main.pause.close()
	main._title_front.play_button.pressed.emit()
	await process_frame
	var entry:LineEdit=main._title_picker.find_child("AdventureName",true,false)
	if not check(is_instance_valid(entry),"new-adventure name picker during build"):quit(1);return
	entry.text="Early Title Adventure"
	entry.text_submitted.emit(entry.text)
	check(main._startup_gate.has_request("adventure") and main.players.is_empty(),"new game held; no early spawn")
	var id:int=main.get_instance_id()
	var ready:=await wait_for(func():return is_instance_valid(main) and main.is_playing() and main.players.size()==2,600.0)
	if not check(ready,"queued adventure starts automatically after real registration"):quit(1);return
	check(main.get_instance_id()==id and main._startup_gate.worker_count==1,"one Main and one actual mountain worker")
	check(not main.startup_world_pending() and not main._startup_gate.has_request(),"request consumed exactly once")
	check(main._startup_gate.profile.title_visible<main._startup_gate.profile.world_ready,"real title visible while real worker active")
	var g=root.get_node("Game")
	var home=main.level.home
	check(home.indoors(main.player(1).pet.global_position) and home.indoors(main.player(2).pet.global_position),"both actual fresh seats wake at the hut")
	check(g.checkpoint_for(1).is_equal_approx(home.fire(main.level).checkpoint_position()),"actual surveyed home checkpoint registered")
	check(save.exists(),"one initial named save exists")
	detached_gaps.sort()
	if not detached_gaps.is_empty():
		print("STAGED_TITLE_QA detached_frame_count=",detached_gaps.size()," p95_ms=",detached_gaps[int((detached_gaps.size()-1)*.95)]," max_ms=",detached_gaps[-1])
	print("STAGED_TITLE_QA boot_to_playing_ms=",float(Time.get_ticks_usec()-start_wall_us)/1000.0)
	print("STAGED TITLE FULL WORLD ",passed,"/",passed+bad," phases=",main._startup_gate.profile)
	var title_bad:=bad
	var extra_good:=0
	var extra_bad:=0
	# Reuse the already assembled map for real sound registration and daughter
	# arrival checks; no additional MountainLevel build. Position setup is a
	# simulated intertown arrival, not a walked route claim.
	var checked_sound_nodes:=0
	for name_ in ["CloudDock","CloudIslandHarbor"]:
		for n in main.level.find_children(name_,"Node3D",true,false):
			if not n.has_method("_queue_live_sounds"):continue
			var emitters:Array[Node]=n.find_children("*","AudioStreamPlayer3D",true,false)
			var valid:bool=n.has_meta("live_sounds_started") and emitters.size()>=3
			print(("PASS " if valid else "FAIL ")+"real attached sound emitters "+name_+" count="+str(emitters.size()))
			extra_good+=int(valid);extra_bad+=int(not valid);checked_sound_nodes+=1
	if checked_sound_nodes!=2:extra_bad+=1;print("FAIL expected two actual dock sound nodes ",checked_sound_nodes)
	if "--qa-daughter" in OS.get_cmdline_user_args():
		var daughter_result:=await check_daughter_arrival(main)
		print("DAUGHTER MAIN ","PASS" if daughter_result else "FAIL"," actual two-town arrival on retained world")
		extra_good+=int(daughter_result);extra_bad+=int(not daughter_result)
	print("STAGED TITLE EXTRA ",extra_good,"/",extra_good+extra_bad)
	quit(int(title_bad+extra_bad>0))


func floor_point(game,at:Vector3)->Vector3:
	var space:PhysicsDirectSpaceState3D=game.level.get_world_3d().direct_space_state
	var hit:Dictionary=space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*2.,at-Vector3.UP*2.,1))
	return Vector3.INF if hit.is_empty() else hit.position+Vector3.UP*.08


func check_daughter_arrival(game)->bool:
	var daughter=game.get_node_or_null("NarratorDaughter")
	if daughter==null or not daughter.can_prepare_story():print("daughter missing exact rig");return false
	for i in 720:
		if game.is_playing() and not game.in_cutscene and not game.player(1).pet.frozen:break
		await physics_frame
	if game.in_cutscene or game.player(1).pet.frozen:print("daughter no eligible P1 after opening");return false
	var p1=game.player(1).pet
	var point:=floor_point(game,Vector3(0.,0.,3.))
	if not point.is_finite():print("daughter no actual Lantern floor");return false
	p1.global_position=point;p1.velocity=Vector3.ZERO;p1.forced={"move":Vector3.ZERO}
	var present:=int(load("res://scripts/narrator_daughter_travel.gd").Phase.PRESENT)
	var lantern:=false
	for i in 720:
		if daughter.travel.town=="lantern_town" and daughter.body.visible and daughter.travel.phase==present:lantern=true;break
		await physics_frame
	if not lantern:print("daughter no actual Lantern arrival");return false
	var id:int=daughter.body.get_instance_id()
	if daughter.body.collision_layer!=0 or daughter.body.global_position.distance_to(p1.global_position)<3.2:print("daughter unsafe Lantern arrival");return false
	var point2:=floor_point(game,Vector3(-97.,112.,-521.))
	if not point2.is_finite():print("daughter no actual Wind-Bell floor");return false
	p1.global_position=point2;p1.velocity=Vector3.ZERO
	var wind_bell:=false
	for i in 960:
		if daughter.travel.town=="wind_bell" and daughter.travel.phase==present:wind_bell=true;break
		await physics_frame
	if not wind_bell:print("daughter no actual Wind-Bell arrival");return false
	return daughter.body.get_instance_id()==id and not daughter.ink_fx.visible and not daughter.shadow_active

