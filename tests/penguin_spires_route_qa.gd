extends "res://tests/terrain_placement_rollout_qa.gd"
## Walk from each original pad to both new pockets and back without jumping.
## The separate 306-ray QA verifies the larger plaza footprint and clearances.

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
	assert(town and game.level.high.bridges.size()==2)
	var hero:CharacterBody3D=game.player(1).pet
	place(game.player(2).pet,Vector3(1,.15,8))
	for idx in 3:
		var district:Node3D=town.get_child(idx)
		place(hero,district.global_position+Vector3.UP*.16)
		for i in 11: await physics_frame
		var lane:float=-1.2 if idx==1 else 0.0
		for s in [1.0,-1.0]:
			for p:Vector3 in [Vector3(lane,0,0),Vector3(lane,2.3,s*8.12),
				Vector3(3.28,2.3,s*8.12),Vector3(lane,2.3,s*8.12),Vector3(lane,0,0)]:
				var target:=district.to_global(p)
				if not await walk(hero,Vector2(target.x,target.z),district.name):
					quit(3)
					return
	print("PENGUIN SPIRES WALK PASS: six pocket approaches from stock trail pads, traversed and returned without a jump")
	game.queue_free()
	await process_frame
	quit()
