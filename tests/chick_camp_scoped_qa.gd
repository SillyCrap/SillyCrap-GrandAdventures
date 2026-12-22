extends "res://tests/chick_camp_qa.gd"
## Small exact 4m terrain fixture, real camp architecture, real player
## movement, and checkpoint survey. Shares the live-world test route.
func run()->void:
	var high=load("res://scripts/high_mountain.gd").new()
	var plan=load("res://scripts/chick_camp_landform.gd")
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
	cs.shape=hm
	cs.scale=Vector3(high.STEP,1,high.STEP)
	terrain.position=Vector3((high.X0+high.X1)*.5,0,(high.Z0+high.Z1)*.5)
	terrain.add_child(cs)
	high.add_child(terrain)
	var boss=load("res://scripts/npc.gd").new()
	var camp=load("res://scripts/chick_camp.gd").new().build(high,boss)
	root.add_child(camp)
	for i in 10:await physics_frame
	var checkpoint=load("res://scripts/upper_route_checkpoints.gd")
	var space=camp.get_world_3d().direct_space_state
	var pads:PackedVector3Array=checkpoint._seat_pads(space,plan.FIRE,{})
	if pads.size()!=5:
		printerr("No five safe camp checkpoint pads");quit(1);return
	print("CAMP NATIVE CHECKPOINT PASS ",pads)
	var route:PackedVector3Array=plan.route()
	var rays:=0
	for point in route:
		var result=space.intersect_ray(PhysicsRayQueryParameters3D.create(point+Vector3.UP*5,point-Vector3.UP*5,1))
		if result.is_empty() or result.normal.y<.85:
			printerr("Too steep route at ",point," ",result);quit(2);return
		rays+=1
	print("CAMP NATIVE ROAD PASS ",rays," center samples normal.y>=.85")
	var pets:Array[CharacterBody3D]=[]
	for j in 2:
		var p=load("res://scripts/pet.gd").new()
		p.setup("stiffles" if j==0 else "larry","p%d_"%(j+1))
		root.add_child(p)
		p.controlled=true
		p.forced={"move":Vector3.ZERO}
		pets.append(p)
	if not await walk_route(high,camp,pets,plan):
		quit(3);return
	boss.free()
	quit(0)
