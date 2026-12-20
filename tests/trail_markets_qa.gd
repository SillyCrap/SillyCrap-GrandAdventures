extends SceneTree
## Walk through the two porches from the existing lanes with the real pet mover.

func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var g = load("res://scenes/main.tscn").instantiate()
	g.force_mobile_budget = true
	root.add_child(g)
	current_scene = g
	while g.pause == null or not g.is_processing():
		await process_frame
	g.start(1,0)
	for i in 18:
		await physics_frame
	var granny = g.level.get_node_or_null("GrannyRamCharmLane")
	var gomez = g.level.get_node_or_null("GomezWarmingStop")
	if not granny or not gomez:
		quit(1)
		return
	for who in ["Gomez","Granny Ram"]:
		var actors := 0
		for actor in g.folk.get_children():
			if actor.get("role") == g.folk.by_name[who].role:
				actors += 1
		if actors != 1:
			print("Seller count ",who," ",actors)
			quit(2)
			return
	var lanes := [
		[Vector2(-1,-27.4),Vector2(-4.24,-30.6),Vector2(-4.24,-34.4),
			Vector2(-4.24,-37.9),Vector2(-2,-39),Vector2(2.6,-40.2)],
		[Vector2(-80,-403.35),Vector2(-86.2,-403.1),Vector2(-86.2,-405.2),
			Vector2(-86.2,-407.93),Vector2(-85.2,-407.93),Vector2(-85.2,-404.55)]
	]
	for id in [1,2]:
		var pet: CharacterBody3D = g.player(id).pet
		var other: CharacterBody3D = g.player(3-id).pet
		other.global_position = Vector3(6,13.3,-178)
		other.frozen = true
		for k in 2:
			var route: Array = lanes[k].duplicate()
			var base := 2.4 if k == 0 else 69.
			var spawn := Vector3(route[0].x,base+.09,route[0].y)
			pet.frozen = false
			pet.forced = {"move":Vector3.ZERO}
			pet.revive(spawn)
			pet.global_position = spawn
			pet.velocity = Vector3.ZERO
			for j in 8:
				await physics_frame
			var before = granny.swing
			var back := route.duplicate()
			back.reverse()
			for target: Vector2 in route+back:
				if not await walk(pet,target,base):
					print("Failed ",pet.char_name," at ",pet.global_position," toward ",target)
					quit(3)
					return
			if k == 0 and granny.swing == before:
				print("No chime on approach")
				quit(4)
				return
			print("PASS ",pet.char_name," walked ",[granny,gomez][k].name," both ways")
	g.queue_free()
	await process_frame
	quit()


func walk(pet: CharacterBody3D, target: Vector2, base: float) -> bool:
	for frame in 260:
		await physics_frame
		if absf(pet.global_position.y-base) > .38:
			return false
		var delta := Vector3(target.x-pet.global_position.x,0,target.y-pet.global_position.z)
		if delta.length() < .27:
			pet.forced = {"move":Vector3.ZERO}
			return true
		pet.forced = {"move":delta.normalized()*.69}
	return false
