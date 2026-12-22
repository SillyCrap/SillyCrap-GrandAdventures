extends SceneTree
func _initialize()->void: run.call_deferred()
func run()->void:
	seed(49)
	var game=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true
	root.add_child(game)
	current_scene=game
	while not game.is_processing() or game.pause==null:await process_frame
	game.start(0,0)
	for i in 15:await physics_frame
	var boss=game.folk.by_name["Cheeks"]
	var squad:Array=game.folk.all.filter(func(n):return n.role=="chick" and n.leader==boss)
	var plan=load("res://scripts/chick_camp_landform.gd")
	if squad.size()!=10 or boss.home.distance_to(plan.START)>.1:
		printerr("Missing original ten-squad or new home");quit(1);return
	# Freeze unrelated traffic while existing physical routines execute.
	paused=true
	PhysicsServer3D.set_active(true)
	boss.process_mode=Node.PROCESS_MODE_ALWAYS
	boss.victim=null
	for c in squad:c.process_mode=Node.PROCESS_MODE_ALWAYS
	var counts:Dictionary={}
	var arrived:Dictionary={}
	var completed:=false
	for i in 19000:
		await physics_frame
		if not boss.extra.get("at_stop",false):continue
		var slot:int=boss.routine_i
		var target:Vector3=boss.routine[slot][0]
		if boss.global_position.distance_to(target)>.95:
			printerr("Boss failed real stop ",slot," at ",boss.global_position," vs ",target);quit(2);return
		if not arrived.has(slot):
			arrived[slot]=true
			print("CAMP DRILL STOP ",slot," ",boss.global_position)
		if boss.routine[slot][1]=="drill":
			var near:=0
			for chick in squad:
				var center:Vector3=plan.DRILL if slot==0 else target-plan.ORIGIN+Vector3(0,0,2.2)
				var mark:Vector3=plan.ORIGIN+plan.formation(chick.extra["drill_slot"],center)
				if chick.global_position.distance_to(mark)<.42 and chick.is_on_floor():near+=1
			counts[slot]=maxi(counts.get(slot,0),near)
		if arrived.size()==boss.routine.size() and slot==0 and counts.get(0,0)==10 and counts.get(4,0)==10 and counts.get(6,0)==10:
			completed=true;break
	paused=false
	print("CAMP DRILL COUNTS ",counts," stops ",arrived.size())
	game.queue_free()
	await process_frame
	if not completed:quit(3);return
	print("CHICK DRILL PASS original ten chicks complete new parade, mess, second drill, obstacle-side drill and return")
	quit(0)
