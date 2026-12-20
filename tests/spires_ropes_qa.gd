extends "res://tests/summit_ferry_qa.gd"
## Physically walk from each existing trailhead, across both ropes and back.
func run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget = true
	root.add_child(game)
	current_scene=game
	while not game.is_processing() or game.pause==null:
		await process_frame
	game.start(1)
	for i in 12: await physics_frame
	var town = game.find_child("WaltersPenguinTown",true,false)
	var path: Array[Vector3] = []
	for i in 2:
		var start: Vector3 = town.DISTRICTS[i][1]
		var bridge = game.level.high.bridges[i]
		path.append(start)
		for j in 5: path.append(bridge.point(j*.25))
	path.append(town.DISTRICTS[-1][1])
	var heroes := [game.player(1).pet,game.player(2).pet]
	# Isolate the route from unrelated errands and rescue timers.
	paused=true
	PhysicsServer3D.set_active(true)
	for pet in heroes:
		pet.process_mode=Node.PROCESS_MODE_ALWAYS
	for id in [1,0]:
		var hero: CharacterBody3D = heroes[id]
		hero.frozen = false
		heroes[1-id].frozen = true
		place(heroes[1-id],Vector3(-3.3,.2,4.1))
		place(hero,path.front()+Vector3.UP*.16)
		for f in 10: await physics_frame
		for leg in 2:
			for p:Vector3 in path:
				if not await walk(hero,Vector2(p.x,p.z),hero.char_name) or absf(hero.position.y-p.y)>.50:
					push_error("Rope leg %d near %s, feet %s"%[leg,p,hero.position])
					quit(1)
					return
			path.reverse()
		print("LOW ROPES PASS ",hero.char_name," there and back")
	paused=false
	for f in 14: await physics_frame
	game.queue_free()
	await process_frame
	quit()
