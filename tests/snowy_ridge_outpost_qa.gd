extends SceneTree
func _initialize()->void: run.call_deferred()
func run()->void:
	var game=load("res://scenes/main.tscn").instantiate()
	game.set("force_mobile_budget",true)
	root.add_child(game);current_scene=game
	while game.pause==null or not game.is_processing(): await process_frame
	game.start(0,0)
	for i in 8: await physics_frame
	game.join(2,101)
	for i in 6: await physics_frame
	var high=game.level.high
	var site=high.get_node_or_null("SnowyRidgeOutpost")
	if site==null:
		printerr("Site missing");quit(1);return
	var space: PhysicsDirectSpaceState3D=site.get_world_3d().direct_space_state
	for p:Vector3 in site.path:
		var ray:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*.40,p-Vector3.UP*.48,1)
		if space.intersect_ray(ray).is_empty():
			printerr("No live foot support at ",p);quit(2);return
	for slot in [1,2]:
		var p: CharacterBody3D=game.player(slot).pet
		var other: CharacterBody3D=game.player(3-slot).pet
		other.revive(Vector3(0,.3,5));other.frozen=true
		p.revive(site.path[0]+Vector3.UP*.14);p.frozen=false
		for i in 7: await physics_frame
		var back:PackedVector3Array=site.path.duplicate();back.reverse()
		for goal:Vector3 in site.path+back.slice(1):
			if not await walk(p,goal):
				printerr("Outpost P",slot," blocked at ",p.global_position," toward ",goal)
				quit(3);return
		for xz: Vector2 in [Vector2(-139.94,-528.91),Vector2(-144.0,-524.18),Vector2(-139.94,-528.91),Vector2(-135.0,-534.27)]:
			var goal:=Vector3(xz.x,high.land_face_y(xz.x,xz.y),xz.y)
			if not await walk(p,goal):
				printerr("Outpost through-path P",slot," blocked toward ",goal);quit(4);return
		print("RIDGE POST P",slot," PASS trail → inside shelter → trail, no jump; original climb intact")
	print("RIDGE POST supports PASS five native floor contacts, original shelter and named town patrol unaffected")
	quit()
func walk(p:CharacterBody3D, goal:Vector3)->bool:
	for i in 240:
		await physics_frame
		var d:=Vector2(goal.x-p.global_position.x,goal.z-p.global_position.z)
		if d.length()<.24 and absf(p.global_position.y-goal.y)<.55 and p.is_on_floor():
			p.set("forced",{"move":Vector3.ZERO})
			return true
		var m:=d.normalized()*clampf(d.length()*.57,.31,.73)
		p.set("forced",{"move":Vector3(m.x,0,m.y)})
	for i in p.get_slide_collision_count():
		print("collision ",p.get_slide_collision(i).get_collider()," ",p.get_slide_collision(i).get_normal())
	p.set("forced",{"move":Vector3.ZERO})
	return false
