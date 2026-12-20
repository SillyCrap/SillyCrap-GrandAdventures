extends SceneTree
## Five independent cameras. Only the last two players see the freight yard.
## The first player never visits either construction site.
func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var main=load("res://scenes/main.tscn").instantiate()
	main.force_mobile_budget=true
	root.add_child(main)
	current_scene=main
	while not main.is_processing() or main.pause==null:
		await process_frame
	main.start(4)
	for i in 26: await physics_frame
	var life=main.find_child("SpiresPenguinResidents",true,false)
	var wharf=main.find_child("MountGloomWharf",true,false)
	var shop=main.find_child("BeltonsBrassworks",true,false)
	var town=main.find_child("WaltersPenguinTown",true,false)
	if main.players.size()!=5 or not town or not wharf or not life or not shop or wharf._working or not life._birds.is_empty():
		push_error("Expected five seats and two dormant locations at startup")
		quit(1)
		return
	var starts: Array[Vector3]=[]
	for seat in main.players:
		starts.append(seat.pet.global_position)
	var targets: Array[Vector3]=[starts[0],town.get_node("WestHoneyMarket").to_global(Vector3(13.5,-3.5,30.38)),
		town.get_node("WalterFlightLookout").to_global(Vector3(-13.5,-3.5,35.66)),
		wharf.to_global(Vector3(-17.62,.84,36.34)),wharf.to_global(Vector3(-23.,.84,39.90))]
	for k in range(1,5):
		_place(main.players[k],targets[k])
	for i in 42: await physics_frame
	for k in 5:
		var seat=main.players[k]
		if seat.pet.global_position.distance_to(targets[k])>1.0 or not seat.pet.is_on_floor() or not seat.vp.use_occlusion_culling:
			push_error("Bad floor or camera for seat %d at %s"%[k+1,seat.pet.global_position])
			quit(2)
			return
		print("Seat ",k+1," ",seat.pet.char_name," at ",seat.pet.global_position)
	if not wharf._working or life._birds.size()!=2 or not shop.has_node("QuenchPail") or not shop.has_node("Shipment"):
		push_error("Check shared residents, shop props and crane")
		quit(3)
		return
	var first:int=life._birds[0].get_instance_id()
	for pair in [[1,3],[2,4]]:
		for k in pair:
			_place(main.players[k],starts[k])
		for i in 40: await physics_frame
		if pair[0]==1:
			if not wharf._working or life._birds.size()!=2 or life._birds[0].get_instance_id()!=first:
				push_error("Second visitor lost shared activity")
				quit(4)
				return
		elif wharf._working or not life._birds.is_empty():
			push_error("Activity left running in empty districts")
			quit(5)
			return
	print("FIVE LOCAL PASS hub, opposing cliffs, furnace and workshop. Shared activity stayed until last exit.")
	main.queue_free()
	await process_frame
	quit()


func _place(seat,feet:Vector3) -> void:
	seat.pet.global_position=feet+Vector3.UP*.14
	seat.pet.velocity=Vector3.ZERO
	seat.cam.snap()
