extends "res://tests/boots_pants_labyrinth_scope_qa.gd"
## Actual assembled Main: both real local heroes walk the pre-existing
## Spires→Alf public trail and the full new club maze, then return.
func run()->void:
	var game=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true;root.add_child(game);current_scene=game
	while game.pause==null or not game.is_processing():await process_frame
	game.start(1,0)
	for i in 12:await physics_frame
	var scene:Node3D=game.level
	var hall:Node3D=scene.get_node("BootsAndPantsClub")
	var high:Node3D=scene.high
	var space:=hall.get_world_3d().direct_space_state
	var checks:=0;var deepest:=0.
	for cell:Array in [[6.,23.5,-4.7,6.5,0.,"MainDanceHallFloor"],[37.,40.0,-5.,10.,0.,"EastGorgeDeck"],[11.,23.5,5.,9.5,4.6,"UpperFrontGallery"],[17.,23.,-3.,3.,8.8,"SkyLounge"]]:
		for x in 7:
			for z in 5:
				var p:Vector3=hall.to_global(Vector3(lerpf(cell[0],cell[1],x/6.),cell[4],lerpf(cell[2],cell[3],z/4.)))
				var floor:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*.14,p-Vector3.UP*.18,1))
				var head:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*.14,p+Vector3.UP*2.1,1))
				if floor.is_empty() or floor.collider.name!=cell[5] or not head.is_empty():
					print("CLUB ACTUAL FLOOR FAIL ",cell[5]," ",hall.to_local(p)," floor ",floor," head ",head);quit(2);return
				checks+=1
	for p:Vector3 in hall.support_bottoms:
		var w:Vector3=hall.to_global(p);var embed:float=high.land_face_y(w.x,w.z)-w.y
		if embed<.30:print("CLUB SUPPORT FLOAT ",w,embed);quit(3);return
		deepest=maxf(deepest,-p.y)
	if deepest<35.:print("CLUB overhang too shallow ",deepest);quit(3);return
	print("CLUB ACTUAL FLOOR PASS ",checks," native clear-floor samples; ",hall.support_bottoms.size()," seated bents, deepest ",deepest,"m")
	for q:Array in [[Vector3(51.,.55,2.),Vector3(53.,.55,2.)],[Vector3(9.,5.15,0.),Vector3(11.,5.15,0.)],[Vector3(31.,9.35,0.),Vector3(33.,9.35,0.)]]:
		var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(hall.to_global(q[0]),hall.to_global(q[1]),1))
		if hit.is_empty():print("CLUB GUARD missing ",q);quit(4);return
	if not scene.has_node("FormerClubTurnout") or not scene.has_node("BootsAndPantsHallFire") or not scene.has_node("BootsAndPantsSpiresFire"):
		print("CLUB CHECKPOINT missing ",scene.has_node("FormerClubTurnout"),scene.has_node("BootsAndPantsHallFire"),scene.has_node("BootsAndPantsSpiresFire"));quit(5);return
	print("CLUB CHECKPOINT old safe turnout and new club checkpoint present")
	var junction:Array=[]
	for world:Vector2 in [Vector2(118,-612),Vector2(124,-613.72),Vector2(130,-615.43),Vector2(134,-617.2),Vector2(133.3,-622),Vector2(133.0,-627),Vector2(134,-631),Vector2(140,-638.1),Vector2(145,-644)]:
		junction.append(hall.to_local(Vector3(world.x,high.land_face_y(world.x,world.y),world.y)))
	var line:=route(hall)
	var pets:Array=[game.player(1).pet,game.player(2).pet]
	var seats:Array=[0,1]
	if "--seat1" in OS.get_cmdline_user_args():seats=[0]
	if "--seat2" in OS.get_cmdline_user_args():seats=[1]
	for k in seats:
		var p=pets[k];var other=pets[1-k]
		other.global_position=Vector3(6,1,2);other.velocity=Vector3.ZERO;other.forced={"move":Vector3.ZERO}
		p.global_position=hall.to_global(junction[0])+Vector3.UP*.15;p.velocity=Vector3.ZERO;p.forced={"move":Vector3.ZERO}
		for i in 12:await physics_frame
		if not await walk(p,hall,junction,"P%d ORIGINAL Spires-Alf forward"%(k+1)):quit(6);return
		var rev:=junction.duplicate();rev.reverse()
		if not await walk(p,hall,rev,"P%d ORIGINAL Spires-Alf reverse"%(k+1)):quit(7);return
		if not await walk(p,hall,junction.slice(0,6),"P%d turn to club"%(k+1)):quit(8);return
		if not await walk(p,hall,line,"P%d CLUB outgoing"%(k+1)):quit(9);return
		var back:=line.duplicate();back.reverse()
		if not await walk(p,hall,back,"P%d CLUB return"%(k+1)):quit(10);return
		print("CLUB ACTUAL P",k+1," PASS all three storeys, both exterior ramps, backstage, upper gallery, sky overlook, existing Alf road and exit")
	print("CLUB ACTUAL COMPLETE ",seats.size()," live Main hero(es), no jump or teleport")
	game.queue_free();await process_frame;quit()
