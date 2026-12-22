extends SceneTree
## All six real rigged camp trainers/cadets perform each authored stop on
## the exact native expanded land, with no simulated positions.
func _initialize()->void:run.call_deferred()
func run()->void:
	var high=load("res://scripts/high_mountain.gd").new()
	var plan=load("res://scripts/chick_camp_landform.gd")
	var course=plan.TRAINING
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
	hm.map_width=high.w;hm.map_depth=high.d;hm.map_data=high.heights
	cs.shape=hm;cs.scale=Vector3(high.STEP,1,high.STEP)
	terrain.position=Vector3((high.X0+high.X1)*.5,0,(high.Z0+high.Z1)*.5)
	terrain.add_child(cs);high.add_child(terrain)
	var boss=load("res://scripts/npc.gd").new()
	root.add_child(load("res://scripts/chick_camp.gd").new().build(high,boss))
	var actors:Array=[]
	var reached:Dictionary={}
	for def:Array in course.TRAINERS:
		var c=load("res://scripts/npc.gd").new().setup({"name":def[0],"role":"dockhand","model":"chick","height":def[1],"at":def[2][0][0],"voice":"chick","pitch":1.08,"roam":0.,"speed":1.22},null)
		root.add_child(c);c.collision_layer=0;c.routine=def[2]
		actors.append(c);reached[c]={}
	for i in 24:await physics_frame
	for f in 14000:
		await physics_frame
		var complete:=true
		for c in actors:
			if c.extra.get("at_stop",false):
				var slot:int=c.routine_i
				var target:Vector3=c.routine[slot][0]
				var d:Vector3=(c.global_position-target).slide(Vector3.UP)
				if d.length()>.80 or not c.is_on_floor():
					printerr("Trainer failed physical stop ",c.char_name," ",slot," at ",c.global_position," target ",target);quit(1);return
				reached[c][slot]=true
			complete=complete and reached[c].size()==c.routine.size()
		if complete:
			for c in actors:print("TRAINER PATROL PASS ",c.char_name," ",reached[c].size()," authored stops")
			boss.free();quit(0);return
	printerr("Incomplete trainer patrol ",reached);quit(2)
