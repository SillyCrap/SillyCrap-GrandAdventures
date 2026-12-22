extends "res://tests/chick_camp_scoped_qa.gd"
## The same exact native camp, standard imported Cheeks/chick models, and
## production NPC AI. No mock movement; all ten return to the marks.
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
	var boss=load("res://scripts/npc.gd").new().setup({"name":"Cheeks","role":"cheeks","model":"cheeks","height":.8,"at":plan.START,"voice":"chick","pitch":.62,"gait":"waddle","roam":3.5,"speed":1.3},null)
	root.add_child(boss)
	var camp=load("res://scripts/chick_camp.gd").new().build(high,boss)
	root.add_child(camp)
	var squad:Array=[]
	for k in 10:
		var c=load("res://scripts/npc.gd").new().setup({"name":"Chick %d"%(k+1),"role":"chick","model":"chick","height":.42,"at":boss.home+Vector3(cos(k*TAU/10.),0,sin(k*TAU/10.)),"voice":"chick","pitch":1.1,"gait":"waddle","speed":1.6},null)
		root.add_child(c)
		c.leader=boss
		c.add_collision_exception_with(boss)
		boss.add_collision_exception_with(c)
		for mate in squad:
			c.add_collision_exception_with(mate)
			mate.add_collision_exception_with(c)
		c.extra["drill_slot"]=k
		c.extra["slot"]=k*TAU/10.+(k%2)*.3
		c.extra["row"]=.35*(k%2)
		squad.append(c)
	var counts:Dictionary={}
	var arrived:Dictionary={}
	for i in 19000:
		await physics_frame
		if not boss.extra.get("at_stop",false):continue
		var slot:int=boss.routine_i
		var target:Vector3=boss.routine[slot][0]
		if boss.global_position.distance_to(target)>.95:
			printerr("CAMP NPC STALL ",slot," at ",boss.global_position," vs ",target);quit(2);return
		if not arrived.has(slot):
			arrived[slot]=true
			print("CAMP NPC STOP ",slot," ",boss.global_position)
		if boss.routine[slot][1]=="drill":
			var near:=0
			for chick in squad:
				var center:Vector3=plan.DRILL if slot==0 else target-plan.ORIGIN+Vector3(0,0,2.2)
				var mark:Vector3=plan.ORIGIN+plan.formation(chick.extra["drill_slot"],center)
				if chick.global_position.distance_to(mark)<.42 and chick.is_on_floor():near+=1
			counts[slot]=maxi(counts.get(slot,0),near)
		if arrived.size()==boss.routine.size() and slot==0:
			if i%120==0:print("CAMP NPC COUNTS ",counts)
			if counts.get(0,0)==10 and counts.get(4,0)==10 and counts.get(6,0)==10:
				print("CAMP SCOPED DRILL PASS ten actual rigged chicks, all three parade ranks, complete return")
				quit(0);return
	printerr("CAMP SCOPED DRILL FAILURE ",counts," ",arrived)
	quit(3)
