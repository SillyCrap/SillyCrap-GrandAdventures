extends SceneTree
func _initialize():run.call_deferred()
func ground(d,uv:Vector2)->Vector3:
	var p:=Vector3(uv.x,0.,uv.y)
	var hit:Dictionary=d._surface_near(p)
	return hit.position+Vector3.UP*.025 if not hit.is_empty() else Vector3.INF
func run():
	var game=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true;root.add_child(game);current_scene=game
	while game.pause==null or not game.is_processing():await process_frame
	game.start(0,0)
	for i in 1000:
		if game.player(1)!=null and game.is_playing() and not game.in_cutscene and not game.player(1).pet.frozen:break
		await physics_frame
	var p=game.player(1).pet
	var director=game.get_node("SnowEnemyEncounters")
	director.set_physics_process(false)
	var count:=0;var fails:=0
	for id in ["snow_high_ridge_approach","snow_manor_road_approach","snow_mine_approach","snow_camper_approach"]:
		var selected:Dictionary={}
		var candidates:Array=director.available_stretches.get(id,[])
		for data in candidates:
			var ok:bool=director._stretch_supported(data)
			print("ACTUAL WINDOW ",data.key," ",ok)
			if ok:count+=1;selected=data
			else:fails+=1
		if selected.is_empty():continue
		# Input-independent traversal driver places actual P1 at adjacent
		# collision samples; never grants force-chance to a production Main.
		director.zones[id].stretch=selected
		var axis:Vector2=selected.axis.normalized()
		var edge:Vector2=director._axis_edge(selected,-1.)
		var start:=ground(director,edge-axis*1.2)
		if not start.is_finite():fails+=1;continue
		p.global_position=start;p.velocity=Vector3.ZERO;p.forced={"move":Vector3.ZERO}
		await physics_frame
		director.previous={};director._physics_process(1./60.)
		var rng:=RandomNumberGenerator.new()
		for seed_ in range(1,200):
			rng.seed=seed_
			if rng.randf()<.1:director.entry_rng.seed=seed_;break
		for k in range(1,16):
			var uv:=edge+axis*(-1.2+.25*k)
			var point:=ground(director,uv)
			if not point.is_finite():break
			p.global_position=point;p.velocity=Vector3.ZERO
			await physics_frame;director._physics_process(1./60.)
			if director.pack_for(id).size()==director.pack_size(selected):break
		var hits:bool=director.pack_for(id).size()==director.pack_size(selected)
		print("ACTUAL PACK ",id," ",hits," ",director.encounter_status()[id])
		if hits:count+=1
		else:fails+=1
		# Retreat/teardown, no fake clear or campaign reward.
		director._reset_attempt(id);director.zones[id].occupants.clear()
		p.global_position=Vector3(0,0,3);p.velocity=Vector3.ZERO
		await physics_frame;director._physics_process(1./60.)
	print("EXTRA MAIN ROUTE PASS ",count,"/",count+fails)
	game.queue_free();await process_frame;quit(1 if fails else 0)
