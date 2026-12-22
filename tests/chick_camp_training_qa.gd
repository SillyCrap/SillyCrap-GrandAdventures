extends "res://tests/chick_camp_qa.gd"
## Native physical validation of the expanded obstacle grounds. Both actual
## Pets enter from the original camp, walk the no-jump bypasses, perform the
## real jump course, cross the trench bridge, and use the observation climb.
func run()->void:
	var high=load("res://scripts/high_mountain.gd").new()
	var plan=load("res://scripts/chick_camp_landform.gd")
	var course=load("res://scripts/chick_camp_training_landform.gd")
	high.w=int((high.X1-high.X0)/high.STEP)+1
	high.d=int((high.Z1-high.Z0)/high.STEP)+1
	high.heights.resize(high.w*high.d)
	for j in range(int((-566.-high.Z0)/high.STEP),int((-380.-high.Z0)/high.STEP)+2):
		for i in range(int((-10.-high.X0)/high.STEP),int((132.-high.X0)/high.STEP)+2):
			high.heights[j*high.w+i]=high.height_at(high.X0+i*high.STEP,high.Z0+j*high.STEP)
	root.add_child(high)
	var terrain:=StaticBody3D.new()
	var cs:=CollisionShape3D.new()
	var hm:=HeightMapShape3D.new()
	hm.map_width=high.w
	hm.map_depth=high.d
	hm.map_data=high.heights
	cs.shape=hm;cs.scale=Vector3(high.STEP,1,high.STEP)
	terrain.position=Vector3((high.X0+high.X1)*.5,0,(high.Z0+high.Z1)*.5)
	terrain.add_child(cs);high.add_child(terrain)
	var boss=load("res://scripts/npc.gd").new()
	var camp=load("res://scripts/chick_camp.gd").new().build(high,boss)
	root.add_child(camp)
	var training=camp.get_node("CheeksTrainingTerraces")
	if training==null:quit(1);return
	var space=camp.get_world_3d().direct_space_state
	for i in 4:await physics_frame
	var tested:=0
	for line in course.routes():
		for p:Vector3 in line:
			var hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*5,p-Vector3.UP*5,1))
			if hit.is_empty() or hit.normal.y<.78:
				printerr("STEEP TRAINING BYPASS ",p," ",hit);quit(2);return
			tested+=1
	print("TRAINING BYPASS FLOOR PASS ",tested," native samples")
	for k in 2:
		var pet=load("res://scripts/pet.gd").new()
		pet.setup("stiffles" if k==0 else "larry","p%d_"%(k+1))
		root.add_child(pet)
		pet.controlled=true
		pet.forced={"move":Vector3.ZERO}
		var short:bool="--climb-only" in OS.get_cmdline_user_args()
		var trench:bool="--trench-only" in OS.get_cmdline_user_args()
		var hurdles:bool="--hurdles-only" in OS.get_cmdline_user_args()
		var scoot:bool="--scoot-only" in OS.get_cmdline_user_args()
		if scoot and k==0:
			pet.queue_free();await process_frame;continue
		pet.global_position=Vector3(22.9,82.2,-488.) if scoot else (Vector3(99,86.1,-507) if short else (Vector3(115,86.2,-489) if trench else (Vector3(107,86.2,-467.7) if hurdles else plan.ORIGIN+Vector3(0,.24,12))))
		for i in 8:await physics_frame
		if short:
			for p:Vector3 in [Vector3(99,86,-510),course.CLIMB_START,course.CLIMB_TOP,course.CLIMB_DECK_END,course.CLIMB_DESCENT_START,course.CLIMB_EXIT,Vector3(113.4,86,-519.6),Vector3(98,86,-517)]:
				if not await walk_one(pet,Vector2(p.x,p.z),99):quit(4);return
			print("CLIMB ONLY PASS ",pet.char_name)
		elif trench:
			if not await walk_one(pet,Vector2(107,-489),97) or pet.global_position.y>84.3:quit(6);return
			if not await walk_one(pet,Vector2(98,-489),98):quit(7);return
			print("TRENCH ONLY PASS ",pet.char_name)
		elif hurdles:
			for z:float in course.HURDLES:
				if not await walk_one(pet,Vector2(107,z+1.65),94) or not await jump_log(pet,z):quit(8);return
			if not await walk_one(pet,Vector2(107,-480.2),95) or not training.scores.has(k+1):quit(9);return
			print("HURDLES ONLY PASS ",pet.char_name," ",training.scores[k+1])
		elif scoot:
			if not await scoot_test(pet):quit(10);return
		elif not await exercise(pet,training,course,k):
			quit(4);return
		pet.queue_free();await process_frame
	boss.free()
	quit(0)

func exercise(pet:CharacterBody3D,training:Node,course,k:int)->bool:
	var route:Array[Vector3]=[Vector3(45,84,-477)]
	route.append_array(sampled(course.routes()[1]))
	route.append_array([Vector3(14,82,-513),Vector3(21,82,-513),
		Vector3(21.5,82,-510),Vector3(17.5,82,-507.25),Vector3(21.5,82,-504.5),
		Vector3(17.5,82,-501.75),Vector3(20.5,82,-499.),Vector3(19,82,-497),
		Vector3(19,82,-487),Vector3(26,82,-484),course.BALANCE_START,
		course.BALANCE_TOP_A,course.BALANCE_TOP_B,course.BALANCE_END,
		Vector3(29,82,-507),Vector3(29,82,-484),Vector3(21,82,-484),Vector3(14,82,-484),Vector3(14,82,-510)])
	var rev:Array[Vector3]=sampled(course.routes()[1])
	rev.reverse();route.append_array(rev)
	route.append_array([Vector3(64,84,-480),Vector3(81,84,-502)])
	var east:Array[Vector3]=sampled(course.routes()[0])
	route.append_array(east)
	east.reverse();route.append_array(east.slice(1))
	route.append_array([Vector3(99,85.5,-505),Vector3(98,86,-497),Vector3(98,86,-488),Vector3(98,86,-478),Vector3(101,86,-470),Vector3(107,86,-467.7)])
	var idx:=100
	for target in route:
		idx+=1
		if not await walk_one(pet,Vector2(target.x,target.z),idx):return false
	# All hurdles require a real jump command, consumed by the Pet
	# input path. No arbitrary vertical movement or toggled collisions.
	for z:float in course.HURDLES:
		if not await walk_one(pet,Vector2(107,z+1.65),idx):
			return false
		if not await jump_log(pet,z):
			return false
	if not await walk_one(pet,Vector2(107,-480.2),idx):return false
	if not training.scores.has(k+1):
		printerr("Hurdle trial did not score player ",k+1);return false
	print("TRAINING HURDLE PASS ",pet.char_name," real jump x3 score=",training.scores[k+1])
	for p:Vector3 in [course.BRIDGE_FROM,Vector3(107,85.5,-489),course.BRIDGE_TO,
		Vector3(107,86,-499),Vector3(115,86,-499),Vector3(115,86,-489),Vector3(107,83.25,-489),Vector3(98,86,-489),
		Vector3(98,86,-501),Vector3(99,86,-507),Vector3(99,86,-510),course.CLIMB_START,
		course.CLIMB_TOP,course.CLIMB_DECK_END,course.CLIMB_DESCENT_START,course.CLIMB_EXIT,Vector3(113.4,86,-519.6),Vector3(98,86,-517),
		Vector3(98,86,-506),Vector3(92,84,-502),Vector3(81,84,-502),Vector3(64,84,-480)]:
		idx+=1
		if not await walk_one(pet,Vector2(p.x,p.z),idx):return false
		if p==Vector3(107,83.25,-489):
			if pet.global_position.y>84.3:
				printerr("Trench bypass did not descend below the rope bridge");return false
			print("TRAINING TRENCH FLOOR PASS ",pet.char_name," y=",pet.global_position.y)
	print("TRAINING COMPLETE ",pet.char_name," all three terraces, slalom, low tunnel, balance beam, rope bridge, climbing ramp and return")
	return true

func sampled(line:PackedVector3Array)->Array[Vector3]:
	var out:Array[Vector3]=[]
	for i in range(0,line.size(),5):out.append(line[i])
	if out[-1].distance_to(line[-1])>.1:out.append(line[-1])
	return out

func jump_log(p:CharacterBody3D,z:float)->bool:
	var airborne:=false
	for i in 150:
		if i==0:p.set("forced",{"move":Vector3(0,0,-1),"jump":true,"hold":true})
		elif p.global_position.z>z-1.0:p.set("forced",{"move":Vector3(0,0,-1),"hold":i<23})
		else:p.set("forced",{"move":Vector3.ZERO,"hold":i<23})
		await physics_frame
		airborne=airborne or not p.is_on_floor()
		if airborne and p.is_on_floor() and p.global_position.z<z-.65:return true
	printerr("HURDLE FAIL ",p.char_name," obstacle ",z," at ",p.global_position)
	return false

func scoot_test(pet:CharacterBody3D)->bool:
	var stood:float=pet.box_h
	for i in 90:
		pet.set("forced",{"move":Vector3(0,0,-.7)})
		await physics_frame
	if pet.global_position.z < -489.7:
		printerr("Standing Larry should be stopped by low crawl beam ",pet.global_position);return false
	print("SCOOT STANDING BLOCKED ",pet.global_position," height ",stood)
	for i in 240:
		pet.set("forced",{"move":Vector3(0,0,-.85),"action":i==0,"action_held":true})
		await physics_frame
		if pet.global_position.z< -497.4 and pet.scooting:break
	if pet.global_position.z> -497.4 or not pet.scooting:
		printerr("Larry failed actual crouched traversal ",pet.global_position);return false
	for i in 30:
		pet.set("forced",{"move":Vector3.ZERO,"action_held":false})
		await physics_frame
	if pet.scooting or absf((pet.col.shape as BoxShape3D).size.y-stood)>.03:
		printerr("Larry did not stand after leaving squeeze lane");return false
	print("LARRY SCOOT PASS actual held action, three low beams, normal standing blocked, standing restored")
	return true
