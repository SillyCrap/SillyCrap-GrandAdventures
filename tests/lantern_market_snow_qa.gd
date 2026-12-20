extends SceneTree
func _initialize()->void: run.call_deferred()
func value_at(node, at: Vector3) -> float:
	var px:Vector2=node.powder._px(at)
	return node.powder.image.get_pixelv(Vector2i(px.round())).r
func run()->void:
	var g=load("res://scenes/main.tscn").instantiate()
	g.force_mobile_budget=true
	root.add_child(g)
	current_scene=g
	while g.pause==null or not g.is_processing(): await process_frame
	g.start(1,0)
	for i in 8: await physics_frame
	var towns = g.level.high.towns
	var patch = towns.get_node_or_null("LanternMarketPackedEdges")
	var frost = towns.get_node_or_null("FrostbitePackedEdges")
	if not patch or not frost or not g.player(2): quit(1);return
	if patch.stone.mesh.get_surface_count() != 1 or patch.stone.material_override != patch.mixed_material 			or frost.stone.material_override != frost.mixed_material:
		quit(2)
		return
	var snow=g.level.snow_ground
	var open := Vector3(-82.4,69.,-403.3)
	var overhead := Vector3(-82.44,81.,-405.05)
	snow.stamp(open,.20,.80,.2)
	snow.stamp(overhead,.20,.80,.2)
	if value_at(patch,open)>.001 or value_at(patch,overhead)>.001: quit(3);return
	var route := [Vector3(-82.44,69.,-405.05),Vector3(-95.24,69.,-416.72)]
	var physics:=root.world_3d.direct_space_state
	for i in 2:
		var at:Vector3=route[i]
		var ray:=PhysicsRayQueryParameters3D.create(at+Vector3.UP*5.0,at-Vector3.UP*6.0,1)
		var hit:=physics.intersect_ray(ray)
		if hit.is_empty() or absf(hit.position.y-at.y)>1.9:
			print("Bank is not grounded: ",at,hit)
			quit(4)
			return
		route[i].y=hit.position.y
	# Pass through the real SnowGround dispatch, not a material edit or test
	# injection; both seat footprints share the same regional powder atlas.
	for i in 2:
		var pet:CharacterBody3D=g.player(i+1).pet
		pet.global_position=route[i]
		pet.call("_press",pet.global_position,.16,.65,.20)
	if value_at(patch,route[0])<.23 or value_at(patch,route[1])<.23 or value_at(patch,open)>.001: quit(5);return
	var existing:=Vector3(-73.65,148.0,-770.05)
	snow.stamp(existing,.16,.65,.20)
	if value_at(frost,existing)<.23:
		quit(6)
		return
	print("MARKET POWDER PASS: two players stamp distinct supported banks, center and overhead reject, Frostbite unchanged")
	g.queue_free()
	await process_frame
	quit()
