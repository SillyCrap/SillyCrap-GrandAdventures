extends SceneTree
func _initialize()->void: call_deferred("run")
func run()->void:
	var game=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true
	root.add_child(game);current_scene=game
	while not game.is_processing() or game.pause==null: await process_frame
	game.start(1,0)
	var high = game.level.high
	var site = high.get_node("SnowyRidgeOutpost")
	var yard = site.get_node("RidgeSnowYard")
	# This regression isolates the original player-driven knocks; the full
	# police acceptance checks normal autonomous cart crushes separately.
	var patrol=site.get_node_or_null("RidgeSnowPatrolLoop")
	if patrol:patrol.set_physics_process(false)
	for i in 28: await physics_frame
	assert(yard.snowman==null)
	var p1 = game.player(1).pet
	var p2 = game.player(2).pet
	var center: Vector3 = yard._seat(yard.CENTER)
	var ray := PhysicsRayQueryParameters3D.create(center+Vector3.UP*.50,center-Vector3.UP*.60,1)
	var hit := root.world_3d.direct_space_state.intersect_ray(ray)
	assert(not hit.is_empty() and absf(hit.position.y-center.y)<.14)
	p2.revive(center+Vector3(2.8,.55,0));p2.frozen=true
	for i in 32: await physics_frame
	assert(yard._kids.size()==2 and yard.snowman!=null and yard.snowman.body.collision_layer==0)
	for k in yard._kids:
		assert(k is Node3D and k.find_children("*","CollisionObject3D",true,false).is_empty())
	for i in 130: await physics_frame
	assert(yard.snowman.progress>=.99)
	for n in 2:
		p2.global_position=center + Vector3(-.88,.06,.2)
		p2.velocity=Vector3.ZERO
		p2.frozen=false
		p2.set("forced",{"move":Vector3.ZERO,"action":true})
		for j in 10: await physics_frame
		assert(yard.snowman.knocked==n+1)
		p2.global_position=center+Vector3(-3.0,.31,0)
		p2.frozen=true
		for j in 393: await physics_frame
		assert(yard.snowman.progress>=.99 and yard._kids.size()==2)
	print("RIDGE YARD PASS: Player 2 spawned two stock rigs; two actual action knocks followed by two rebuilds")
	p2.global_position=Vector3(4,.3,5)
	for j in 31: await physics_frame
	assert(yard.snowman==null)
	for slot in [1,2]:
		var pet=game.player(slot).pet
		pet.revive(site.path[0]+Vector3.UP*.14);pet.frozen=false
		for i in 6: await physics_frame
		var way: PackedVector3Array = site.path.duplicate(); var back=way.duplicate()
		back.reverse()
		for goal:Vector3 in way+back.slice(1):
			if not await walk(pet,goal):
				print("Ridge yard approach blocked ",slot," ",goal,"/",pet.global_position)
				quit(2);return
		for xz:Vector2 in [Vector2(-139.94,-528.91),Vector2(-144.0,-524.18),Vector2(-139.94,-528.91),Vector2(-135.0,-534.27)]:
			var goal:=Vector3(xz.x,high.land_face_y(xz.x,xz.y),xz.y)
			if not await walk(pet,goal): quit(3);return
		pet.frozen=true
		pet.global_position=Vector3(4,.3,5)
		print("RIDGE PASS: ",slot," original climb and open shelter work with yard active")
	quit()
func walk(p:CharacterBody3D,goal:Vector3)->bool:
	for n in 240:
		await physics_frame
		var d:=Vector2(goal.x-p.global_position.x,goal.z-p.global_position.z)
		if d.length()<.24 and absf(p.global_position.y-goal.y)<.55 and p.is_on_floor():
			p.set("forced",{"move":Vector3.ZERO})
			return true
		var m:=d.normalized()*clampf(d.length()*.57,.31,.73)
		p.set("forced",{"move":Vector3(m.x,0,m.y)})
	return false
