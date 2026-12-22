extends SceneTree
## Two separate full ten-chick platoons follow real rigged instructors,
## march to every station, reform and salute, with independent local wake.
class TestHost extends Node:
	var players:Array=[]
	func is_playing()->bool:return true
class TestPet extends Node3D:
	var roster_dormant:=false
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
	var leaders:Array=[]
	var groups:Array=[]
	var starts:Dictionary={}
	var reached:Dictionary={}
	var moved:Dictionary={}
	for gi in course.SQUADS.size():
		var data:Dictionary=course.SQUADS[gi]
		var leader=load("res://scripts/npc.gd").new().setup({"name":data["leader"],"role":"dockhand","model":"chick",
			"height":.65,"at":data["stops"][0][0],"voice":"chick","pitch":1.08,"roam":0.,"speed":1.22},null)
		root.add_child(leader);leader.collision_layer=0;leader.routine=data["stops"]
		leaders.append(leader)
		var members:Array=[]
		for slot in 10:
			var p:Vector3=course.mark(gi,0,slot)
			var chick=load("res://scripts/npc.gd").new().setup({"name":data["members"][slot],"role":"camp_chick","model":"chick",
				"height":.43+float((slot*3+gi)%5)*.026,"at":p,"voice":"chick","pitch":1.1,"gait":"waddle","speed":1.78},null)
			root.add_child(chick);chick.leader=leader;chick.collision_layer=0
			chick.extra["drill_slot"]=slot;chick.extra["slot"]=slot*TAU/10.;chick.extra["row"]=float(slot%2)*.22
			members.append(chick);actors.append(chick)
			starts[chick]=p
		groups.append({"leader":leader,"members":members})
		reached[gi]={}
	var host:=TestHost.new();root.add_child(host)
	var visitor1:=TestPet.new();root.add_child(visitor1)
	var visitor2:=TestPet.new();root.add_child(visitor2)
	visitor1.position=Vector3.ZERO;visitor2.position=Vector3.ZERO
	host.players=[{"pet":visitor1,"leaving":false},{"pet":visitor2,"leaving":false}]
	var budget=load("res://scripts/chick_camp_recruits.gd").new().setup(host,groups)
	root.add_child(budget)
	if actors.size()!=20 or not actors.all(func(n):return not n.visible and not n.anim.active and n.process_mode==Node.PROCESS_MODE_DISABLED and n.collision_layer==0):
		printerr("Expected two dormant nonblocking ten-chick platoons");quit(3);return
	visitor2.position=plan.ORIGIN
	for i in 45:await physics_frame
	if not budget.awake or not actors.all(func(n):return n.visible and n.anim.active and n.process_mode==Node.PROCESS_MODE_INHERIT and n.collision_layer==0):
		printerr("P2 did not wake both squads");quit(4);return
	for c in actors:
		if c.find_children("*","Skeleton3D",true,false).is_empty():
			printerr("Non-rigged troop");quit(5);return
	var visited:Dictionary={0:{},1:{}}
	var completed:=false
	for f in 23000:
		await physics_frame
		for gi in groups.size():
			var group:Dictionary=groups[gi]
			var leader:Node=group["leader"]
			var station:int=leader.routine_i
			for c in group["members"]:
				if (c.global_position-starts[c]).slide(Vector3.UP).length()>2.0:moved[c]=true
			if leader.extra.get("at_stop",false):
				var target:Vector3=leader.routine[station][0]
				if (leader.global_position-target).slide(Vector3.UP).length()>.85 or not leader.is_on_floor():
					printerr("Instructor physical path failed ",gi," ",station," ",leader.global_position," vs ",target);quit(6);return
				visited[gi][station]=true
				if not course.SQUADS[gi]["marks"].has(station):continue
				var count:=0
				for c in group["members"]:
					var mark:Vector3=course.mark(gi,station,int(c.extra["drill_slot"]))
					if (c.global_position-mark).slide(Vector3.UP).length()<.44 and c.is_on_floor():count+=1
				if count==10 and not reached[gi].has(station):
					reached[gi][station]=true
					print("SQUAD RANK PASS ",course.SQUADS[gi]["name"]," station ",station," ten simultaneous grounded troops")
		completed=true
		for gi in groups.size():
			completed=completed and reached[gi].size()==course.SQUADS[gi]["marks"].size() and visited[gi].size()==course.SQUADS[gi]["stops"].size()
		if completed and moved.size()==20 and actors.all(func(n):return int(budget.salute_counts.get(n.get_instance_id(),0))>0):break
	if not completed or moved.size()!=20 or not actors.all(func(n):return int(budget.salute_counts.get(n.get_instance_id(),0))>0):
		printerr("Squad incomplete ranks=",reached," visited=",visited," moved=",moved.size()," salutes=",budget.salute_counts.size());quit(7);return
	visitor1.position=plan.ORIGIN+Vector3(0,0,135)
	visitor2.position=Vector3.ZERO
	for i in 35:await process_frame
	if not budget.awake:printerr("Activation hysteresis failed");quit(8);return
	visitor1.position=Vector3.ZERO
	for i in 35:await process_frame
	if budget.awake or not actors.all(func(n):return not n.visible and not n.anim.active and n.process_mode==Node.PROCESS_MODE_DISABLED):
		printerr("Troops did not sleep when both seats left");quit(9);return
	visitor1.position=plan.ORIGIN
	for i in 35:await process_frame
	if not budget.awake or budget.recruits.size()!=20 or not actors.all(func(n):return n.visible and n.anim.active):
		printerr("P1 reentry failed or duplicated troops");quit(10);return
	print("CAMP PLATOON PASS two separate ten-chick squads, all five marked stations, each instructor full patrol, 20/20 rigged chicks moved and saluted, P2/P1 wake/sleep/reentry, no blocking layer")
	boss.free();quit(0)
