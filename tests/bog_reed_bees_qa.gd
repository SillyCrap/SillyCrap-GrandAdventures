extends "res://tests/summit_ferry_qa.gd"
## godot --headless --rendering-method gl_compatibility --fixed-fps 60 --script tests/bog_reed_bees_qa.gd

func check(ok: bool, why: String) -> bool:
	if not ok:
		push_error(why)
		quit(1)
	return ok

func run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget = true
	root.add_child(game)
	current_scene = game
	while game.pause == null or not game.is_processing():
		await process_frame
	game.start(0, 9)
	game.join(2, 10)
	for n in 20: await process_frame
	var bees := game.find_child("BogReedBees", true, false)
	print("BOG NODES ",game.find_child("HoneyBog",true,false)," REEDS ",game.find_child("ReedHeads",true,false)," BEES ",bees," count ",bees.flights.size() if bees else -1)
	if not check(bees and bees.flights.size() == 2 and bees.find_children("*","CollisionObject3D",true,false).is_empty(),
		"Mobile-budget world missing two collision-free Bog bees"):
		return
	if not check(bees.flights.all(func(f): return not f.active and not f.rail.visible),
		"Bog bees animating from starting village"):
		return
	var space := root.get_world_3d().direct_space_state
	for f in bees.flights:
		var total: float = f.rail.curve.get_baked_length()
		var prior: Vector3 = f.perch
		print("BOG FLIGHT perch ",prior," length ",total)
		for j in range(1,26):
			var next: Vector3 = f.rail.curve.sample_baked(total * float(j) / 25.0)
			var ray := PhysicsRayQueryParameters3D.create(prior,next,1)
			if not check(space.intersect_ray(ray).is_empty(),"A reed bee path intersects world collision at %s" % [next]):
				return
			prior=next
	var p1: CharacterBody3D = game.player(1).pet
	var p2: CharacterBody3D = game.player(2).pet
	# Only P2 is nearby; the effect must still activate and animate.
	place(p2,Vector3(-169,-30.1,-102))
	for n in 28: await process_frame
	var f: Dictionary = bees.flights[0]
	var g: Dictionary = bees.flights[1]
	if not check(f.active and g.active and f.rail.visible and g.rail.visible,
		"P2 in the Bog didn't activate nearby life"):
		return
	var at: Vector3 = f.path.global_position
	for n in 40: await process_frame
	if not check(f.path.global_position.distance_to(at) > 0.04 and absf(f.t-g.t) > 0.5,
		"Bee routes stalled or synchronized"):
		return
	f.t = f.duration + .2
	for n in 3: await process_frame
	if not check(f.resting and f.path.global_position.distance_to(f.perch) < 0.005,
		"Parked bee misses its actual reed tip"):
		return
	# Reuse ordinary walk checks on the normal cave approach with both nearby.
	place(p2,Vector3(-171,-30.10,-114))
	place(p1,Vector3(-157,-31.7,-90))
	for n in 10: await physics_frame
	if not await walk(p2,Vector2(-172,-121),"P2 Honey Bog boardwalk by reed bees"):
		quit(2)
		return
	place(p2,Vector3(0,0.15,3))
	place(p1,Vector3(2,0.15,3))
	for n in 25: await process_frame
	var clock: float = f.t
	for n in 35: await process_frame
	if not check(not f.active and not g.active and not f.rail.visible and f.t == clock,
		"Distance gate didn't freeze and hide remote bees"):
		return
	print("BOG REEDS PASS: two framerate-independent flights; genuine perch; split/mobile process gating; two clear flight paths and unchanged boardwalk")
	game.queue_free()
	await process_frame
	quit()
