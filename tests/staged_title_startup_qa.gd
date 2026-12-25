extends SceneTree
## Actual full authored-world acceptance, intentionally not a surrogate.
## XDG_DATA_HOME="$(mktemp -d)" godot --headless --script res://tests/staged_title_startup_qa.gd -- --staged-title-startup
## Run on each supported physical graphical device too, with renderer logs.
var passed:=0
var bad:=0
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
		await process_frame
	return false
func run()->void:
	if not check("--staged-title-startup" in OS.get_cmdline_user_args() and not OS.get_environment("XDG_DATA_HOME").is_empty() and not FileAccess.file_exists("user://save.json"),"feature gate and disposable save data"):
		quit(1);return
	change_scene_to_file("res://scenes/boot.tscn")
	var got_shell:=await wait_for(func():
		var main=current_scene
		return is_instance_valid(main) and main.has_method("startup_world_pending") and is_instance_valid(main._title_front) and main._title_front.visible and not main._title_loading,120.0)
	if not check(got_shell,"actual title shell appears before world readiness"):
		quit(1);return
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
	print("STAGED TITLE FULL WORLD ",passed,"/",passed+bad," phases=",main._startup_gate.profile)
	quit(int(bad>0))
