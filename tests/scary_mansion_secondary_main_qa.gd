extends "res://tests/scary_mansion_secondary_scope_qa.gd"
## Both real roads in assembled Main, plus native window/map verification.
func run()->void:
	var game=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true;root.add_child(game);current_scene=game
	while game.pause==null or not game.is_processing():await process_frame
	game.start(1,0)
	for i in 12:await physics_frame
	var manor:Node3D=game.level.get_node("ScaryMansion")
	var high:Node3D=game.level.high
	var live=game.exploration_map
	if not live._built.has("haunted_mansion") or live._built.haunted_mansion.title!="Rider–Waite" or live._built.haunted_mansion.links!=["frost_spires","monastery"]:
		print("RIDER WAITE MAP FAIL");quit(2);return
	var space:=manor.get_world_3d().direct_space_state
	var field=manor.get_node("RiderWaiteAnomalyField")
	for p:Vector3 in field.anchors:
		var world:Vector3=manor.to_global(p)
		if absf(high.land_face_y(world.x,world.z)-world.y)>.08 or not field._safe(Vector2(p.x,p.z)):
			print("RIDER WAITE ACTUAL ANOMALY BASE FAIL ",world);quit(2);return
	if field.anchors.size()<12 or field.suspended.size()<20 or field.sparks.size()<30:
		print("RIDER WAITE ACTUAL ANOMALY COUNT FAIL");quit(2);return
	print("RIDER WAITE ACTUAL ANOMALIES rooted ",field.anchors.size()," deliberate suspended ",field.suspended.size()," spark agents ",field.sparks.size())

	var tested:=0
	for i in manor.clear_window_points.size():
		var p:Vector3=manor.to_global(manor.clear_window_points[i])
		var n:Vector3=manor.clear_window_normals[i]
		for y:float in [-1.4,0.,1.4]:
			var q:=p+Vector3.UP*y
			var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(q-n*.7,q+n*.7,1))
			if hit.is_empty() or str(hit.collider.get_meta("manor_label",""))!="ManorGlass":
				print("RIDER WAITE ACTUAL GLASS FAIL ",i," ",hit);quit(3);return
			var back:=space.intersect_ray(PhysicsRayQueryParameters3D.create(q-n*.7,q+n*.7,1,[hit.rid]))
			if not back.is_empty():print("RIDER WAITE ACTUAL GLASS WALL ",i," ",back);quit(3);return
			tested+=1
	print("RIDER WAITE ACTUAL WINDOWS PASS ",tested," real glass-protected rays, clear backing, ",manor.faux_count," parallax panes; two chart links")
	var upper:Array=[]
	for p:Vector3 in manor.PLAN.ROAD:upper.append(manor.to_local(p))
	upper.append(Vector3(0.,0.,15.));upper.append(Vector3(0.,0.,10.))
	var lower:=second_line(manor)
	var public:=public_line(manor,high)
	var old_upper:Array=[]
	for pt:Vector2 in [Vector2(46,-737.1),Vector2(39,-737.7),Vector2(32,-738.325),Vector2(25,-739),Vector2(18,-739.5),Vector2(10,-740.25)]:
		old_upper.append(manor.to_local(Vector3(pt.x,high.land_face_y(pt.x,pt.y),pt.y)))
	var pets:Array=[game.player(1).pet,game.player(2).pet]
	for k in 2:
		var pet=pets[k];var other=pets[1-k]
		other.global_position=Vector3(6,1,2);other.velocity=Vector3.ZERO;other.forced={"move":Vector3.ZERO}
		# Stage once at each distinct public origin; no teleport after
		# that origin is placed until its complete out-and-back is over.
		for row:Array in [[old_upper,upper,3,"FROSTBITE"],[public,lower,4,"SPIRES"]]:
			var road:Array=row[0];var route:Array=row[1]
			pet.global_position=manor.to_global(road[0])+Vector3.UP*.15;pet.velocity=Vector3.ZERO;pet.forced={"move":Vector3.ZERO}
			for f in 12:await physics_frame
			if not await walk(pet,manor,road,"P%d %s old road forward"%[k+1,row[3]]):quit(4);return
			var rev:=road.duplicate();rev.reverse()
			if not await walk(pet,manor,rev,"P%d %s old road reverse"%[k+1,row[3]]):quit(5);return
			if not await walk(pet,manor,road.slice(0,row[2]),"P%d %s turn-in"%[k+1,row[3]]):quit(6);return
			if not await walk(pet,manor,route,"P%d %s manor approach"%[k+1,row[3]]):quit(7);return
			rev=route.duplicate();rev.reverse()
			if not await walk(pet,manor,rev,"P%d %s manor return"%[k+1,row[3]]):quit(8);return
			print("RIDER WAITE ACTUAL P",k+1," ",row[3]," PASS road both ways and great stair out/back")
	print("RIDER WAITE ACTUAL BOTH APPROACHES PASS both heroes, real glass, two chart connections, no jump or teleport during routes")
	game.queue_free();await process_frame;quit()
