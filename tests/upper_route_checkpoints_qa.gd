extends "res://tests/summit_ferry_qa.gd"
## test with a disposable XDG_DATA_HOME. Uses the actual Cloud Dock ferry.
const SITES := [
	["SummitCampFire",Vector2(1,-175.5),Vector2(1,-180.6)],
	["LanternPassFire",Vector2(-104.6,-554.4),Vector2(-88.6,-558.8)],
	["FrostbiteTrailFire",Vector2(-66,-738.0),Vector2(-75,-738.4)],      # (the court up the hill has a fire of its own: frostbite_reopened_main_qa)
]

func require(ok: bool, message: String) -> bool:
	if not ok:
		push_error(message)
		quit(1)
	return ok

func spin(n: int) -> void:
	for _i in n: await physics_frame

func run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget = true
	root.add_child(game)
	current_scene = game
	while game.pause == null or not game.is_processing():
		await process_frame
	game.start(1,0)
	await spin(8)
	# (this is about fires and roads: the Bear, who drops in at every new tea fire, stays at home)
	for id in game.story.checkpoint_bear.required_ids(): game.story.checkpoint_bear.receipts[id] = true
	var level: Node3D = game.level
	var g := root.get_node("Game")
	for slot in [1,2]:g.add_gold(12,slot)
	for row in SITES:
		if not require(level.has_node(row[0]),"Validated new fire did not install: "+row[0]):
			return
		var f = level.get_node(row[0])
		var shape := f.get_child(0) as CollisionShape3D
		if not require(shape != null and not f.lit,"Upper fire should have only its normal unopened area trigger"):
			return
		print("UPPER FIRE GROUND/HEADROOM FIT ",f.name," ",f.global_position)
	var pets := [game.player(1).pet,game.player(2).pet]
	var ferry: Node3D = level.ridge.ferry
	var departure: Vector3 = ferry.dock_saddle(0)
	place(pets[0],departure+Vector3(-.66,.38,0))
	place(pets[1],departure+Vector3(.66,.38,0))
	for _i in 4200:
		await physics_frame
		for rider in pets:
			if not ferry.fare_offer_id(rider).is_empty():ferry.accept_fare(rider)
		if ferry.at_stop == 1 and not pets[0].has_meta("dolphin_ride"): break
	if not require(ferry.rides > 0 and ferry.at_stop == 1 and not pets[0].has_meta("dolphin_ride") and not pets[1].has_meta("dolphin_ride"),"Actual ferry failed"):
		return
	if not require(pets[0].global_position.distance_to(pets[1].global_position) > .6 and pets[1].global_position.distance_to(ferry.lands[1]) < 4.0,
			"Campfire installation interfered with distinct normal ferry landing"):
		return
	print("UPPER CAMP FERRY completed normally")
	# Summit Camp remains a pedestrian destination; the ferry now arrives
	# at West Switchback. Test each upper fire on its own real road approach.
	for n in 3:
		var row: Array = SITES[n]
		var fire = level.get_node(row[0])
		for k in 2:
			var pet: CharacterBody3D = pets[k]
			var other: CharacterBody3D = pets[1-k]
			place(other,Vector3(7.5,13.16,-174.5))
			var a: Vector2 = row[1]
			var y: float = level.terrain.ground_y(a.x,a.y) if a.y > -238.0 else level.high.land_face_y(a.x,a.y)      # (the summit camp's on the lower slopes since they were rebuilt)
			place(pet,Vector3(a.x,y+.06,a.y+(.62 if k==1 else -.62)))
			await spin(4)
			if not require(not g.checkpoint_for(k+1).is_equal_approx(fire.checkpoint_position()),"Site triggered before walking into approach: "+row[0]):
				return
			var mid: Vector2 = row[1].lerp(row[2],.5)
			var finish: Vector2 = row[2]
			var waypoints := [mid,finish]
			if n == 1: waypoints = [Vector2(-101,-554.8),Vector2(-94.5,-556.7),finish]      # (along the street, past the square)
			for q: Vector2 in waypoints:
				if not await walk(pet, q+Vector2(.33 if k==1 else -.33,0),row[0]+" P"+str(k+1)):
					quit(2)
					return
			if not require(g.checkpoint_for(k+1).is_equal_approx(fire.checkpoint_position()),"Approach never auto-activated "+row[0]+" P"+str(k+1)):
				return
			pet.respawn()
			await spin(6)
			var back: Vector3 = fire.checkpoint_position()
			for site: Array in load("res://scripts/upper_route_checkpoints.gd").SITES: if site[0] == row[0] and site.size() > 4: back = site[4]      # (Frostbite's sends you back a little way down from it)
			if not require(pet.global_position.distance_to(back) < 2.1,"Return did not land on the verified shoulder: %.2f m off, at %s"%[pet.global_position.distance_to(back),pet.global_position]):
				return
		print("UPPER FIRE PASS for both normal walking lines and respawn: ",fire.name)
	print("UPPER ROUTE CHECKPOINTS PASS")
	game.queue_free()
	await process_frame
	quit()
