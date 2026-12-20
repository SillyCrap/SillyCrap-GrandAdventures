extends SceneTree
func _initialize()->void: run.call_deferred()
func run()->void:
	var game=load("res://scenes/main.tscn").instantiate()
	game.set("force_mobile_budget",true)
	root.add_child(game);current_scene=game
	while game.pause==null or not game.is_processing(): await process_frame
	for i in 4: await physics_frame
	var high=game.level.high
	var falls=high.find_child("SpiresNorthHoneyfall",true,false)
	var lip=high.find_child("WindLaunchPoint",true,false) as Node3D
	var land=high.find_child("WindLandingPoint",true,false) as Node3D
	if falls==null or lip==null or land==null or high.bridges.size()!=2:
		printerr("Missing actual falls, both bridges or live flight markers");quit(1);return
	var east=falls.get_node_or_null("SpiresEastHoneyfall")
	if east==null or not check_fall(falls,high.bridges[0],lip,land,high) or not check_fall(east,high.bridges[1],lip,land,high):
		quit(3)
		return
	game.queue_free()
	await process_frame
	quit(0)

func check_fall(falls,bridge,lip,land,high) -> bool:
	var heights := Vector2(falls.source_mark.y,falls.contact_mark.y)
	if heights.x-heights.y<52.0 or falls.samples.size()<45 or falls.find_children("*","CollisionObject3D",true,false).size()!=0:
		printerr("Watercourse physical size or scenic scope invalid ",heights);return false
	var space:PhysicsDirectSpaceState3D=high.get_world_3d().direct_space_state
	var supported:=0
	var clearance:=INF
	var rope_clearance:=INF
	for v:Vector3 in falls.samples:
		var ground:=space.intersect_ray(PhysicsRayQueryParameters3D.create(v+Vector3.UP*.20,v-Vector3.UP*.38,1))
		if not ground.is_empty() and absf(ground.position.y-v.y)<.38:
			supported+=1
	# Check the full curtain, including the unsupported lip at mid-drop.
	var visual:MeshInstance3D = falls.get_node("SpiresGroundedHoneyRibbon")
	var points:PackedVector3Array=visual.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	if points.is_empty() or visual.mesh.get_surface_count()!=1:
		printerr("Expected a single batched honey curtain")
		return false
	for point:Vector3 in points:
		var v:=visual.to_global(point)
		if not v.is_finite():
			return false
		for k in 31:
			var t:=float(k)/30.
			clearance=minf(clearance,lip.global_position.lerp(land.global_position,t).distance_to(v))
			rope_clearance=minf(rope_clearance,bridge.point(t).distance_to(v))
	if supported != falls.samples.size() or clearance<12.0 or rope_clearance<7.0:
		printerr("Watercourse support or separation invalid ",supported,"/",falls.samples.size()," flight ",clearance," rope ",rope_clearance);return false
	print(falls.name," SPIRES HONEYFALL PASS ",supported," real support samples, ",snappedf(heights.x-heights.y,.1)," m descent; flight ",snappedf(clearance,.1)," m and rope ",snappedf(rope_clearance,.1)," m clear; no physics or progression changes")
	return true
