extends SceneTree

func _initialize() -> void:
	run.call_deferred()
## Approach from both ends, enter all four workshops, then keep walking
## on the original road. No jump inputs, no moves between destinations.

func run() -> void:
	var g = load("res://scenes/main.tscn").instantiate()
	g.force_mobile_budget = true
	root.add_child(g)
	current_scene = g
	while g.pause == null or not g.is_processing():
		await process_frame
	g.start(1,0)
	for i in 14:
		await physics_frame
	var high: Node3D = g.level.high
	var street = high.get_node_or_null("SnowyRidgeOutpost/CrookedMainStreet")
	if not street or street.doors.size()!=4:
		quit(1)
		return
	for code in [1,3]:
		var loft:=street.get_node("ClosedRidgeLoft%d"%code) as Node3D
		assert(loft and loft.has_node("SharedClosedInterior"))
		var glass:=loft.get_node("RecessedClosedGlass") as MeshInstance3D
		assert(glass.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()==18)
	var origin: Vector3 = street.global_position
	var route := PackedVector3Array()
	route.append(Vector3(-139.94,high.land_face_y(-139.94,-528.91),-528.91))
	for i in street.road.size():
		route.append(street.road[i])
		if i>=3 and i<=6:
			route.append(street.doors[i-3])
			route.append(street.road[i])
	route.append(Vector3(-149,high.land_face_y(-149.,-518.42),-518.42))
	if origin.length()>.001:
		print("street coordinate frame moved ",origin)
		quit(2)
		return
	route.reverse()
	for slot in [2,1]:
		var pet: CharacterBody3D = g.player(slot).pet
		var other: CharacterBody3D = g.player(3-slot).pet
		other.frozen=true
		other.global_position=Vector3(0,.25,5)
		pet.frozen=false
		pet.forced={"move":Vector3.ZERO}
		pet.revive(route[0]+Vector3.UP*.16)
		pet.global_position=route[0]+Vector3.UP*.16
		pet.velocity=Vector3.ZERO
		for i in 8: await physics_frame
		for goal: Vector3 in route:
			if not await follow_street(pet,goal):
				print("STREET STOP P",slot," ",pet.global_position," heading for ",goal)
				quit(3)
				return
		if street.lit!=15:
			print("thresholds missed ",street.lit)
			quit(4)
			return
		print("RIDGE STREET PASS ",pet.char_name," entered all four workshops and rejoined the trail")
		route.reverse()
	g.queue_free()
	await process_frame
	quit()


func follow_street(pet: CharacterBody3D, goal: Vector3) -> bool:
	for tick in 255:
		await physics_frame
		var distance := Vector3(goal.x-pet.global_position.x,0,goal.z-pet.global_position.z)
		if distance.length()<.32 and absf(pet.global_position.y-goal.y)<.61 and pet.is_on_floor():
			pet.forced = {"move":Vector3.ZERO}
			return true
		pet.forced = {"move":distance.normalized()*.8}
	return false
