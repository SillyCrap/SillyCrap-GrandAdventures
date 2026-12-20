extends "res://tests/summit_ferry_qa.gd"
## Start at each original pad independently. This does not certify the old
## rope crossings. Both split-screen heroes must be able to visit each bank.
func run() -> void:
	game=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true
	root.add_child(game)
	current_scene=game
	while not game.is_processing() or game.pause==null:
		await process_frame
	game.start(1)
	for i in 10: await physics_frame
	var town=game.find_child("WaltersPenguinTown",true,false)
	if not town or game.level.high.bridges.size()!=2 or town.doorways.size()!=13:
		push_error("Expected 13 open upper rooms and the original two crossings")
		quit(2)
		return
	var seats := [game.player(1).pet,game.player(2).pet]
	for i in 2:
		var hero: CharacterBody3D = seats[i]
		hero.frozen = false
		seats[1-i].frozen = true
		for idx in 3:
			var district:Node3D=town.get_child(idx)
			place(seats[1-i],district.to_global(Vector3(5.2,.14,0)))
			place(hero,district.global_position+Vector3.UP*.16)
			for j in 11: await physics_frame
			var lane:float=-1.2 if idx==1 else 0.0
			for s in [1.0,-1.0]:
				var landing := Vector3(lane,2.3,s*8.54)
				var route := [Vector3(lane,0,0),landing]
				for door: Transform3D in town.doorways:
					var local := district.to_local(town.to_global(door.origin))
					if absf(local.x)>11.0 or local.z*s<0.0:
						continue
					var porch := Vector3(local.x,2.3,s*8.54)
					route.append_array([porch,local+Vector3.BACK*s*1.18,porch])
				route.append_array([landing,Vector3(lane,0,0)])
				for p:Vector3 in route:
					var target:=district.to_global(p)
					if not await walk(hero,Vector2(target.x,target.z),district.name) or absf(hero.position.y-target.y)>.28:
						push_error("Failed at %s, feet %s"%[target,hero.position])
						quit(3)
						return
		print("SPIRES WALK PASS ", hero.char_name)
	game.queue_free()
	await process_frame
	quit()
