extends "res://tests/terrain_placement_rollout_qa.gd"
## Exercise both avatar rigs from the original pads and assert the full deck,
## rails and all three earlier connections still exist on the live map.

class SampledShoulder extends Node:
	func land_face_y(_x:float,_z:float) -> float:
		return 84.0


func run() -> void:
	if "--scoped" in OS.get_cmdline_user_args():
		await scoped()
		return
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
	if not inspect_bridge(bridge):
		return
	var route:Array[Vector3]=[
		center.to_global(Vector3(-1.2,0.,0.)),
		center.to_global(Vector3(-1.2,2.3,-8.37)),
		center.to_global(Vector3(9.9,2.3,-8.37)),
		center.to_global(Vector3(11.03,2.3,-8.9))]
	for t:float in [.12,.34,.52,.71,.88,1.0]:
		route.append(bridge.route_point(t))
	# End on East Homes' sheltered gallery. A straight segment to its
	# lower terrain pad cuts through the existing solid checkpoint bowl
	# and wall and is not part of the covered bridge walk.
	for p:Vector3 in [Vector3(-10.42,2.3,-8.76),Vector3(-8.75,2.3,-8.21),
		Vector3(0.,2.3,-8.21)]:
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
		print("COVERED EAST BRIDGE PASS ",hero.char_name," walked from the stock center pad to the East Homes gallery and back")
	print("COVERED EAST BRIDGE PASS 303 floor samples, 42 guard rays, both original ropes and west wind markers")
	game.queue_free()
	await process_frame
	quit()


func scoped() -> void:
	# Use the real district and crossing builders, without spawning the
	# entire world. The shoulder sample only sets the visual tower base.
	var shoulder:=SampledShoulder.new()
	root.add_child(shoulder)
	var town = load("res://scripts/penguin_town_first_pass.gd").new().build(shoulder)
	root.add_child(town)
	for i in 3:
		await physics_frame
	if not inspect_bridge(town.get_node("CoveredEastWindbridge")):
		return
	print("COVERED EAST BRIDGE SCOPED PASS: material bindings, 303 floor samples, 42 guard rays")
	quit()


func inspect_bridge(bridge:Node3D) -> bool:
	if bridge.find_children("*","CollisionShape3D",false,false).size()!=36:
		print("A material pass changed the 12 floor plus 24 guard shapes")
		quit(8);return false
	for tag in ["Plank","Wood Edge","Frame","Red"]:
		var batch:=bridge.get_node(tag) as MultiMeshInstance3D
		var finish:=batch.material_override as ShaderMaterial
		if not finish or finish.get_shader_parameter("grain_color")==null or \
			finish.get_shader_parameter("grain_detail")==null or finish.get_shader_parameter("relief")<=.7:
			print("Missing oriented texture/normal on bridge piece: ",tag)
			quit(9);return false
	var trim:=bridge.get_node("Stone Trim") as MultiMeshInstance3D
	var stone:=trim.material_override as StandardMaterial3D
	var snow:StandardMaterial3D=bridge.get_node("Snow").material_override
	if not stone.normal_enabled or stone.normal_texture==null or not snow.normal_enabled or snow.normal_texture==null:
		print("Bridge trim or roof powder lost its normal map")
		quit(10);return false
	print("COVERED EAST BRIDGE FINISH PASS: six local finish batches, exactly 36 unchanged floor/guard shapes")
	var space:=root.world_3d.direct_space_state
	var side:=Vector3(.27472,0.,.96152)
	for i in 101:
		for off:float in [-1.12,0.,1.12]:
			var p:Vector3=bridge.route_point(i/100.)+side*off
			var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*2.,p-Vector3.UP*.30,1))
			if hit.is_empty() or absf(hit.position.y-p.y)>.10:
				print("Bridge floor/headroom gap at ",i," ",off," ",hit)
				quit(4);return false
	for i in 21:
		var p:Vector3=bridge.route_point((i+.4)/21.)+Vector3.UP*.68
		for dir:float in [-1.,1.]:
			var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p,p+side*dir*1.82,1))
			if hit.is_empty() or hit.collider!=bridge:
				print("Bridge rail gap at ",i," ",dir)
				quit(5);return false
	return true
