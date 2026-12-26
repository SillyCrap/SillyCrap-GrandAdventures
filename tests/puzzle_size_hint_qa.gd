extends SceneTree
var checks:=0
var failures:=0
var emitted:=0
var Hint
func _initialize():
	create_timer(600.).timeout.connect(quit.bind(2))
	run.call_deferred()
func check(ok:bool,description:String)->bool:
	checks+=1
	if not ok:failures+=1
	print("PUZZLE SIZE ","PASS " if ok else "FAIL ",description)
	return ok
func frames(n:int):
	for i in n:await physics_frame
func at(p,spot:Vector3):
	p.global_position=spot+Vector3.UP*.08;p.velocity=Vector3.ZERO;p.forced={"move":Vector3.ZERO}
	await frames(8)
func walk(p,target:Vector3,near:=.25)->bool:
	for i in 600:
		var to:Vector3=(target-p.global_position).slide(Vector3.UP)
		if to.length()<near:
			p.forced={"move":Vector3.ZERO};return true
		p.forced={"move":to.normalized()*.8}
		await physics_frame
	return false
func solid(parent:Node3D,at_:Vector3,size:Vector3)->StaticBody3D:
	var body:=StaticBody3D.new();var col:=CollisionShape3D.new();var shape:=BoxShape3D.new()
	shape.size=size;col.shape=shape;body.add_child(col);body.position=at_;parent.add_child(body)
	return body
func capture(_p)->bool:
	emitted+=1;return true
func geometry(game,p)->Dictionary:
	var sizes:Array=[]
	for s in [game.stiffles,game.larry]:
		if is_instance_valid(s):sizes.append(s.col.shape.size)
	var exclude:Array[RID]=[]
	for pet in game.all_pets():
		if pet!=p:exclude.append(pet.get_rid())
	return {"starters":sizes,"exclude":exclude}
func run():
	Hint=load("res://scripts/puzzle_size_hint.gd")
	var game=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true;root.add_child(game);current_scene=game
	while game.pause==null or not game.is_processing():await process_frame
	game.start(1,0)
	for i in 900:
		if game.is_playing() and game.player(2)!=null and not game.player(2).pet.frozen:break
		await physics_frame
	var p1=game.player(1).pet;var p2=game.player(2).pet
	var g=root.get_node("Game")
	var q=game.quests;var n=game.narrator
	n.set_process(false);n.ambient_next=INF
	n.queue.clear();n.local_queue.clear();n.busy_until=0.
	for info in n.local_panels.values():info.until=0.
	var script_lines=load("res://scripts/narrator_lines.gd").LINES
	check(script_lines.hint_puzzle_size[0]=="It seems our hero is a little too large." and script_lines.hint_puzzle_size[1]=="" and script_lines.hint_puzzle_size[2]=="","exact neutral narration has no named character or forced answer")
	# Use the native Main's real starter bodies against an authored
	# size-sensitive fixture. The 1.0m gap fits the .9m starter but not
	# the other 1.1m body. The full wall is deliberately too small for both.
	var fixture:=Node3D.new();game.level.add_child(fixture)
	fixture.global_position=Vector3(0,60,0)
	solid(fixture,Vector3(0,-.2,0),Vector3(12,.4,12))
	var wall=solid(fixture,Vector3(0,1.5,-1),Vector3(9,3,.5))
	var h=Hint.new()
	p1.global_position=Vector3(0,0,3);p1.velocity=Vector3.ZERO
	await at(p2,fixture.global_position+Vector3(0,0,1.7))
	for i in 160:
		p2.forced={"move":Vector3.FORWARD*.8}
		await physics_frame
		h.observe(p2,2,"closed_wall",true,1./60.,geometry.bind(game,p2),capture)
	check(emitted==0,"ordinary solid wall blocks both starter shapes; never size hint")
	wall.queue_free();await frames(3)
	solid(fixture,Vector3(-2.75,1.5,-1),Vector3(4.5,3,.5))
	solid(fixture,Vector3(2.75,1.5,-1),Vector3(4.5,3,.5))
	await at(p2,fixture.global_position+Vector3(0,0,1.7))
	for i in 150:
		p2.forced={"move":Vector3.FORWARD*.8}
		await physics_frame
		h.observe(p2,2,"narrow",false,1./60.,geometry.bind(game,p2),capture)
	check(emitted==0,"same actual size bottleneck outside authored eligible puzzle does not narrate")
	for i in 200:
		p2.forced={"move":Vector3.FORWARD*.8}
		await physics_frame
		h.observe(p2,2,"narrow",true,1./60.,geometry.bind(game,p2),capture)
		if emitted>0:break
	print("SIZE FIXTURE ",p2.global_position," wall=",p2.get_slide_collision_count()," starter sizes ",geometry(game,p2).starters," state ",h._states)
	if not check(emitted==1,"sustained deliberate wider body block while actual smaller starter probe fits"):quit(1);return
	n.queue.clear();n.local_queue.clear();n.busy_until=0.
	for info in n.local_panels.values():info.until=0.
	check(n.hint_puzzle_size(p2),"real Narrator accepts actual P2 contextual cue")
	check(n.local_panels.has(2) and n.local_panels[2].label.text==script_lines.hint_puzzle_size[0] and (not n.local_panels.has(1) or n.local_panels[1].label.text!=script_lines.hint_puzzle_size[0]),"hint stays on exact local seat without naming either starter")
	for i in 100:
		p2.forced={"move":Vector3.FORWARD*.8}
		await physics_frame
		h.observe(p2,2,"narrow",true,1./60.,geometry.bind(game,p2),capture)
	check(emitted==1,"continued blocked input does not spam narration")
	p2.forced={"move":Vector3.ZERO}
	check(game.play_as(game.player(2),"Stiffles"),"actual same-seat switch to narrower starter")
	p2=game.player(2).pet
	await at(p2,fixture.global_position+Vector3(0,0,1.7))
	for i in 180:
		p2.forced={"move":Vector3.FORWARD*.8}
		await physics_frame
		h.observe(p2,2,"narrow",true,1./60.,geometry.bind(game,p2),capture)
		if p2.global_position.z < -1.65:break
	check(p2.global_position.z < -1.65 and emitted==1,"smaller real starter walks through opening, no erroneous hint")
	fixture.queue_free();await frames(4)
	# Actual hide-and-seek regression: no hint outside the live job; start
	# a real quest, then retrace the known narrow soup-stall approach.
	check(game.play_as(game.player(2),"Larry"),"switch back to the other starter for actual quest")
	p2=game.player(2).pet
	var tiny=game.folk.by_name["Tiny"]
	for s in range(1,101):
		q.schedule._seed=s
		if q.schedule.offer("Tiny",true,true)=="kids_hide_seek":break
	await at(p1,Vector3(.5,0.2,39.))
	await at(p2,tiny.global_position+Vector3(1.45,0,0))
	for nm in ["Tiny","Bean","Dot"]:game.folk.by_name[nm].ensure_visual()
	p2.forced={"move":Vector3.ZERO,"interact":true}
	await frames(3);q._process(.05);await frames(4)
	if not check(q.state["kids_hide_seek"]=="on","real size-sensitive hide quest accepted"):quit(1);return
	for i in 2400:
		if q._hide_ready:break
		await physics_frame
	if not check(q._hide_ready,"real children physically hide before any size hint"):quit(1);return
	n.queue.clear();n.local_queue.clear();n.busy_until=0.;n.local_said.erase("2:hint_puzzle_size");n.said.erase("hint_puzzle_size");n.voiced.erase("hint_puzzle_size")
	for info in n.local_panels.values():info.until=0.
	var route:Array=q._hide_routes[0]
	await at(p2,route[0]);check(await walk(p2,route[1]),"real Larry walks to soup-stall approach")
	for i in 480:
		var to:Vector3=(route[2]-p2.global_position).slide(Vector3.UP)
		p2.forced={"move":to.normalized()*.8}
		await physics_frame
		if n.local_said.has("2:hint_puzzle_size"):break
	print("SIZE LIVE HIDE ",p2.global_position," collisions ",range(p2.get_slide_collision_count()).map(func(i):return str(p2.get_slide_collision(i).get_collider().get_path()))," state ",q.size_hint._states)
	var direction:Vector3=(route[2]-p2.global_position).slide(Vector3.UP).normalized()
	var ctx:Dictionary=geometry(game,p2);var skip:Array[RID]=[];skip.assign(ctx.exclude);skip.append(p2.get_rid())
	print("SIZE LIVE PROBE actual ",Hint._fits(p2,p2.col.shape.size,direction,skip)," smaller ",Hint._fits(p2,ctx.starters[0],direction,skip)," velocity ",p2.get_real_velocity()," intent ",p2.puzzle_move_intent," grounded ",p2.is_on_floor())
	for gate in q._hide_size_context(p2).gates:
		print("SIZE AUTHORED GATE ",gate," actual ",Hint._fits(p2,p2.col.shape.size,gate.dir,skip,gate.at)," smaller ",Hint._fits(p2,ctx.starters[0],gate.dir,skip,gate.at))
	check(n.local_said.has("2:hint_puzzle_size"),"actual active hide quest detects size at physical soup-stall block")
	check(q.hide_mask==0 and g.gold_for(2)==0,"context hint changes no quest proof or wallet")
	print("PUZZLE SIZE QA ",checks-failures,"/",checks)
	quit(1 if failures else 0)
