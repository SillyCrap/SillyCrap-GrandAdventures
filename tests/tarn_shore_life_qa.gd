extends "res://tests/summit_ferry_qa.gd"
## godot --headless --rendering-method gl_compatibility --fixed-fps 60 --script tests/tarn_shore_life_qa.gd

func check(ok: bool, reason: String) -> bool:
	if not ok:
		push_error(reason)
		quit(1)
	return ok

func run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget = true
	root.add_child(game)
	current_scene = game
	while game.pause == null or not game.is_processing(): await process_frame
	game.start(0,9)
	game.join(2,10)
	for j in 25: await process_frame
	var life := game.find_child("TarnShoreLife",true,false)
	if not check(life and life.bird and life.get_parent().has_node("ChasmCatchpool") and
		life.find_children("*","CollisionObject3D",true,false).is_empty() and not life.active,
		"One original unobstructing tarn bird must start asleep when both seats are distant"):
		return
	var p2: CharacterBody3D = game.player(2).pet
	var p1: CharacterBody3D = game.player(1).pet
	var lookout := Vector3(75.6,25.1,-2.7)
	var space := root.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(life.shelf+Vector3.UP*.37,life.shelf-Vector3.UP*.36,1)
	var hit := space.intersect_ray(q)
	if not check(not hit.is_empty() and absf(hit.position.y-life.shelf.y)<.13 and life.shelf.y>life.entry.y,
		"Penguin shore perch missing its actual floor or above-water support"):
		print("TARN PERCH ",life.shelf," entry ",life.entry, " floor ",hit.get("position",Vector3.INF))
		return
	var sight := PhysicsRayQueryParameters3D.create(lookout+Vector3.UP*1.36,life.shelf+Vector3.UP*.42,1)
	if not check(space.intersect_ray(sight).is_empty(),"Tarn animal hidden behind terrain from lookout"):
		return
	place(p2,lookout+Vector3.UP*.10)
	for j in 28: await process_frame
	if not check(life.active and life.visible and life.mode=="shore", "Only P2 on the overlook must activate the bird"):
		return
	life.time=9.2
	for j in 5: await process_frame
	var start: Vector3 = life.bird.global_position
	for j in 30: await process_frame
	var swim: Vector3 = life.bird.global_position
	var bottom := space.intersect_ray(PhysicsRayQueryParameters3D.create(swim+Vector3.UP*.42,swim-Vector3.UP*5.,1))
	if not check(life.mode=="paddle" and life.ring.visible and start.distance_to(swim)>.15 and
		not bottom.is_empty() and bottom.position.y < swim.y-.10 and swim.y<life.entry.y,
		"Penguin failed to move on the actual water, or its wake left the pool"):
		return
	life.time=20.2
	for j in 10: await process_frame
	if not check(life.mode=="shore" and life.bird.global_position.distance_to(life.shelf)<.05 and not life.ring.visible,
		"After paddling the penguin did not step back onto the same shelf"):
		return
	for j in 8: await physics_frame
	if not await walk(p2,Vector2(73.6,-3.0),"Tarn overlook P2 walk by local life"):
		quit(2)
		return
	place(p2,Vector3(1.0,.14,0.5))
	place(p1,Vector3(-2.0,.14,0.5))
	for j in 30: await process_frame
	var when: float = life.time
	for j in 28: await process_frame
	if not check(not life.active and not life.visible and life.time==when,
		"Distant mobile-budget birds still animate"):
		return
	print("TARN LIFE PASS: native penguin on real shoreline; visible from lookout, wet swim and wake, local P2 activation, unobstructed path, remote sleep. ",life.shelf," / ",swim)
	game.queue_free()
	await process_frame
	quit()
