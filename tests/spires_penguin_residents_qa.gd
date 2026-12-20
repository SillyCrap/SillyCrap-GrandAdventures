extends SceneTree
## Real model rigs, native route motion, and two actual local player seats.
## No physics shapes are installed on the resident props.
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var game=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true
	root.add_child(game)
	current_scene=game
	while not game.is_processing() or game.pause==null:
		await process_frame
	game.start(0)
	game.join(2,0)
	for i in 16: await physics_frame
	var life:Node3D=game.find_child("SpiresPenguinResidents",true,false)
	assert(life and life._birds.is_empty())
	var p1:CharacterBody3D=game.player(1).pet
	var p2:CharacterBody3D=game.player(2).pet
	var near_w:Vector3=life.launch.global_position+Vector3(0,2.2,0)
	var near_e:Vector3=life.landing.global_position+Vector3(0,2.2,0)
	var old1:=p1.global_position
	var old2:=p2.global_position
	for p in [p1,p2]:
		p.set_physics_process(false)
		p.velocity=Vector3.ZERO
	p2.global_position=near_e
	for i in 23: await process_frame
	assert(life._birds.size()==2 and life._anims.size()==2)
	print("SPIRES RESIDENTS player 2 alone woke two real penguins")
	var ids := [life._birds[0].get_instance_id(),life._birds[1].get_instance_id()]
	p1.global_position=near_w
	p2.global_position=old2
	for i in 27: await process_frame
	assert(life._birds.size()==2 and life._birds[0].get_instance_id()==ids[0] and life._birds[1].get_instance_id()==ids[1])
	print("SPIRES RESIDENTS player 1 took over without respawn/duplicating birds")
	life.set_process(false)
	var _mode := {}
	var flights := [0,0]
	var launches := [0,0]
	var arrivals := [0,0]
	var west:Vector3=life.launch.global_position
	var east:Vector3=life.landing.global_position
	var axis:Vector3=(east-west).slide(Vector3.UP).normalized()
	var space := life.get_world_3d().direct_space_state
	for i in life._birds.size():
		assert(life._birds[i].find_children("*","Skeleton3D",true,false).size()==1)
		assert(life._birds[i].find_children("*","CollisionObject3D",true,false).is_empty())
		assert(not life._birds[i].is_in_group("pet"))
		_mode[i]=[] as Array
	var last_pos := [Vector3.ZERO,Vector3.ZERO]
	var min_margin := 99.0
	var passed_pads := 0
	for step in 273:
		life._time=step*.1
		for i in 2:
			life._pose(i)
			var bird:Node3D=life._birds[i]
			var clip:StringName=life._clips[i]
			if not clip in _mode[i]:
				_mode[i].append(clip)
			if clip==&"flap":
				flights[i]+=1
				var p:=bird.global_position
				var along:float=(p-west).dot(axis)
				if along>5.0 and along<(east-west).dot(axis)-5.0:
					var q := PhysicsRayQueryParameters3D.create(p+Vector3.UP*1.1,p-Vector3.UP*16.0)
					q.exclude=[p1.get_rid(),p2.get_rid()]
					assert(space.intersect_ray(q).is_empty())
			elif clip==&"walk":
				var p:=bird.global_position
				var q := PhysicsRayQueryParameters3D.create(p+Vector3.UP*.55,p-Vector3.UP*.55)
				q.exclude=[p1.get_rid(),p2.get_rid()]
				var support := space.intersect_ray(q)
				assert(not support.is_empty())
				min_margin = minf(min_margin,p.y-support.position.y)
				passed_pads+=1
			if step>0:
				assert((last_pos[i] as Vector3).distance_to(bird.global_position)<2.0)
			last_pos[i]=bird.global_position
	for i in 2:
		assert(_mode[i].size()==3 and flights[i]>=90)
	print("SPIRES RESIDENTS real waddle/flap/idle, two directions, grounded pad samples ",passed_pads,", foot clearance ",min_margin)
	p1.global_position=old1
	p2.global_position=old2
	life._poll()
	assert(life._birds.is_empty() and life._anims.is_empty())
	await process_frame
	assert(not is_instance_id_valid(ids[0]) and not is_instance_id_valid(ids[1]))
	print("SPIRES RESIDENTS PASS local seat 1/2 activation, shared pair, no collision, lazy cleanup")
	game.queue_free()
	await process_frame
	quit()
