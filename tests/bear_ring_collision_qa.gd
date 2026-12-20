extends SceneTree
## godot --headless --fixed-fps 60 --script tests/bear_ring_collision_qa.gd

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, issue: String) -> bool:
	if not ok:
		push_error(issue)
		quit(1)
	return ok

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func walk(pet, at: Vector3) -> bool:
	for i in 330:
		var delta: Vector3 = (at-pet.global_position).slide(Vector3.UP)
		if delta.length() < .22:
			pet.forced = {"move":Vector3.ZERO}
			return true
		pet.forced = {"move":delta.normalized()*.72}
		await physics_frame
	pet.forced = {"move":Vector3.ZERO}
	print("RING STALL ",pet.char_name," at ",pet.global_position," -> ",at)
	for i in pet.get_slide_collision_count():
		print("  contact ",pet.get_slide_collision(i).get_collider())
	return false

func run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget = true
	root.add_child(game)
	current_scene = game
	while game.pause == null or not game.is_processing():
		await process_frame
	game.start(0,0)
	var seats := [game.player(1),game.join(2,101)]
	var ring := game.find_child("Kit_boxing_ring",true,false) as Node3D
	var hull := ring.get_node_or_null("BearRingCollision") as StaticBody3D if ring else null
	if not check(hull != null and hull.get_child_count()==6, "No measured ring collision"):
		return
	await frames(12)
	var space := root.get_world_3d().direct_space_state
	for at: Vector3 in [Vector3(0,0,.5),Vector3(2.2,0,1.8),Vector3(-1.6,0,-2.3)]:
		var sample := PhysicsRayQueryParameters3D.create(ring.to_global(at+Vector3.UP*3.1),ring.to_global(at-Vector3.UP*.4),1)
		var hit := space.intersect_ray(sample)
		if not check(hit.get("collider")==hull and absf(ring.to_local(hit.position).y-1.19)<.03,"Missing floor support at %s"%at):
			return
	var rope := PhysicsRayQueryParameters3D.create(ring.to_global(Vector3(0,1.9,.2)),ring.to_global(Vector3(4,1.9,.2)),1)
	if not check(space.intersect_ray(rope).get("collider")==hull,"Side rope does not have collision"):
		return
	var gap := PhysicsRayQueryParameters3D.create(ring.to_global(Vector3(-1.58,1.9,4.9)),ring.to_global(Vector3(-1.58,1.9,1.7)),1)
	if not check(space.intersect_ray(gap).is_empty(),"South entrance gap blocked"):
		return
	var bear = game.folk.by_name.get("The Bear")
	if not check(bear and ring.to_local(bear.global_position).y >= 1.12,"Bear stuck below the deck"):
		return
	for i in 2:
		var pet = seats[i].pet
		var entry := ring.to_global(Vector3(-1.58,.58,4.66))
		var inside := ring.to_global(Vector3(-1.58,1.19,1.15))
		pet.global_position = entry
		pet.velocity = Vector3.ZERO
		pet.forced = {"move":Vector3.ZERO}
		await frames(12)
		if not await walk(pet, inside):
			check(false,"Could not walk up the ring stairs: "+pet.char_name)
			return
		if not check(pet.is_on_floor() and absf(ring.to_local(pet.global_position).y-1.19)<.15, "Player walked through canvas"):
			return
		if not await walk(pet, entry):
			check(false,"Could not walk back out through the rope opening: "+pet.char_name)
			return
		pet.global_position = Vector3(0,.5,4)
		print("RING STAIR ROUND TRIP ",pet.char_name)
	print("BEAR RING PASS: deck, side ropes, open stair approach and two-character walks")
	game.queue_free()
	await process_frame
	quit()
