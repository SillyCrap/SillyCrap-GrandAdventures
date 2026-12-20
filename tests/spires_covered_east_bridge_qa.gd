extends "res://tests/terrain_placement_rollout_qa.gd"
## Exercise both avatar rigs from the original pads and assert the full deck,
## rails and all three earlier connections still exist on the live map.

func run() -> void:
	game=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true
	root.add_child(game)
	current_scene=game
	while not game.is_processing() or game.pause==null:
		await process_frame
	game.start(0)
	game.join(2,0)
	for i in 10: await physics_frame
	var town:Node3D=game.find_child("WaltersPenguinTown",true,false)
	var bridge=town.get_node_or_null("CoveredEastWindbridge") if town else null
	var center:Node3D=town.get_node_or_null("WalterFlightLookout")
	var east:Node3D=town.get_node_or_null("EastCliffHomes")
	var west:Node3D=town.get_node_or_null("WestHoneyMarket")
	if not bridge or not center or not east or not west or game.level.high.bridges.size()!=2:
		print("Missing crossing, district or one of the stock lower ropes")
		quit(2);return
	if not center.has_node("WindLandingPoint") or not west.has_node("WindLaunchPoint"):
		print("Missing west wind marks")
		quit(3);return
	var space:=root.world_3d.direct_space_state
	var side:=Vector3(.27472,0.,.96152)
	for i in 101:
		for off:float in [-1.12,0.,1.12]:
			var p:Vector3=bridge.route_point(i/100.)+side*off
			var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*2.,p-Vector3.UP*.30,1))
			if hit.is_empty() or absf(hit.position.y-p.y)>.10:
				print("Bridge floor/headroom gap at ",i," ",off," ",hit)
				quit(4);return
	for i in 21:
		var p:Vector3=bridge.route_point((i+.4)/21.)+Vector3.UP*.68
		for dir:float in [-1.,1.]:
			var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p,p+side*dir*1.82,1))
			if hit.is_empty() or hit.collider!=bridge:
				print("Bridge rail gap at ",i," ",dir)
				quit(5);return
	var route:Array[Vector3]=[
		center.to_global(Vector3(-1.2,0.,0.)),
		center.to_global(Vector3(-1.2,2.3,-8.37)),
		center.to_global(Vector3(9.9,2.3,-8.37)),
		center.to_global(Vector3(11.03,2.3,-8.9))]
	for t:float in [.12,.34,.52,.71,.88,1.0]:
		route.append(bridge.route_point(t))
	for p:Vector3 in [Vector3(-10.42,2.3,-8.76),Vector3(-8.75,2.3,-8.21),
		Vector3(0.,2.3,-8.21),Vector3.ZERO]:
		route.append(east.to_global(p))
	for id:int in [1,2]:
		var hero:CharacterBody3D=game.player(id).pet
		var parked:CharacterBody3D=game.player(3-id).pet
		place(parked,Vector3(1,.15,8))
		parked.frozen=true
		place(hero,route[0]+Vector3.UP*.19)
		hero.frozen=false
		for i in 11: await physics_frame
		for back in [false,true]:
			if back:
				route.reverse()
			for j in range(1,route.size()):
				var target:=route[j]
				if not await walk(hero,Vector2(target.x,target.z),"covered east bridge"):
					print("Blocked avatar ",hero.char_name," node ",j," reverse ",back)
					quit(6);return
				if absf(hero.global_position.y-target.y)>1.0:
					print("Avatar missed connected floor at ",target," got ",hero.global_position)
					quit(7);return
			if back:
				route.reverse()
		print("COVERED EAST BRIDGE PASS ",hero.char_name," walked from stock center pad to stock east pad and back")
	print("COVERED EAST BRIDGE PASS 303 floor samples, 42 guard rays, both original ropes and west wind markers")
	game.queue_free()
	await process_frame
	quit()
