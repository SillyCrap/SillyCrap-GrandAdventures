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
	for id in [1,0]:
		var hero:CharacterBody3D = seats[id]
		hero.frozen=false
		seats[1-id].frozen=true
		place(seats[1-id],Vector3(-3.3,.1,4.1))
		place(hero,route.front()+Vector3.UP*.15)
		for i in 30: await physics_frame
		if not wharf._working:
			push_error("Hoist asleep for seat "+str(id+1))
			quit(2)
			return
		for dst:Vector3 in route:
			if not await walk(hero,Vector2(dst.x,dst.z),hero.char_name) or absf(hero.position.y-dst.y)>.26:
				push_error("Freight turn failed at "+str(wharf.to_local(hero.position)))
				quit(3)
				return
		print("BRASSWORKS WALK PASS ",hero.char_name)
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
