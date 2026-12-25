extends SceneTree
## Full campaign integration test. Use a fresh disposable data directory.
## XDG_DATA_HOME="$(mktemp -d)" godot --headless --fixed-fps 60 --script res://tests/title_two_seat_pickup_qa.gd
var checks:=0
var bad:=0

func _initialize()->void:
	run.call_deferred()

func check(ok: bool, title: String)->bool:
	checks+=1
	bad+=int(not ok)
	print(("PASS " if ok else "FAIL ")+title)
	return ok

func pad(id:int,button:JoyButton)->void:
	for down in [true,false]:
		var e:=InputEventJoypadButton.new()
		e.device=id
		e.button_index=button
		e.pressed=down
		root.push_input(e,true)

func run()->void:
	if not check(not OS.get_environment("XDG_DATA_HOME").is_empty() and not FileAccess.file_exists("user://save.json"),"disposable save directory"):
		quit(1);return
	change_scene_to_file("res://scenes/main.tscn")
	var main
	while true:
		await process_frame
		main=current_scene
		if is_instance_valid(main) and is_instance_valid(main.pause) and main.is_processing(): break
	await process_frame
	pad(1,JOY_BUTTON_A);pad(2,JOY_BUTTON_A)
	if not check(main._title_devices==[1,2] and main.players.is_empty(),"actual two-controller title lobby"):
		quit(1);return
	main._title_front.play_button.pressed.emit()
	await process_frame
	var entry:LineEdit=main._title_picker.find_child("AdventureName",true,false)
	if not check(is_instance_valid(entry),"actual New Game name picker"):
		quit(1);return
	entry.text="Two Seat Home"
	entry.text_submitted.emit(entry.text)
	for i in 120:
		await process_frame
		if main.is_playing() and main.players.size()==2:break
	if not check(main.is_playing() and main.players.size()==2,"two seats entered one fresh campaign"):
		quit(1);return
	var g=root.get_node("Game")
	var p1=main.player(1)
	var p2=main.player(2)
	var h=main.level.home
	check(h.indoors(p1.pet.global_position) and h.indoors(p2.pet.global_position),"both actual players woke in the hut")
	check(p1.pet.global_position.distance_to(p2.pet.global_position)>1.3,"distinct beds")
	var home_fire=h.fire(main.level)
	check(is_instance_valid(home_fire) and g.checkpoint_for(1).is_equal_approx(home_fire.checkpoint_position()) and g.checkpoint_for(2).is_equal_approx(home_fire.checkpoint_position()),"both start with actual home yard checkpoint")
	check(g.checkpoint_spawn_for(1).distance_to(g.checkpoint_spawn_for(2))>1.3,"independent return pads")
	if not check(is_instance_valid(p1.wallet_hud) and is_instance_valid(p2.wallet_hud) and not main.gold_label.visible,"existing counters belong to each viewport"):
		quit(1);return
	var start_gold1:int=g.gold_for(1)
	var start_gold2:int=g.gold_for(2)
	var start_honey1:int=g.honey_for(1)
	var start_honey2:int=g.honey_for(2)
	var coin=load("res://scripts/props/gold_nugget.gd").new().build(p2.pet.global_position)
	var drop=load("res://scripts/props/honey_drop.gd").new().build(p2.pet.global_position+Vector3.UP*.4)
	main.add_child(coin);main.add_child(drop)
	for i in 30:
		await physics_frame
		if g.gold_for(2)>start_gold2 and g.honey_for(2)>start_honey2:break
	check(g.gold_for(2)==start_gold2+1 and g.honey_for(2)==start_honey2+1,"actual overlapping P2 pickup bodies collect once")
	check(g.gold_for(1)==start_gold1 and g.honey_for(1)==start_honey1,"P1 wallet untouched")
	check(p2.wallet_hud.gold_label.text=="Gold  %d"%(start_gold2+1) and p2.wallet_hud.honey_label.text=="Honey  %d"%(start_honey2+1),"P2 counters updated by real pickups")
	check(p1.wallet_hud.gold_label.text=="Gold  %d"%start_gold1 and p1.wallet_hud.honey_label.text=="Honey  %d"%start_honey1,"P1 counters unchanged")
	print("TITLE TWO SEAT PICKUP %s %d/%d" % ["PASS" if bad==0 else "FAIL",checks-bad,checks])
	quit(int(bad>0))
