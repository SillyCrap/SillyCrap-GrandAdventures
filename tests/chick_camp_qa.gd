extends "res://tests/summit_ferry_qa.gd"
## Run with --headless --fixed-fps 60. Both players visit the same camp.
func run() -> void:
	game=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true
	root.add_child(game)
	current_scene=game
	while not game.is_processing() or game.pause==null:
		await process_frame
	game.start(1)
	for i in 10: await physics_frame
	var camp = game.level.get_node_or_null("CheeksChickCamp")
	var boss = game.folk.by_name["Cheeks"]
	if not camp or boss.routine.size()!=14 or not game.folk.by_name["Chick 10"].leader==boss:
		push_error("Wrong camp or squad")
		quit(1)
		return
	var origin: Vector3 = camp.global_position
	# A level box foot rests on its uphill edge at the ramp checkpoint.
	# Allow for that edge separately from the position tolerance on flats.
	var on_ramp: Vector3 = origin + camp.TOE*.84
	var route := [Vector3(0,.28,26.3),Vector3(-1.6,.28,35.52),Vector3(-5.85,0,35.52),origin+camp.TOE+Vector3.RIGHT*.77,on_ramp,origin,
			origin+Vector3(-3.3,0,0),origin+camp.DOOR,origin+camp.DOOR+Vector3.FORWARD*2.45,
			origin+camp.DOOR,origin+camp.DRILL,origin+Vector3(-3.3,0,0),origin,on_ramp,origin+camp.TOE+Vector3.RIGHT*.77,
			Vector3(-5.85,0,35.52),Vector3(-1.6,.28,35.52),Vector3(-.2,.28,43.5)]
	var seats := [game.player(1).pet,game.player(2).pet]
	for i in [1,0]:
		var pet: CharacterBody3D = seats[i]
		pet.frozen=false
		seats[1-i].frozen=true
		place(seats[1-i],Vector3(3,.15,35.5))
		place(pet,route[0]+Vector3.UP*.1)
		for f in 8: await physics_frame
		for p:Vector3 in route:
			var reached := await walk(pet,Vector2(p.x,p.z),pet.char_name)
			var floor_y := p.y
			if p == on_ramp:
				floor_y = origin.y + (pet.position.x-origin.x)*camp.TOE.y/camp.TOE.x
				floor_y += .20
			if not reached or absf(pet.position.y-floor_y)>.26:
				push_error("Camp walk failed at %s with feet %s"%[p,pet.position])
				quit(2)
				return
		print("CAMP WALK PASS ",pet.char_name)
	game.queue_free()
	await process_frame
	quit()
