extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene=game
	while not game.is_processing() or game.pause==null:
		await process_frame
	var town: Node3D=game.find_child("WaltersPenguinTown",true,false)
	assert(town != null)
	var district_names := ["WestHoneyMarket", "WalterFlightLookout", "EastCliffHomes"]
	assert(game.level.high.bridges.size()==2)
	await physics_frame
	var support := 0
	var clear := 0
	var space := town.get_world_3d().direct_space_state
	for idx in 3:
		var district: Node3D=town.get_node(district_names[idx])
		var batches:=district.find_children("*","MultiMeshInstance3D",false,false)
		assert(batches.size()<=8)
		for sign_ in [-1.,1.]:
			var s := float(sign_)
			var lane := -1.2 if idx==1 else 0.0
			for x in [lane-1.10,lane,lane+1.10]:
				for k in range(1,11):
					var t := float(k)*.10
					var pos := district.to_global(Vector3(x,lerpf(.055,2.3,t),s*lerpf(2.6,7.6,t)))
					var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(pos+Vector3.UP*.35,pos-Vector3.UP*.45))
					if r.is_empty() or r.collider!=district: print("RAMP MISS ",district.name," ",Vector3(x,t,s)," ",r)
					else: support+=1
					var blocked := space.intersect_ray(PhysicsRayQueryParameters3D.create(pos+Vector3.UP*1.55,pos+Vector3.UP*.41))
					if not blocked.is_empty(): print("RAMP OBSTRUCTION ",district.name," ",Vector3(x,t,s)," ",blocked)
					else: clear+=1
			for x in range(-10,11):
				var pos := district.to_global(Vector3(float(x),2.3,s*8.22))
				var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(pos+Vector3.UP*.35,pos-Vector3.UP*.45))
				if r.is_empty() or r.collider!=district: print("DECK MISS ",district.name," ",Vector3(x,0,s)," ",r)
				else: support+=1
				var blocked := space.intersect_ray(PhysicsRayQueryParameters3D.create(pos+Vector3.UP*1.55,pos+Vector3.UP*.41))
				if not blocked.is_empty(): print("DECK OBSTRUCTION ",district.name," ",Vector3(x,0,s)," ",blocked)
				else: clear+=1
	print("PENGUIN SPIRES support ",support," / 306; walk-height clear ",clear," / 306; 2 original crossings unchanged")
	quit(0 if support==306 and clear==306 else 2)
