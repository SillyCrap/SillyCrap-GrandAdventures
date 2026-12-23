extends SceneTree
## Actual Main two-player movement integration for the additive hero ears.
## No manual animation-modifier sampling in this gate.
var passed:=0
var failed:=0
func _initialize()->void:run.call_deferred()
func ticks(n:int)->void:
	for i in n:await physics_frame
func check(ok:bool,label:String)->void:
	if ok:passed+=1;print("PASS ",label)
	else:failed+=1;push_error(label)
func run()->void:
	var game=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true
	root.add_child(game);current_scene=game
	for i in 480:
		if game.pause!=null and game.is_processing():break
		await process_frame
	check(game.pause!=null and game.is_processing(),"Actual Main loaded")
	if game.pause==null:quit(1);return
	game.start(0,0)
	var p1=game.player(1)
	var p2=game.join(2,1)
	check(p1!=null and p2!=null and game.play_as(p1,"Stiffles") and game.play_as(p2,"Larry"),"Actual Stiffles and Larry local seats")
	var a=p1.pet
	var b=p2.pet
	var am=a.model.find_child("HeroEarMotion",true,false)
	var bm=b.model.find_child("HeroEarMotion",true,false)
	check(am!=null and bm!=null and am!=bm and am.owner_actor==a and bm.owner_actor==b,"Actual separate hero ear modifiers")
	if am==null or bm==null:quit(1);return
	var pad:=StaticBody3D.new()
	var shape:=CollisionShape3D.new()
	var box:=BoxShape3D.new();box.size=Vector3(44,1,38);shape.shape=box
	pad.add_child(shape);game.add_child(pad);pad.position=Vector3(75,261,65)
	a.global_position=pad.position+Vector3(-5,1.2,0)
	b.global_position=pad.position+Vector3(-5,1.2,6)
	a.forced={"move":Vector3.ZERO};b.forced={"move":Vector3.ZERO}
	var ta:float=am.time;var tb:float=bm.time
	await ticks(45)
	check(a.is_on_floor() and b.is_on_floor() and am.time>ta+.2 and bm.time>tb+.2,"Actual grounded idle updates independent ear clocks")
	a.forced={"move":Vector3.RIGHT,"sprint":true}
	await ticks(45)
	check(a.cur_anim=="run" and am.drive>.50 and bm.drive<.10 and b.is_on_floor(),"Stiffles run trails own ears only")
	a.forced={"move":Vector3.ZERO}
	b.forced={"move":Vector3.RIGHT,"sprint":true}
	await ticks(50)
	check(b.cur_anim=="run" and bm.drive>.50 and am.drive<.10 and a.is_on_floor(),"Larry run trails own ears only")
	b.forced={"move":Vector3.ZERO}
	await ticks(35)
	check(am.drive<.05 and bm.drive<.05 and b.model.find_child("LarryBlink",true,false)!=null and b.model.find_child("LarryDetachedScarf",true,false)!=null,"Stop settles ears; Larry blink/scarf still real")
	# Actual Stiffles charge and jump, actual Larry gait/idle maintained.
	a.forced={"move":Vector3.ZERO,"action":true,"action_held":true}
	await ticks(2);a.forced={"move":Vector3.ZERO,"action_held":true}
	await ticks(20)
	check(a.winding and b.charging<=0.,"Existing Stiffles charge winds independently")
	a.forced={"move":Vector3.ZERO};await ticks(5)
	check(a.charging>.05 and b.charging<=0.,"Existing Stiffles charged release works")
	await ticks(75)
	a.forced={"move":Vector3.ZERO,"jump":true,"hold":true}
	await ticks(12)
	check(not a.is_on_floor() and a.cur_anim=="air" and b.is_on_floor(),"Existing airborne animation unaffected by ear modifier")
	print("HERO EAR LIVE QA: ",passed," passed / ",failed," failed")
	game.queue_free();await process_frame;quit(1 if failed else 0)
