extends SceneTree


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget = true
	root.add_child(game)
	current_scene = game
	while game.pause == null or not game.is_processing():
		await process_frame
	RenderingServer.render_loop_enabled = false
	game.start(0,0)
	for i in 12:
		await physics_frame
	if not game.level.has_node("GoatShrineSummitFire"):
		printerr("Missing Goat Shrine checkpoint")
		quit(1)
		return
	var shrine = game.level.goat_shrine
	var lead = game.player(1).pet
	lead.global_position = shrine.arrival()+Vector3.UP*.12
	lead.forced = {"move":Vector3.ZERO}
	var congregation := []
	for npc in game.folk.all:
		if npc.role == "goat" and npc.extra.has("faces"):
			congregation.append(npc)
	if congregation.size()!=6:
		printerr("Missing shrine congregation")
		quit(1)
		return
	var query := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.height = 1.78
	cap.radius = .46
	query.shape = cap
	query.collision_mask = 1|8
	query.exclude = [lead.get_rid(),game.larry.get_rid()]
	var space := game.get_world_3d().direct_space_state as PhysicsDirectSpaceState3D
	var checked := 0
	for time in 14:
		for frame in 15:
			await physics_frame
		for n in congregation:
			var to: Vector3 = shrine.statue.global_position-n.global_position
			to.y = .0
			if n.state!="sit" or n.model_root.global_basis.z.normalized().dot(to.normalized())<.95:
				printerr(n.char_name," ",n.state," facing ",n.model_root.global_basis.z," toward ",to)
				quit(1)
				return
		for i in 11:
			query.transform.origin = shrine.court_point(Vector3(.12,1.02,5.70-.245*i))
			var block := space.intersect_shape(query,1)
			if not block.is_empty():
				printerr("Aisle blocked by ",block[0].collider.get_path())
				quit(1)
				return
			checked += 1
	print("SHRINE PASS ",checked," aisle samples and all six worshippers facing the altar")
	quit()
