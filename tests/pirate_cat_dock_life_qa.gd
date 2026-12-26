extends SceneTree
const OUT := [Vector2(146.8,-336.0),Vector2(152.0,-335.5),Vector2(157.0,-335.0),Vector2(162.0,-335.2),Vector2(168.0,-336.0),Vector2(172.5,-336.0),Vector2(176.5,-336.0),Vector2(183.7,-336.0),Vector2(188.5,-336.0)]
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	game.set("force_mobile_budget",true)
	root.add_child(game); current_scene=game
	while game.pause == null or not game.is_processing(): await process_frame
	game.start(0,0)
	for i in 6: await physics_frame
	var level: Node3D = game.get("level")
	var dock := level.get_node_or_null("PirateCatDocks") as Node3D
	if dock==null:
		printerr("No landmarked dock"); quit(1); return
	var high = level.get("high")
	if game.player(2)==null: game.join(2,101)
	for i in 5: await physics_frame
	var host: CharacterBody3D = game.player(1).pet
	var visitor: CharacterBody3D = game.player(2).pet
	host.frozen=true; visitor.frozen=true
	host.global_position=Vector3(130,35,-291)
	visitor.global_position=Vector3(130,35,-291)
	for i in 35: await process_frame
	if dock.get_node_or_null("FreightWatchCat") or dock._watching:
		printerr("Crew created offscreen");quit(8); return
	visitor.global_position=dock.global_position+Vector3(-22,1.5,0)
	for i in 35: await process_frame
	var worker := dock.get_node_or_null("FreightWatchCat") as Node3D
	if not worker or not worker.visible or not dock._watching:
		printerr("P2 failed to wake the dock from local range");quit(9); return
	dock._launch_time=6.65
	for i in 15: await process_frame
	var cloth := worker.get_node("FreightSignalPennant") as MeshInstance3D
	if not cloth.visible or dock._crew_action!=&"special" or dock.get_node("OutboundFreightDolphin").position.x<=17.:
		printerr("Cat did not signal during the actual launch");quit(10); return
	var in_launch: Vector3 = dock.get_node("OutboundFreightDolphin").position
	visitor.global_position=dock.global_position+Vector3(-65,1.5,0)
	for i in 35: await process_frame
	var cold_clock:float=dock._launch_time
	for i in 25:await process_frame
	if is_instance_valid(dock.get_node_or_null("FreightWatchCat")) or dock._launch_time==cold_clock:
		printerr("Mobile cat must release but freight point must advance");quit(11);return
	visitor.global_position=dock.global_position+Vector3(-22,1.5,0)
	for i in 35:await process_frame
	worker=dock.get_node_or_null("FreightWatchCat")
	if not is_instance_valid(worker) or not worker.visible or dock._launch_time<=cold_clock or dock.get_node("OutboundFreightDolphin").position.x<in_launch.x:
		printerr("Dock crew timeline restarted after a visitor returned");quit(12);return
	if not worker.find_children("*","CollisionObject3D",true,false).is_empty():
		printerr("Scenic cat blocks the dock");quit(13); return
	print("LIFE PASS: lazy P2 wake, visual pennant matches actual flight, outside Android range releases visual and advances schedule, returns without resetting, no crew colliders")
	for slot in [1,2]:
		var p: CharacterBody3D = game.player(slot).pet
		var other: CharacterBody3D = game.player(3-slot).pet
		other.global_position = Vector3(130,35,-291); other.frozen = true
		p.global_position = Vector3(OUT[0].x,high.land_face_y(OUT[0].x,OUT[0].y)+.15,OUT[0].y)
		p.frozen = false
		p.velocity = Vector3.ZERO
		for i in 8: await physics_frame
		var route := PackedVector2Array()
		for q in dock._nav:
			var world: Vector3 = dock.to_global(q)
			route.append(Vector2(world.x,world.z))
		var back := route.duplicate()
		back.reverse()
		for goal: Vector2 in route+back.slice(1):
			if not await walk(p,goal):
				printerr("PLAYER ",slot," FAIL goal ",goal," actual ",p.global_position)
				quit(2);return
		print("PIRATE WALK P",slot," PASS quiet existing trail to quay and back, no jumps")
	for area in dock.find_children("*","Area3D",true,false):
		printerr("Found boarding trigger ",area); quit(3);return
	var phys := level.get_world_3d().direct_space_state
	var r := PhysicsRayQueryParameters3D.create(Vector3(187.,44.2,-336.),Vector3(192.,44.2,-336.),1)
	var hit := phys.intersect_ray(r)
	if not hit.has("collider") or hit.collider.get_parent()!=dock or not is_equal_approx(hit.collider.position.x,13.85):
		printerr("Outer edge not guarded ",hit);quit(4); return
	var winged := dock.get_node("OutboundFreightDolphin") as Node3D
	dock.call("_move_dolphin",6.0)
	var from := winged.global_position
	dock.call("_move_dolphin",21.0)
	var to := winged.global_position
	dock.call("_move_dolphin",32.0)
	if to.distance_to(from)<40. or winged.visible:
		printerr("Freight flight didn't head away/clear");quit(5);return
	print("PIRATE safety PASS guarded end, departure moves ",to.distance_to(from)," m outbound; no trigger or boardable")
	quit()
func walk(p: CharacterBody3D,goal: Vector2) -> bool:
	for i in 400:
		await physics_frame
		var d := goal-Vector2(p.position.x,p.position.z)
		if d.length()<.20:
			p.set("forced",{"move":Vector3.ZERO})
			return p.is_on_floor()
		var aim := d.normalized()*clampf(d.length()*.57,.30,.78)
		p.set("forced",{"move":Vector3(aim.x,0,aim.y)})
	p.set("forced",{"move":Vector3.ZERO})
	for i in p.get_slide_collision_count():
		print("CONTACT ",p.get_slide_collision(i).get_collider()," ",p.get_slide_collision(i).get_normal()," floor ",p.is_on_floor())
	return false
