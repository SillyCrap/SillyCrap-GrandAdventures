extends "res://tests/summit_ferry_qa.gd"
## Freight access at the real wharf. Exercise the moving hoist when only
## seat two is near. Stay on the same exterior deck through the workshop.
func run() -> void:
	game=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true
	root.add_child(game)
	current_scene=game
	while not game.is_processing() or game.pause==null:
		await process_frame
	game.start(1)
	for i in 32: await physics_frame
	var wharf=game.find_child("MountGloomWharf",true,false)
	var works=game.find_child("BeltonsBrassworks",true,false)
	if not wharf or not works or wharf._working or not works.has_node("KilnPlume"):
		push_error("Check wharf, plume and distant hoist sleep")
		quit(1)
		return
	var route: Array[Vector3] = []
	for a:Vector2 in [Vector2(0,29),Vector2(0,32.86),Vector2(-6.62,32.86),
			Vector2(-8.94,34.54),Vector2(-15.20,34.54),Vector2(-17.62,36.34),
			Vector2(-17.62,34.88),Vector2(-23,34.88),Vector2(-23,37.38),Vector2(-23,40.14)]:
		route.append(wharf.to_global(Vector3(a.x,.84,a.y)))
	var returning:=route.duplicate()
	returning.reverse()
	route.append_array(returning)
	var seats := [game.player(1).pet,game.player(2).pet]
	var crew=game.find_child("BrassworksCrew",true,false)
	if not crew or crew.crew.size()!=3 or crew.awake:
		push_error("Freight crew missing or awake at title start");quit(5);return
	var seen_walk:Dictionary={}
	var seen_work:Dictionary={}
	for id in [1,0]:
		var hero:CharacterBody3D = seats[id]
		hero.frozen=false
		seats[1-id].frozen=true
		place(seats[1-id],Vector3(-3.3,.1,4.1))
		place(hero,route.front()+Vector3.UP*.15)
		for i in 30: await physics_frame
		if not crew.awake or not wharf._working:
			push_error("Hoist asleep for seat "+str(id+1))
			quit(2)
			return
		for dst:Vector3 in route:
			for n in crew.crew:
				if n.anim and n.anim.active and n.anim.is_playing():
					if n.state=="walk":seen_walk[n.char_name]=true
					if n.extra.get("at_stop",false):seen_work[n.char_name]=true
				if not n.is_on_floor() or absf(wharf.to_local(n.global_position).y-.84)>.3:
					push_error("Freight crew not grounded "+n.char_name);quit(5);return
			if not await walk(hero,Vector2(dst.x,dst.z),hero.char_name) or absf(hero.position.y-dst.y)>.26:
				for s in hero.get_slide_collision_count():
					var hit=hero.get_slide_collision(s)
					var obj=hit.get_collider() 
					var idx=hit.get_collider_shape_index()
					var owner=obj.shape_find_owner(idx) if obj is CollisionObject3D else -1
					var shape=obj.shape_owner_get_owner(owner) if owner>=0 else null
					print("BRASS CONTACT ",obj.get_path()," ",hit.get_normal()," pos=",wharf.to_local(hit.get_position())," shape=",shape.name if shape else "none"," shape_pos=",wharf.to_local(shape.global_position) if shape else Vector3.ZERO," size=",shape.shape.size if shape and shape.shape is BoxShape3D else "other")
				push_error("Freight turn failed at "+str(wharf.to_local(hero.position)))
				quit(3)
				return
		print("BRASSWORKS WALK PASS ",hero.char_name)
	if seen_walk.size()<2 or seen_work.size()!=3:
		push_error("Crew motion evidence "+str(seen_walk)+" "+str(seen_work));quit(6);return
	print("BRASS CREW PASS ",seen_walk.size()," moving rigs, ",seen_work.size()," working routines")
	# Check the moving load through one full 18-second lowering cycle.
	for j in 181:
		wharf._update_hoist(.1*j)
		var cargo:Vector3=wharf._ore.position
		if cargo.x < -12. or cargo.z < 44. or cargo.z>47.:
			push_error("Freight hoist outside original clear space")
			quit(4)
			return
	print("BRASSWORKS PASS crew access, two seats, 181 hoist poses")
	game.queue_free()
	await process_frame
	quit()
