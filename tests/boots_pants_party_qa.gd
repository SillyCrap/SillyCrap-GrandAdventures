extends SceneTree
## Native Main entry, actual two local player seats, actual imported patrons.
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	game.set("force_mobile_budget",true)
	root.add_child(game)
	current_scene = game
	while game.pause == null or not game.is_processing(): await process_frame
	game.start(0,0)
	if game.player(2) == null: game.join(2,101)
	var club: Node3D = game.level.get_node("BootsAndPantsClub")
	var party: Node3D = club.get_node("DeckReel")
	var pet1: CharacterBody3D = game.player(1).pet
	var pet2: CharacterBody3D = game.player(2).pet
	var faraway := Vector3(130.,35.,-291.)
	pet1.global_position = faraway
	pet2.global_position = faraway
	pet1.frozen = true
	pet2.frozen = true
	for i in 32: await physics_frame
	if party.get_child_count() != 0:
		printerr("Party active outside the deck");quit(1);return
	pet2.global_position = club.to_global(Vector3(45,.20,15.))
	for i in 40: await physics_frame
	if party.get_child_count() != 20 or not party.find_children("*","CollisionObject3D",true,false).is_empty():
		printerr("P2 wake, imported crop or collision failure");quit(2);return
	var first := party.get_children()
	var first_positions: Array[Vector3] = []
	var max_move: Array[float] = []
	for item:Node3D in first:
		first_positions.append(item.position)
		max_move.append(0.)
		if item.find_children("*","Skeleton3D",true,false).is_empty():
			printerr("Patron has no actual rig ", item);quit(3);return
	pet1.global_position = club.to_global(Vector3(15,.20,1.))
	var observed_clips:Array=[]
	for _i in first.size():observed_clips.append({})
	var space := club.get_world_3d().direct_space_state
	for frame in 286:
		await physics_frame
		if party.get_children() != first:
			printerr("P1 approach created duplicate patrons");quit(4);return
		for i in first.size():
			var animal: Node3D = first[i]
			max_move[i] = maxf(max_move[i],animal.position.distance_to(first_positions[i]))
			var ap: AnimationPlayer = animal.find_children("*","AnimationPlayer",true,false)[0]
			observed_clips[i][ap.assigned_animation] = true
			var at := animal.global_position
			var floor := space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*.2,at-Vector3.UP*.2,1))
			if not floor.has("collider") or floor.collider.name not in [&"MainDanceHallFloor",&"FrontArrivalPatio",&"EastGorgeDeck",&"UpperWestFloor",&"UpperEastFloor",&"UpperFrontGallery",&"SkyLounge",&"SkyLookout"]:
				printerr("Dance moved outside its own deck ",animal.position);quit(5);return
	for i in first.size():
		if not observed_clips[i].has("walk") or not observed_clips[i].has("act") or max_move[i] < .3:
			printerr("Missing reel step or gesture ",observed_clips[i]," ",max_move[i]);quit(6);return
	pet2.global_position = faraway
	for i in 35: await physics_frame
	if party.get_children() != first:
		printerr("P2 leaving stopped P1's local activity");quit(7);return
	pet1.global_position = faraway
	for i in 40: await physics_frame
	if party.get_child_count() != 0:
		printerr("Both players gone but cast kept processing");quit(8);return
	pet1.global_position = club.to_global(Vector3(45,.20,15.))
	for i in 40: await physics_frame
	if party.get_child_count() != 20:
		printerr("P1 could not wake party after P2 carried it");quit(9);return
	print("CLUB PARTY PASS twenty real rigs, both seats, no duplicate/collision, both clips per patron, ",286*20," floor samples, unload/re-entry")
	quit()
