extends "res://tests/scary_mansion_scope_qa.gd"
## Actual assembled game, original public road, exterior staircase,
## four real flights and both physical rooftop viewing positions.
func run()->void:
	var game=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true;root.add_child(game);current_scene=game
	while game.pause==null or not game.is_processing():await process_frame
	game.start(1,0)
	for i in 12:await physics_frame
	var manor:Node3D=game.level.get_node("ScaryMansion")
	var mountain:Node3D=game.level.high
	var space:=manor.get_world_3d().direct_space_state
	var clear_samples:=0
	for k in 5:
		for z:float in [-15.7,15.7]:
			for x:float in [-10.,-4.,0.,4.,10.]:
				var p:=manor.to_global(Vector3(x,k*8.,z))
				var floor:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*.2,p-Vector3.UP*.2,1))
				var head:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*.2,p+Vector3.UP*2.1,1))
				if floor.is_empty() or floor.normal.y<.85 or absf(floor.position.y-p.y)>.20 or not head.is_empty():
					print("MANSION FLOOR FAIL ",manor.to_local(p)," floor ",floor," head ",head);quit(2);return
				clear_samples+=1
	for p:Vector3 in manor.support_bottoms:
		var w:Vector3=manor.to_global(p)
		if mountain.land_face_y(w.x,w.z)-w.y<.30:
			print("MANSION FOOTING FAIL ",w);quit(2);return
	if not game.level.has_node("HauntedMansionFire") or game.level.get_node("HauntedMansionFire").seat_pads.size()!=5:
		print("MANSION CHECKPOINT missing");quit(2);return
	var live=game.exploration_map
	if not live._built.has("haunted_mansion"):
		print("MANSION MAP missing");quit(2);return
	var map_at:Vector3=live._built.haunted_mansion.at
	var map_floor:=space.intersect_ray(PhysicsRayQueryParameters3D.create(map_at+Vector3.UP*.46,map_at-Vector3.UP*.54,1))
	if map_floor.is_empty() or absf(map_floor.position.y-map_at.y)>.24:
		print("MANSION MAP ungrounded ",map_floor);quit(2);return
	print("MANSION ACTUAL FLOOR PASS ",clear_samples," clear gallery floor samples, ",manor.support_bottoms.size()," ground-seated footings, five-seat physical checkpoint/map")
	var eyes:=[manor.to_global(manor.PLAN.N_LOOK)+Vector3.UP*1.8,manor.to_global(manor.PLAN.S_LOOK)+Vector3.UP*1.8]
	for row:Array in [[eyes[0],Vector3(0,197,-925),"Bear's Peak"],[eyes[1],Vector3(119,79,-423),"city north rooftop"],[eyes[1],Vector3(122,75,-402),"city east rooftops"],[eyes[1],Vector3(-31,82,-363),"city temple"]]:
		var a:Vector3=row[0];var b:Vector3=row[1]
		var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1))
		if not hit.is_empty() and (hit.position as Vector3).distance_to(b)>12.:
			print("MANSION VISTA BLOCK ",row[2]," ",hit.collider.get_path()," ",hit.position);quit(3);return
		print("MANSION ACTUAL VISTA ",row[2]," unobstructed approach to target")
	var junction:Array=[]
	for pt:Vector2 in [Vector2(46,-737.1),Vector2(39,-737.7),Vector2(32,-738.325),Vector2(25,-739),Vector2(18,-739.5),Vector2(10,-740.25)]:
		junction.append(manor.to_local(Vector3(pt.x,mountain.land_face_y(pt.x,pt.y),pt.y)))
	var line:Array=manor.nav.duplicate()
	var seats:Array=[0,1]
	if "--seat1" in OS.get_cmdline_user_args():seats=[0]
	if "--seat2" in OS.get_cmdline_user_args():seats=[1]
	var pets:Array=[game.player(1).pet,game.player(2).pet]
	for k in seats:
		var pet=pets[k];var other=pets[1-k]
		other.global_position=Vector3(6,1,2);other.velocity=Vector3.ZERO;other.forced={"move":Vector3.ZERO}
		pet.global_position=manor.to_global(junction[0])+Vector3.UP*.15;pet.velocity=Vector3.ZERO;pet.forced={"move":Vector3.ZERO}
		for f in 12:await physics_frame
		if not await walk(pet,manor,junction,"P%d public forward"%(k+1)):quit(4);return
		var rev:=junction.duplicate();rev.reverse()
		if not await walk(pet,manor,rev,"P%d public reverse"%(k+1)):quit(5);return
		if not await walk(pet,manor,junction.slice(0,3),"P%d mansion fork"%(k+1)):quit(6);return
		if not await walk(pet,manor,line,"P%d mansion up"%(k+1)):quit(7);return
		rev=line.duplicate();rev.reverse()
		if not await walk(pet,manor,rev,"P%d mansion down"%(k+1)):quit(8);return
		print("MANSION ACTUAL P",k+1," PASS public road both ways, grand stairs, four storeys, rooftop city and Bear views, return")
	print("MANSION ACTUAL COMPLETE ",seats.size()," heroes, no jumps or teleport")
	game.queue_free();await process_frame;quit()
